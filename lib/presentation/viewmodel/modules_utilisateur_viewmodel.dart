import 'package:gn_mobile_monitoring/core/errors/exceptions/module_not_configured_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/core/errors/exceptions/version_incompatible_exception.dart';
import 'package:gn_mobile_monitoring/core/navigation/app_navigator_key.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_modules_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_token_from_local_storage_usecase.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info_list.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:gn_mobile_monitoring/presentation/state/state.dart'
    as custom_async_state;

final userModuleListeProvider =
    Provider<custom_async_state.State<ModuleInfoList>>((ref) {
  final userModuleListeState =
      ref.watch(userModuleListeViewModelStateNotifierProvider);

  return userModuleListeState.when(
    init: () => const custom_async_state.State.init(),
    success: (moduleInfoListe) {
      return custom_async_state.State.success(moduleInfoListe);
    },
    loading: () => const custom_async_state.State.loading(),
    error: (exception) => custom_async_state.State.error(exception),
  );
});

final userModuleListeViewModelStateNotifierProvider =
    StateNotifierProvider<UserModulesViewModel,
        custom_async_state.State<ModuleInfoList>>((ref) {
  return UserModulesViewModel(
    ref.watch(getModulesUseCaseProvider),
    ref.watch(downloadCompleteModuleUseCaseProvider),
    ref.watch(getTokenFromLocalStorageUseCaseProvider),
    const AsyncValue<ModuleInfoList>.data(ModuleInfoList(values: [])),
  );
});

