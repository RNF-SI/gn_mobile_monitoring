import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/core/helpers/module_config_normalizer.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/nomenclature.dart';

/// Nomenclature STADE_VIE (extrait du référentiel GeoNature).
const _stadeVie = [
  Nomenclature(id: 10, idType: 7, cdNomenclature: '0', labelFr: 'Inconnu'),
  Nomenclature(id: 11, idType: 7, cdNomenclature: '1', labelFr: 'Indéterminé'),
  Nomenclature(id: 12, idType: 7, cdNomenclature: '2', labelFr: 'Adulte'),
  Nomenclature(id: 13, idType: 7, cdNomenclature: '3', labelFr: 'Juvénile'),
  Nomenclature(id: 14, idType: 7, cdNomenclature: '4', labelFr: 'Immature'),
  Nomenclature(id: 15, idType: 7, cdNomenclature: '5', labelFr: 'Sub-adulte'),
  Nomenclature(id: 16, idType: 7, cdNomenclature: '6', labelFr: 'Larve'),
  Nomenclature(id: 17, idType: 7, cdNomenclature: '7', labelFr: 'Chenille'),
  Nomenclature(id: 18, idType: 7, cdNomenclature: '8', labelFr: 'Têtard'),
  Nomenclature(id: 19, idType: 7, cdNomenclature: '9', labelFr: 'Œuf'),
  Nomenclature(id: 20, idType: 7, cdNomenclature: '10', labelFr: 'Mue'),
];

List<String> _codes(List<Nomenclature> list) =>
    list.map((n) => n.cdNomenclature).toList();

Map<String, dynamic> _load(String dir, String protocol) =>
    jsonDecode(File('test/fixtures/$dir/$protocol.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  group('FormConfigParser.restrictNomenclatures', () {
    test('datalist + filters : ne garde que les codes listés (POPAmphibien)',
        () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'datalist',
          'filters': {
            'cd_nomenclature': ['1', '2', '3', '5', '8', '9'],
          },
        },
        _stadeVie,
      );

      expect(_codes(result), ['1', '2', '3', '5', '8', '9']);
    });

    test('datalist + filters : suit l\'ordre du filtre, comme le web', () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'datalist',
          'filters': {
            'cd_nomenclature': ['2', '1', '3'],
          },
        },
        _stadeVie,
      );

      expect(_codes(result), ['2', '1', '3']);
    });

    test('datalist + filters sur label_fr (RHOMEO)', () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'datalist',
          'filters': {
            'label_fr': ['Larve', 'Adulte'],
          },
        },
        _stadeVie,
      );

      expect(_codes(result), ['6', '2']);
    });

    test('code absent du référentiel ou en double : ignoré', () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'datalist',
          'filters': {
            'cd_nomenclature': ['2', '999', '2', '3'],
          },
        },
        _stadeVie,
      );

      expect(_codes(result), ['2', '3']);
    });

    test('filtre vide ou absent : liste complète', () {
      expect(
        FormConfigParser.restrictNomenclatures(
            {'type_widget': 'datalist'}, _stadeVie),
        _stadeVie,
      );
      expect(
        FormConfigParser.restrictNomenclatures({
          'type_widget': 'datalist',
          'filters': {'cd_nomenclature': <String>[]},
        }, _stadeVie),
        _stadeVie,
      );
    });

    test('widget nomenclature + cd_nomenclatures (chiro) : codes listés', () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'nomenclature',
          'cd_nomenclatures': ['3', '0', '1', '2'],
        },
        _stadeVie,
      );

      // Le web garde le tri de la liste (par libellé), pas l'ordre des codes.
      expect(_codes(result), ['0', '1', '2', '3']);
    });

    test('widget nomenclature : filters ignoré, comme le web (sterf_ebms)',
        () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'nomenclature',
          'filters': {
            'cd_nomenclature': ['2'],
          },
        },
        _stadeVie,
      );

      expect(result, _stadeVie);
    });

    test('valeur déjà saisie hors filtre : conservée en fin de liste', () {
      final result = FormConfigParser.restrictNomenclatures(
        {
          'type_widget': 'datalist',
          'filters': {
            'cd_nomenclature': ['1', '2'],
          },
        },
        _stadeVie,
        keep: (n) => n.id == 16,
      );

      expect(_codes(result), ['1', '2', '6']);
    });
  });

  group('generateUnifiedSchema garde les restrictions de liste', () {
    for (final dir in ['module_configs', 'module_configs_fields']) {
      test('POPAmphibien ($dir) : filters du stade de vie', () {
        final config = ModuleConfiguration.fromJson(
            normalizeModuleConfig(_load(dir, 'POPAmphibien')));

        final schema = FormConfigParser.generateUnifiedSchema(
            config.observation!, config.custom,
            objectType: 'observation');

        expect(schema['id_nomenclature_stade']['filters'], {
          'cd_nomenclature': ['1', '2', '3', '5', '8', '9'],
        });
      });
    }

    test('widget nomenclature : cd_nomenclatures conservé', () {
      final schema = FormConfigParser.generateUnifiedSchema(
        ObjectConfig(
          specific: {
            'id_nomenclature_life_stage': {
              'type_widget': 'nomenclature',
              'attribut_label': 'Stade de vie',
              'code_nomenclature_type': 'STADE_VIE',
              'type_util': 'nomenclature',
              'cd_nomenclatures': ['0', '1', '2', '3'],
            },
          },
        ),
        null,
        objectType: 'observation',
      );

      expect(schema['id_nomenclature_life_stage']['cd_nomenclatures'],
          ['0', '1', '2', '3']);
    });
  });
}
