import 'package:gn_mobile_monitoring/domain/model/taxon.dart';

/// Ligne de résultat d'une recherche de taxon, construite comme celles de
/// l'autocomplétion web (vue TaxHub `vm_taxref_list_forautocomplete`) :
///
/// - une ligne par nom scientifique, synonymes compris :
///   `lb_nom = nom_valide - [id_rang - cd_nom]` ;
/// - une ligne par nom vernaculaire, pour le seul taxon valide
///   (`cd_nom == cd_ref`), avec tous ses noms vernaculaires :
///   `nom_vern = nom_valide - [id_rang - cd_ref]`.
///
/// Le nom valide (avec auteur) dit à quel taxon un synonyme se rattache ;
/// le rang et le code distinguent les lignes restantes.
class TaxonSearchResult {
  final Taxon taxon;

  /// Nom trouvé : nom scientifique de la ligne, ou nom vernaculaire.
  final String name;
  final bool isVernacular;

  const TaxonSearchResult._(this.taxon, this.name, this.isVernacular);

  /// Lignes de recherche d'un taxon (une ou deux).
  static List<TaxonSearchResult> entriesFor(Taxon taxon) {
    final scientific = taxon.lbNom ?? taxon.nomComplet;
    final vernacular = taxon.nomVern?.trim();
    return [
      TaxonSearchResult._(taxon, scientific, false),
      if (vernacular != null &&
          vernacular.isNotEmpty &&
          taxon.cdNom == (taxon.cdRef ?? taxon.cdNom))
        TaxonSearchResult._(taxon, vernacular, true),
    ];
  }

  /// Ligne d'un synonyme : nom scientifique qui n'est pas le nom valide
  /// (`cd_nom != cd_ref`). Une ligne vernaculaire est toujours celle du taxon
  /// valide.
  bool get isSynonym =>
      !isVernacular && taxon.cdNom != (taxon.cdRef ?? taxon.cdNom);

  /// Nom valide avec auteur (affiché en italique, comme sur le web).
  String get validName => taxon.nomValide ?? taxon.nomComplet;

  /// Code affiché : `cd_nom` du nom scientifique, `cd_ref` du vernaculaire.
  int get code => isVernacular ? (taxon.cdRef ?? taxon.cdNom) : taxon.cdNom;

  /// `[id_rang - code]` ; `[code]` pour un taxon téléchargé sans son rang
  /// (versions antérieures de l'app, avant resynchronisation).
  String get rankAndCode {
    final rank = taxon.idRang;
    return rank == null || rank.isEmpty ? '[$code]' : '[$rank - $code]';
  }

  /// Libellé complet, identique au `search_name` web sans balises HTML.
  String get searchName => '$name = $validName - $rankAndCode';

  /// `search_name` tel que TaxHub le stocke (nom valide entre `<i>`) : c'est
  /// sur lui que portent la recherche et la pertinence.
  String get _storedSearchName => '$name = <i>$validName</i> - $rankAndCode';

  /// Vrai si la recherche [term] trouve cette ligne, comme TaxHub :
  /// `unaccent(search_name) ILIKE unaccent('%' + term (espaces → %) + '%')`.
  bool matches(String term) {
    final haystack = normalize(_storedSearchName);
    var from = 0;
    for (final part in normalize(term).split(' ')) {
      if (part.isEmpty) continue;
      final at = haystack.indexOf(part, from);
      if (at < 0) return false;
      from = at + part.length;
    }
    return true;
  }

  /// Pertinence pour [term] : `similarity(unaccent(search_name), term)` de
  /// pg_trgm, qui ordonne les résultats web (le terme garde ses accents).
  double similarityTo(String term) =>
      trigramSimilarity(normalize(_storedSearchName), term);

  /// Minuscules sans accents (équivalent de `unaccent` + `ILIKE`).
  static String normalize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_unaccent[char] ?? char);
    }
    return buffer.toString();
  }

  /// `similarity(a, b)` de PostgreSQL pg_trgm : trigrammes des mots en
  /// minuscules (lettres et chiffres) complétés de deux espaces devant et un
  /// derrière, puis |communs| / |union|.
  static double trigramSimilarity(String a, String b) {
    final ta = _trigrams(a);
    final tb = _trigrams(b);
    if (ta.isEmpty || tb.isEmpty) return 0;
    final common = ta.intersection(tb).length;
    return common / (ta.length + tb.length - common);
  }

  static Set<String> _trigrams(String text) {
    final result = <String>{};
    for (final word in text.toLowerCase().split(_nonWord)) {
      if (word.isEmpty) continue;
      final padded = '  $word ';
      final runes = padded.runes.toList();
      for (var i = 0; i + 3 <= runes.length; i++) {
        result.add(String.fromCharCodes(runes.sublist(i, i + 3)));
      }
    }
    return result;
  }

  static final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static const _unaccent = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae',
    'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i',
    'î': 'i', 'ï': 'i', 'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o',
    'ö': 'o', 'ø': 'o', 'œ': 'oe', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
    'ý': 'y', 'ÿ': 'y', 'ß': 'ss',
  };

  @override
  bool operator ==(Object other) =>
      other is TaxonSearchResult &&
      other.taxon.cdNom == taxon.cdNom &&
      other.isVernacular == isVernacular;

  @override
  int get hashCode => Object.hash(taxon.cdNom, isVernacular);
}
