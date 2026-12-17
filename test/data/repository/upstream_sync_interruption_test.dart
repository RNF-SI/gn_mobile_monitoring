import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/repository/upstream_sync_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/observation.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

class _FakeBaseVisit extends Fake implements BaseVisit {}

class _FakeObservation extends Fake implements Observation {}

/// Coupure réseau pendant le téléversement, typiquement un appel reçu en
/// zone 2G/3G : pas de données mobiles pendant la communication.
enum _Cut {
  /// La requête n'atteint pas le serveur.
  beforeServer,

  /// Le serveur enregistre l'objet, mais la réponse ne revient pas.
  afterServer,
}

/// Serveur GeoNature simulé : garde ce qui a été créé, et peut couper le
/// réseau sur la prochaine création de visite ou d'observation.
class _FakeServer {
  int _nextId = 100;
  final visits = <int, BaseVisit>{};
  final observations = <int, Observation>{};

  _Cut? cutOnNextVisit;
  _Cut? cutOnNextObservation;

  int createVisit(RequestOptions req, BaseVisit v) {
    final cut = cutOnNextVisit;
    cutOnNextVisit = null;
    return _create(req, cut, () {
      final id = _nextId++;
      visits[id] = v;
      return id;
    });
  }

  int createObservation(RequestOptions req, Observation o) {
    final cut = cutOnNextObservation;
    cutOnNextObservation = null;
    return _create(req, cut, () {
      final id = _nextId++;
      observations[id] = o;
      return id;
    });
  }

  int _create(RequestOptions req, _Cut? cut, int Function() store) {
    if (cut == _Cut.beforeServer) {
      throw DioException(
        requestOptions: req,
        type: DioExceptionType.connectionError,
      );
    }
    final id = store();
    if (cut == _Cut.afterServer) {
      throw DioException(
        requestOptions: req,
        type: DioExceptionType.receiveTimeout,
      );
    }
    return id;
  }
}

