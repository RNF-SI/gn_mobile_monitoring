import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/core/errors/exceptions/version_incompatible_exception.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/utils/version_utils.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info_list.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:gn_mobile_monitoring/presentation/state/state.dart'
    as custom_async_state;
import 'package:gn_mobile_monitoring/presentation/viewmodel/modules_utilisateur_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

class MockBuildContext extends Mock implements BuildContext {}

void main() {
  // Nécessaire car _handleDownloadFailure accède à appRootNavigatorKey.currentContext
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late MockGetModulesUseCase mockGetModulesUseCase;
  late MockDownloadCompleteModuleUseCase mockDownloadCompleteModuleUseCase;
  late MockGetTokenFromLocalStorageUseCase mockGetTokenFromLocalStorageUseCase;
  late MockBuildContext mockContext;

  setUp(() {
    mockGetModulesUseCase = MockGetModulesUseCase();
    mockDownloadCompleteModuleUseCase = MockDownloadCompleteModuleUseCase();
    mockGetTokenFromLocalStorageUseCase = MockGetTokenFromLocalStorageUseCase();
    mockContext = MockBuildContext();
    when(() => mockContext.mounted).thenReturn(false);

    container = ProviderContainer(
      overrides: [
        // Override the providers with mocks
        getModulesUseCaseProvider.overrideWithValue(mockGetModulesUseCase),
        downloadCompleteModuleUseCaseProvider
            .overrideWithValue(mockDownloadCompleteModuleUseCase),
        getTokenFromLocalStorageUseCaseProvider
            .overrideWithValue(mockGetTokenFromLocalStorageUseCase),
      ],
    );

    // Register fallback values for callback functions
    registerFallbackValue((double progress) {});
  });

  tearDown(() {
    container.dispose();
  });

  test(
      'UserModulesViewModel should initialize with init state and trigger loading',
      () {
    // Arrange
    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => []); // Retourne une liste vide de modules

    // Act - Créez un nouveau ViewModel (cela va déclencher loadModules)
    final userModulesViewModel = UserModulesViewModel(
      mockGetModulesUseCase,
      mockDownloadCompleteModuleUseCase,
      mockGetTokenFromLocalStorageUseCase,
      const AsyncValue<ModuleInfoList>.data(ModuleInfoList(values: [])),
    );

    // Verifiez que loadModules a été appelé
    verify(() => mockGetModulesUseCase.execute()).called(1);
  });

  test('loadModules should update state to success when modules are loaded',
      () async {
    // Arrange
    final mockModules = [
      const Module(
        id: 1,
        moduleCode: 'code1',
        moduleLabel: 'Module 1',
        moduleDesc: 'Description 1',
        modulePath: 'path/to/module1',
        activeFrontend: true,
        moduleTarget: 'target1',
        modulePicto: 'picto1',
        moduleDocUrl: 'doc/url1',
        moduleGroup: 'group1',
        downloaded: true,
      ),
      const Module(
        id: 2,
        moduleCode: 'code2',
        moduleLabel: 'Module 2',
        moduleDesc: 'Description 2',
        modulePath: 'path/to/module2',
        activeFrontend: true,
        moduleTarget: 'target2',
        modulePicto: 'picto2',
        moduleDocUrl: 'doc/url2',
        moduleGroup: 'group2',
        downloaded: false,
      ),
    ];

    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => mockModules);

    // Act
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);
    await userModulesViewModel.loadModules();

    // Assert
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    expect(state, isA<custom_async_state.State<ModuleInfoList>>());

    final moduleInfoList = state.data!;
    expect(moduleInfoList.values.length, equals(2));

    // Premier module (téléchargé)
    expect(moduleInfoList.values[0].module.id, equals(1));
    expect(moduleInfoList.values[0].downloadStatus,
        equals(ModuleDownloadStatus.moduleDownloaded));

    // Deuxième module (non téléchargé)
    expect(moduleInfoList.values[1].module.id, equals(2));
    expect(moduleInfoList.values[1].downloadStatus,
        equals(ModuleDownloadStatus.moduleNotDownloaded));
  });

  test('loadModules should handle errors gracefully', () async {
    // Arrange
    when(() => mockGetModulesUseCase.execute())
        .thenThrow(Exception('Failed to load modules'));

    // Act
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);
    await userModulesViewModel.loadModules();

    // Assert
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    expect(state, isA<custom_async_state.State<ModuleInfoList>>());
    expect(state.data, isNull);
    expect(state.toString(), contains('Failed to load modules'));
  });

  test(
      'startDownloadModule should update module state during and after download',
      () async {
    // Arrange
    final mockModule = const Module(
      id: 1,
      moduleCode: 'code1',
      moduleLabel: 'Module 1',
      moduleDesc: 'Description 1',
      modulePath: 'path/to/module1',
      activeFrontend: true,
      moduleTarget: 'target1',
      modulePicto: 'picto1',
      moduleDocUrl: 'doc/url1',
      moduleGroup: 'group1',
      downloaded: false,
    );

    final moduleInfo = ModuleInfo(
      module: mockModule,
      downloadStatus: ModuleDownloadStatus.moduleNotDownloaded,
    );

    final moduleInfoList = ModuleInfoList(values: [moduleInfo]);

    // Set initial state
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);

    // Mock initial state with our module
    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => [mockModule]);
    await userModulesViewModel.loadModules();

    // Mock token retrieval
    when(() => mockGetTokenFromLocalStorageUseCase.execute())
        .thenAnswer((_) async => 'test-token');

    // Mock download usecase - handle 4 parameters (moduleId, token, progressCallback, stepCallback)
    when(() => mockDownloadCompleteModuleUseCase.execute(any(), any(), any(), any()))
        .thenAnswer((invocation) async {
      final progressCallback =
          invocation.positionalArguments[2] as Function(double);
      final stepCallback =
          invocation.positionalArguments[3] as Function(String)?;
      
      // Simulate progress updates
      stepCallback?.call("Préparation du téléchargement...");
      progressCallback(0.3);
      stepCallback?.call("Téléchargement des données...");
      progressCallback(0.7);
      stepCallback?.call("Finalisation...");
      progressCallback(1.0);
      stepCallback?.call("Téléchargement terminé!");
    });

    // Act
    await userModulesViewModel.startDownloadModule(moduleInfo, mockContext);

    // Assert
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    expect(state, isA<custom_async_state.State<ModuleInfoList>>());

    final updatedModuleInfo = state.data!.values[0];
    expect(updatedModuleInfo.downloadStatus,
        equals(ModuleDownloadStatus.moduleDownloaded));
    expect(updatedModuleInfo.downloadProgress, equals(1.0));
  });

  test(
      'startDownloadModule : sur erreur, le module revient à moduleNotDownloaded '
      'sans faire passer la liste en State.error (#168)', () async {
    // Arrange
    final mockModule = const Module(
      id: 1,
      moduleCode: 'code1',
      moduleLabel: 'Module 1',
      moduleDesc: 'Description 1',
      modulePath: 'path/to/module1',
      activeFrontend: true,
      moduleTarget: 'target1',
      modulePicto: 'picto1',
      moduleDocUrl: 'doc/url1',
      moduleGroup: 'group1',
      downloaded: false,
    );

    final moduleInfo = ModuleInfo(
      module: mockModule,
      downloadStatus: ModuleDownloadStatus.moduleNotDownloaded,
    );

    // Set initial state
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);

    // Mock initial state with our module
    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => [mockModule]);
    await userModulesViewModel.loadModules();

    // Mock token retrieval
    when(() => mockGetTokenFromLocalStorageUseCase.execute())
        .thenAnswer((_) async => 'test-token');

    // Mock download usecase to throw error
    when(() =>
            mockDownloadCompleteModuleUseCase.execute(any(), any(), any(), any()))
        .thenThrow(Exception('Download failed'));

    // Act
    await userModulesViewModel.startDownloadModule(moduleInfo, mockContext);

    // Assert
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    // Avant le fix #168, state passait en error et state.data était null →
    // la liste entière disparaissait. Maintenant, la liste reste visible.
    expect(state.data, isNotNull,
        reason: 'La liste des modules ne doit pas disparaître sur erreur');
    final refreshed = state.data!.values.firstWhere((m) => m.module.id == 1);
    expect(refreshed.downloadStatus, ModuleDownloadStatus.moduleNotDownloaded,
        reason:
            'Le module en échec doit repasser à moduleNotDownloaded pour retry');
    expect(refreshed.downloadProgress, 0.0);
  });

  test(
      'startDownloadModule should reset module state on VersionIncompatibleException',
      () async {
    // Arrange
    final mockModule = const Module(
      id: 1,
      moduleCode: 'code1',
      moduleLabel: 'Module 1',
      moduleDesc: 'Description 1',
      modulePath: 'path/to/module1',
      activeFrontend: true,
      moduleTarget: 'target1',
      modulePicto: 'picto1',
      moduleDocUrl: 'doc/url1',
      moduleGroup: 'group1',
      downloaded: false,
    );

    final moduleInfo = ModuleInfo(
      module: mockModule,
      downloadStatus: ModuleDownloadStatus.moduleNotDownloaded,
    );

    // Set initial state
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);

    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => [mockModule]);
    await userModulesViewModel.loadModules();

    // Mock token retrieval
    when(() => mockGetTokenFromLocalStorageUseCase.execute())
        .thenAnswer((_) async => 'test-token');

    // Mock download usecase to throw VersionIncompatibleException
    when(() =>
            mockDownloadCompleteModuleUseCase.execute(any(), any(), any(), any()))
        .thenThrow(VersionIncompatibleException(
      detectedVersion: '1.1.0',
      requiredVersion: const MonitoringVersion(1, 2, 0),
      serverUrl: 'https://test.geonature.fr',
    ));

    // Act
    await userModulesViewModel.startDownloadModule(moduleInfo, mockContext);

    // Assert - le module doit revenir à l'état "non téléchargé" (pas d'erreur globale)
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    expect(state.data, isNotNull,
        reason:
            'Le state ne doit pas être en erreur, le module doit juste être reset');

    final updatedModuleInfo = state.data!.values[0];
    expect(updatedModuleInfo.downloadStatus,
        equals(ModuleDownloadStatus.moduleNotDownloaded));
    expect(updatedModuleInfo.downloadProgress, equals(0.0));
    expect(updatedModuleInfo.currentStep, equals(''));
  });

  test('stopDownloadModule should update module state correctly', () async {
    // Arrange
    final mockModule = const Module(
      id: 1,
      moduleCode: 'code1',
      moduleLabel: 'Module 1',
      moduleDesc: 'Description 1',
      modulePath: 'path/to/module1',
      activeFrontend: true,
      moduleTarget: 'target1',
      modulePicto: 'picto1',
      moduleDocUrl: 'doc/url1',
      moduleGroup: 'group1',
      downloaded: false,
    );

    final moduleInfo = ModuleInfo(
      module: mockModule,
      downloadStatus: ModuleDownloadStatus.moduleDownloading,
      downloadProgress: 0.5,
    );

    // Set initial state
    final userModulesViewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);

    // Mock initial state with our module
    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => [mockModule]);
    await userModulesViewModel.loadModules();

    // Act
    await userModulesViewModel.stopDownloadModule(moduleInfo);

    // Assert
    final state = container.read(userModuleListeViewModelStateNotifierProvider);
    expect(state, isA<custom_async_state.State<ModuleInfoList>>());

    final updatedModuleInfo = state.data!.values[0];
    expect(updatedModuleInfo.downloadStatus,
        equals(ModuleDownloadStatus.moduleNotDownloaded));
  });
  test('rechargement de la liste pendant un téléchargement (#243)', () async {
    const module = Module(id: 1, moduleCode: 'POPAmphibien', downloaded: false);
    final viewModel =
        container.read(userModuleListeViewModelStateNotifierProvider.notifier);
    when(() => mockGetModulesUseCase.execute())
        .thenAnswer((_) async => [module]);
    await viewModel.loadModules();
    when(() => mockGetTokenFromLocalStorageUseCase.execute())
        .thenAnswer((_) async => 'jeton');
    final download = Completer<void>();
    when(() => mockDownloadCompleteModuleUseCase.execute(
        any(), any(), any(), any())).thenAnswer((_) => download.future);

    final started = viewModel.startDownloadModule(
        const ModuleInfo(
            module: module,
            downloadStatus: ModuleDownloadStatus.moduleNotDownloaded),
        mockContext);
    await Future<void>.delayed(Duration.zero);

    // Tirer pour rafraîchir : la base relit le module (champ modifié).
    when(() => mockGetModulesUseCase.execute()).thenAnswer(
        (_) async => [module.copyWith(moduleLabel: 'POP Amphibien')]);
    await viewModel.loadModules();
    ModuleInfo current() => container
        .read(userModuleListeViewModelStateNotifierProvider)
        .data!
        .values
        .single;
    expect(current().downloadStatus, ModuleDownloadStatus.moduleDownloading,
        reason: 'la progression reste affichée');
    expect(current().module.moduleLabel, 'POP Amphibien');

    download.complete();
    await started;
    expect(current().downloadStatus, ModuleDownloadStatus.moduleDownloaded,
        reason: 'la fin du téléchargement s\'applique au module relu');
  });
}
