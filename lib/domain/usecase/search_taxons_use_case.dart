import 'package:gn_mobile_monitoring/domain/model/taxon_search_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/taxon_repository.dart';

/// Recherche de taxons affichée comme l'autocomplétion web (TaxHub
/// `allnamebylist`) : lignes `nom = nom valide - [rang - code]`, triées par
/// pertinence (trigrammes) puis noms valides d'abord, 20 au plus.
abstract class SearchTaxonsUseCase {
  /// Nombre de lignes proposées (`listLength` du widget web).
  static const int maxResults = 20;

  Future<List<TaxonSearchResult>> execute(String searchTerm, {int? idListe});
}

class SearchTaxonsUseCaseImpl implements SearchTaxonsUseCase {
  final TaxonRepository _taxonRepository;

  SearchTaxonsUseCaseImpl(this._taxonRepository);

  @override
  Future<List<TaxonSearchResult>> execute(String searchTerm,
      {int? idListe}) async {
    // Candidats (préfiltre large de la base), puis filtre exact du web.
    final candidates = idListe != null
        ? await _taxonRepository.searchTaxonsByListId(searchTerm, idListe)
        : await _taxonRepository.searchTaxons(searchTerm);

    final scored = [
      for (final taxon in candidates)
        for (final entry in TaxonSearchResult.entriesFor(taxon))
          if (entry.matches(searchTerm))
            (entry: entry, score: entry.similarityTo(searchTerm)),
    ];

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final aValid = a.entry.taxon.cdNom == (a.entry.taxon.cdRef ?? a.entry.taxon.cdNom);
      final bValid = b.entry.taxon.cdNom == (b.entry.taxon.cdRef ?? b.entry.taxon.cdNom);
      if (aValid != bValid) return aValid ? -1 : 1;
      return a.entry.searchName.compareTo(b.entry.searchName);
    });

    return scored
        .take(SearchTaxonsUseCase.maxResults)
        .map((s) => s.entry)
        .toList();
  }
}
