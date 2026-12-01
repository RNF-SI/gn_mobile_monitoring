import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/data/entity/nomenclature_entity.dart';
import 'package:gn_mobile_monitoring/data/mapper/nomenclature_entity_mapper.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/nomenclature.dart';

/// Parité web / mobile des listes de nomenclatures restreintes par les
/// protocoles (`filters`, `cd_nomenclatures`).
///
/// Le corpus (`scripts/protocoles_audit/generate_nomenclature_filters_corpus.sh`)
/// contient, pour chaque champ restreint des protocoles, les nomenclatures
/// servies par un vrai GeoNature et la liste affichée par le module web,
/// calculée avec le code du composant datalist de GeoNature. Ce test calcule la
/// liste du mobile avec la même chaîne que l'app (schéma du formulaire →
/// restriction → libellé affiché) et compare les libellés affichés.
///
/// Écarts voulus :
/// - un code répété dans `filters` n'apparaît qu'une fois sur mobile (le web
///   l'affiche deux fois) ;
/// - widget `nomenclature` : le web trie la liste par `label_default` côté
///   serveur, le mobile garde l'ordre de la liste téléchargée ; on compare donc
///   les valeurs sans l'ordre.
void main() {
  final corpus = jsonDecode(
    File('test/fixtures/nomenclature_filters_corpus.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  // Nomenclatures telles que l'app les stocke après la synchro.
  final nomenclatures = <String, List<Nomenclature>>{
    for (final entry
        in (corpus['nomenclatures'] as Map<String, dynamic>).entries)
      entry.key: [
        for (final value in entry.value as List)
          NomenclatureEntity.fromJson(value as Map<String, dynamic>)
              .toDomain(),
      ],
  };

  group('Listes de nomenclatures restreintes : mobile = web '
      '(GeoNature ${corpus['geonature']})', () {
    for (final c in (corpus['cases'] as List).cast<Map<String, dynamic>>()) {
      final config = c['config'] as Map<String, dynamic>;
      final name = c['field'] as String;

      test('${c['protocol']} / ${c['object']} / $name', () {
        // Champ tel que le formulaire le reçoit.
        final schema = FormConfigParser.generateUnifiedSchema(
          ObjectConfig(specific: {
            name: {...config, 'attribut_label': name},
          }),
          null,
          objectType: c['object'] as String,
        );
        final field = schema[name] as Map<String, dynamic>;

        final mobile = FormConfigParser.restrictNomenclatures(
          field,
          nomenclatures[c['type_code']]!,
        ).map(FormConfigParser.nomenclatureLabel).toList();

        final web = [
          for (final v in (c['web'] as List).cast<Map<String, dynamic>>())
            v['label'] as String,
        ];

        if (config['type_widget'] == 'nomenclature') {
          expect(mobile..sort(), web..sort());
        } else {
          expect(mobile, web.toSet().toList());
        }
      });
    }
  });
}
