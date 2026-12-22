import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/observers_api_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Réponse de `users/menu/<id>` (UsersHub, GeoNature 2.18.0) (#230).
void main() {
  test('nom complet, à défaut prénom et nom', () {
    expect(
        ObserversApiImpl.parseObservers([
          {
            'id_menu': 1,
            'id_role': 3,
            'nom_complet': 'ADMINISTRATEUR test',
            'nom_role': 'Administrateur',
            'prenom_role': 'test',
          },
          {'id_role': 7, 'nom_role': 'Martin', 'prenom_role': 'Léa'},
          {'nom_complet': 'sans identifiant'},
        ]),
        const [
          Observer(idRole: 3, name: 'ADMINISTRATEUR test'),
          Observer(idRole: 7, name: 'Léa Martin'),
        ]);
  });
}
