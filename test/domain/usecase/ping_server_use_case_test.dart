import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/repository/server_reachability_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/ping_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/ping_server_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockServerReachabilityRepository extends Mock
    implements ServerReachabilityRepository {}

void main() {
  test('PingServer interroge le repository avec l\'URL fournie', () async {
    final repository = MockServerReachabilityRepository();
    const reachable =
        ServerPingResult(ServerPingStatus.reachable, statusCode: 200);
    when(() => repository.ping('https://gn.example.org/api'))
        .thenAnswer((_) async => reachable);

    final result = await PingServerUseCaseImpl(repository)
        .execute('https://gn.example.org/api');

    expect(result, same(reachable));
  });
}
