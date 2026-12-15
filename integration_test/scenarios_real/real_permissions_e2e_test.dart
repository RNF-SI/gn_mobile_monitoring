import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../e2e_test_app_real.dart';
import '../robots/home_robot.dart';
import '../robots/login_robot.dart';
import 'helpers/real_test_helpers.dart';

/// Permissions (#257) : l'app propose les mêmes créations que le module web,
/// profil par profil.
///
/// Les attendus sont lus au moment du test là où le web les lit, avec le
/// compte du profil :
/// - `/gn_commons/modules` : bouton « Ajouter » d'un type d'objet si la
///   portée C de son objet de permission est > 0 ;
/// - `POST /meta/datasets` (`create = <module>.MONITORINGS_VISITES`) : jeux
///   proposés par le champ « Jeu de données » du formulaire de visite.
///
/// Pré-requis : comptes et données du banc
/// (`.github/geonature-e2e/permissions/`, `profiles.sql` puis
/// `web_reference.py --seed`), protocole POPAmphibien. Les profils testés
/// viennent de `--dart-define=TEST_PERMISSION_PROFILES=perm_lecteur,...` ;
/// sans eux, le scénario ne fait rien. Mot de passe : TEST_PASSWORD.
const _profiles = String.fromEnvironment('TEST_PERMISSION_PROFILES');

/// Groupes et sites du banc : « Groupe perm <saisisseur> » contenant
/// « Site perm <saisisseur> ».
const _seedPrefix = 'Groupe perm ';

class _WebReference {
  final bool moduleVisible;
  final Map<String, int> createScopes;
  final List<int> datasets;

  /// Groupes du banc listés par le web pour ce compte (portée de lecture).
  final Set<String> seedGroups;

  const _WebReference(
      this.moduleVisible, this.createScopes, this.datasets, this.seedGroups);

  bool canCreate(String codeObject) => (createScopes[codeObject] ?? 0) > 0;

  @override
  String toString() =>
      'visible=$moduleVisible C=$createScopes jeux=$datasets '
      'groupes=$seedGroups';
}

Future<_WebReference> _webReference(RealE2EConfig config, String module) async {
  final dio = await RealTestHelpers.serverClient(config);
  final modules = (await dio.get('/gn_commons/modules')).data as List;
  final mod = modules
      .cast<Map>()
      .where((m) => m['module_code'] == module)
      .firstOrNull;
  if (mod == null) return const _WebReference(false, {}, [], {});
  final moduleCruved = (mod['cruved'] as Map?) ?? const {};
  final objects = {
    for (final o in (mod['objects'] as List? ?? const []).cast<Map>())
      o['code_object'] as String: o['cruved'] as Map,
  };
  final scopes = {
    for (final code in const [
      'MONITORINGS_GRP_SITES',
      'MONITORINGS_SITES',
      'MONITORINGS_VISITES',
    ])
      code: ((objects[code] ?? moduleCruved)['C'] as num? ?? 0).toInt(),
  };
  final datasets = await dio.post('/meta/datasets',
      data: {'create': '$module.MONITORINGS_VISITES'},
      options: Options(validateStatus: (_) => true));
  final ids = datasets.statusCode == 200
      ? [for (final d in (datasets.data as List).cast<Map>()) d['id_dataset'] as int]
      : <int>[];
  final groups = await dio.get('/monitorings/refacto/$module/sites_groups',
      queryParameters: {'limit': 1000});
  final seedGroups = {
    for (final g in ((groups.data as Map)['items'] as List).cast<Map>())
      if ((g['sites_group_name'] as String? ?? '').startsWith(_seedPrefix))
        g['sites_group_name'] as String,
  };
  return _WebReference(true, scopes, ids, seedGroups);
}

