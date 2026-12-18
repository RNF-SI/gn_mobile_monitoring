// Téléchargement d'un protocole volumineux (#243) : enregistrement des
// groupes et des sites reçus dans la base du téléphone.
//
// Base SQLite sur disque, comme sur le téléphone ; l'API est simulée (le
// temps du serveur se mesure à part). Taille par défaut réduite pour la
// suite de tests ; pour mesurer le cas d'Idrissa (2 000 groupes, 24 000
// sites) :
//   BIG_GROUPS=2000 BIG_SITES_PER_GROUP=12 flutter test test/perf/
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/db.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/modules_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/sites_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/visites_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/sites_api.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/entity/site_group_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/site_groups_with_modules.dart';
import 'package:gn_mobile_monitoring/data/repository/sites_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:mocktail/mocktail.dart';

class _MockSitesApi extends Mock implements SitesApi {}

class _TestDB implements DB {
  _TestDB(this.db);
  final AppDatabase db;
  @override
  Future<AppDatabase> get database async => db;
  @override
  Future<void> resetDatabase() async {}
}

int _env(String name, int fallback) =>
    int.tryParse(Platform.environment[name] ?? '') ?? fallback;

void main() {
  final nbGroups = _env('BIG_GROUPS', 200);
  final perGroup = _env('BIG_SITES_PER_GROUP', 12);
  final nbSites = nbGroups * perGroup;
  const moduleCode = 'BIG';
  const idModule = 1;

  late Directory dir;
  late AppDatabase db;
  late _MockSitesApi api;
  late SitesRepositoryImpl repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('big_volume');
    db = AppDatabase.forTesting(NativeDatabase(File('${dir.path}/app.db')));
    DB.setInstance(_TestDB(db));
    await db.into(db.tModules).insert(TModulesCompanion.insert(
          idModule: const Value(idModule),
          moduleCode: const Value(moduleCode),
          downloaded: const Value(true),
        ));
    api = _MockSitesApi();
    repository = SitesRepositoryImpl(
        api, SitesDatabaseImpl(), ModuleDatabaseImpl(), VisitesDatabaseImpl());

    when(() => api.fetchSiteGroupsForModule(moduleCode, any()))
        .thenAnswer((_) async => [
              for (var g = 1; g <= nbGroups; g++)
                SiteGroupsWithModulesLabel(
                  siteGroup: SiteGroupEntity.fromJson({
                    'id_sites_group': g,
                    'sites_group_name': 'Groupe $g',
                    'sites_group_code': 'G$g',
                    'uuid_sites_group': 'uuid-g$g',
                    'data': {'categories_paysageres': 637},
                  }),
                  moduleLabelList: [moduleCode],
                ),
            ]);
    when(() => api.fetchEnrichedSitesForModule(moduleCode, any()))
        .thenAnswer((_) async => {
              'enriched_sites': [
                for (var s = 1; s <= nbSites; s++)
                  {
                    'id_base_site': s,
                    'base_site_name': 'Site $s',
                    'base_site_code': 'S$s',
                    'uuid_base_site': 'uuid-s$s',
                    'first_use_date': '2026-01-01',
                    'geometry': {
                      'type': 'Point',
                      'coordinates': [5 + s % 200 / 100, 44 + s % 199 / 100],
                    },
                  },
              ],
              'site_complements': [
                for (var s = 1; s <= nbSites; s++)
                  SiteComplement(
                    idBaseSite: s,
                    idSitesGroup: (s - 1) ~/ perGroup + 1,
                    data: jsonEncode({'types_site': [623]}),
                  ),
              ],
            });
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<Duration> timed(Future<void> Function() action) async {
    final watch = Stopwatch()..start();
    await action();
    return watch.elapsed;
  }

  test('$nbGroups groupes et $nbSites sites enregistrés', () async {
    // Même ordre que le téléchargement d'un module
    // (ModulesRepositoryImpl.downloadModuleData) : sites, puis groupes.
    final sites =
        await timed(() => repository.fetchSitesForModule(moduleCode, 't'));
    final groups =
        await timed(() => repository.fetchSiteGroupsForModule(moduleCode, 't'));
    // ignore: avoid_print
    print('BIG_VOLUME groupes=$nbGroups sites=$nbSites : '
        'sites ${sites.inMilliseconds} ms, groupes ${groups.inMilliseconds} ms');

    expect(await db.select(db.tSitesGroups).get(), hasLength(nbGroups));
    expect(await db.select(db.tBaseSites).get(), hasLength(nbSites));
    expect(await db.select(db.corSiteModuleTable).get(), hasLength(nbSites));
    final complements = await db.select(db.tSiteComplements).get();
    expect(complements, hasLength(nbSites));
    expect(complements.where((c) => c.idSitesGroup == null), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('site déjà présent : mis à jour, lien au module sans doublon',
      () async {
    // Site 1 déjà là (partagé avec le module 2) et déjà lié à ce module.
    await db.into(db.tModules).insert(TModulesCompanion.insert(
          idModule: const Value(2),
          moduleCode: const Value('AUTRE'),
        ));
    await db.into(db.tBaseSites).insert(TBaseSitesCompanion.insert(
          idBaseSite: const Value(1),
          baseSiteName: const Value('Ancien nom'),
        ));
    for (final m in [idModule, 2]) {
      await db.into(db.corSiteModuleTable).insert(
          CorSiteModuleTableCompanion.insert(idBaseSite: 1, idModule: m));
    }

    await repository.fetchSitesForModule(moduleCode, 't');

    final site1 = await (db.select(db.tBaseSites)
          ..where((t) => t.idBaseSite.equals(1)))
        .getSingle();
    expect(site1.baseSiteName, 'Site 1');
    expect(await db.select(db.tBaseSites).get(), hasLength(nbSites));
    final links = await db.select(db.corSiteModuleTable).get();
    expect(links.where((l) => l.idModule == idModule), hasLength(nbSites));
    expect(links.where((l) => l.idModule == 2), hasLength(1));
  });

  test('mise à jour des données : $nbSites sites déjà téléchargés', () async {
    await repository.fetchSitesForModule(moduleCode, 't');
    await repository.fetchSiteGroupsForModule(moduleCode, 't');

    // Premier passage pour chauffer le moteur Dart du test (sinon la
    // première lecture de 24 000 lignes coûte 20 s de plus), mesure au
    // second : mêmes données, même travail.
    await repository.incrementalSyncSitesWithConflictHandling('t');
    late final Object result;
    final update = await timed(() async {
      result = await repository.incrementalSyncSitesWithConflictHandling('t');
    });
    // ignore: avoid_print
    print('BIG_VOLUME mise à jour des sites ($nbSites) : '
        '${update.inMilliseconds} ms');

    expect((result as dynamic).success, isTrue);
    expect(await db.select(db.tBaseSites).get(), hasLength(nbSites));
    expect(await db.select(db.corSiteModuleTable).get(), hasLength(nbSites));
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('mise à jour des données : $nbGroups groupes nouveaux sur le serveur',
      () async {
    await repository.fetchSitesForModule(moduleCode, 't');

    late final Object result;
    final update = await timed(() async {
      result =
          await repository.incrementalSyncSiteGroupsWithConflictHandling('t');
    });
    // ignore: avoid_print
    print('BIG_VOLUME ajout de $nbGroups groupes à la mise à jour : '
        '${update.inMilliseconds} ms');

    expect((result as dynamic).success, isTrue);
    expect(await db.select(db.tSitesGroups).get(), hasLength(nbGroups));
    expect(await db.select(db.corSitesGroupModuleTable).get(),
        hasLength(nbGroups));
  }, timeout: const Timeout(Duration(minutes: 30)));
  test('ouverture du module : sites de chaque groupe ($nbGroups requêtes)',
      () async {
    await repository.fetchSitesForModule(moduleCode, 't');
    await repository.fetchSiteGroupsForModule(moduleCode, 't');
    final sitesDb = SitesDatabaseImpl();
    await sitesDb.getSitesBySiteGroupAndModule(1, idModule); // chauffe

    // Comme la page du module : une requête par groupe sans géométrie.
    late final List<int> counts;
    final elapsed = await timed(() async {
      counts = [
        for (final sites in await Future.wait([
          for (var g = 1; g <= nbGroups; g++)
            sitesDb.getSitesBySiteGroupAndModule(g, idModule),
        ]))
          sites.length,
      ];
    });
    // ignore: avoid_print
    print('BIG_VOLUME sites de $nbGroups groupes, un par un : '
        '${elapsed.inMilliseconds} ms');
    expect(counts, everyElement(perGroup));
  }, timeout: const Timeout(Duration(minutes: 30)));
  test('liste des modules de l\'accueil avec $nbSites sites téléchargés',
      () async {
    await repository.fetchSitesForModule(moduleCode, 't');
    await repository.fetchSiteGroupsForModule(moduleCode, 't');
    final modulesDb = ModuleDatabaseImpl();
    await modulesDb.getAllModules(); // chauffe
    final elapsed = await timed(() async {
      final modules = await modulesDb.getAllModules();
      expect(modules.single.moduleCode, moduleCode);
    });
    // ignore: avoid_print
    print('BIG_VOLUME liste des modules (accueil) : '
        '${elapsed.inMilliseconds} ms');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
