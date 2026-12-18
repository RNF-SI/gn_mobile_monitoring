import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_token_from_local_storage_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_all_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_complete_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_sites_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/presentation/model/upload_report.dart';
import 'package:gn_mobile_monitoring/presentation/state/sync_status.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/sync_status_widget.dart';
import 'package:mocktail/mocktail.dart';

class _Token extends Mock implements GetTokenFromLocalStorageUseCase {}

class _Incremental extends Mock implements IncrementalSyncAllUseCase {}

class _LastSync extends Mock implements GetLastSyncDateUseCase {}

class _UpdateLastSync extends Mock implements UpdateLastSyncDateUseCase {}

class _Complete extends Mock implements SyncCompleteUseCase {}

class _Groups extends Mock implements SyncSiteGroupsToServerUseCase {}

class _Sites extends Mock implements SyncSitesToServerUseCase {}

class _Visits extends Mock implements SyncVisitsToServerUseCase {}

class _FakeSyncService extends SyncService {
  _FakeSyncService(SyncStatus initialState)
      : super(_Token(), _Incremental(), _LastSync(), _UpdateLastSync(),
            _Complete(),
            syncSiteGroupsToServerUseCase: _Groups(),
            syncSitesToServerUseCase: _Sites(),
            syncVisitsToServerUseCase: _Visits()) {
    state = initialState;
  }

  @override
  void initialize(WidgetRef ref) {}

  @override
  void initializeTimerMonitoring(WidgetRef ref) {}
}

/// Écran de résultat d'un téléversement en échec (retour ONF du 14/12/2026) :
/// il doit dire où sont les données, pas seulement « Échec ».
void main() {
  Future<void> pump(WidgetTester tester, UploadReport report) async {
    final status = SyncStatus.failure(
      errorMessage: 'Visites: Observations de la visite 1: Serveur injoignable',
      completedSteps: const [],
      failedSteps: const [SyncStep.visitsToServer],
      itemsProcessed: 3,
      itemsTotal: 3,
      additionalInfo: report.encode(),
    ).copyWith(currentSyncType: SyncType.upload);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        syncServiceProvider.overrideWith((ref) => _FakeSyncService(status)),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: SyncStatusWidget()),
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('envoi partiel : « incomplet », chiffres réels, rien de perdu',
      (tester) async {
    await pump(
        tester,
        UploadReport.fromData(visits: {
          'visits_sent': 4,
          'observations_sent': 0,
          'details_sent': 0,
          'visits_remaining': 1,
          'observations_remaining': 2,
          'details_remaining': 2,
        }));

    expect(find.text('Téléversement incomplet'), findsOneWidget);
    expect(find.text('Échec du téléversement'), findsNothing);
    expect(find.textContaining('rien n\'est perdu'), findsOneWidget);
    expect(find.textContaining('4 enregistrements sont enregistrés dans GeoNature'),
        findsOneWidget);
    expect(find.text('Envoyés à GeoNature'), findsNWidgets(3));
    expect(find.text('Restent sur ce téléphone'), findsNWidgets(3));
    expect(find.textContaining('estimation'), findsNothing);
    expect(find.text('Supprimés'), findsNothing);
    // Les types sans rien à dire ne sont pas affichés.
    expect(find.text('Sites'), findsNothing);
  });

  testWidgets('rien envoyé : « non effectué », saisies toujours là',
      (tester) async {
    await pump(
        tester,
        UploadReport.fromData(visits: {
          'visits_remaining': 2,
          'observations_remaining': 3,
        }));

    expect(find.text('Téléversement non effectué'), findsOneWidget);
    expect(find.textContaining('Rien n\'a été envoyé. 5 enregistrements sont '
        'toujours sur ce téléphone'), findsOneWidget);
  });

  testWidgets('« Que faire ? » ouvre l\'aide sur le téléversement interrompu',
      (tester) async {
    await pump(
        tester,
        UploadReport.fromData(visits: {
          'visits_sent': 1,
          'visits_remaining': 1,
        }));

    await tester.tap(find.byKey(const Key('upload-report-help')));
    await tester.pumpAndSettle();
    expect(find.text('Aide'), findsOneWidget);
    expect(find.textContaining('Relancez le téléversement quand le réseau'),
        findsOneWidget);
  });

  testWidgets('tout envoyé : pas de renvoi vers l\'aide', (tester) async {
    await pump(tester, UploadReport.fromData(visits: {'visits_sent': 2}));
    expect(find.byKey(const Key('upload-report-help')), findsNothing);
  });
}
