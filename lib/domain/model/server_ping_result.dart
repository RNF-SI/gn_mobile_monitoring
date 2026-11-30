/// Issue d'un test de joignabilité du serveur GeoNature.
enum ServerPingStatus {
  /// Le serveur a répondu (quel que soit le code HTTP).
  reachable,

  /// Délai dépassé (connexion, envoi ou réception).
  timeout,

  /// Connexion impossible : DNS, refus, réseau absent.
  connectionError,

  /// Certificat SSL refusé.
  badCertificate,

  /// Autre erreur réseau ([ServerPingResult.detail] la décrit).
  networkError,

  /// Erreur inattendue ([ServerPingResult.detail] la décrit).
  unexpectedError,
}

class ServerPingResult {
  final ServerPingStatus status;

  /// Code HTTP reçu, quand le serveur a répondu.
  final int? statusCode;

  /// Description technique de l'erreur, le cas échéant.
  final String? detail;

  const ServerPingResult(this.status, {this.statusCode, this.detail});

  bool get reachable => status == ServerPingStatus.reachable;
}
