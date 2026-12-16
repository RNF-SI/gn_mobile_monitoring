import 'package:drift/drift.dart';

/// Listes d'observateurs GeoNature téléchargées (#230), par chemin d'API
/// (`users/menu/<id>`, `users/menu_from_code/<code>`).
@DataClassName('TObserver')
class TObservers extends Table {
  TextColumn get listPath => text()();
  IntColumn get idRole => integer()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {listPath, idRole};
}
