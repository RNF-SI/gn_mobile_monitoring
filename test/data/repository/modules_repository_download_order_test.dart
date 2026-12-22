import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/entity/dataset_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/nomenclature_entity.dart';
import 'package:gn_mobile_monitoring/data/repository/modules_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

/// Un module n'est marqué téléchargé qu'une fois ses sites en base (#243).
void main() {
  late ModulesRepositoryImpl repository;
  late MockModulesDatabase modulesDb;
  late MockSitesRepository sitesRepository;
  const token = 'jeton';

  setUp(() {
    final globalApi = MockGlobalApi();
    final versionApi = MockVersionApi();
    final nomenclaturesDb = MockNomenclaturesDatabase();
    final datasetsDb = MockDatasetsDatabase();
    final taxonRepository = MockTaxonRepository();
    modulesDb = MockModulesDatabase();
    sitesRepository = MockSitesRepository();

    repository = ModulesRepositoryImpl(
      globalApi,
      MockModulesApi(),
      MockTaxonApi(),
      modulesDb,
      nomenclaturesDb,
      datasetsDb,
      MockTaxonDatabase(),
      taxonRepository,
      sitesRepository,
      versionApi,
    );

    when(() => versionApi.fetchMonitoringVersion(token))
        .thenAnswer((_) async => '1.4.0');
    when(() => modulesDb.getModuleCodeFromIdModule(1))
        .thenAnswer((_) async => 'POPAmphibien');
    when(() => globalApi.getNomenclaturesAndDatasets(1, token: token))
        .thenAnswer((_) async => (
              nomenclatures: <NomenclatureEntity>[],
              datasets: <DatasetEntity>[],
              nomenclatureTypes: <Map<String, dynamic>>[],
              configuration: <String, dynamic>{},
            ));
    when(() => nomenclaturesDb.insertNomenclatures(any()))
        .thenAnswer((_) async {});
    when(() => datasetsDb.insertDatasets(any())).thenAnswer((_) async {});
    when(() => modulesDb.clearDatasetAssociationsForModule(1))
        .thenAnswer((_) async {});
    when(() => modulesDb.updateModuleComplementConfiguration(1, any()))
        .thenAnswer((_) async {});
    when(() => globalApi.getSiteTypes(token: token))
        .thenAnswer((_) async => []);
    when(() => taxonRepository.downloadTaxonsFromConfig(any()))
        .thenAnswer((_) async {});
    when(() => modulesDb.markModuleAsDownloaded(1)).thenAnswer((_) async {});
    when(() => sitesRepository.fetchSiteGroupsForModule('POPAmphibien', token))
        .thenAnswer((_) async {});
  });

  test('marqué téléchargé après les sites et les groupes', () async {
    when(() => sitesRepository.fetchSitesForModule('POPAmphibien', token))
        .thenAnswer((_) async {});

    await suppressOutput(() => repository.downloadCompleteModule(1, token));

    verifyInOrder([
      () => sitesRepository.fetchSitesForModule('POPAmphibien', token),
      () => sitesRepository.fetchSiteGroupsForModule('POPAmphibien', token),
      () => modulesDb.markModuleAsDownloaded(1),
    ]);
  });

  test('échec sur les sites : le module reste à télécharger', () async {
    when(() => sitesRepository.fetchSitesForModule('POPAmphibien', token))
        .thenThrow(Exception('délai dépassé'));

    await expectLater(
      () => suppressOutput(() => repository.downloadCompleteModule(1, token)),
      throwsA(isA<Exception>()),
    );

    verifyNever(() => modulesDb.markModuleAsDownloaded(any()));
  });
}
