import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/nomenclature.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/multiple_nomenclature_selector_widget.dart'
    as multiple;
import 'package:gn_mobile_monitoring/presentation/widgets/nomenclature_selector_widget.dart';

/// Nomenclature STADE_VIE téléchargée depuis GeoNature (extrait).
const _stadeVie = [
  Nomenclature(id: 11, idType: 7, cdNomenclature: '1', labelFr: 'Indéterminé'),
  Nomenclature(id: 12, idType: 7, cdNomenclature: '2', labelFr: 'Adulte'),
  Nomenclature(id: 13, idType: 7, cdNomenclature: '3', labelFr: 'Juvénile'),
  Nomenclature(id: 14, idType: 7, cdNomenclature: '4', labelFr: 'Immature'),
  Nomenclature(id: 15, idType: 7, cdNomenclature: '5', labelFr: 'Sub-adulte'),
  Nomenclature(id: 16, idType: 7, cdNomenclature: '6', labelFr: 'Larve'),
  Nomenclature(id: 17, idType: 7, cdNomenclature: '7', labelFr: 'Chenille'),
  Nomenclature(id: 18, idType: 7, cdNomenclature: '8', labelFr: 'Têtard'),
  Nomenclature(id: 19, idType: 7, cdNomenclature: '9', labelFr: 'Œuf'),
];

/// Champ `id_nomenclature_stade` de POPAmphibien/observation.json.
const _popAmphibienStade = <String, dynamic>{
  'type_widget': 'datalist',
  'api': 'nomenclatures/nomenclature/STADE_VIE',
  'type_util': 'nomenclature',
  'filters': {
    'cd_nomenclature': ['1', '2', '3', '5', '8', '9'],
  },
  'default': {'cd_nomenclature': '1'},
};

const _horsFiltre = ['Immature', 'Larve', 'Chenille'];

void main() {
  group('NomenclatureSelectorWidget + filters (POPAmphibien)', () {
    Future<void> pumpSelector(WidgetTester tester,
        {Map<String, dynamic>? value}) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          nomenclaturesByTypeProvider('STADE_VIE')
              .overrideWith((ref) => Future.value(_stadeVie)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: NomenclatureSelectorWidget(
              label: 'Stade de vie',
              fieldConfig: _popAmphibienStade,
              value: value,
              onChanged: (_) {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
    }

    testWidgets('ne propose que les 6 stades du protocole', (tester) async {
      await pumpSelector(tester);

      for (final label in [
        'Adulte',
        'Juvénile',
        'Sub-adulte',
        'Têtard',
        'Œuf'
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      for (final label in _horsFiltre) {
        expect(find.text(label), findsNothing, reason: label);
      }
    });

    testWidgets('garde un stade déjà saisi hors filtre (donnée ancienne)',
        (tester) async {
      await pumpSelector(tester, value: {'id': 16, 'cd_nomenclature': '6'});

      expect(find.text('Larve'), findsWidgets);
      expect(find.text('Chenille'), findsNothing);
    });
  });

  group('MultipleNomenclatureSelectorWidget + filters (RHOMEO)', () {
    testWidgets('ne propose que les libellés du filtre', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          multiple.nomenclaturesByTypeProvider('STADE_VIE')
              .overrideWith((ref) => Future.value(_stadeVie)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: multiple.MultipleNomenclatureSelectorWidget(
                label: 'Stade de vie',
                fieldConfig: const {
                  'type_widget': 'datalist',
                  'api': 'nomenclatures/nomenclature/STADE_VIE',
                  'type_util': 'nomenclature',
                  'multiple': true,
                  'filters': {
                    'label_fr': ['Larve', 'Adulte'],
                  },
                },
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(CheckboxListTile), findsNWidgets(2));
      expect(find.text('Larve'), findsOneWidget);
      expect(find.text('Adulte'), findsOneWidget);
    });
  });
}