class UserModulesViewModel
    extends StateNotifier<custom_async_state.State<ModuleInfoList>> {
  final GetModulesUseCase _getModulesUseCase;
  final DownloadCompleteModuleUseCase _downloadCompleteModuleUseCase;
  final GetTokenFromLocalStorageUseCase _getTokenFromLocalStorageUseCase;

  UserModulesViewModel(
    this._getModulesUseCase,
    this._downloadCompleteModuleUseCase,
    this._getTokenFromLocalStorageUseCase,
    AsyncValue<ModuleInfoList> userDispListe,
  ) : super(custom_async_state.State.loading()) {
    loadModules();
  }

  Future<bool> hasInternetConnection() async {
    // var connectivityResult = await Connectivity().checkConnectivity();
    // if (connectivityResult == ConnectivityResult.mobile ||
    //     connectivityResult == ConnectivityResult.wifi) {
    //   // We have a network connection, so we might have internet
    //   // Note: This does not guarantee internet access, further checking is needed for actual internet access
    //   return true;
    // }
    return true;
  }

  Future<void> loadModules() async {
    try {
      final modules = await _getModulesUseCase.execute();

      // Un rechargement pendant un téléchargement (tirer pour rafraîchir,
      // fin de synchro) garde la progression du module en cours : sinon la
      // carte repassait à « Télécharger » alors que le téléchargement
      // continuait, et un second appui en lançait un autre par-dessus.
      final inProgress = <int, ModuleInfo>{
        for (final info in state.data?.values ?? const <ModuleInfo>[])
          if (info.downloadStatus == ModuleDownloadStatus.moduleDownloading ||
              info.downloadStatus ==
                  ModuleDownloadStatus.moduleFetchingDownload ||
              info.downloadStatus == ModuleDownloadStatus.moduleRemoving)
            info.module.id: info,
      };

      // Fetch downloaded status for each module
      final moduleInfos = modules.map((module) {
        final current = inProgress[module.id];
        if (current != null) return current.copyWith(module: module);
        final downloaded = module.downloaded ?? false;
        return ModuleInfo(
          module: module,
          downloadStatus: downloaded
              ? ModuleDownloadStatus.moduleDownloaded
              : ModuleDownloadStatus.moduleNotDownloaded,
        );
      }).toList();

      // Trier les modules : téléchargés en premier, puis alphabétique sur
      // moduleLabel (avec fallback moduleCode) — issue #163.
      moduleInfos.sort((a, b) {
        final aDownloaded =
            a.downloadStatus == ModuleDownloadStatus.moduleDownloaded ? 0 : 1;
        final bDownloaded =
            b.downloadStatus == ModuleDownloadStatus.moduleDownloaded ? 0 : 1;
        final downloadCmp = aDownloaded.compareTo(bDownloaded);
        if (downloadCmp != 0) return downloadCmp;
        final aLabel = (a.module.moduleLabel ?? a.module.moduleCode ?? '')
            .toLowerCase();
        final bLabel = (b.module.moduleLabel ?? b.module.moduleCode ?? '')
            .toLowerCase();
        return aLabel.compareTo(bLabel);
      });

      state =
          custom_async_state.State.success(ModuleInfoList(values: moduleInfos));
    } catch (e) {
      state =
          custom_async_state.State.error(Exception("Failed to load modules: ${e.toString()}"));
    }
  }

  startDownloadModule(final ModuleInfo moduleInfo, BuildContext context) async {
    final moduleId = moduleInfo.module.id;
    bool isConnected = await hasInternetConnection();
    if (!isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Download failed: No internet connection."),
      ));
      return;
    }

    // Get the token
    final token = await _getTokenFromLocalStorageUseCase.execute();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Download failed: No authentication token."),
      ));
      return;
    }

    // Initially set the state to downloading
    var newModuleInfo = moduleInfo.copyWith(
        downloadStatus: ModuleDownloadStatus.moduleDownloading,
        downloadProgress: 0.0, // Explicitly set progress to 0 on start
        currentStep: "Préparation du téléchargement..."
        );
    state = custom_async_state.State.success(
        state.data!.updateModuleInfo(newModuleInfo));

    try {
      // Téléchargement complet du module (configuration, datasets, nomenclatures, sites et groupes de sites)
      await _downloadCompleteModuleUseCase.execute(
        moduleId, 
        token, 
        (double progress) {
          // Directly update state inside the callback to reflect real-time progress
          newModuleInfo = newModuleInfo.copyWith(downloadProgress: progress);
          state = custom_async_state.State.success(
              state.data!.updateModuleInfo(newModuleInfo));
        },
        (String step) {
          // Update current step information
          newModuleInfo = newModuleInfo.copyWith(currentStep: step);
          state = custom_async_state.State.success(
              state.data!.updateModuleInfo(newModuleInfo));
        }
      );

      // Once download is complete, update the state to reflect this
      newModuleInfo = newModuleInfo.copyWith(
          downloadStatus: ModuleDownloadStatus.moduleDownloaded,
          downloadProgress: 1.0, // Ensure progress is set to 100% when downloaded
          currentStep: "Téléchargement terminé!"
          );
      state = custom_async_state.State.success(
          state.data!.updateModuleInfo(newModuleInfo));
    } on VersionIncompatibleException catch (e) {
      // Remettre le module à l'état "non téléchargé"
      newModuleInfo = newModuleInfo.copyWith(
          downloadStatus: ModuleDownloadStatus.moduleNotDownloaded,
          downloadProgress: 0.0,
          currentStep: '');
      state = custom_async_state.State.success(
          state.data!.updateModuleInfo(newModuleInfo));

      // Afficher le dialogue d'erreur de version
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Version du serveur incompatible'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } on Exception catch (e) {
      _handleDownloadFailure(context, moduleInfo, newModuleInfo, e);
    } catch (e) {
      _handleDownloadFailure(context, moduleInfo, newModuleInfo, e);
    }
  }

  /// Remet le module en état "non téléchargé" (pour que l'utilisateur puisse
  /// retenter) et affiche l'erreur dans un dialog copiable (#168).
  /// La liste globale reste fonctionnelle — plus de State.error qui masquait
  /// l'écran entier.
  void _handleDownloadFailure(
    BuildContext context,
    ModuleInfo originalModuleInfo,
    ModuleInfo downloadingModuleInfo,
    Object error,
  ) {
    final revertedInfo = downloadingModuleInfo.copyWith(
      downloadStatus: ModuleDownloadStatus.moduleNotDownloaded,
      downloadProgress: 0.0,
      currentStep: '',
    );
    if (state.data != null) {
      state = custom_async_state.State.success(
          state.data!.updateModuleInfo(revertedInfo));
    }

    final moduleLabel = originalModuleInfo.module.moduleLabel ??
        originalModuleInfo.module.moduleCode ??
        'ce module';
    final message = error.toString();

    // Le context passé est souvent démonté au moment où on arrive ici (le
    // widget du bouton a été reconstruit par le setState précédent).
    // On utilise donc le Navigator racine de l'app pour un context stable.
    final rootContext = appRootNavigatorKey.currentContext;
    final dialogContextParent =
        (context.mounted) ? context : rootContext;

    if (dialogContextParent != null) {
      showDialog<void>(
        context: dialogContextParent,
        builder: (dialogContext) => AlertDialog(
          title: Text(error is ModuleNotConfiguredException
              ? 'Module non configuré'
              : 'Échec du téléchargement de $moduleLabel'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: SingleChildScrollView(
              child: SelectableText(
                message,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: message));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Erreur copiée dans le presse-papiers'),
                    ),
                  );
                }
              },
              child: const Text('Copier'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    }
  }

  stopDownloadModule(final ModuleInfo moduleInfo) async {
    if (moduleInfo.downloadStatus == ModuleDownloadStatus.moduleDownloading) {
      final newModuleInfo = moduleInfo.copyWith(
          downloadStatus: ModuleDownloadStatus.moduleNotDownloaded);
      state = custom_async_state.State.success(
          state.data!.updateModuleInfo(newModuleInfo));
    }
  }
}
