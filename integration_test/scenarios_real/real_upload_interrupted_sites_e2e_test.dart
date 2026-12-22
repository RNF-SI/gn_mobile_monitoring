import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/presentation/model/upload_report.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';

import '../e2e_test_app_real.dart';
import 'helpers/generic_form_filler.dart';
import 'helpers/real_test_helpers.dart';

/// Serveur qui s'arrête pendant l'envoi des groupes de sites et des sites.
///
/// Même dispositif que `real_upload_interrupted_e2e_test` (proxy
/// `integration_test/tools/flaky_proxy.py`, `adb reverse tcp:5000 tcp:5099`,
/// TEST_SERVER_URL=http://localhost:5000).
///
/// Pour chaque coupure : un groupe G créé sur le téléphone, un site S dans
/// G, une visite sur S avec une observation. Un téléversement coupé, puis un
/// téléversement sans coupure. À la fin, le serveur doit avoir G une fois,
/// S une fois rattaché à G, et la visite une fois sur S avec son
/// observation. Le bilan de tous les cas est imprimé avant l'échec éventuel.
///
/// Formulaires remplis pour un module à groupes de sites (POPAmphibien).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late RealE2ETestApp testApp;
  late RealE2EConfig config;

  setUpAll(() => config = RealE2EConfig.load());
  setUp(() => testApp = RealE2ETestApp(
      config: config, fakeLocation: const LatLng(45.123456, 5.654321)));

  final proxy = Dio(BaseOptions(baseUrl: 'http://localhost:5000'));
  Future<void> setMode(String mode) => proxy.get('/__mode/$mode');
  Future<List> proxyLog() async => (await proxy.get('/__log')).data as List;

  Future<void> saveForm(WidgetTester tester) async {
    await RealTestHelpers.tapFormSave(tester);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
    RealTestHelpers.expectFormClosed(tester);
  }

  /// Groupe, site dans ce groupe, visite et observation, depuis la page du
  /// module.
  Future<void> createGroupSiteVisit(WidgetTester tester, String marker) async {
    final moduleCode = config.moduleCode;

    final createGroup = find.byKey(const Key('create-site-group-button'));
    await RealTestHelpers.waitForWidget(tester, createGroup,
        timeout: const Duration(seconds: 10),
        description: 'bouton create-site-group-button');
    await tester.tap(createGroup);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await RealTestHelpers.enterFormField(tester, 'sites_group_name', '$marker G',
        isRequired: true);
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await saveForm(tester);
    await RealTestHelpers.waitForWidget(tester, find.textContaining('$marker G'),
        timeout: const Duration(seconds: 10),
        description: 'page du groupe créé');

    final createSite = find.byKey(const Key('create-site-button'));
    await RealTestHelpers.waitForWidget(tester, createSite,
        timeout: const Duration(seconds: 10),
        description: 'bouton create-site-button');
    await tester.tap(createSite);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await RealTestHelpers.enterFormField(tester, 'base_site_name', '$marker S',
        isRequired: true);
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await saveForm(tester);
    await RealTestHelpers.waitForWidget(
        tester, find.byKey(const Key('edit-site-button')),
        timeout: const Duration(seconds: 60), description: 'page du site créé');
    await RealTestHelpers.dismissBlockingDialogs(tester);

    await RealTestHelpers.tapTab(tester, 'Visites');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    final createVisit = find.byKey(const Key('create-visit-button'));
    await RealTestHelpers.waitForWidget(tester, createVisit,
        timeout: const Duration(seconds: 10),
        description: 'bouton create-visit-button');
    await tester.tap(createVisit);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await RealTestHelpers.enterFormField(tester, 'comments', '$marker V',
        isRequired: false);
    await saveForm(tester);

    await RealTestHelpers.tapTab(tester, 'Observations');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    final addObs = find.byKey(const Key('add-observation-button'));
    await RealTestHelpers.waitForWidget(tester, addObs,
        timeout: const Duration(seconds: 10),
        description: 'bouton add-observation-button');
    await tester.tap(addObs);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
    await GenericFormFiller.fillRequiredFields(tester, moduleCode: moduleCode);
    await RealTestHelpers.enterFormField(tester, 'comments', '$marker O',
        isRequired: false);
    await saveForm(tester);
  }

  Future<List<Map>> list(Dio dio, String objects) async =>
      ((await dio.get('/monitorings/refacto/${config.moduleCode}/$objects',
                  queryParameters: {'limit': 1000}))
              .data['items'] as List)
          .cast<Map>();

  /// Ce que le serveur contient pour [marker], sous une forme comparable :
  /// « G » par groupe, « S→G » par site avec son groupe, « V@S:n » par visite
  /// avec son site et son nombre d'observations.
  Future<List<String>> serverState(Dio dio, String marker) async {
    String short(Object? name) => '$name'.substring(marker.length).trim();
    final groups = (await list(dio, 'sites_groups'))
        .where((g) => '${g['sites_group_name']}'.startsWith(marker))
        .toList();
    final groupNames = {
      for (final g in groups) g['id_sites_group']: short(g['sites_group_name'])
    };
    final sites = (await list(dio, 'sites'))
        .where((s) => '${s['base_site_name']}'.startsWith(marker))
        .toList();
    final siteNames = {
      for (final s in sites) s['id_base_site']: short(s['base_site_name'])
    };
    final visits = (await list(dio, 'visits'))
        .where((v) => '${v['comments']}'.startsWith(marker))
        .toList();
    final state = <String>[
      for (final g in groups) short(g['sites_group_name']),
      for (final s in sites)
        '${short(s['base_site_name'])}→'
            '${groupNames[s['id_sites_group']] ?? 'groupe ${s['id_sites_group']}'}',
    ];
    for (final v in visits) {
      final obs = await RealTestHelpers.serverObservationsOfVisit(
          dio, config.moduleCode, v['id_base_visit'] as int);
      final n = obs
          .cast<Map>()
          .where((o) => '${o['comments']}'.startsWith(marker))
          .length;
      state.add('V@${siteNames[v['id_base_site']] ?? 'site ${v['id_base_site']}'}:$n');
    }
    return state..sort();
  }

  String appResult(WidgetTester tester) {
    final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp).first));
    final status = container.read(syncServiceProvider);
    final report = UploadReport.tryParse(status.additionalInfo);
    final lines = report?.visibleLines
            .map((l) => '${l.label} ${l.sent}/${l.remaining}')
            .join(', ') ??
        '';
    final errors = (status.errorMessage ?? '')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.startsWith('Visite du ') ||
            l.startsWith('Groupes de sites:') ||
            l.startsWith('Sites:') ||
            l.startsWith('Groupe ') ||
            l.startsWith('Site '))
        .map((l) => l.length > 160 ? '${l.substring(0, 160)}…' : l)
        .join(' | ');
    return [
      report?.title ?? status.state.name,
      if (lines.isNotEmpty) 'envoyés/restants : $lines',
      if (errors.isNotEmpty) errors,
    ].join(' — ');
  }

  const cases = <String, String>{
    'serveur arrêté avant le groupe': 'cut:POST:sites_group:1:before',
    'groupe enregistré, réponse perdue, serveur arrêté':
        'cut:POST:sites_group:1:after',
    'échec ponctuel du groupe, le serveur répond ensuite':
        'once:POST:sites_group:1:before',
    'groupe envoyé, serveur arrêté avant le site': 'cut:POST:site:1:before',
    'site enregistré, réponse perdue, serveur arrêté': 'cut:POST:site:1:after',
    'échec ponctuel du site, le serveur répond ensuite':
        'once:POST:site:1:before',
    'groupe et site envoyés, serveur arrêté avant la visite':
        'cut:POST:visit:1:before',
  };

  testWidgets('coupures du serveur pendant l\'envoi des groupes et des sites',
      (tester) async {
    if (!await RealTestHelpers.protocolHas(config, 'sites_group') ||
        !await RealTestHelpers.protocolHas(config, 'observation')) {
      markTestSkipped(
          '${config.moduleCode} : pas de groupes de sites ou d\'observations');
      return;
    }
    await setMode('pass');
    await RealTestHelpers.loginAndReachHome(tester, testApp, config);
    final dio = await RealTestHelpers.serverClient(config);
    final report = StringBuffer();
    final problems = <String>[];

    for (final entry in cases.entries) {
      final marker = RealTestHelpers.uniqueName('E2E_CUTS');
      report.writeln('\n### ${entry.key}');

      await setMode('pass');
      // Le bilan du téléversement précédent, déplié, cache la liste des
      // modules sur un petit écran : le replier.
      final collapse = find.text('Cliquez pour masquer les détails');
      if (collapse.evaluate().isNotEmpty) {
        await tester.tap(collapse.first);
        await RealTestHelpers.pumpFor(tester, const Duration(seconds: 1));
      }
      await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode);
      await createGroupSiteVisit(tester, marker);
      await RealTestHelpers.navigateBackToHome(tester);

      for (final mode in [entry.value, 'pass']) {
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
      if (end.join(',') != 'G,S→G,V@S:1') {
        problems.add('${entry.key} : serveur à la fin = $end');
      }
    }

    debugPrint('===== BILAN DES COUPURES (groupes et sites) =====\n$report');
    debugPrint('===== PROBLÈMES =====\n'
        '${problems.isEmpty ? 'aucun' : problems.join('\n')}');
    expect(problems, isEmpty);
  });
}
