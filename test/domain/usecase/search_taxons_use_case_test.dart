import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon_search_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/taxon_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/search_taxons_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/taxref_alpestris.dart';

class MockTaxonRepository extends Mock implements TaxonRepository {}

List<String> _lines(List<TaxonSearchResult> results) =>
    results.map((r) => r.searchName).toList();

void main() {
  late SearchTaxonsUseCase useCase;
  late MockTaxonRepository repository;

  setUp(() {
    repository = MockTaxonRepository();
    useCase = SearchTaxonsUseCaseImpl(repository);
    when(() => repository.searchTaxonsByListId(any(), any()))
        .thenAnswer((_) async => taxrefAlpestris);
    when(() => repository.searchTaxons(any()))
        .thenAnswer((_) async => taxrefAlpestris);
  });

  test('recherche dans la liste du champ si elle est donnée', () async {
    await useCase.execute('apuan', idListe: 42);

    verify(() => repository.searchTaxonsByListId('apuan', 42)).called(1);
    verifyNever(() => repository.searchTaxons(any()));
  });

  test('recherche dans tous les taxons sans liste', () async {
    await useCase.execute('apuan');

    verify(() => repository.searchTaxons('apuan')).called(1);
    verifyNever(() => repository.searchTaxonsByListId(any(), any()));
  });

  test('synonymes discernables : chaque ligne donne le nom valide et le code',
      () async {
    final results = await useCase.execute('apuan', idListe: 1);

    expect(_lines(results), containsAll([
      'Ichthyosaura alpestris apuana = '
          'Ichthyosaura alpestris apuana (Bonaparte, 1839) - [SSES - 699558]',
      'Ichthyosaura alpestris apuanus = '
          'Ichthyosaura alpestris apuana (Bonaparte, 1839) - [SSES - 1017213]',
      'Triturus apuanus = '
          'Ichthyosaura alpestris apuana (Bonaparte, 1839) - [ES - 852322]',
    ]));
    // Toutes les lignes sont différentes, contrairement à l'ancien affichage
    // « Triton des Alpes apuanes (Le) (…) ».
    expect(_lines(results).toSet(), hasLength(results.length));
  });

  test('statut de chaque ligne : synonyme ou nom valide', () async {
    final results = await useCase.execute('apuan', idListe: 1);
    final synonyms = {
      for (final r in results)
        if (r.isSynonym) r.taxon.cdNom
    };

    // Seul 699558 est le nom valide ; la ligne vernaculaire est aussi la sienne.
    expect(synonyms, {1017213, 129, 852322, 699556});
    expect(
        results.where((r) => !r.isSynonym).map((r) => r.taxon.cdNom).toSet(),
        {699558});
  });

  test('nom vernaculaire : une seule ligne, celle du taxon valide', () async {
    final results = await useCase.execute('Triton alpestre', idListe: 1);

    expect(_lines(results), [
      'Triton alpestre (Le) = '
          'Ichthyosaura alpestris (Laurenti, 1768) - [ES - 444430]',
      'Triton alpestre (Le) = '
          'Ichthyosaura alpestris alpestris (Laurenti, 1768) - [SSES - 699553]',
    ]);
  });

  test('un synonyme se trouve aussi par le nom valide', () async {
    final results = await useCase.execute('Ichthyosaura apuana', idListe: 1);

    expect(results.map((r) => r.taxon.cdNom),
        containsAll([699558, 852322, 129, 699556, 1017213]));
  });

  test('accents et casse ignorés, comme unaccent + ILIKE', () async {
    final results = await useCase.execute('TRITON ALPÈSTRE', idListe: 1);

    expect(results, hasLength(2));
  });

  test('au plus 20 lignes, les plus pertinentes d\'abord', () async {
    final many = [
      for (var i = 1; i <= 30; i++)
        Taxon(
            cdNom: i,
            cdRef: i,
            idRang: 'ES',
            lbNom: 'Carex sp$i',
            nomComplet: 'Carex sp$i L.',
            nomValide: 'Carex sp$i L.'),
      const Taxon(
          cdNom: 99,
          cdRef: 99,
          idRang: 'ES',
          lbNom: 'Carex',
          nomComplet: 'Carex L.',
          nomValide: 'Carex L.'),
    ];
    when(() => repository.searchTaxonsByListId(any(), any()))
        .thenAnswer((_) async => many);

    final results = await useCase.execute('carex', idListe: 1);

    expect(results, hasLength(SearchTaxonsUseCase.maxResults));
    expect(results.first.taxon.cdNom, 99);
  });

  test('aucun candidat : liste vide', () async {
    when(() => repository.searchTaxonsByListId(any(), any()))
        .thenAnswer((_) async => []);

    expect(await useCase.execute('zzz', idListe: 1), isEmpty);
  });
}
