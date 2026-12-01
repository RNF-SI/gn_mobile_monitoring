import 'package:gn_mobile_monitoring/domain/service/app_info_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// [AppInfoService] adossé au plugin `package_info_plus`.
class PackageInfoAppInfoService implements AppInfoService {
  const PackageInfoAppInfoService();

  @override
  Future<String> getVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  @override
  Future<String> getBuildNumber() async =>
      (await PackageInfo.fromPlatform()).buildNumber;
}
