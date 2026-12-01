import 'package:gn_mobile_monitoring/domain/repository/app_update_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/install_app_update_use_case.dart';

class InstallAppUpdateUseCaseImpl implements InstallAppUpdateUseCase {
  final AppUpdateRepository _repository;

  InstallAppUpdateUseCaseImpl(this._repository);

  @override
  Future<void> execute(String apkPath) => _repository.installApk(apkPath);
}
