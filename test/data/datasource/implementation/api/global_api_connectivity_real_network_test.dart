import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/config/config.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/global_api_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivity extends Mock implements Connectivity {}

/// Test de connectivité de la synchro contre de vrais serveurs locaux.
///
/// Contrairement à global_api_impl_test.dart (Dio simulé), ces tests passent
/// par le Dio que l'appli construit elle-même (pas d'injection) : ils
/// vérifient les vrais délais et les vraies erreurs réseau. Ils ont trouvé un
/// délai de connexion resté à 60 s et un certificat refusé classé en
/// « erreur réseau ». Seule la détection « aucun réseau » du téléphone reste
/// simulée (vérification manuelle en mode avion, voir docs/VERSIONS.md).
void main() {
  late GlobalApiImpl api;

  setUp(() {
    final connectivity = _MockConnectivity();
    when(() => connectivity.checkConnectivity())
        .thenAnswer((_) async => [ConnectivityResult.wifi]);
    api = GlobalApiImpl(connectivity: connectivity);
  });

  tearDown(() => Config.setStoredApiUrl(null));

  Future<ServerPingResult> checkAgainst(String baseUrl) {
    Config.setStoredApiUrl(baseUrl);
    return api.checkConnectivity();
  }

  test('serveur qui ne répond jamais → délai dépassé en 15 s, pas 60', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final held = <Socket>[];
    server.listen(held.add);
    addTearDown(() async {
      for (final socket in held) {
        socket.destroy();
      }
      await server.close();
    });

    final watch = Stopwatch()..start();
    final result = await checkAgainst('http://127.0.0.1:${server.port}');

    expect(result.status, ServerPingStatus.timeout);
    expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    expect(result.unreachableMessage, contains('plus de 15 s'));
  });

  test('adresse qui n\'accepte pas la connexion → abandon en 15 s, pas 60',
      () async {
    // Adresse privée non routée : la connexion n'aboutit jamais. Selon le
    // réseau de la machine, l'échec est un délai dépassé ou immédiat
    // (« réseau inaccessible ») ; dans tous les cas, jamais 60 s.
    final watch = Stopwatch()..start();
    final result = await checkAgainst('http://10.255.255.1');

    expect(result.reachable, false);
    expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
  });

  test('port fermé → connexion impossible, avec la cause', () async {
    // Réserver un port puis le libérer : plus rien n'écoute dessus.
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();

    final result = await checkAgainst('http://127.0.0.1:$port');

    expect(result.status, ServerPingStatus.connectionError);
    expect(result.unreachableMessage, contains('Connection refused'));
  });

  test('nom de serveur inconnu → connexion impossible, avec la cause',
      () async {
    // `.invalid` est réservé (RFC 2606) : jamais résolu, même hors ligne.
    final result = await checkAgainst('http://geonature.invalid');

    expect(result.status, ServerPingStatus.connectionError);
    expect(result.unreachableMessage, contains('geonature.invalid'));
  });

  test('certificat auto-signé → certificat SSL refusé', () async {
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/tls/self_signed_cert.pem')
      ..usePrivateKey('test/fixtures/tls/self_signed_key.pem');
    final server =
        await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, context);
    server.listen((request) => request.response.close());
    addTearDown(() => server.close(force: true));

    final result = await checkAgainst('https://127.0.0.1:${server.port}');

    expect(result.status, ServerPingStatus.badCertificate);
    expect(result.unreachableMessage, contains('certificat SSL refusé'));
  });

  test(
      'serveur qui répond 500 → joignable : la requête de synchro remontera '
      'le vrai code', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response.statusCode = 500;
      request.response.close();
    });
    addTearDown(() => server.close(force: true));

    final result = await checkAgainst('http://127.0.0.1:${server.port}');

    expect(result.reachable, true);
    expect(result.statusCode, 500);
  });
}
