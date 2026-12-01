import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/taxon_api_impl.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon_search_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/taxon_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/search_taxons_use_case.dart';
import 'package:mocktail/mocktail.dart';

/// Recherche réelle de l'app : base SQLite et préfiltre du DAO.
class _DaoTaxonRepository extends Mock implements TaxonRepository {
  final AppDatabase db;
  _DaoTaxonRepository(this.db);

  @override
  Future<List<Taxon>> searchTaxonsByListId(String searchTerm, int idListe) =>
      db.taxonDao.searchTaxonsByListId(searchTerm, idListe);
}

/// Parité web / mobile de la recherche de taxons.
///
/// Le corpus (`scripts/protocoles_audit/generate_taxon_search_corpus.py`) a été
/// produit sur un vrai GeoNature : liste de taxons telle que l'app la
/// télécharge, et pour chaque recherche les lignes affichées par le web
/// (autocomplétion TaxHub) avec leur pertinence calculée par PostgreSQL.
/// L'app passe ici par son vrai chemin : parsing du téléchargement, base
/// SQLite, préfiltre du DAO, `SearchTaxonsUseCase`.
void main() {
  final corpus = jsonDecode(
    File('test/fixtures/taxon_search_corpus.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  const idListe = 1;

  late AppDatabase db;
  late SearchTaxonsUseCase useCase;

  setUpAll(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final taxons = parseTaxonListFromJson(corpus['taxons'] as List);
    await db.taxonDao.insertTaxons(taxons);
    await db.taxonDao
        .linkTaxonsToList(idListe, [for (final t in taxons) t.cdNom]);
    useCase = SearchTaxonsUseCaseImpl(_DaoTaxonRepository(db));
  });

  tearDownAll(() => db.close());

  group('Recherche de taxons : mobile = web (GeoNature ${corpus['geonature']})',
      () {
    for (final c in (corpus['cases'] as List).cast<Map<String, dynamic>>()) {
      final term = c['term'] as String;
      final all = (c['all'] as List).cast<Map<String, dynamic>>();
      final web = (c['web'] as List).cast<Map<String, dynamic>>();

      test('« $term » : mêmes lignes trouvées, même pertinence', () async {
        // Toutes les lignes trouvées, sans la limite de 20.
        final candidates =
            await db.taxonDao.searchTaxonsByListId(term, idListe);
        final mobile = {
          for (final t in candidates)
            for (final e in TaxonSearchResult.entriesFor(t))
              if (e.matches(term)) e.searchName: e,
        };

        expect(mobile.keys.toSet(), {for (final m in all) m['line']});
        for (final m in all) {
          expect(mobile[m['line']]!.similarityTo(term),
              closeTo((m['similarity'] as num).toDouble(), 1e-6),
              reason: m['line'] as String);
        }
      });

      test('« $term » : mêmes 20 premières lignes, dans le même ordre',
          () async {
        final shown = (await useCase.execute(term, idListe: idListe))
            .map((r) => r.searchName)
            .toList();

        expect(shown, hasLength(web.length));
        // PostgreSQL ne départage pas deux lignes de même pertinence et de
        // même statut (valide ou non) : on compare l'ordre par groupe
        // d'ex aequo, et le dernier groupe, coupé par la limite, en inclusion.
        String key(Map<String, dynamic> m) =>
            '${(m['similarity'] as num).toStringAsFixed(6)}|${m['valid']}';
        final byLine = {for (final m in all) m['line'] as String: key(m)};
        final webKeys = [for (final w in web) byLine[w['line']]!];
        final shownKeys = [for (final l in shown) byLine[l]!];
        expect(shownKeys, webKeys);

        final lastKey = webKeys.isEmpty ? null : webKeys.last;
        Set<String> group(List<String> lines, bool last) => {
              for (final l in lines)
                if ((byLine[l] == lastKey) == last) l
            };
        final webLines = [for (final w in web) w['line'] as String];
        expect(group(shown, false), group(webLines, false));
        expect(
            {for (final m in all) if (key(m) == lastKey) m['line']},
            containsAll(group(shown, true)));
      });
    }
  });
}