/// Groupes du banc affichés par l'app sur la page du module : parcourt toute
/// la liste (seuls les éléments proches de l'écran sont construits).
Future<Set<String>> _seedGroupsShown(WidgetTester tester) async {
  final label = find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').startsWith(_seedPrefix));
  final seen = <String>{};
  final scrollable = find.byType(Scrollable).last;
  final position = tester.state<ScrollableState>(scrollable).position;
  position.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 300));
  while (true) {
    for (final e in label.evaluate()) {
      seen.add((e.widget as Text).data!);
    }
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo(
        (position.pixels + 300).clamp(0, position.maxScrollExtent).toDouble());
    await tester.pump(const Duration(milliseconds: 300));
  }
  position.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 300));
  return seen;
}

void _expectButton(String key, bool expected, String profile) {
  expect(find.byKey(Key(key)), expected ? findsWidgets : findsNothing,
      reason: '$profile : « $key » ${expected ? 'attendu' : 'absent'} '
          'comme sur le web');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final base = RealE2EConfig.load();
  final module = base.moduleCode;
  final profiles = _profiles
      .split(',')
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  if (profiles.isEmpty || module != 'POPAmphibien') {
    test('permissions : scénario désactivé (TEST_PERMISSION_PROFILES vide '
        'ou module autre que POPAmphibien)', () {});
    return;
  }

  for (final profile in profiles) {
    testWidgets('$profile : mêmes créations proposées que sur le web',
        (tester) async {
      final config = RealE2EConfig(
        serverUrl: base.serverUrl,
        username: profile,
        password: base.password,
        moduleCodes: [module],
      );
      // Construire l'app d'abord : elle fixe l'URL du serveur (Config).
      final app = RealE2ETestApp(config: config);
      final web = await _webReference(config, module);
      debugPrint('=== $profile, référence web : $web');

      // Repartir d'une base vide : la déconnexion efface les données du
      // compte précédent (modules téléchargés, jeux de données).
      await RealTestHelpers.loginAndReachHome(tester, app, config);
      await RealTestHelpers.openMenuAndTapLogout(tester);
      await HomeRobot(tester).confirmLogout();
      LoginRobot(tester).expectLoginPageVisible();
      await LoginRobot(tester).login(
        apiUrl: config.serverUrl,
        identifiant: config.username,
        password: config.password,
      );
      await RealTestHelpers.waitForNavigation(tester,
          timeout: const Duration(seconds: 30));
      await RealTestHelpers.waitForSyncToFinish(tester,
          timeout: const Duration(minutes: 5));
      await RealTestHelpers.dismissBlockingDialogs(tester);

      if (!web.moduleVisible) {
        expect(find.byKey(Key('module-card-$module')), findsNothing,
            reason: '$profile : module absent sur le web');
        return;
      }

      await RealTestHelpers.downloadAndOpenModule(tester, module);
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 3));
      _expectButton('create-site-group-button',
          web.canCreate('MONITORINGS_GRP_SITES'), profile);

      // Lecture : mêmes groupes que la liste du web (« mes données »,
      // « mon organisme », « toutes »).
      expect(await _seedGroupsShown(tester), web.seedGroups,
          reason: '$profile : groupes listés par le web');

      // Chemin vers une fiche de site : ses propres données s'il en a saisi,
      // sinon celles de perm_moi.
      final owner =
          web.seedGroups.contains('$_seedPrefix$profile') ? profile : 'perm_moi';
      await RealTestHelpers.openListItemByName(tester, '$_seedPrefix$owner');
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 3));
      _expectButton(
          'create-site-button', web.canCreate('MONITORINGS_SITES'), profile);

      await RealTestHelpers.openListItemByName(tester, 'Site perm $owner');
      await RealTestHelpers.pumpFor(tester, const Duration(seconds: 3));
      final canCreateVisit = web.canCreate('MONITORINGS_VISITES');
      _expectButton('create-visit-button', canCreateVisit, profile);

      if (canCreateVisit) {
        // Champ « Jeu de données » : mêmes jeux que le formulaire web.
        await tester.tap(find.byKey(const Key('create-visit-button')).first);
        await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));
        final noDataset =
            find.textContaining('Aucun jeu de données ne vous est ouvert');
        expect(noDataset, web.datasets.isEmpty ? findsOneWidget : findsNothing,
            reason: '$profile : jeux ouverts à la saisie sur le web : '
                '${web.datasets}');
      }
    });
  }
}
