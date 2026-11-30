import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/upstream_sync_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case.dart';

class SyncSiteGroupsToServerUseCaseImpl
    implements SyncSiteGroupsToServerUseCase {
  final UpstreamSyncRepository _upstreamSyncRepository;

  SyncSiteGroupsToServerUseCaseImpl(this._upstreamSyncRepository);

  @override
  Future<SyncResult> execute(String token, String moduleCode) =>
      _upstreamSyncRepository.syncSiteGroupsToServer(token, moduleCode);
}
