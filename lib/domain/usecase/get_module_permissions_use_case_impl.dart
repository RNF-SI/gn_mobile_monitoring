import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/domain/repository/modules_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_permissions_use_case.dart';

class GetModulePermissionsUseCaseImpl implements GetModulePermissionsUseCase {
  final ModulesRepository _modulesRepository;

  GetModulePermissionsUseCaseImpl(this._modulesRepository);

  @override
  Future<ModulePermissions> execute(int moduleId) =>
      _modulesRepository.getModulePermissions(moduleId);
}
