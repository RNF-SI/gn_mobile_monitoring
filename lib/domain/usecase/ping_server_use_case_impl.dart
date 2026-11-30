import 'package:gn_mobile_monitoring/domain/repository/server_reachability_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/ping_server_use_case.dart';

class PingServerUseCaseImpl implements PingServerUseCase {
  final ServerReachabilityRepository _repository;

  const PingServerUseCaseImpl(this._repository);

  @override
  Future<ServerPingResult> execute(String baseUrl) => _repository.ping(baseUrl);
}
