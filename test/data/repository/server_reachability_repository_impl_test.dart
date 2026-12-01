import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/repository/server_reachability_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';

/// Dio qui répond (ou échoue) sans réseau, et garde les options reçues.
class _FakeDioFactory {
  BaseOptions? options;
  final void Function(RequestOptions, RequestInterceptorHandler) onRequest;

  _FakeDioFactory(this.onRequest);

  Dio call(BaseOptions options) {
    this.options = options;
    return Dio(options)
      ..interceptors.add(InterceptorsWrapper(onRequest: onRequest));
  }
}

void main() {
  Future<ServerPingResult> pingWith(
      void Function(RequestOptions, RequestInterceptorHandler) onRequest) {
    return ServerReachabilityRepositoryImpl(
            dioFactory: _FakeDioFactory(onRequest).call)
        .ping('https://geonature.example.org/api');
  }

  void failWith(DioExceptionType type,
          RequestOptions options, RequestInterceptorHandler handler,
          {String? message}) =>
      handler.reject(
          DioException(requestOptions: options, type: type, message: message));

  test('toute réponse HTTP, même 404, rend le serveur joignable', () async {
    final result = await pingWith((options, handler) => handler
        .resolve(Response(requestOptions: options, statusCode: 404)));

    expect(result.status, ServerPingStatus.reachable);
    expect(result.reachable, isTrue);
    expect(result.statusCode, 404);
  });

  test('requête courte (5 s) vers l\'URL fournie, sans rejet sur le statut',
      () async {
    final factory = _FakeDioFactory((options, handler) =>
        handler.resolve(Response(requestOptions: options, statusCode: 500)));

    await ServerReachabilityRepositoryImpl(dioFactory: factory.call)
        .ping('https://geonature.example.org/api');

    expect(factory.options!.baseUrl, 'https://geonature.example.org/api');
    expect(factory.options!.connectTimeout, const Duration(seconds: 5));
    expect(factory.options!.receiveTimeout, const Duration(seconds: 5));
    expect(factory.options!.validateStatus(500), isTrue);
  });

  test('délais dépassés : timeout', () async {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
    ]) {
      final result = await pingWith((o, h) => failWith(type, o, h));
      expect(result.status, ServerPingStatus.timeout, reason: '$type');
      expect(result.reachable, isFalse);
    }
  });

  test('connexion impossible et certificat refusé', () async {
    expect(
        (await pingWith((o, h) =>
                failWith(DioExceptionType.connectionError, o, h)))
            .status,
        ServerPingStatus.connectionError);
    expect(
        (await pingWith((o, h) =>
                failWith(DioExceptionType.badCertificate, o, h)))
            .status,
        ServerPingStatus.badCertificate);
  });

  test('autre erreur réseau : détail conservé', () async {
    final result = await pingWith((o, h) =>
        failWith(DioExceptionType.unknown, o, h, message: 'socket fermée'));

    expect(result.status, ServerPingStatus.networkError);
    expect(result.detail, 'socket fermée');
  });

  test('erreur réseau sans message : type de l\'erreur en détail', () async {
    final result =
        await pingWith((o, h) => failWith(DioExceptionType.cancel, o, h));

    expect(result.status, ServerPingStatus.networkError);
    expect(result.detail, 'cancel');
  });
}
