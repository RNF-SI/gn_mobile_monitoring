import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/upstream_sync_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case.dart';

class SyncVisitsToServerUseCaseImpl implements SyncVisitsToServerUseCase {
  final UpstreamSyncRepository _upstreamSyncRepository;

  SyncVisitsToServerUseCaseImpl(this._upstreamSyncRepository);

  @override
  Future<SyncResult> execute(String token, String moduleCode) =>
      _upstreamSyncRepository.syncVisitsToServer(token, moduleCode);
}
