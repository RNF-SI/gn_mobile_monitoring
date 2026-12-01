import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';

/// Use case pour téléverser les groupes de sites créés sur l'appareil. À
/// lancer AVANT l'envoi des sites, qui référencent leur groupe.
abstract class SyncSiteGroupsToServerUseCase {
  /// [token] Jeton d'authentification
  /// [moduleCode] Code du module dont on envoie les groupes
  ///
  /// Retourne un [SyncResult] avec les statistiques de synchronisation
  Future<SyncResult> execute(String token, String moduleCode);
}
