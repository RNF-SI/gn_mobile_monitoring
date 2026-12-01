import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';

/// Vérifie qu'un serveur GeoNature répond, avant de s'y connecter.
abstract class ServerReachabilityRepository {
  /// Envoie une requête à [baseUrl] (URL déjà normalisée). Toute réponse HTTP,
  /// même 404 ou 500, signifie que le serveur existe ; seuls les délais
  /// dépassés, les erreurs DNS ou de connexion le rendent injoignable.
  Future<ServerPingResult> ping(String baseUrl);
}
