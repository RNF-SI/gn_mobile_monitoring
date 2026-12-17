import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/config/config.dart';
import 'package:integration_test/integration_test.dart';

import '../e2e_test_app_real.dart';
import 'helpers/generic_form_filler.dart';
import 'helpers/real_test_helpers.dart';

/// Plusieurs observateurs sur une visite (#230), et leurs droits (#257).
///
/// perm_moi choisit perm_moi_seul dans le menu « Observateurs par défaut »,
/// saisit une visite où tous deux sont cochés d'office, puis l'envoie. Sur
/// le serveur :
/// - la visite a bien les deux observateurs ;
/// - perm_moi_seul, qui ne peut modifier que « ses » visites (portée 1 :
///   saisisseur ou observateur), la voit et peut la modifier, comme sur le
///   web.
///
/// Pré-requis : banc des permissions (`.github/geonature-e2e/permissions/`),
/// comptes dans la liste d'observateurs du module. Actif seulement si
/// TEST_PERMISSION_PROFILES contient perm_moi_seul.
const _profiles = String.fromEnvironment('TEST_PERMISSION_PROFILES');

/// Client du serveur connecté avec [login], et l'identifiant du compte.
Future<(Dio, int)> _client(RealE2EConfig base, String login) async {
  final dio = Dio(BaseOptions(baseUrl: Config.apiBase));
  final r = await dio
      .post('/auth/login', data: {'login': login, 'password': base.password});
  dio.options.headers['Authorization'] = 'Bearer ${r.data['token']}';
  return (dio, r.data['user']['id_role'] as int);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final base = RealE2EConfig.load();
  final module = base.moduleCode;
  if (!_profiles.split(',').contains('perm_moi_seul') ||
      module != 'POPAmphibien') {
    test('observateurs multiples : scénario désactivé', () {});
    return;
  }

  testWidgets(
      'visite à deux observateurs : le second peut la modifier sur le web',
      (tester) async {
    final config = RealE2EConfig(
      serverUrl: base.serverUrl,
      username: 'perm_moi',
      password: base.password,
      moduleCodes: [module],
    );
    final app = RealE2ETestApp(config: config);
    final (second, idSecond) = await _client(base, 'perm_moi_seul');
    final marker = RealTestHelpers.uniqueName('E2E_OBS');

    // ----- Saisie sur le mobile -----
    await RealTestHelpers.loginAndReachHome(tester, app, config);
    await RealTestHelpers.downloadAndOpenModule(tester, module);

    await RealTestHelpers.navigateBackToHome(tester);

    // Aide : la rubrique « Observateurs » explique ce qui suit.
    await tester.tap(find.byIcon(Icons.menu));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('menu-help')));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tester.tap(find.text('Observateurs'));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 1));
    expect(find.textContaining('Observateurs par défaut'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));

    // Observateurs par défaut : la liste du module est maintenant téléchargée.
    await tester.tap(find.byIcon(Icons.menu));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('menu-default_observers')));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    final option = find.byKey(Key('observer-option-$idSecond'));
    expect(option, findsOneWidget,
        reason: 'perm_moi_seul doit être proposé (liste d\'observateurs)');
    await tester.tap(option);
    await tester.tap(find.byKey(const Key('observer-dialog-ok')));
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await RealTestHelpers.downloadAndOpenModule(tester, module);

    await RealTestHelpers.openListItemByName(tester, 'Groupe perm perm_moi');
    await RealTestHelpers.openListItemByName(tester, 'Site perm perm_moi');
    await RealTestHelpers.tapTab(tester, 'Visites');
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('create-visit-button')).first);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 4));

    await GenericFormFiller.fillRequiredFields(tester, moduleCode: module);
    await RealTestHelpers.enterFormField(tester, 'comments', marker,
        isRequired: false);

    expect(find.byKey(Key('observer-chip-$idSecond')), findsOneWidget,
        reason: 'observateur par défaut coché d\'office');
    expect(find.text('PERM_MOI_SEUL Test'), findsWidgets,
        reason: 'le second observateur s\'affiche par son nom');

    await RealTestHelpers.tapFormSave(tester);
    await RealTestHelpers.pumpFor(tester, const Duration(seconds: 5));
    RealTestHelpers.expectFormClosed(tester);

    await RealTestHelpers.navigateBackToHome(tester);
    await RealTestHelpers.triggerSyncUploadFromHome(tester,
        skipIfDownloadRequired: false);

    // ----- Sur le serveur -----
    final (first, idFirst) = await _client(base, 'perm_moi');

    Future<Map?> findVisit(Dio dio) async {
      final r = await dio.get('/monitorings/refacto/$module/visits',
          queryParameters: {'limit': 1000});
      return (r.data['items'] as List)
          .cast<Map>()
          .where((v) => v['comments'] == marker)
          .firstOrNull;
    }

    final visit = await findVisit(first);
    expect(visit, isNotNull, reason: 'visite "$marker" absente du serveur');
    final idVisit = visit!['id_base_visit'] as int;
    final observers = (visit['observers'] as List?)
            ?.map((o) => o is Map ? o['id_role'] : o)
            .toSet() ??
        (await first.get('/monitorings/object/$module/visit/$idVisit'))
            .data['properties']['observers']
            .toSet();
    expect(observers, {idFirst, idSecond},
        reason: 'les deux observateurs doivent être sur le serveur');

    final seen = await findVisit(second);
    expect(seen, isNotNull,
        reason: 'perm_moi_seul lit « ses » visites, dont celles où il '
            'est observateur');
    expect((seen!['cruved'] as Map?)?['U'], isTrue,
        reason: 'le web lui propose « Modifier »');

    // Le serveur accepte réellement la modification (401/403 = refus ;
    // 422 = autorisé mais charge incomplète).
    final allow = (await second.request('/monitorings/refacto/$module/sites',
                options: Options(method: 'OPTIONS')))
            .headers
            .value('allow') ??
        '';
    final props = {'id_base_visit': idVisit, 'comments': '$marker modifié'};
    final r = allow.contains('POST')
        ? await second.patch('/monitorings/refacto/$module/visits/$idVisit',
            data: {'properties': props},
            options: Options(validateStatus: (_) => true))
        : await second.patch('/monitorings/object/$module/visit/$idVisit',
            data: {
              'type': 'Feature',
              'module_code': module,
              'properties': props,
            },
            options: Options(validateStatus: (_) => true));
    expect(r.statusCode, isNot(anyOf(401, 403)),
        reason: 'perm_moi_seul doit pouvoir modifier la visite');
  });
}