void main() {
  late UpstreamSyncRepositoryImpl repository;
  late MockGlobalApi api;
  late MockVisitRepository visitRepo;
  late MockObservationsRepository obsRepo;
  late _FakeServer server;

  // Base locale de l'appareil.
  late Map<int, BaseVisit> localVisits;
  late Map<int, Observation> localObservations;

  setUpAll(() {
    registerFallbackValue(_FakeBaseVisit());
    registerFallbackValue(_FakeObservation());
  });

  setUp(() {
    api = MockGlobalApi();
    visitRepo = MockVisitRepository();
    obsRepo = MockObservationsRepository();
    final globalDb = MockGlobalDatabase();
    final modulesDb = MockModulesDatabase();
    final detailsRepo = MockObservationDetailsRepository();
    final sitesRepo = MockSitesRepository();
    server = _FakeServer();
    final req = RequestOptions(path: '/monitorings');

    localVisits = {
      1: const BaseVisit(
        idBaseVisit: 1,
        idBaseSite: 10,
        idDataset: 5,
        idModule: 3,
        visitDateMin: '2026-06-01',
        uuidBaseVisit: 'a0000000-0000-4000-8000-000000000001',
      ),
    };
    localObservations = {
      11: const Observation(
        idObservation: 11,
        idBaseVisit: 1,
        cdNom: 1,
        uuidObservation: 'b0000000-0000-4000-8000-000000000011',
      ),
      12: const Observation(
        idObservation: 12,
        idBaseVisit: 1,
        cdNom: 2,
        uuidObservation: 'b0000000-0000-4000-8000-000000000012',
      ),
    };

    // Réseau joignable au moment du test de connectivité.
    when(() => api.checkConnectivity()).thenAnswer(
      (_) async =>
          const ServerPingResult(ServerPingStatus.reachable, statusCode: 200),
    );

    // Serveur
    when(() => api.sendVisit(any(), any(), any())).thenAnswer(
      (inv) async => {
        'id': server.createVisit(req, inv.positionalArguments[2]),
      },
    );
    when(() => api.updateVisit(any(), any(), any(), any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments[2] as int;
      server.visits[id] = inv.positionalArguments[3];
      return {'id': id};
    });
    when(() => api.sendObservation(any(), any(), any())).thenAnswer(
      (inv) async => {
        'id': server.createObservation(req, inv.positionalArguments[2]),
      },
    );
    when(() => api.updateObservation(any(), any(), any(), any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments[2] as int;
      server.observations[id] = inv.positionalArguments[3];
      return {'id': id};
    });

    // Base locale
    when(
      () => visitRepo.getVisitsByModuleCode(any()),
    ).thenAnswer((_) async => localVisits.values.toList());
    when(() => visitRepo.getVisitWithFullDetails(any())).thenAnswer(
      (inv) async => localVisits[inv.positionalArguments[0] as int]!,
    );
    when(() => visitRepo.updateVisitServerId(any(), any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments[0] as int;
      localVisits[id] = localVisits[id]!.copyWith(
        serverVisitId: inv.positionalArguments[1],
      );
    });
    when(() => visitRepo.deleteVisit(any())).thenAnswer(
      (inv) async =>
          localVisits.remove(inv.positionalArguments[0] as int) != null,
    );
    when(() => obsRepo.getObservationsByVisitId(any())).thenAnswer(
      (inv) async => localObservations.values
          .where((o) => o.idBaseVisit == inv.positionalArguments[0])
          .toList(),
    );
    when(() => obsRepo.updateObservationServerId(any(), any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments[0] as int;
      localObservations[id] = localObservations[id]!.copyWith(
        serverObservationId: inv.positionalArguments[1],
      );
      return true;
    });
    when(() => obsRepo.deleteObservation(any())).thenAnswer(
      (inv) async =>
          localObservations.remove(inv.positionalArguments[0] as int) != null,
    );
    when(
      () => detailsRepo.getObservationDetailsByObservationId(any()),
    ).thenAnswer((_) async => []);
    when(
      () => modulesDb.getModuleCodeFromIdModule(any()),
    ).thenAnswer((_) async => 'MOD_TEST');
    when(() => sitesRepo.getSiteById(any())).thenAnswer(
      (_) async => const BaseSite(
        idBaseSite: 10,
        baseSiteName: 'Site 10',
        isLocal: false,
      ),
    );
    when(
      () => globalDb.updateLastSyncDate(any(), any()),
    ).thenAnswer((_) async {});

    // Créations envoyées sans réponse reçue, et recherche par UUID (#266).
    final inFlight = <String>{};
    when(
      () => globalDb.isCreationInFlight(any()),
    ).thenAnswer((inv) async => inFlight.contains(inv.positionalArguments[0]));
    when(
      () => globalDb.markCreationInFlight(any()),
    ).thenAnswer((inv) async => inFlight.add(inv.positionalArguments[0]));
    when(
      () => globalDb.clearCreationInFlight(any()),
    ).thenAnswer((inv) async => inFlight.remove(inv.positionalArguments[0]));
    when(
      () => api.findCreatedId(
        any(),
        any(),
        any(),
        any(),
        parentVisitId: any(named: 'parentVisitId'),
      ),
    ).thenAnswer((inv) async {
      final type = inv.positionalArguments[2] as String;
      final uuid = inv.positionalArguments[3] as String;
      final found = type == 'visit'
          ? server.visits.entries.where((e) => e.value.uuidBaseVisit == uuid)
          : server.observations.entries.where(
              (e) => e.value.uuidObservation == uuid,
            );
      return found.isEmpty ? null : found.first.key;
    });

    repository = UpstreamSyncRepositoryImpl(
      api,
      globalDb,
      modulesDb,
      visitRepository: visitRepo,
      observationsRepository: obsRepo,
      observationDetailsRepository: detailsRepo,
      sitesRepository: sitesRepo,
    );
  });

  Future<void> sync() => runZoned(
    () => repository.syncVisitsToServer('token', 'MOD_TEST'),
    zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) {}),
  );

  /// Après la reprise, le serveur doit contenir exactement la saisie de
  /// l'appareil, et l'appareil plus rien à envoyer.
  void expectEverythingSentOnce() {
    expect(server.visits, hasLength(1), reason: 'visite en double');
    expect(
      server.observations,
      hasLength(2),
      reason: 'observations en double ou manquantes',
    );
    expect(localVisits, isEmpty);
    expect(localObservations, isEmpty);
  }

  group('Téléversement interrompu par une coupure réseau', () {
    test('sans coupure : tout part en une fois', () async {
      await sync();
      expectEverythingSentOnce();
    });

    test('coupure avant l\'envoi d\'une observation : la reprise complète '
        'sans doublon', () async {
      // Visite et 1re observation passent, la 2e ne part pas.
      var sent = 0;
      when(() => api.sendObservation(any(), any(), any())).thenAnswer((
        inv,
      ) async {
        if (++sent == 2) server.cutOnNextObservation = _Cut.beforeServer;
        return {
          'id': server.createObservation(
            RequestOptions(path: '/'),
            inv.positionalArguments[2],
          ),
        };
      });

      await sync();

      expect(server.visits, hasLength(1));
      expect(server.observations, hasLength(1));
      expect(
        localVisits[1]?.serverVisitId,
        isNotNull,
        reason: 'la visite garde son ID serveur pour la reprise',
      );
      expect(localObservations.keys, [12]);

      await sync();
      expectEverythingSentOnce();
    });

    test('coupure avant l\'envoi de la visite : rien n\'est perdu', () async {
      server.cutOnNextVisit = _Cut.beforeServer;

      await sync();

      expect(server.visits, isEmpty);
      expect(localVisits, hasLength(1));
      expect(localObservations, hasLength(2));

      await sync();
      expectEverythingSentOnce();
    });

    test('réponse perdue après création de la visite : pas de visite en '
        'double à la reprise', () async {
      server.cutOnNextVisit = _Cut.afterServer;

      await sync();
      // Le serveur a bien créé la visite, l'appareil ne le sait pas.
      expect(server.visits, hasLength(1));

      await sync();
      expectEverythingSentOnce();
    });

    test('réponse perdue après création d\'une observation : pas '
        'd\'observation en double à la reprise', () async {
      server.cutOnNextObservation = _Cut.afterServer;

      await sync();
      expect(server.observations, hasLength(2));

      await sync();
      expectEverythingSentOnce();
    });
  });
}
