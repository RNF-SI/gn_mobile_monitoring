import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// La liste des modules de l'accueil ne porte pas les sites ni les groupes :
/// les lire pour chaque affichage de l'accueil figeait l'écran sur un gros
/// protocole (24 000 sites, #243). Les écrans qui en ont besoin (ouverture
/// d'un site depuis une erreur de synchro ou un conflit) lisent ici le
/// module complet, comme le fait l'ouverture normale d'un module.
Future<ModuleInfo> withSitesAndGroups(WidgetRef ref, ModuleInfo info) async {
  final module =
      await ref.read(getCompleteModuleUseCaseProvider).execute(info.module.id);
  return info.copyWith(module: module);
}

/// Modules téléchargés de [infos], avec leurs sites et groupes (les autres
/// n'en ont pas en base).
Future<List<ModuleInfo>> downloadedWithSitesAndGroups(
    WidgetRef ref, Iterable<ModuleInfo> infos) async {
  return [
    for (final info in infos)
      if (info.module.downloaded == true ||
          info.downloadStatus == ModuleDownloadStatus.moduleDownloaded)
        await withSitesAndGroups(ref, info),
  ];
}
