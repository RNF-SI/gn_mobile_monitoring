import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/service/app_info_service.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_app_version_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockAppInfoService extends Mock implements AppInfoService {}

void main() {
  late MockAppInfoService appInfo;

  setUp(() {
    appInfo = MockAppInfoService();
  });

  test('renvoie la version installée', () async {
    when(() => appInfo.getVersion()).thenAnswer((_) async => '1.2.0');

    expect(await GetAppVersionUseCaseImpl(appInfo).execute(), '1.2.0');
  });

  test('version indisponible (plugin absent) : null', () async {
    when(() => appInfo.getVersion()).thenThrow(Exception('MissingPlugin'));

    expect(await GetAppVersionUseCaseImpl(appInfo).execute(), isNull);
  });
}
