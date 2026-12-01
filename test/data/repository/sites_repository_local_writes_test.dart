// Écritures locales de SitesRepositoryImpl : ce que les use cases de saisie
// (création / modification / suppression de sites et de groupes) délèguent
// au repository au lieu d'appeler la source de données.
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/sites_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/modules_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/sites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/visites_database.dart';
import 'package:gn_mobile_monitoring/data/repository/sites_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/site_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sites_group_module.dart';
import 'package:mocktail/mocktail.dart';

class MockSitesApi extends Mock implements SitesApi {}

class MockSitesDatabase extends Mock implements SitesDatabase {}

class MockModulesDatabase extends Mock implements ModulesDatabase {}

class MockVisitesDatabase extends Mock implements VisitesDatabase {}

void main() {
  late MockSitesDatabase database;
  late SitesRepositoryImpl repository;

  const site = BaseSite(idBaseSite: 0, baseSiteName: 'Mare 1', isLocal: true);
  const siteGroup = SiteGroup(idSitesGroup: 0, sitesGroupName: 'Secteur A');

  setUpAll(() {
    registerFallbackValue(site);
    registerFallbackValue(siteGroup);
    registerFallbackValue(const SiteModule(idSite: 0, idModule: 0));
    registerFallbackValue(const SitesGroupModule(idSitesGroup: 0, idModule: 0));
    registerFallbackValue(<SiteComplement>[]);
  });

  setUp(() {
    database = MockSitesDatabase();
    repository = SitesRepositoryImpl(
      MockSitesApi(),
      database,
      MockModulesDatabase(),
      MockVisitesDatabase(),
    );
  });

  group('sites', () {
    test('createSite insère le site et renvoie son ID local', () async {
      when(() => database.insertSite(any())).thenAnswer((_) async => 17);

      expect(await repository.createSite(site), 17);
      verify(() => database.insertSite(site)).called(1);
    });

    test('updateSite et deleteSite délèguent à la base locale', () async {
      when(() => database.updateSite(any())).thenAnswer((_) async {});
      when(() => database.deleteSite(any())).thenAnswer((_) async {});

      await repository.updateSite(site);
      await repository.deleteSite(17);

      verify(() => database.updateSite(site)).called(1);
      verify(() => database.deleteSite(17)).called(1);
    });

    test('linkSiteToModule crée la relation cor_site_module', () async {
      when(() => database.insertSiteModule(any())).thenAnswer((_) async {});

      await repository.linkSiteToModule(17, 3);

      verify(() => database
          .insertSiteModule(const SiteModule(idSite: 17, idModule: 3))).called(1);
    });

    test('saveSiteComplement écrit (ou remplace) le complément', () async {
      const complement =
          SiteComplement(idBaseSite: 17, idSitesGroup: 4, data: '{"a":1}');
      when(() => database.insertSiteComplements(any()))
          .thenAnswer((_) async {});

      await repository.saveSiteComplement(complement);

      verify(() => database.insertSiteComplements([complement])).called(1);
    });

    test('les erreurs de la base remontent sans être masquées', () async {
      when(() => database.insertSite(any())).thenThrow(StateError('disk full'));

      await expectLater(
          () => repository.createSite(site), throwsA(isA<StateError>()));
    });
  });

  group('groupes de sites', () {
    test('createSiteGroup insère le groupe et renvoie son ID local', () async {
      when(() => database.insertSiteGroup(any())).thenAnswer((_) async => 9);

      expect(await repository.createSiteGroup(siteGroup), 9);
      verify(() => database.insertSiteGroup(siteGroup)).called(1);
    });

    test('updateSiteGroup et deleteSiteGroup délèguent à la base locale',
        () async {
      when(() => database.updateSiteGroup(any())).thenAnswer((_) async {});
      when(() => database.deleteSiteGroup(any())).thenAnswer((_) async {});

      await repository.updateSiteGroup(siteGroup);
      await repository.deleteSiteGroup(9);

      verify(() => database.updateSiteGroup(siteGroup)).called(1);
      verify(() => database.deleteSiteGroup(9)).called(1);
    });

    test('linkSiteGroupToModule crée la relation cor_sites_group_module',
        () async {
      when(() => database.insertSiteGroupModule(any()))
          .thenAnswer((_) async {});

      await repository.linkSiteGroupToModule(9, 3);

      verify(() => database.insertSiteGroupModule(
          const SitesGroupModule(idSitesGroup: 9, idModule: 3))).called(1);
    });
  });

  test(
      'getModuleIdsWithUnsyncedSitesOrGroups renvoie les modules à téléverser',
      () async {
    when(() => database.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => {1, 3});

    expect(await repository.getModuleIdsWithUnsyncedSitesOrGroups(), {1, 3});
  });
}
