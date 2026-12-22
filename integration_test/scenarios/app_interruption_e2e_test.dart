import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../e2e_test_app.dart';
import '../helpers/test_data_seeder.dart';
import '../mocks/mock_api_handlers.dart';
import '../robots/module_detail_robot.dart';
import '../robots/visit_form_robot.dart';

/// Appel téléphonique reçu pendant une saisie.
///
/// Un appel fait passer l'app par les états du cycle de vie Android :
/// - bandeau d'appel entrant : `inactive` ;
/// - appel décroché, l'appli Téléphone passe devant : `hidden` puis `paused` ;
/// - fin d'appel : retour à `resumed`.
/// Le système peut aussi signaler une pression mémoire pendant l'appel.
///
/// Ces tests vérifient que la saisie en cours survit à ce passage. Ils ne
/// couvrent pas l'arrêt du processus par Android pendant l'appel : un test
/// d'intégration tourne dans le processus de l'app et s'arrêterait avec elle.
///
/// Lancement : scripts/run_device_test.sh integration_test/scenarios/app_interruption_e2e_test.dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late E2ETestApp testApp;
  late TestDataSeeder seeder;

  setUp(() {
    testApp = E2ETestApp();
    seeder = TestDataSeeder(testApp);
  });

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 15),
      );

  /// Accueil → module → site → nouvelle visite.
  Future<void> openNewVisitForm(WidgetTester tester) async {
    await seeder.seedAll();
    await MockApiHandlers.setupFullJourney(testApp.interceptor);
    testApp.interceptor.onGetJson('/nomenclatures/nomenclatures', []);
    testApp.interceptor.onGetJson('/monitorings/modules', []);

    await tester.pumpWidget(testApp.buildProviderScope());
    await settle(tester);

    await tester.tap(find.text('Ouvrir'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    await ModuleDetailRobot(tester).tapSite('Site de test Alpha');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    await tester.tap(find.byKey(const Key('create-visit-button')));
    await settle(tester);
    expect(find.byKey(const Key('form-save-button')), findsOneWidget,
        reason: 'Le formulaire de visite doit être ouvert');
    // Date de début obligatoire, non préremplie.
    await VisitFormRobot(tester).selectDate();
  }

  Finder commentField() => find.byKey(const ValueKey('comments_false'));

  String commentText(WidgetTester tester) => tester
      .widget<EditableText>(find.descendant(
          of: commentField(), matching: find.byType(EditableText)))
      .controller
      .text;

  void setLifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  /// Simule un appel entrant. Décroché, l'app passe en arrière-plan pendant
  /// [duration] et reçoit une alerte mémoire.
  Future<void> incomingCall(WidgetTester tester,
      {required bool answered,
      Duration duration = const Duration(seconds: 3)}) async {
    setLifecycle(tester, AppLifecycleState.inactive);
    await tester.pump(const Duration(milliseconds: 500));
    if (answered) {
      setLifecycle(tester, AppLifecycleState.hidden);
      setLifecycle(tester, AppLifecycleState.paused);
      // En arrière-plan, Flutter ne dessine plus : un `pump` attendrait une
      // image qui ne vient pas et bloquerait le test (CI arrêtée au bout de
      // 45 min). On attend donc en temps réel, sans demander d'image.
      await Future<void>.delayed(duration);
      tester.binding.handleMemoryPressure();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      setLifecycle(tester, AppLifecycleState.hidden);
      setLifecycle(tester, AppLifecycleState.inactive);
    }
    setLifecycle(tester, AppLifecycleState.resumed);
    await settle(tester);
  }

  /// Enregistre et vérifie que le formulaire se ferme. En cas d'échec,
  /// affiche les textes visibles (messages d'erreur de validation).
  Future<void> saveAndExpectClosed(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('form-save-button')));
    // L'écran suivant charge en continu : pas de pumpAndSettle ici.
    bool formOpen() =>
        find.byKey(const Key('form-save-button')).evaluate().isNotEmpty;
    for (var i = 0; i < 20 && formOpen(); i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    final stillOpen = formOpen();
    if (stillOpen) {
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data)
          .whereType<String>()
          .join(' | ');
      debugPrint('FORMULAIRE TOUJOURS OUVERT, textes visibles : $texts');
    }
    expect(stillOpen, isFalse,
        reason: 'L\'enregistrement doit fermer le formulaire');
  }

  group('Appel reçu pendant la saisie d\'une visite', () {
    testWidgets('témoin sans appel : la visite s\'enregistre', (tester) async {
      await openNewVisitForm(tester);
      await tester.enterText(commentField(), 'Sans appel');
      await tester.pump();
      await saveAndExpectClosed(tester);
    });

    testWidgets('appel refusé : la saisie est intacte', (tester) async {
      await openNewVisitForm(tester);
      await tester.enterText(commentField(), 'Avant l\'appel');
      await tester.pump();

      await incomingCall(tester, answered: false);

      expect(find.byKey(const Key('form-save-button')), findsOneWidget,
          reason: 'On doit rester sur le formulaire');
      expect(commentText(tester), 'Avant l\'appel');
    });

    testWidgets('appel décroché : la saisie est intacte et s\'enregistre',
        (tester) async {
      await openNewVisitForm(tester);
      await tester.enterText(commentField(), 'Avant l\'appel');
      await tester.pump();

      await incomingCall(tester, answered: true);

      expect(find.byKey(const Key('form-save-button')), findsOneWidget,
          reason: 'On doit rester sur le formulaire');
      expect(commentText(tester), 'Avant l\'appel');

      // La saisie continue normalement après l'appel.
      await tester.enterText(commentField(), 'Avant et après l\'appel');
      await tester.pump();
      await saveAndExpectClosed(tester);
    });
  });
}
