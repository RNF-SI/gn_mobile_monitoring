// Use cases de téléversement utilisés par SyncService : groupes de sites puis
// visites (les sites ont leur propre test, sync_sites_to_server_use_case_test).
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

void main() {
  late MockUpstreamSyncRepository upstream;

  final ok = SyncResult.success(
    itemsProcessed: 3,
    itemsAdded: 2,
    itemsUpdated: 1,
    itemsSkipped: 0,
  );

  setUp(() {
    upstream = MockUpstreamSyncRepository();
  });

  test('SyncVisitsToServer envoie les visites du module', () async {
    when(() => upstream.syncVisitsToServer('token', 'POPAmphibien'))
        .thenAnswer((_) async => ok);

    final result = await SyncVisitsToServerUseCaseImpl(upstream)
        .execute('token', 'POPAmphibien');

    expect(result, same(ok));
    verify(() => upstream.syncVisitsToServer('token', 'POPAmphibien'))
        .called(1);
  });

  test('SyncSiteGroupsToServer envoie les groupes du module', () async {
    when(() => upstream.syncSiteGroupsToServer('token', 'POPAmphibien'))
        .thenAnswer((_) async => ok);

    final result = await SyncSiteGroupsToServerUseCaseImpl(upstream)
        .execute('token', 'POPAmphibien');

    expect(result, same(ok));
    verifyNever(() => upstream.syncVisitsToServer(any(), any()));
  });

  test('un échec du repository est rendu tel quel', () async {
    final failure = SyncResult.failure(errorMessage: 'HTTP 500');
    when(() => upstream.syncVisitsToServer(any(), any()))
        .thenAnswer((_) async => failure);

    final result =
        await SyncVisitsToServerUseCaseImpl(upstream).execute('token', 'MOD');

    expect(result.success, isFalse);
    expect(result.errorMessage, 'HTTP 500');
  });
}
