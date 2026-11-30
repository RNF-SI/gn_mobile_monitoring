import 'package:dio/dio.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/server_reachability_repository.dart';

/// Test de joignabilité par une requête HTTP courte (5 s) sur la racine.
class ServerReachabilityRepositoryImpl implements ServerReachabilityRepository {
  static const Duration timeout = Duration(seconds: 5);

  final Dio Function(BaseOptions options) _dioFactory;

  ServerReachabilityRepositoryImpl({Dio Function(BaseOptions options)? dioFactory})
      : _dioFactory = dioFactory ?? Dio.new;

  @override
  Future<ServerPingResult> ping(String baseUrl) async {
    final dio = _dioFactory(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: timeout,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      followRedirects: true,
      // Toute réponse HTTP prouve que le serveur existe
      validateStatus: (_) => true,
    ));

    try {
      final response = await dio.get('/');
      return ServerPingResult(ServerPingStatus.reachable,
          statusCode: response.statusCode);
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return const ServerPingResult(ServerPingStatus.timeout);
        case DioExceptionType.connectionError:
          return const ServerPingResult(ServerPingStatus.connectionError);
        case DioExceptionType.badCertificate:
          return const ServerPingResult(ServerPingStatus.badCertificate);
        default:
          return ServerPingResult(ServerPingStatus.networkError,
              detail: e.message ?? e.type.name);
      }
    } catch (e) {
      return ServerPingResult(ServerPingStatus.unexpectedError, detail: '$e');
    }
  }
}
