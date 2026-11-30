import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';

export 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';

/// Teste la joignabilité d'un serveur GeoNature (bouton « Tester » de la
/// page de connexion).
abstract class PingServerUseCase {
  /// [baseUrl] : URL du serveur, déjà normalisée.
  Future<ServerPingResult> execute(String baseUrl);
}
