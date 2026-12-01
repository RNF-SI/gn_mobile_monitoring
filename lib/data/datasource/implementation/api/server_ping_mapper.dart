import 'dart:io';

import 'package:dio/dio.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';

/// Traduit l'échec d'une requête de test en [ServerPingResult] détaillé.
ServerPingResult serverPingResultFromDioException(DioException e) {
  final host = e.requestOptions.uri.host;
  // Dio classe en erreur inconnue un certificat refusé à la poignée de main.
  if (e.error is HandshakeException) {
    return ServerPingResult(ServerPingStatus.badCertificate,
        detail: _cause(e));
  }
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
      return ServerPingResult(ServerPingStatus.timeout,
          detail: _timeoutDetail(
              'connexion à $host', e.requestOptions.connectTimeout));
    case DioExceptionType.sendTimeout:
      return ServerPingResult(ServerPingStatus.timeout,
          detail: _timeoutDetail(
              'envoi vers $host', e.requestOptions.sendTimeout));
    case DioExceptionType.receiveTimeout:
      return ServerPingResult(ServerPingStatus.timeout,
          detail: _timeoutDetail(
              'réponse de $host', e.requestOptions.receiveTimeout));
    case DioExceptionType.connectionError:
      return ServerPingResult(ServerPingStatus.connectionError,
          detail: _cause(e));
    case DioExceptionType.badCertificate:
      return ServerPingResult(ServerPingStatus.badCertificate, detail: host);
    default:
      return ServerPingResult(ServerPingStatus.networkError,
          detail: _cause(e) ?? e.type.name);
  }
}

String _timeoutDetail(String step, Duration? timeout) =>
    timeout == null ? step : '$step, plus de ${timeout.inSeconds} s';

String? _cause(DioException e) {
  final cause = e.error?.toString() ?? e.message;
  return cause == null || cause.isEmpty ? null : cause;
}
