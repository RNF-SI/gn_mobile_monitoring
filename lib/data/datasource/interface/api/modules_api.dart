import 'package:gn_mobile_monitoring/data/entity/module_complement_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/module_entity.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';

abstract class ModulesApi {
  Future<(List<ModuleEntity>, List<ModuleComplementEntity>)> getModules(
      String token);

  /// Droits de l'utilisateur par module et objet de permission, lus là où
  /// le module web les lit (`/gn_commons/modules`). Un module absent de la
  /// réponse n'est ouvert à aucune action.
  Future<Map<int, Map<PermissionObject, PermissionScopes>>>
      getModulePermissions(String token);
}
