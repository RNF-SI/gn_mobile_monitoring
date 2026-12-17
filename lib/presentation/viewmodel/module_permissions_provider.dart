import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';

/// Droits de l'utilisateur connecté sur un module (#257).
///
/// Relu après chaque synchronisation (`cacheVersionProvider`), qui met les
/// droits à jour avec la liste des modules.
final modulePermissionsProvider =
    FutureProvider.family<ModulePermissions, int>((ref, moduleId) {
  ref.watch(cacheVersionProvider);
  return ref.read(getModulePermissionsUseCaseProvider).execute(moduleId);
});

/// Le bouton de création de [object] doit-il apparaître dans [moduleId] ?
///
/// Tant que les droits se chargent, ou s'ils n'ont jamais été reçus, le
/// bouton reste affiché (comportement d'avant #257) : le serveur tranchera à
/// l'envoi.
bool canCreateIn(WidgetRef ref, int? moduleId, PermissionObject object) {
  if (moduleId == null) return true;
  final permissions = ref.watch(modulePermissionsProvider(moduleId)).valueOrNull;
  return permissions?.canCreate(object) ?? true;
}

/// Comme [canCreateIn] sans s'abonner : pour les feuilles et dialogues
/// construits hors du `build` du widget qui détient [ref].
bool canCreateCached(WidgetRef ref, int? moduleId, PermissionObject object) {
  if (moduleId == null) return true;
  final permissions = ref.read(modulePermissionsProvider(moduleId)).valueOrNull;
  return permissions?.canCreate(object) ?? true;
}

/// Lecture ponctuelle (hors `build`), par exemple avant de proposer
/// d'enchaîner sur la création d'un objet enfant.
Future<bool> canCreateNow(WidgetRef ref, int? moduleId, PermissionObject object) async {
  if (moduleId == null) return true;
  try {
    final permissions = await ref.read(modulePermissionsProvider(moduleId).future);
    return permissions.canCreate(object);
  } catch (_) {
    return true;
  }
}
