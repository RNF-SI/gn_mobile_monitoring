import 'package:drift/drift.dart';

/// Droits de l'utilisateur connecté sur un module, par objet de permission
/// (`MONITORINGS_GRP_SITES`, `MONITORINGS_SITES`, `MONITORINGS_VISITES`),
/// recopiés de `/gn_commons/modules` à chaque synchronisation des modules.
/// La base est vidée à la déconnexion : ces droits sont ceux du compte en
/// cours.
@DataClassName('TModulePermission')
class TModulePermissions extends Table {
  IntColumn get idModule => integer()();
  TextColumn get codeObject => text()();
  IntColumn get scopeCreate => integer().withDefault(const Constant(0))();
  IntColumn get scopeRead => integer().withDefault(const Constant(0))();
  IntColumn get scopeUpdate => integer().withDefault(const Constant(0))();
  IntColumn get scopeDelete => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {idModule, codeObject};
}
