import 'package:gn_mobile_monitoring/domain/model/observer.dart';

abstract class ObserversApi {
  /// Personnes d'une liste d'observateurs (`users/menu/<id>` ou
  /// `users/menu_from_code/<code>`), comme le champ du formulaire web.
  Future<List<Observer>> fetchList(String token, String listPath);
}
