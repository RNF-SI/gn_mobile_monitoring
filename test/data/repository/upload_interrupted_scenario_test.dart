// Téléversement interrompu en cours de route (retour ONF du 14/12/2026) :
// vraie base en mémoire, vrais dépôts, API simulée. Rien de ce qui n'est pas
// confirmé par le serveur ne doit quitter le téléphone.
import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/db.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/global_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/modules_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/observation_details_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/observations_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/sites_database_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/database/visites_database_impl.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/repository/observation_details_repository_impl.dart';
import 'package:gn_mobile_monitoring/data/repository/observations_repository_impl.dart';
import 'package:gn_mobile_monitoring/data/repository/sites_repository_impl.dart';
import 'package:gn_mobile_monitoring/data/repository/upstream_sync_repository_impl.dart';
import 'package:gn_mobile_monitoring/data/repository/visit_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/observation.dart';
import 'package:gn_mobile_monitoring/domain/model/observation_detail.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

class TestDB implements DB {
  TestDB(this.db);
  final AppDatabase db;
  @override
  Future<AppDatabase> get database async => db;
  @override
  Future<void> resetDatabase() async {}
}

class FakeBaseVisitDomain extends Fake implements BaseVisit {}

class FakeObservation extends Fake implements Observation {}

class FakeObservationDetail extends Fake implements ObservationDetail {}

class FakeBaseSite extends Fake implements BaseSite {}

const moduleId = 3;
const code = 'MOD';

