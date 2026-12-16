import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Listes d'observateurs déclarées par la configuration (#230). Formes
/// réelles de POPAmphibien sur GeoNature 2.18.0.
void main() {
  group('pathFor', () {
    test('code_list (observateurs d\'une visite)', () {
      expect(
          ObserverLists.pathFor({
            'type_widget': 'observers',
            'type_util': 'user',
            'code_list': 'obsocctax',
            'multi_select': true,
          }),
          'users/menu_from_code/obsocctax');
    });

    test('api déjà résolue par le serveur (observateur principal)', () {
      expect(
          ObserverLists.pathFor({
            'type_widget': 'datalist',
            'type_util': 'user',
            'api': 'users/menu/1',
          }),
          'users/menu/1');
    });

    test('api non résolue : liste d\'observateurs du module', () {
      expect(
          ObserverLists.pathFor({
            'type_util': 'user',
            'api': '/users/menu/__MODULE.ID_LIST_OBSERVER',
          }, idListObserver: 4),
          'users/menu/4');
    });

    test('sans api ni code : liste du module, sinon rien', () {
      expect(ObserverLists.pathFor({'type_util': 'user'}, idListObserver: 2),
          'users/menu/2');
      expect(ObserverLists.pathFor({'type_util': 'user'}), isNull);
    });

    test('champ qui n\'est pas une personne', () {
      expect(
          ObserverLists.pathFor(
              {'type_widget': 'datalist', 'api': 'users/menu/1'}),
          isNull);
    });
  });

  test('pathsIn : toutes les listes de la configuration', () {
    final paths = ObserverLists.pathsIn({
      'custom': {'__MODULE.ID_LIST_OBSERVER': 1},
      'sites_group': {
        'specific': {
          'id_inventor': {
            'type_widget': 'datalist',
            'type_util': 'user',
            'api': 'users/menu/1',
          },
        },
      },
      'site': {
        'generic': {
          'id_inventor': {
            'type_widget': 'observers',
            'type_util': 'user',
            'code_list': 'obsocctax',
            'multi_select': false,
          },
        },
      },
      'visit': {
        'generic': {
          'observers': {'type_widget': 'observers', 'code_list': 'obsocctax'},
          'comments': {'type_widget': 'textarea'},
        },
        // Le specific complète le generic du même champ.
        'specific': {
          'observers': {'required': true},
        },
      },
    });
    expect(paths, {'users/menu/1', 'users/menu_from_code/obsocctax'});
  });
}
