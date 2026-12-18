import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../e2e_test_app_real.dart';
import 'helpers/real_test_helpers.dart';

/// Gros protocole sur le téléphone (#243) : téléchargement, listes et cartes
/// chronométrés. Banc chargé par `.github/geonature-e2e/big_volume.sh`
/// (ex. 2 000 groupes, 24 000 sites). Hors de all_scenarios : à lancer seul,
/// les temps s'affichent dans le journal (lignes « GROS VOLUME »).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late RealE2EConfig config;
  final timings = <String, Duration>{};

  setUpAll(() => config = RealE2EConfig.load());

  tearDownAll(() {
    for (final e in timings.entries) {
      debugPrint('GROS VOLUME ${e.key} : ${e.value.inMilliseconds} ms');
    }
  });

  /// Attend [finder] en pompant les images, et note le temps écoulé.
  Future<void> measure(WidgetTester tester, String step, Finder finder,
      {Duration timeout = const Duration(minutes: 10)}) async {
    final watch = Stopwatch()..start();
    while (finder.evaluate().isEmpty) {
      if (watch.elapsed > timeout) {
        timings['$step (ÉCHEC, attente dépassée)'] = watch.elapsed;
        fail('$step : rien après ${timeout.inMinutes} min');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    timings[step] = watch.elapsed;
    debugPrint('GROS VOLUME $step : ${watch.elapsedMilliseconds} ms');
  }

  testWidgets('téléchargement, listes et cartes d\'un gros protocole',
      (tester) async {
    final app = RealE2ETestApp(config: config);
    await RealTestHelpers.loginAndReachHome(tester, app, config);

    // ----- Téléchargement puis ouverture du module -----
    final download = Stopwatch()..start();
    await RealTestHelpers.downloadAndOpenModule(tester, config.moduleCode,
        downloadTimeout: const Duration(minutes: 25));
    timings['téléchargement et ouverture du module'] = download.elapsed;

    // ----- Liste des groupes -----
    await measure(tester, 'liste des groupes affichée', find.byType(Card));
    final groupsTab = find.textContaining(RegExp(r'\(\d+\)'));
    final tabTexts = groupsTab
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .toList();
    debugPrint('GROS VOLUME onglets : $tabTexts');

    // Défilement : 20 lancers vers le bas.
    final scroll = Stopwatch()..start();
    final list = find.byType(Scrollable).last;
    for (var i = 0; i < 20; i++) {
      await tester.fling(list, const Offset(0, -1500), 3000);
      await tester.pump(const Duration(milliseconds: 300));
    }
    timings['20 lancers dans la liste des groupes'] = scroll.elapsed;

    // ----- Carte des groupes -----
    final groupMap = find.byTooltip('Afficher la carte des groupes de sites');
    if (groupMap.evaluate().isNotEmpty) {
      await tester.tap(groupMap);
      await measure(tester, 'carte des groupes ouverte',
          find.textContaining('Carte des'));
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
      await tester.pageBack();
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    }

    // ----- Onglet des sites -----
    final sitesTab = find.byType(Tab).evaluate().length > 1
        ? find.byType(Tab).at(1)
        : null;
    if (sitesTab != null) {
      final sitesWatch = Stopwatch()..start();
      await tester.tap(sitesTab);
      await measure(tester, 'liste des sites affichée',
          find.byKey(const Key('module-site-card')));
      timings['onglet des sites (total)'] = sitesWatch.elapsed;

      final siteMap = find.byTooltip('Afficher la carte des sites');
      if (siteMap.evaluate().isNotEmpty) {
        await tester.tap(siteMap);
        await measure(tester, 'carte des sites ouverte',
            find.textContaining('Carte des'));
        await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
        await tester.pageBack();
        await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
      }

      // Retour à l'onglet des groupes
      await tester.tap(find.byType(Tab).first);
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    }

    // ----- Un groupe et ses sites -----
    final open = Stopwatch()..start();
    await RealTestHelpers.tapFirstListCard(tester);
    timings['ouverture d\'un groupe (3 s d\'attente comprises)'] =
        open.elapsed;
    expect(find.text('Mes Modules'), findsNothing);
  }, timeout: const Timeout(Duration(minutes: 40)));
}
