import 'package:gn_mobile_monitoring/data/datasource/implementation/database/db.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/observers_database.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

class ObserversDatabaseImpl implements ObserversDatabase {
  Future<AppDatabase> get _database async => await DB.instance.database;

  @override
  Future<void> replaceList(String listPath, List<Observer> observers) async =>
      (await _database).observersDao.replaceList(listPath, observers);

  @override
  Future<List<Observer>> getList(String listPath) async =>
      (await _database).observersDao.getList(listPath);

  @override
  Future<Map<int, String>> getNames(Iterable<int> ids) async =>
      (await _database).observersDao.getNames(ids);
}
