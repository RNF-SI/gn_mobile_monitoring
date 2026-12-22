import 'package:drift/drift.dart';

import '../database.dart';

/// Listes d'observateurs téléchargées (#230).
Future<void> migration32(Migrator m, AppDatabase db) async {
  print("Executing migration32: t_observers");
  await m.createTable(db.tObservers);
}
