import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_default_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_list_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_names_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_id_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_name_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/dynamic_form_builder.dart';

const _list = [
  Observer(idRole: 3, name: 'ADMINISTRATEUR test'),
  Observer(idRole: 4, name: 'AGENT test'),
  Observer(idRole: 5, name: 'PARTENAIRE test'),
];

class _List implements GetObserverListUseCase {
  final List<String> paths = [];
  @override
  Future<List<Observer>> execute(String listPath) async {
    paths.add(listPath);
    return _list;
  }
}

class _Names implements GetObserverNamesUseCase {
  @override
  Future<Map<int, String>> execute(Iterable<int> ids) async => {
        for (final o in _list)
          if (ids.contains(o.idRole)) o.idRole: o.name,
      };
}

class _UserId implements GetUserIdFromLocalStorageUseCase {
  @override
  Future<int> execute() async => 4;
}

class _Defaults implements GetDefaultObserversUseCase {
  final List<int> ids;
  _Defaults(this.ids);
  @override
  Future<List<int>> execute() async => ids;
}

class _UserName implements GetUserNameFromLocalStorageUseCase {
  @override
  Future<String?> execute() async => 'agent';
}

/// Champs « personne » choisis dans la liste d'observateurs du module (#230).
void main() {
  late _List listUseCase;

  ObjectConfig visitConfig() => ObjectConfig(
        label: 'Visite',
        generic: {
          'observers': GenericFieldConfig(
            attributLabel: 'Observateurs',
            typeWidget: 'observers',
            typeUtil: 'user',
            codeList: 'obsocctax',
            multiSelect: true,
            required: true,
          ),
        },
      );

  ObjectConfig groupConfig() => ObjectConfig(
        label: 'Aire',
        specific: {
          'id_inventor': {
            'type_widget': 'datalist',
            'type_util': 'user',
            'api': 'users/menu/1',
            'keyValue': 'id_role',
            'attribut_label': 'Observateur principal',
            'required': true,
          },
        },
      );

  Future<DynamicFormBuilderState> pumpForm(WidgetTester tester,
      ObjectConfig config,
      {Map<String, dynamic>? initialValues,
      List<int> defaults = const []}) async {
    listUseCase = _List();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        getObserverListUseCaseProvider.overrideWithValue(listUseCase),
        getObserverNamesUseCaseProvider.overrideWithValue(_Names()),
        getDefaultObserversUseCaseProvider
            .overrideWithValue(_Defaults(defaults)),
        getUserIdFromLocalStorageUseCaseProvider.overrideWithValue(_UserId()),
        getUserNameFromLocalStorageUseCaseProvider
            .overrideWithValue(_UserName()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DynamicFormBuilder(
                objectConfig: config, initialValues: initialValues),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return tester.state(find.byType(DynamicFormBuilder));
  }

  testWidgets('visite : utilisateur connecté coché d\'office, affiché par son nom',
      (tester) async {
    final form = await pumpForm(tester, visitConfig());
    expect(form.getFormValues()['observers'], [4]);
    expect(find.text('AGENT test'), findsOneWidget);
    expect(listUseCase.paths, contains('users/menu_from_code/obsocctax'));
  });

  testWidgets('ajouter des observateurs et se retirer soi-même',
      (tester) async {
    final form = await pumpForm(tester, visitConfig());

    await tester.tap(find.byKey(const Key('observer-picker-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('observer-option-3')));
    await tester.tap(find.byKey(const Key('observer-option-5')));
    await tester.tap(find.byKey(const Key('observer-option-4')));
    await tester.tap(find.byKey(const Key('observer-dialog-ok')));
    await tester.pumpAndSettle();

    expect((form.getFormValues()['observers'] as List).toSet(), {3, 5});
    expect(find.text('ADMINISTRATEUR test'), findsOneWidget);
    expect(find.text('PARTENAIRE test'), findsOneWidget);
    expect(find.text('AGENT test'), findsNothing);
  });

  testWidgets('modification : noms des observateurs déjà choisis',
      (tester) async {
    final form = await pumpForm(tester, visitConfig(), initialValues: {
      'observers': [3, 5],
    });
    expect(form.getFormValues()['observers'], [3, 5]);
    expect(find.text('ADMINISTRATEUR test'), findsOneWidget);
    expect(find.text('PARTENAIRE test'), findsOneWidget);
    expect(find.textContaining('Observateur #'), findsNothing);
  });

  testWidgets('aire : observateur principal, une seule personne',
      (tester) async {
    final form = await pumpForm(tester, groupConfig());
    expect(form.getFormValues()['id_inventor'], 4);

    await tester.tap(find.byKey(const Key('observer-picker-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('observer-option-5')));
    await tester.pumpAndSettle();

    expect(form.getFormValues()['id_inventor'], 5);
    expect(find.text('PARTENAIRE test'), findsOneWidget);
    expect(listUseCase.paths, contains('users/menu/1'));
  });

  testWidgets('champ requis vidé : enregistrement bloqué', (tester) async {
    final form = await pumpForm(tester, groupConfig());
    await tester.tap(find.descendant(
        of: find.byKey(const Key('observer-chip-4')),
        matching: find.byType(Icon)));
    await tester.pumpAndSettle();

    expect(form.getFormValues()['id_inventor'], isNull);
    expect(form.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Choisissez au moins une personne'), findsOneWidget);
  });

  testWidgets(
      'datalist de personnes à choix multiple (Déterminateurs des Pelotes '
      'de réjection) : plusieurs personnes de la liste', (tester) async {
    final form = await pumpForm(
        tester,
        ObjectConfig(label: 'Visite', specific: {
          'determinateur': {
            'type_widget': 'datalist',
            'attribut_label': 'Déterminateurs',
            // __MODULE.ID_LIST_OBSERVER déjà substitué par le parseur.
            'api': 'users/menu/1',
            'keyValue': 'id_role',
            'keyLabel': 'nom_complet',
            'type_util': 'user',
            'multiple': true,
            'required': true,
          },
        }));

    // Pas pré-rempli : le web non plus, la personne est à choisir.
    expect(form.getFormValues()['determinateur'], anyOf(isNull, isEmpty));
    await tester.tap(find.byKey(const Key('observer-picker-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('observer-option-4')));
    await tester.tap(find.byKey(const Key('observer-option-5')));
    await tester.tap(find.byKey(const Key('observer-dialog-ok')));
    await tester.pumpAndSettle();

    expect(form.getFormValues()['determinateur'], unorderedEquals([4, 5]));
    expect(find.text('PARTENAIRE test'), findsOneWidget);
  });

  ObjectConfig observationConfig({List<String>? keep}) => ObjectConfig(
        label: 'Observation',
        keep: keep,
        specific: {
          'determiner': {
            'type_widget': 'datalist',
            'attribut_label': 'Déterminateur',
            'api': 'users/menu/1',
            'keyValue': 'id_role',
            'type_util': 'user',
            'required': true,
          },
          'observers': {
            'type_widget': 'datalist',
            'attribut_label': 'Opérateurs',
            'api': 'users/menu/1',
            'keyValue': 'id_role',
            'type_util': 'user',
            'multiple': true,
            'required': true,
          },
        },
      );

  Future<void> pick(WidgetTester tester, String fieldName, List<int> ids) async {
    await tester.tap(find.descendant(
        of: find.byKey(ValueKey('observer-field-$fieldName')),
        matching: find.byKey(const Key('observer-picker-button'))));
    await tester.pumpAndSettle();
    for (final id in ids) {
      await tester.tap(find.byKey(Key('observer-option-$id')));
      await tester.pumpAndSettle();
    }
    // Choix unique : le dialogue se ferme au choix.
    final ok = find.byKey(const Key('observer-dialog-ok'));
    if (ok.evaluate().isNotEmpty) await tester.tap(ok);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'déterminateur pas pré-rempli ; observateurs pré-remplis même en liste '
      'déroulante', (tester) async {
    final form = await pumpForm(tester, observationConfig());
    expect(form.getFormValues()['determiner'], isNull);
    expect(form.getFormValues()['observers'], [4]);
    expect(form.validate(), isFalse, reason: 'déterminateur à choisir');
  });

  testWidgets(
      'saisies enchaînées : les personnes de `keep` sont reprises, les '
      'autres repartent de zéro', (tester) async {
    final form = await pumpForm(
        tester, observationConfig(keep: ['determiner', 'observers']));
    await pick(tester, 'determiner', [5]);
    await pick(tester, 'observers', [3]);
    expect(form.getFormValues()['observers'], unorderedEquals([4, 3]));

    form.resetForm();
    await tester.pumpAndSettle();
    expect(form.getFormValues()['determiner'], 5);
    expect(form.getFormValues()['observers'], unorderedEquals([4, 3]));
  });

  testWidgets('saisies enchaînées sans `keep` : observateurs = utilisateur '
      'connecté, déterminateur vide', (tester) async {
    final form = await pumpForm(tester, observationConfig());
    await pick(tester, 'determiner', [5]);
    await pick(tester, 'observers', [3]);

    form.resetForm();
    await tester.pumpAndSettle();
    expect(form.getFormValues()['determiner'], isNull);
    expect(form.getFormValues()['observers'], [4]);
  });

  group('observateurs par défaut (menu)', () {
    testWidgets(
        'ajoutés à l\'utilisateur connecté s\'ils sont dans la liste du '
        'protocole', (tester) async {
      final form =
          await pumpForm(tester, visitConfig(), defaults: [5, 99, 4]);
      expect(form.getFormValues()['observers'], [4, 5]);
      expect(find.text('PARTENAIRE test'), findsOneWidget);
    });

    testWidgets('ni pour le déterminateur ni pour l\'observateur principal',
        (tester) async {
      final form =
          await pumpForm(tester, observationConfig(), defaults: [5]);
      expect(form.getFormValues()['observers'], [4, 5]);
      expect(form.getFormValues()['determiner'], isNull);
    });

    testWidgets('observateur principal : l\'utilisateur connecté seul',
        (tester) async {
      final group = await pumpForm(tester, groupConfig(), defaults: [5]);
      expect(group.getFormValues()['id_inventor'], 4);
    });

    testWidgets('modification : les observateurs enregistrés restent',
        (tester) async {
      final form = await pumpForm(tester, visitConfig(),
          initialValues: {'observers': [3]}, defaults: [5]);
      expect(form.getFormValues()['observers'], [3]);
    });

    testWidgets('saisie enchaînée sans `keep` : de nouveau cochés',
        (tester) async {
      final form = await pumpForm(tester, visitConfig(), defaults: [5]);
      await pick(tester, 'observers', [5, 3]);
      expect(form.getFormValues()['observers'], [4, 3]);
      form.resetForm();
      await tester.pumpAndSettle();
      expect(form.getFormValues()['observers'], [4, 5]);
    });
  });
}
