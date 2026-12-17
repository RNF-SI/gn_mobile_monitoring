import 'package:gn_mobile_monitoring/core/errors/app_logger.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observers_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/observers_database.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';

class ObserversRepositoryImpl implements ObserversRepository {
  final ObserversApi _api;
  final ObserversDatabase _database;

  ObserversRepositoryImpl(this._api, this._database);

  @override
  Future<int> syncLists(String token, Set<String> listPaths) async {
    var updated = 0;
    for (final path in listPaths) {
      try {
        await _database.replaceList(path, await _api.fetchList(token, path));
        updated++;
      } catch (e) {
        AppLogger().w('Liste d\'observateurs $path non mise à jour : $e',
            tag: 'sync');
      }
    }
    return updated;
  }

  @override
  Future<List<Observer>> getList(String listPath) =>
      _database.getList(listPath);

  @override
  Future<Map<int, String>> getNames(Iterable<int> ids) =>
      _database.getNames(ids);

  @override
  Future<List<Observer>> getAll() => _database.getAll();

  @override
  Future<List<int>> getDefaultObservers() => _database.getDefaultObservers();

  @override
  Future<void> setDefaultObservers(List<int> ids) =>
      _database.setDefaultObservers(ids);
}
