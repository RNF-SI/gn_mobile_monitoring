import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/auth/auth_viewmodel.dart';

void main() {
  // Libellés de la page de connexion (bouton « Tester »), inchangés depuis
  // le passage par le use case.
  group('AuthenticationViewModel.pingMessage', () {
    test('serveur joignable : code HTTP rappelé', () {
      expect(
        AuthenticationViewModel.pingMessage(const ServerPingResult(
            ServerPingStatus.reachable,
            statusCode: 404)),
        'Serveur joignable (HTTP 404).',
      );
    });

    test('un message par cause d\'échec', () {
      String message(ServerPingStatus status, {String? detail}) =>
          AuthenticationViewModel.pingMessage(
              ServerPingResult(status, detail: detail));

      expect(message(ServerPingStatus.timeout),
          'Délai dépassé : le serveur ne répond pas.');
      expect(message(ServerPingStatus.connectionError),
          'Connexion impossible : vérifiez l\'URL et le réseau.');
      expect(message(ServerPingStatus.badCertificate),
          'Certificat SSL invalide.');
      expect(message(ServerPingStatus.networkError, detail: 'cancel'),
          'Erreur réseau : cancel.');
      expect(message(ServerPingStatus.unexpectedError, detail: 'boom'),
          'Erreur inattendue : boom');
    });
  });
}
