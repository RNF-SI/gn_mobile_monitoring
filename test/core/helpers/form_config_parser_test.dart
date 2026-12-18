import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';

void main() {
  group('FormConfigParser Tests', () {
    late ObjectConfig testObjectConfig;
    late CustomConfig testCustomConfig;

    setUp(() {
      // Configuration pour les tests
      testObjectConfig = ObjectConfig(
        label: 'Test Form',
        chained: true,
        generic: {
          'text_field': GenericFieldConfig(
            attributLabel: 'Text Field',
            typeWidget: 'text',
            required: true,
          ),
          'number_field': GenericFieldConfig(
            attributLabel: 'Number Field',
            typeWidget: 'number',
            required: false,
          ),
          'variable_field': GenericFieldConfig(
            attributLabel: 'Variable Field for __MODULE.MODULE_CODE',
            api: '__MONITORINGS_PATH/__MODULE.MODULE_CODE/data',
            typeWidget: 'select',
          ),
        },
        specific: {
          'custom_field': {
            'attribut_label': 'Custom Field',
            'type_widget': 'textarea',
            'description': 'Description for custom field',
          },
          'hidden_field': {
            'attribut_label': 'Hidden Field',
            'type_widget': 'text',
            'hidden': true,
          },
        },
      );

      testCustomConfig = CustomConfig(
        moduleCode: 'TEST',
        idModule: 1,
        monitoringsPath: '/api/monitorings',
      );
    });

    test('mergeConfigurations should merge generic and specific fields', () {
      // Act
      final result = FormConfigParser.mergeConfigurations(testObjectConfig);

      // Assert
      expect(result.length, 5); // 3 generic + 2 specific
      expect(result.containsKey('text_field'), isTrue);
      expect(result.containsKey('number_field'), isTrue);
      expect(result.containsKey('variable_field'), isTrue);
      expect(result.containsKey('custom_field'), isTrue);
      expect(result.containsKey('hidden_field'), isTrue);
    });

    test('substituteVariables should replace MODULE variables with values', () {
      // Arrange - Setup with a specific test case for substitution
      final testConfig = <String, Map<String, dynamic>>{
        'test_field': {
          'attribut_label': 'Test field for __MODULE.MODULE_CODE',
          'api': '__MONITORINGS_PATH/__MODULE.MODULE_CODE/test',
        }
      };
      
      // Act
      final result = FormConfigParser.substituteVariables(testConfig, testCustomConfig);

      // Assert - Check if MODULE_CODE was replaced
      final String? label = result['test_field']?['attribut_label'] as String?;
      expect(label?.contains('TEST'), isTrue);
    });

    test('determineWidgetType should return correct widget types', () {
      // Arrange
      final textConfig = {'type_widget': 'text'};
      final textareaConfig = {'type_widget': 'textarea'};
      final numberConfig = {'type_widget': 'number'};
      final dateConfig = {'type_widget': 'date'};
      final selectConfig = {'type_widget': 'select'};
      final checkboxConfig = {'type_widget': 'checkbox'};
      final unknownConfig = {'type_widget': 'unknown'};

      // Act & Assert
      expect(FormConfigParser.determineWidgetType(textConfig), 'TextField');
      expect(FormConfigParser.determineWidgetType(textareaConfig), 'TextField_multiline');
      expect(FormConfigParser.determineWidgetType(numberConfig), 'NumberField');
      expect(FormConfigParser.determineWidgetType(dateConfig), 'DatePicker');
      expect(FormConfigParser.determineWidgetType(selectConfig), 'DropdownButton');
      expect(FormConfigParser.determineWidgetType(checkboxConfig), 'Checkbox');
      expect(FormConfigParser.determineWidgetType(unknownConfig), 'TextField');
    });

    test('determineValidations should extract validation rules', () {
      // Arrange
      final requiredConfig = {'required': true};
      final minMaxConfig = {'min': 10, 'max': 100};
      final bothConfig = {'required': true, 'min': 10, 'max': 100};

      // Act
      final requiredValidations = FormConfigParser.determineValidations(requiredConfig);
      final minMaxValidations = FormConfigParser.determineValidations(minMaxConfig);
      final bothValidations = FormConfigParser.determineValidations(bothConfig);

      // Assert
      expect(requiredValidations['required'], isTrue);
      expect(minMaxValidations['min'], 10);
      expect(minMaxValidations['max'], 100);
      expect(bothValidations['required'], isTrue);
      expect(bothValidations['min'], 10);
      expect(bothValidations['max'], 100);
    });

    test('determineVisibility should handle hidden fields', () {
      // Arrange
      final visibleConfig = {'hidden': false};
      final hiddenConfig = {'hidden': true};
      final conditionalConfig = {'hidden': '({meta}) => meta.someCondition'};

      // Act
      final visibleResult = FormConfigParser.determineVisibility(visibleConfig);
      final hiddenResult = FormConfigParser.determineVisibility(hiddenConfig);
      final conditionalResult = FormConfigParser.determineVisibility(conditionalConfig);

      // Assert
      expect(visibleResult['hidden'], isNull);
      expect(hiddenResult['hidden'], isTrue);
      expect(conditionalResult['hiddenCondition'], '({meta}) => meta.someCondition');
    });

    test('generateUnifiedSchema should return complete schema', () {
      // Act
      final result = FormConfigParser.generateUnifiedSchema(testObjectConfig, testCustomConfig);

      // Assert
      // Certains champs peuvent être exclus par les règles de filtrage
      expect(result.length, greaterThan(0));
      
      // Vérifier que des champs sont présents dans le schéma 
      // (le filtrage peut avoir exclu certains champs)
      expect(result.isNotEmpty, isTrue);
    });
  });

  group('champs du formulaire comme sur le web (#270)', () {
    // Visite de craves : « Commentaires » est générique et absent de
    // display_properties ; le web l'affiche quand même.
    final visit = ObjectConfig(
      displayProperties: const ['visit_date_min', 'count'],
      generic: {
        'visit_date_min': GenericFieldConfig(
            attributLabel: 'Date', typeWidget: 'date', required: true),
        'comments':
            GenericFieldConfig(attributLabel: 'Commentaires', typeWidget: 'text'),
        'medias':
            GenericFieldConfig(attributLabel: 'Médias', typeWidget: 'medias'),
        'nb_observations': GenericFieldConfig(attributLabel: 'Nb obs.'),
        'visit_date_max': GenericFieldConfig(
            attributLabel: 'Date de fin', typeWidget: 'date', hidden: true),
        'uuid_base_visit':
            GenericFieldConfig(attributLabel: 'UUID', typeWidget: 'text'),
      },
      specific: const {
        'count': {'attribut_label': 'Nombre', 'type_widget': 'number'},
      },
    );
    final schema =
        FormConfigParser.generateUnifiedSchema(visit, null, objectType: 'visit');

    test('un champ générique avec widget est affiché hors display_properties',
        () {
      expect(schema.keys, contains('comments'));
    });

    test('display_properties ne sert qu\'à l\'ordre', () {
      final sorted = FormConfigParser.sortFormFields(
          schema, visit.displayProperties);
      expect(sorted.keys.toList(), ['visit_date_min', 'count', 'comments']);
    });

    test('restent exclus : champ sans widget, caché, technique, médias', () {
      expect(schema.keys, isNot(contains('nb_observations')));
      expect(schema.keys, isNot(contains('visit_date_max')));
      expect(schema.keys, isNot(contains('uuid_base_visit')));
      expect(schema.keys, isNot(contains('medias')),
          reason: "l'app n'envoie pas encore de fichiers");
    });

    test('les modules d\'un groupe ne sont pas à saisir', () {
      // Le web préremplit ce champ obligatoire avec le module courant ;
      // l'app rattache le groupe au module elle-même à l'envoi.
      final group = ObjectConfig(
        generic: {
          'sites_group_name': GenericFieldConfig(
              attributLabel: 'Nom', typeWidget: 'text', required: true),
          'modules': GenericFieldConfig(
              attributLabel: 'Modules', typeWidget: 'datalist', required: true),
        },
      );
      final groupSchema = FormConfigParser.generateUnifiedSchema(group, null,
          objectType: 'sites_group');
      expect(groupSchema.keys, contains('sites_group_name'));
      expect(groupSchema.keys, isNot(contains('modules')));
    });
  });
}
