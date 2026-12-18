import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/presentation/model/upload_report.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';
import 'package:integration_test/integration_test.dart';

import '../e2e_test_app_real.dart';
import 'helpers/generic_form_filler.dart';
import 'helpers/real_test_helpers.dart';

/// Serveur qui s'arrête aux moments clés d'un téléversement (#263).
///
/// Nécessite le proxy `integration_test/tools/flaky_proxy.py` entre l'app et GeoNature, piloté par
/// `GET /__mode/<mode>` :
///   python3 -I integration_test/tools/flaky_proxy.py 5099 http://127.0.0.1:5000
///   adb reverse tcp:5000 tcp:5099
///   --dart-define=TEST_SERVER_URL=http://localhost:5000
///
/// Pour chaque coupure : deux visites (A, B) avec une observation chacune,
/// un téléversement coupé, puis un téléversement sans coupure. On relève ce
/// que le serveur contient après chaque essai et ce que l'app affiche, et on
/// vérifie qu'à la fin chaque visite est une seule fois sur le serveur avec
/// son observation. Le bilan de tous les cas est imprimé avant l'échec
/// éventuel.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late RealE2ETestApp testApp;
  late RealE2EConfig config;

  setUpAll(() => config = RealE2EConfig.load());
  setUp(() => testApp = RealE2ETestApp(config: config));

  final proxy = Dio(BaseOptions(baseUrl: 'http://localhost:5000'));
  Future<void> setMode(String mode) => proxy.get('/__mode/$mode');
  Future<List> proxyLog() async => (await proxy.get('/__log')).data as List;

  Future<void> createVisitWithObservation(
      WidgetTester tester, String marker) async {
    final moduleCode = config.moduleCode;
    await RealTestHelpers.tapTab(tester, 'Visites');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    final createVisit = find.byKey(const Key('create-visit-button'));
    await RealTestHelpers.waitForWidget(tester, createVisit,
        timeout: const Duration(seconds: 10),
        description: 'bouton create-visit-button');
    await tester.tap(createVisit);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await RealTestHelpers.enterFormField(tester, 'comments', marker,
        isRequired: false);
    await RealTestHelpers.tapFormSave(tester);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
    RealTestHelpers.expectFormClosed(tester);

    await RealTestHelpers.tapTab(tester, 'Observations');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    final addObs = find.byKey(const Key('add-observation-button'));
    await RealTestHelpers.waitForWidget(tester, addObs,
        timeout: const Duration(seconds: 10),
        description: 'bouton add-observation-button');
    await tester.tap(addObs);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await RealTestHelpers.enterFormField(tester, 'comments', '$marker obs',
        isRequired: false);
    await RealTestHelpers.tapFormSave(tester);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
    RealTestHelpers.expectFormClosed(tester);
  }

  /// Visites du serveur dont le commentaire commence par [marker] : nombre
  /// d'observations marquées de chacune (« A », « A #2 » si en double).
  Future<Map<String, int>> serverState(Dio dio, String marker) async {
    final moduleCode = config.moduleCode;
    final visits = ((await dio.get('/monitorings/refacto/$moduleCode/visits',
                queryParameters: {'limit': 500}))
            .data['items'] as List)
        .cast<Map>()
        .where((v) => '${v['comments']}'.startsWith(marker))
        .toList()
      ..sort((a, b) =>
          (a['id_base_visit'] as int).compareTo(b['id_base_visit'] as int));
    final state = <String, int>{};
    for (final v in visits) {
      final obs = await RealTestHelpers.serverObservationsOfVisit(
          dio, moduleCode, v['id_base_visit'] as int);
      var key = '${v['comments']}'.substring(marker.length).trim();
      var i = 2;
      while (state.containsKey(key)) {
        key = '${'${v['comments']}'.substring(marker.length).trim()} #${i++}';
      }
      state[key] = obs
          .cast<Map>()
          .where((o) => '${o['comments']}'.startsWith(marker))
          .length;
    }
    return state;
  }

  String appResult(WidgetTester tester) {
    final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp).first));
    final status = container.read(syncServiceProvider);
    final report = UploadReport.tryParse(status.additionalInfo);
    final title = report == null
        ? status.state.name
        : (report.remaining == 0 && status.errorMessage == null
            ? report.title
            : (report.remaining == 0 ? 'Échec du téléversement' : report.title));
    final steps = (status.errorMessage ?? '')
        .split('\n')
        .map((l) => l.replaceFirst('Visites: ', '').trim())
        .where((l) => l.startsWith('Visite du '))
        .map((l) => l.replaceFirst(RegExp(r'^Visite du [^:]+: '), ''))
        .join(' | ');
    return [
      title,
      if (report != null) 'envoyés ${report.sent}, restants ${report.remaining}',
      if (steps.isNotEmpty) steps,
    ].join(' — ');
  }

  // Chaque cas : coupures successives (une par téléversement), puis un
  // téléversement sans coupure.
  const cases = <String, List<String>>{
    'serveur arrêté dès le départ': ['down'],
    'avant la création de la visite B': ['cut:POST:visit:2:before'],
    'visite B créée, réponse perdue': ['cut:POST:visit:2:after'],
    'avant l\'observation de B': ['cut:POST:observation:2:before'],
    'observation de B créée, réponse perdue': ['cut:POST:observation:2:after'],
    'reprise coupée avant la mise à jour de la visite': [
      'cut:POST:observation:1:before',
      'cut:PATCH:visit:1:before',
    ],
    'reprise : mise à jour de la visite enregistrée, réponse perdue': [
      'cut:POST:observation:1:before',
      'cut:PATCH:visit:1:after',
    ],
  };

  testWidgets('coupures du serveur aux moments clés du téléversement',
      (tester) async {
    if (!await RealTestHelpers.protocolHas(config, 'observation')) {
      markTestSkipped('${config.moduleCode} : pas d\'observations dans ce protocole');
      return;
    }
    await setMode('pass');
    await RealTestHelpers.loginAndReachHome(tester, testApp, config);
    final dio = await RealTestHelpers.serverClient(config);
    final report = StringBuffer();
    final problems = <String>[];

    for (final entry in cases.entries) {
      final marker = RealTestHelpers.uniqueName('E2E_CUT');
      report.writeln('\n### ${entry.key}');

      await setMode('pass');
      await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode);
      await RealTestHelpers.openFirstSite(tester);
      await createVisitWithObservation(tester, '$marker A');
      await RealTestHelpers.navigateBackToHome(tester);
      await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode);
      await RealTestHelpers.openFirstSite(tester);
      await createVisitWithObservation(tester, '$marker B');
      await RealTestHelpers.navigateBackToHome(tester);

      for (final mode in [...entry.value, 'pass']) {
        await setMode(mode);
        await RealTestHelpers.triggerSyncUploadFromHome(tester,
            skipIfDownloadRequired: false);
        final log = await proxyLog();
        await setMode('pass');
        report.writeln('- $mode');
        report.writeln('  requêtes : ${log.join(' ; ')}');
        report.writeln('  app : ${appResult(tester)}');
        report.writeln('  serveur : ${await serverState(dio, marker)}');
      }

      final end = await serverState(dio, marker);
      if (end.toString() != {'A': 1, 'B': 1}.toString()) {
        problems.add('${entry.key} : serveur à la fin = $end');
      }
    }

    debugPrint('===== BILAN DES COUPURES =====\n$report');
    debugPrint('===== PROBLÈMES =====\n${problems.isEmpty ? 'aucun' : problems.join('\n')}');
    expect(problems, isEmpty);
  });
}
