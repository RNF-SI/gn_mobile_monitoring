import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';

import '../e2e_test_app_real.dart';
import 'helpers/generic_form_filler.dart';
import 'helpers/real_test_helpers.dart';

/// Site créé sur le téléphone, téléversement interrompu, puis « Mettre à
/// jour les données » (#261).
///
/// Un groupe G et un site S créés sur le téléphone, deux visites sur S.
/// Le téléversement s'arrête avant la seconde visite : G, S et la première
/// visite sont sur le serveur, la seconde reste sur le téléphone. Le
/// téléchargement qui suit doit reconnaître S : une seule fois dans l'app,
/// sans conflit « supprimé du module », la seconde visite toujours sur S ;
/// elle part ensuite sur le même site du serveur.
///
/// Même dispositif que `real_upload_interrupted_e2e_test` (proxy
/// `integration_test/tools/flaky_proxy.py`, `adb reverse tcp:5000 tcp:5099`).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late RealE2ETestApp testApp;
  late RealE2EConfig config;

  setUpAll(() => config = RealE2EConfig.load());
  setUp(() => testApp = RealE2ETestApp(
      config: config, fakeLocation: const LatLng(45.123456, 5.654321)));

  final proxy = Dio(BaseOptions(baseUrl: 'http://localhost:5000'));
  Future<void> setMode(String mode) => proxy.get('/__mode/$mode');

  Future<void> saveForm(WidgetTester tester) async {
    await RealTestHelpers.tapFormSave(tester);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
    RealTestHelpers.expectFormClosed(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await RealTestHelpers.waitForWidget(tester, finder,
        timeout: const Duration(seconds: 10), description: key);
    await tester.tap(finder.first);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
  }

  Future<void> addVisit(WidgetTester tester, String comment) async {
    await RealTestHelpers.tapTab(tester, 'Visites');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tapKey(tester, 'create-visit-button');
    await GenericFormFiller.fillRequiredFields(tester,
        moduleCode: config.moduleCode);
    await RealTestHelpers.enterFormField(tester, 'comments', comment,
        isRequired: false);
    await saveForm(tester);
  }

  Future<List<Map>> list(Dio dio, String objects) async =>
      ((await dio.get('/monitorings/refacto/${config.moduleCode}/$objects',
                  queryParameters: {'limit': 1000}))
              .data['items'] as List)
          .cast<Map>();

  testWidgets('site créé sur le téléphone : pas de doublon après '
      'téléversement interrompu puis mise à jour des données', (tester) async {
    final marker = RealTestHelpers.uniqueName('E2E_DL');
    if (!await RealTestHelpers.protocolHas(config, 'sites_group')) {
      markTestSkipped('${config.moduleCode} : pas de groupes de sites');
      return;
    }
    await setMode('pass');
    await RealTestHelpers.loginAndReachHome(tester, testApp, config);
    final dio = await RealTestHelpers.serverClient(config);

    // ----- Saisie -----
    await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode);
    await tapKey(tester, 'create-site-group-button');
    await RealTestHelpers.enterFormField(tester, 'sites_group_name', '$marker G',
        isRequired: true);
    await GenericFormFiller.fillRequiredFields(tester,
        moduleCode: config.moduleCode);
    await saveForm(tester);
    await tapKey(tester, 'create-site-button');
    await RealTestHelpers.enterFormField(tester, 'base_site_name', '$marker S',
        isRequired: true);
    await GenericFormFiller.fillRequiredFields(tester,
        moduleCode: config.moduleCode);
    await saveForm(tester);
    await RealTestHelpers.waitForWidget(
        tester, find.byKey(const Key('edit-site-button')),
        timeout: const Duration(seconds: 60), description: 'page du site');
    await RealTestHelpers.dismissBlockingDialogs(tester);
    await addVisit(tester, '$marker V1');
    // Retour de la visite au site (bouton retour de l'app, comme
    // navigateBackToHome).
    final back = find.byTooltip('Back').evaluate().isNotEmpty
        ? find.byTooltip('Back')
        : find.byType(BackButton);
    await tester.tap(back.first);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 3));
    await addVisit(tester, '$marker V2');
    await RealTestHelpers.navigateBackToHome(tester);

    // ----- Téléversement coupé avant la seconde visite -----
    await setMode('cut:POST:visit:2:before');
    await RealTestHelpers.triggerSyncUploadFromHome(tester,
        skipIfDownloadRequired: false);
    await setMode('pass');
    final sites = (await list(dio, 'sites'))
        .where((s) => s['base_site_name'] == '$marker S')
        .toList();
    expect(sites, hasLength(1), reason: 'S envoyé avant la coupure');
    final serverSiteId = sites.single['id_base_site'];

    // ----- Mettre à jour les données -----
    await tester.tap(find.byIcon(Icons.menu));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tapKey(tester, 'menu-sync_download');
    final confirm = find.widgetWithText(ElevatedButton, 'Mettre à jour');
    await RealTestHelpers.waitForWidget(tester, confirm,
        timeout: const Duration(seconds: 10), description: 'Mettre à jour');
    await tester.tap(confirm);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await RealTestHelpers.waitForSyncToFinish(tester,
        timeout: const Duration(minutes: 5));
    final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp).first));
    final conflicts = container.read(syncServiceProvider).conflicts ?? [];
    expect(
        conflicts.where((c) => (c.message ?? '').contains('$marker S')), isEmpty,
        reason: 'pas de faux conflit « supprimé du module »');
    await RealTestHelpers.dismissBlockingDialogs(tester);

    // ----- Le site, une seule fois, avec sa visite restante -----
    await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode);
    await RealTestHelpers.openListItemByName(tester, '$marker G');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    expect(find.textContaining('$marker S'), findsOneWidget,
        reason: 'S une seule fois dans le groupe');
    await RealTestHelpers.openListItemByName(tester, '$marker S');
    await RealTestHelpers.tapTab(tester, 'Visites');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await RealTestHelpers.navigateBackToHome(tester);

    // ----- La visite restante part sur le même site du serveur -----
    await RealTestHelpers.triggerSyncUploadFromHome(tester,
        skipIfDownloadRequired: false);
    final visits = (await list(dio, 'visits'))
        .where((v) => '${v['comments']}'.startsWith(marker))
        .map((v) => '${'${v['comments']}'.substring(marker.length).trim()}'
            '@${v['id_base_site'] == serverSiteId ? 'S' : v['id_base_site']}')
        .toList()
      ..sort();
    expect(visits, ['V1@S', 'V2@S']);
    expect(
        (await list(dio, 'sites'))
            .where((s) => s['base_site_name'] == '$marker S'),
        hasLength(1));
  });
}
