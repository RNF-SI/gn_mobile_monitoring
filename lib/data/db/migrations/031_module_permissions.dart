import 'package:drift/drift.dart';

import '../database.dart';

/// Table des droits de l'utilisateur par module et objet de permission (#257).
Future<void> migration31(Migrator m, AppDatabase db) async {
  print("Executing migration31: t_module_permissions");
  await m.createTable(db.tModulePermissions);
}
