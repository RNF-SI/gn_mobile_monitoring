import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_default_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_known_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_id_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_default_observers_use_case.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/default_observers_dialog.dart';

class _Known implements GetKnownObserversUseCase {
  final List<Observer> people;
  _Known(this.people);
  @override
  Future<List<Observer>> execute() async => people;
}

class _Store implements GetDefaultObserversUseCase {
  List<int> ids;
  _Store(this.ids);
  @override
  Future<List<int>> execute() async => ids;
}

class _Set implements SetDefaultObserversUseCase {
  final _Store store;
  _Set(this.store);
  @override
  Future<void> execute(List<int> ids) async => store.ids = ids;
}

class _UserId implements GetUserIdFromLocalStorageUseCase {
  @override
  Future<int> execute() async => 4;
}

/// Menu « Observateurs par défaut » (#230).
void main() {
  Future<void> open(WidgetTester tester, _Store store,
      List<Observer> people) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        getKnownObserversUseCaseProvider.overrideWithValue(_Known(people)),
        getDefaultObserversUseCaseProvider.overrideWithValue(store),
        setDefaultObserversUseCaseProvider.overrideWithValue(_Set(store)),
        getUserIdFromLocalStorageUseCaseProvider.overrideWithValue(_UserId()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => DefaultObserversDialog.show(context, ref),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  const people = [
    Observer(idRole: 3, name: 'ADMINISTRATEUR test'),
    Observer(idRole: 4, name: 'AGENT test'),
    Observer(idRole: 5, name: 'PARTENAIRE test'),
  ];

  testWidgets('choisir les personnes ; l\'utilisateur connecté n\'est pas '
      'proposé', (tester) async {
    final store = _Store([]);
    await open(tester, store, people);
    expect(find.byKey(const Key('observer-option-4')), findsNothing);
    await tester.tap(find.byKey(const Key('observer-option-5')));
    await tester.tap(find.byKey(const Key('observer-option-3')));
    await tester.tap(find.byKey(const Key('observer-dialog-ok')));
    await tester.pumpAndSettle();
    expect(store.ids, [5, 3]);
    expect(find.textContaining('enregistrés (2)'), findsOneWidget);
  });

  testWidgets('choix précédent coché ; tout décocher vide le réglage',
      (tester) async {
    final store = _Store([5]);
    await open(tester, store, people);
    final tile = tester.widget<CheckboxListTile>(
        find.byKey(const Key('observer-option-5')));
    expect(tile.value, isTrue);
    await tester.tap(find.byKey(const Key('observer-option-5')));
    await tester.tap(find.byKey(const Key('observer-dialog-ok')));
    await tester.pumpAndSettle();
    expect(store.ids, isEmpty);
  });

  testWidgets('Annuler ne change rien', (tester) async {
    final store = _Store([5]);
    await open(tester, store, people);
    await tester.tap(find.byKey(const Key('observer-option-3')));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(store.ids, [5]);
  });

  testWidgets('aucune liste téléchargée : explication', (tester) async {
    await open(tester, _Store([]), const [Observer(idRole: 4, name: 'Moi')]);
    expect(find.textContaining('Aucune liste d\'observateurs'),
        findsOneWidget);
  });
}
