import 'package:gn_mobile_monitoring/domain/service/app_info_service.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_app_version_use_case.dart';

class GetAppVersionUseCaseImpl implements GetAppVersionUseCase {
  final AppInfoService _appInfoService;

  const GetAppVersionUseCaseImpl(this._appInfoService);

  @override
  Future<String?> execute() async {
    try {
      return await _appInfoService.getVersion();
    } catch (_) {
      // Plugin indisponible (ex. tests sans plateforme) : rien à afficher
      return null;
    }
  }
}
