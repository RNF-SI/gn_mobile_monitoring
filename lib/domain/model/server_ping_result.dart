/// Issue d'un test de joignabilité du serveur GeoNature.
enum ServerPingStatus {
  /// Le serveur a répondu (quel que soit le code HTTP).
  reachable,

  /// Le téléphone n'a aucun réseau (ni Wi-Fi ni données mobiles).
  noNetwork,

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

  /// Message d'échec d'une synchronisation qui n'a pas pu joindre le serveur.
  ///
  /// Il nomme la cause réelle (pas de réseau, délai dépassé, connexion
  /// refusée…) pour qu'un retour de test permette de trouver l'origine.
  String get unreachableMessage {
    final suffix = detail == null || detail!.isEmpty ? '' : ' ($detail)';
    switch (status) {
      case ServerPingStatus.reachable:
        return statusCode == null
            ? 'Serveur joignable.'
            : 'Serveur joignable (HTTP $statusCode).';
      case ServerPingStatus.noNetwork:
        return 'Aucun réseau : le téléphone n\'est connecté ni au Wi-Fi '
            'ni aux données mobiles.';
      case ServerPingStatus.timeout:
        return 'Serveur injoignable : délai de réponse dépassé$suffix.';
      case ServerPingStatus.connectionError:
        return 'Serveur injoignable : connexion impossible$suffix.';
      case ServerPingStatus.badCertificate:
        return 'Serveur injoignable : certificat SSL refusé$suffix.';
      case ServerPingStatus.networkError:
        return 'Serveur injoignable : erreur réseau$suffix.';
      case ServerPingStatus.unexpectedError:
        return 'Serveur injoignable : erreur inattendue$suffix.';
    }
  }
}
