import 'package:gn_mobile_monitoring/domain/model/observer.dart';

abstract class ObserversDatabase {
  Future<void> replaceList(String listPath, List<Observer> observers);
  Future<List<Observer>> getList(String listPath);
  Future<Map<int, String>> getNames(Iterable<int> ids);
}