void main() {
  late AppDatabase db;
  late MockGlobalApi api;
  late MockSitesApi sitesApi;
  late UpstreamSyncRepositoryImpl upstream;
  late SitesRepositoryImpl sitesRepo;
  final log = <String>[];
  int pings = 0;
  bool Function(int ping) pingOk = (_) => true;
  int nextServerId = 1000;
  int nextSiteServerId = 500;
  // Créations enregistrées par le serveur dont la réponse s'est perdue.
  final recorded = <String, int>{};

  setUpAll(() {
    registerFallbackValue(FakeBaseVisitDomain());
    registerFallbackValue(FakeObservation());
    registerFallbackValue(FakeObservationDetail());
    registerFallbackValue(FakeBaseSite());
  });

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    DB.setInstance(TestDB(db));
    api = MockGlobalApi();
    sitesApi = MockSitesApi();
    pings = 0;
    pingOk = (_) => true;
    nextServerId = 1000;
    nextSiteServerId = 500;
    log.clear();
    recorded.clear();

    final sitesDb = SitesDatabaseImpl();
    final modulesDb = ModuleDatabaseImpl();
    final visitsDb = VisitesDatabaseImpl();
    sitesRepo = SitesRepositoryImpl(sitesApi, sitesDb, modulesDb, visitsDb);
    upstream = UpstreamSyncRepositoryImpl(api, GlobalDatabaseImpl(), modulesDb,
        visitRepository: VisitRepositoryImpl(visitsDb, sitesDb, modulesDb),
        observationsRepository:
            ObservationsRepositoryImpl(ObservationsDatabaseImpl()),
        observationDetailsRepository:
            ObservationDetailsRepositoryImpl(ObservationDetailsDatabaseImpl()),
        sitesRepository: sitesRepo);

    when(() => api.checkConnectivity()).thenAnswer((_) async {
      pings++;
      return pingOk(pings)
          ? const ServerPingResult(ServerPingStatus.reachable, statusCode: 200)
          : const ServerPingResult(ServerPingStatus.timeout,
              detail: 'réponse de proxy, plus de 5 s');
    });
    when(() => api.sendSite(any(), any(), any(),
        moduleId: any(named: 'moduleId'))).thenAnswer((i) async {
      final id = nextSiteServerId++;
      log.add('POST site ${(i.positionalArguments[2] as BaseSite).idBaseSite} -> $id');
      return {'id': id};
    });
    when(() => api.sendVisit(any(), any(), any())).thenAnswer((i) async {
      final v = i.positionalArguments[2] as BaseVisit;
      final id = nextServerId++;
      log.add('POST visite locale ${v.idBaseVisit} sur site serveur ${v.idBaseSite} -> $id');
      return {'id': id};
    });
    when(() => api.updateVisit(any(), any(), any(), any()))
        .thenAnswer((i) async {
      log.add('PATCH visite serveur ${i.positionalArguments[2]}');
      return {'id': i.positionalArguments[2]};
    });
    when(() => api.sendObservation(any(), any(), any())).thenAnswer((i) async {
      final o = i.positionalArguments[2] as Observation;
      final id = nextServerId++;
      log.add('POST observation locale ${o.idObservation} visite serveur ${o.idBaseVisit} -> $id');
      return {'id': id};
    });
    when(() => api.updateObservation(any(), any(), any(), any()))
        .thenAnswer((i) async {
      log.add('PATCH observation serveur ${i.positionalArguments[2]}');
      return {'id': i.positionalArguments[2]};
    });
    when(() => api.sendObservationDetail(any(), any(), any()))
        .thenAnswer((i) async {
      final d = i.positionalArguments[2] as ObservationDetail;
      final id = nextServerId++;
      log.add('POST détail local ${d.idObservationDetail} obs serveur ${d.idObservation} -> $id');
      return {'id': id};
    });
    // Par défaut, rien d'enregistré sur le serveur sans réponse (#266).
    when(() => api.findCreatedId(any(), any(), any(), any(),
            parentVisitId: any(named: 'parentVisitId')))
        .thenAnswer((i) async => recorded[i.positionalArguments[3]]);
    when(() => api.getModuleConfiguration(any()))
        .thenAnswer((_) async => <String, dynamic>{});

    await db.into(db.tModules).insert(TModulesCompanion.insert(
        idModule: const Value(moduleId),
        moduleCode: const Value(code),
        moduleLabel: const Value('Module'),
        downloaded: const Value(true)));
  });

  tearDown(() async => db.close());

  Future<void> insertSite(int id, {required bool isLocal}) async {
    await db.into(db.tBaseSites).insert(TBaseSitesCompanion.insert(
        idBaseSite: Value(id),
        baseSiteName: Value('Site $id'),
        isLocal: Value(isLocal),
        metaCreateDate: const Value(null),
        metaUpdateDate: const Value(null)));
    await db.into(db.corSiteModuleTable).insert(
        CorSiteModuleTableCompanion.insert(idBaseSite: id, idModule: moduleId));
    await db.into(db.tSiteComplements).insert(TSiteComplementsCompanion.insert(
        idBaseSite: Value(id), data: const Value('{"types_site":[1]}')));
  }

  Future<void> insertVisit(int siteId,
      {int obs = 1, String? uuid, String? obsUuid}) async {
    final v = await db.into(db.tBaseVisits).insert(TBaseVisitsCompanion.insert(
        uuidBaseVisit: Value(uuid),
        idBaseSite: Value(siteId),
        idDataset: 5,
        idModule: moduleId,
        visitDateMin: '2026-12-14'));
    for (var k = 0; k < obs; k++) {
      final o = await db.into(db.tObservations).insert(
          TObservationsCompanion.insert(
              idBaseVisit: Value(v),
              cdNom: const Value(1),
              uuidObservation:
                  obsUuid == null ? const Value.absent() : Value(obsUuid)));
      await db.into(db.tObservationDetails).insert(
          TObservationDetailsCompanion.insert(
              idObservation: Value(o),
              uuidObservationDetail: Value('uuid-$o'),
              data: const Value('{}')));
    }
  }

  Future<String> dump() async {
    final sites = await db.select(db.tBaseSites).get();
    final cor = await db.select(db.corSiteModuleTable).get();
    final visits = await db.select(db.tBaseVisits).get();
    final obs = await db.select(db.tObservations).get();
    final det = await db.select(db.tObservationDetails).get();
    return [
      'sites: ${sites.map((s) => '${s.idBaseSite}(${s.baseSiteName}, local=${s.isLocal}, srv=${s.serverSiteId})').join(', ')}',
      'sites du module: ${cor.map((c) => c.idBaseSite).join(', ')}',
      'visites: ${visits.map((v) => '${v.idBaseVisit}(site=${v.idBaseSite}, srv=${v.serverVisitId})').join(', ')}',
      'observations: ${obs.map((o) => '${o.idObservation}(visite=${o.idBaseVisit}, srv=${o.serverObservationId})').join(', ')}',
      'détails: ${det.map((d) => '${d.idObservationDetail}(obs=${d.idObservation})').join(', ')}',
    ].join('\n  ');
  }

  Future<T> quiet<T>(Future<T> Function() f) => runZoned(f,
      zoneSpecification: ZoneSpecification(print: (_, __, ___, ____) {}));

  Future<SyncResult> upload() async {
    log.clear();
    pings = 0;
    final sites = await quiet(() => upstream.syncSitesToServer('t', code));
    expect(sites.success, isTrue);
    return quiet(() => upstream.syncVisitsToServer('t', code));
  }


  test('un serveur qui ne répond plus en cours d\'envoi ne fait rien perdre',
      () async {
    await insertSite(10, isLocal: false);
    await insertVisit(10);
    await insertVisit(10);
    await insertVisit(10);

    // La visite 1 passe en entier, puis le serveur ne répond plus à l'envoi
    // des observations.
    var observationPosts = 0;
    when(() => api.sendObservation(any(), any(), any())).thenAnswer((_) async {
      observationPosts++;
      if (observationPosts > 1) throw Exception('délai de réponse dépassé');
      return {'id': nextServerId++};
    });

    final first = await upload();

    expect(first.success, isFalse);
    // Le message dit, visite par visite, où l'envoi s'est arrêté.
    expect(
        first.errorMessage,
        startsWith('Visite du 14/12/2026, site « Site 10 » : créée dans '
            'GeoNature sans ses observations (1 sur le téléphone). Celles qui '
            'manquent restent sur le téléphone, avec la visite, et partiront '
            'au prochain téléversement. Cause : Exception: délai de réponse '
            'dépassé\n'
            'Visite du 14/12/2026, site « Site 10 » : créée dans GeoNature'));
    expect(first.errorMessage, contains('\n\nDétails techniques :\n'));
    expect(first.data, {
      'visits_sent': 1,
      'observations_sent': 1,
      'details_sent': 1,
      'visits_remaining': 2,
      'observations_remaining': 2,
      'details_remaining': 2,
    });
    expect(
        await dump(),
        contains('visites: 2(site=10, srv=1003), 3(site=10, srv=1004)\n'
            '  observations: 2(visite=2, srv=null), 3(visite=3, srv=null)\n'
            '  détails: 2(obs=2), 3(obs=3)'));

    // Le serveur répond de nouveau : le reste part, sans recréer les visites.
    when(() => api.sendObservation(any(), any(), any()))
        .thenAnswer((_) async => {'id': nextServerId++});
    final second = await upload();

    expect(second.success, isTrue);
    expect(second.data, {
      'visits_sent': 2,
      'observations_sent': 2,
      'details_sent': 2,
      'visits_remaining': 0,
      'observations_remaining': 0,
      'details_remaining': 0,
    });
    verify(() => api.sendVisit(any(), any(), any())).called(3);
    expect(await db.select(db.tBaseVisits).get(), isEmpty);
    expect(await db.select(db.tObservations).get(), isEmpty);
    expect(await db.select(db.tObservationDetails).get(), isEmpty);
  });

  test('la joignabilité est testée une fois par étape, pas par visite',
      () async {
    await insertSite(10, isLocal: false);
    await insertVisit(10, obs: 2);
    await insertVisit(10, obs: 2);

    final result = await upload();

    expect(result.success, isTrue);
    // Une fois pour les sites, une fois pour les visites.
    expect(pings, 2);
  });

  test('serveur injoignable dès le départ : rien n\'est envoyé ni supprimé',
      () async {
    await insertSite(10, isLocal: false);
    await insertVisit(10);
    pingOk = (_) => false;

    final result =
        await quiet(() => upstream.syncVisitsToServer('t', code));

    expect(result.success, isFalse);
    expect(result.data?['visits_sent'], 0);
    expect(result.data?['visits_remaining'], 1);
    expect(result.data?['observations_remaining'], 1);
    expect(log, isEmpty);
    expect(await db.select(db.tBaseVisits).get(), hasLength(1));
  });

  group('réponse perdue après l\'enregistrement : pas de doublon (#266)', () {
    const visitUuid = '11111111-2222-4333-8444-555555555555';
    const obsUuid = '66666666-7777-4888-8999-aaaaaaaaaaaa';

    test('visite', () async {
      await insertSite(10, isLocal: false);
      await insertVisit(10, uuid: visitUuid, obsUuid: obsUuid);
      var cut = true;
      when(() => api.sendVisit(any(), any(), any())).thenAnswer((i) async {
        final id = nextServerId++;
        log.add('POST visite -> $id');
        if (cut) {
          recorded[visitUuid] = id;
          throw Exception('connexion coupée');
        }
        return {'id': id};
      });

      expect((await upload()).success, isFalse);
      cut = false;
      final second = await upload();

      expect(second.success, isTrue);
      expect(log.where((l) => l.startsWith('POST visite')), isEmpty,
          reason: 'la visite déjà enregistrée n\'est pas renvoyée');
      expect(log, contains('POST observation locale 1 visite serveur 1000 -> 1001'));
    });

    test('observation', () async {
      await insertSite(10, isLocal: false);
      await insertVisit(10, uuid: visitUuid, obsUuid: obsUuid);
      var cut = true;
      when(() => api.sendObservation(any(), any(), any())).thenAnswer((i) async {
        final o = i.positionalArguments[2] as Observation;
        final id = nextServerId++;
        log.add('POST observation visite serveur ${o.idBaseVisit} -> $id');
        if (cut) {
          recorded[obsUuid] = id;
          throw Exception('connexion coupée');
        }
        return {'id': id};
      });

      expect((await upload()).success, isFalse);
      cut = false;
      final second = await upload();

      expect(second.success, isTrue);
      expect(log.where((l) => l.startsWith('POST observation')), isEmpty,
          reason: 'l\'observation déjà enregistrée n\'est pas renvoyée');
      expect(log, contains('POST détail local 1 obs serveur 1001 -> 1002'));
      verify(() => api.findCreatedId('t', code, 'observation', obsUuid,
          parentVisitId: 1000)).called(1);
    });

    test('serveur muet pendant la recherche : rien n\'est renvoyé', () async {
      await insertSite(10, isLocal: false);
      await insertVisit(10, uuid: visitUuid, obsUuid: obsUuid);
      var cut = true;
      when(() => api.sendVisit(any(), any(), any())).thenAnswer((_) async {
        log.add('POST visite');
        if (cut) throw Exception('connexion coupée');
        return {'id': nextServerId++};
      });
      expect((await upload()).success, isFalse);
      cut = false;
      when(() => api.findCreatedId(any(), any(), any(), any(),
              parentVisitId: any(named: 'parentVisitId')))
          .thenThrow(Exception('délai dépassé'));

      final second = await upload();

      expect(second.success, isFalse);
      expect(log, isEmpty);
      expect(await db.select(db.tBaseVisits).get(), hasLength(1));
    });
  });
}
