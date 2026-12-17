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

  @override
  Future<List<Observer>> getAll() async =>
      (await _database).observersDao.getAll();

  static const _defaultObserversKey = 'default_observers';

  @override
  Future<List<int>> getDefaultObservers() async {
    final raw =
        await (await _database).appMetadataDao.getValue(_defaultObserversKey);
    return decodeIds(raw);
  }

  @override
  Future<void> setDefaultObservers(List<int> ids) async {
    final dao = (await _database).appMetadataDao;
    if (ids.isEmpty) {
      await dao.deleteValue(_defaultObserversKey);
    } else {
      await dao.setValue(_defaultObserversKey, ids.toSet().join(','));
    }
  }

  /// `"3,5"` → `[3, 5]` ; valeur absente ou illisible → liste vide.
  static List<int> decodeIds(String? raw) => [
        for (final part in (raw ?? '').split(','))
          if (int.tryParse(part.trim()) != null) int.parse(part.trim()),
      ];
}
