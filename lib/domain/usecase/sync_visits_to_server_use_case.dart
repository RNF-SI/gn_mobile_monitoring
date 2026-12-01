import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';

/// Use case pour téléverser les visites locales d'un module, avec leurs
/// observations et détails d'observation
abstract class SyncVisitsToServerUseCase {
  /// [token] Jeton d'authentification
  /// [moduleCode] Code du module dont on envoie les visites
  ///
  /// Retourne un [SyncResult] avec les statistiques de synchronisation
  Future<SyncResult> execute(String token, String moduleCode);
}
