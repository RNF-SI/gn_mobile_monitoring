import 'package:gn_mobile_monitoring/domain/model/mobile_app_version.dart';
import 'package:gn_mobile_monitoring/domain/repository/app_update_repository.dart';
import 'package:gn_mobile_monitoring/domain/service/app_info_service.dart';
import 'package:gn_mobile_monitoring/domain/usecase/check_app_update_use_case.dart';

class CheckAppUpdateUseCaseImpl implements CheckAppUpdateUseCase {
  final AppUpdateRepository _repository;
  final AppInfoService _appInfoService;

  CheckAppUpdateUseCaseImpl(this._repository, this._appInfoService);

  @override
  Future<MobileAppVersion?> execute(String token) async {
    final remoteApp = await _repository.fetchRemoteAppVersion(token);
    if (remoteApp == null) return null;

    // Pas d'APK disponible au téléchargement
    if (remoteApp.urlApk == null || remoteApp.urlApk!.isEmpty) return null;

    // Comparer les numéros de build (versionCode Android)
    final localBuildNumber = await _appInfoService.getBuildNumber();
    final localCode = int.tryParse(localBuildNumber) ?? 0;
    final remoteCode = int.tryParse(remoteApp.versionCode) ?? 0;

    if (remoteCode > localCode) {
      return remoteApp;
    }

    return null;
  }
}
