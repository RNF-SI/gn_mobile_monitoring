import 'package:gn_mobile_monitoring/domain/model/observer.dart';

abstract class ObserversDatabase {
  Future<void> replaceList(String listPath, List<Observer> observers);
  Future<List<Observer>> getList(String listPath);
  Future<Map<int, String>> getNames(Iterable<int> ids);
  Future<List<Observer>> getAll();

  /// Observateurs par défaut des nouvelles visites (réglage de l'appareil,
  /// effacé à la déconnexion avec la base).
  Future<List<int>> getDefaultObservers();
  Future<void> setDefaultObservers(List<int> ids);
}
