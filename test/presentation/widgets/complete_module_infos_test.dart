import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/complete_module_infos.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCompleteModule extends Mock implements GetCompleteModuleUseCase {}

/// Les modules de l'accueil n'ont pas leurs sites (#243) : la navigation
/// depuis une erreur ou un conflit relit le module complet.
void main() {
  testWidgets('modules téléchargés relus avec leurs sites', (tester) async {
    final getComplete = _MockGetCompleteModule();
    when(() => getComplete.execute(1)).thenAnswer((_) async => const Module(
        id: 1,
        moduleCode: 'POPAmphibien',
        downloaded: true,
        sites: [BaseSite(idBaseSite: 10, baseSiteName: 'Mare')]));

    late WidgetRef widgetRef;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        getCompleteModuleUseCaseProvider.overrideWithValue(getComplete),
      ],
      child: Consumer(builder: (context, ref, _) {
        widgetRef = ref;
        return const SizedBox();
      }),
    ));

    const listed = [
      ModuleInfo(
          module: Module(id: 1, moduleCode: 'POPAmphibien', downloaded: true),
          downloadStatus: ModuleDownloadStatus.moduleDownloaded),
      ModuleInfo(
          module: Module(id: 2, moduleCode: 'stom', downloaded: false),
          downloadStatus: ModuleDownloadStatus.moduleNotDownloaded),
    ];
    final complete = await downloadedWithSitesAndGroups(widgetRef, listed);

    expect(complete, hasLength(1), reason: 'module non téléchargé ignoré');
    expect(complete.single.module.sites?.single.baseSiteName, 'Mare');
    expect(complete.single.downloadStatus,
        ModuleDownloadStatus.moduleDownloaded);
    verifyNever(() => getComplete.execute(2));
  });
}
