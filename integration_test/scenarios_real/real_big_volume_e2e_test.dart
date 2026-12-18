import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
  final frameReports = <String, String>{};

  setUpAll(() => config = RealE2EConfig.load());

  tearDownAll(() {
    for (final e in timings.entries) {
      debugPrint('GROS VOLUME ${e.key} : ${e.value.inMilliseconds} ms');
    }
    for (final e in frameReports.entries) {
      debugPrint('GROS VOLUME ${e.key} : ${e.value}');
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

  /// Retour à la page précédente (bouton de l'AppBar).
  Future<void> back(WidgetTester tester) async {
    final byTooltip = find.byTooltip('Back');
    if (byTooltip.evaluate().isNotEmpty) {
      await tester.tap(byTooltip.first);
    } else {
      await tester.tap(find.byType(BackButton).first);
    }
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
  }

  /// Images produites pendant [action] : nombre, saccadées (> 16 ms de
  /// construction ou de rendu), pire temps.
  Future<void> frames(
      WidgetTester tester, String step, Future<void> Function() action) async {
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    final watch = Stopwatch()..start();
    await action();
    // Les mesures arrivent par lots, environ toutes les 100 ms.
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(collect);
    const budget = Duration(milliseconds: 16);
    final janky = timings
        .where((t) => t.buildDuration > budget || t.rasterDuration > budget)
        .length;
    int worst(Duration Function(FrameTiming) f) => timings.isEmpty
        ? 0
        : timings.map(f).reduce((a, b) => a > b ? a : b).inMilliseconds;
    final line = '${watch.elapsedMilliseconds} ms, ${timings.length} images, '
        '$janky saccadées, pire construction ${worst((t) => t.buildDuration)} '
        'ms, pire rendu ${worst((t) => t.rasterDuration)} ms';
    debugPrint('GROS VOLUME $step : $line');
    frameReports[step] = line;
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
    // Les groupes doivent être là : un module ouvert vide signale un
    // téléchargement pas terminé (bouton « Ouvrir » affiché trop tôt).
    await measure(tester, 'liste des groupes affichée',
        find.textContaining('Volume groupe'),
        timeout: const Duration(minutes: 2));
    final tabTexts = find
        .byType(Tab)
        .evaluate()
        .map((e) => (e.widget as Tab).text ?? '')
        .toList();
    debugPrint('GROS VOLUME onglets : $tabTexts');
    // Les onglets (et leur compte) n'existent que si le module a groupes
    // et sites à la racine ; POPAmphibien n'a que des groupes.
    if (tabTexts.isNotEmpty) {
      expect(tabTexts.join(), contains('(2001)'),
          reason: 'tous les groupes du banc sont téléchargés');
    }

    // Positions des groupes déduites de leurs sites (badges « Calcul… »).
    // Non bloquant : sans GPS, les badges restent « Calcul… ».
    final located = Stopwatch()..start();
    while (find.text('Calcul…').evaluate().isNotEmpty &&
        located.elapsed < const Duration(minutes: 3)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    timings[find.text('Calcul…').evaluate().isEmpty
        ? 'distances des groupes affichées'
        : 'distances des groupes (toujours « Calcul… »)'] = located.elapsed;

    // Défilement : 20 lancers vers le bas.
    final list = find.byType(Scrollable).last;
    await frames(tester, '20 lancers dans la liste des groupes', () async {
      for (var i = 0; i < 20; i++) {
        await tester.fling(list, const Offset(0, -1500), 3000);
        await tester.pump(const Duration(milliseconds: 300));
      }
    });

    // ----- Carte des groupes -----
    final groupMap = find.byTooltip('Afficher la carte des groupes de sites');
    if (groupMap.evaluate().isNotEmpty) {
      await tester.tap(groupMap);
      await measure(tester, 'carte des groupes ouverte',
          find.textContaining('Carte des'));
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
      await back(tester);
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
      final sitesList = find.byType(Scrollable).last;
      await frames(tester, '20 lancers dans la liste des sites', () async {
        for (var i = 0; i < 20; i++) {
          await tester.fling(sitesList, const Offset(0, -1500), 3000);
          await tester.pump(const Duration(milliseconds: 300));
        }
      });

      final siteMap = find.byTooltip('Afficher la carte des sites');
      if (siteMap.evaluate().isNotEmpty) {
        await tester.tap(siteMap);
        await measure(tester, 'carte des sites ouverte',
            find.textContaining('Carte des'));
        await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
        await back(tester);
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
