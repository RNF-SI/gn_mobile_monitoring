import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';

abstract class GetModulePermissionsUseCase {
  /// Droits de l'utilisateur connecté sur un module (#257).
  Future<ModulePermissions> execute(int moduleId);
}
