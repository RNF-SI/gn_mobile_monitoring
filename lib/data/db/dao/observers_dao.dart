import 'package:drift/drift.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/db/tables/t_observers.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

part 'observers_dao.g.dart';

@DriftAccessor(tables: [TObservers])
class ObserversDao extends DatabaseAccessor<AppDatabase>
    with _$ObserversDaoMixin {
  ObserversDao(super.db);

  /// Remplace le contenu d'une liste par la version du serveur.
  Future<void> replaceList(String listPath, List<Observer> observers) =>
      transaction(() async {
        await (delete(tObservers)..where((t) => t.listPath.equals(listPath)))
            .go();
        await batch((b) => b.insertAll(
              tObservers,
              [
                for (final o in observers)
                  TObserversCompanion.insert(
                      listPath: listPath, idRole: o.idRole, name: o.name),
              ],
              mode: InsertMode.insertOrReplace,
            ));
      });

  Future<List<Observer>> getList(String listPath) async {
    final rows = await (select(tObservers)
          ..where((t) => t.listPath.equals(listPath))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return [for (final r in rows) Observer(idRole: r.idRole, name: r.name)];
  }

  /// Toutes les personnes des listes téléchargées, une fois chacune, par nom.
  Future<List<Observer>> getAll() async {
    final rows = await (select(tObservers)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    final seen = <int>{};
    return [
      for (final r in rows)
        if (seen.add(r.idRole)) Observer(idRole: r.idRole, name: r.name),
    ];
  }

  /// Noms connus des personnes [ids], toutes listes confondues.
  Future<Map<int, String>> getNames(Iterable<int> ids) async {
    final wanted = ids.toSet();
    if (wanted.isEmpty) return {};
    final rows = await (select(tObservers)
          ..where((t) => t.idRole.isIn(wanted)))
        .get();
    return {for (final r in rows) r.idRole: r.name};
  }
}
