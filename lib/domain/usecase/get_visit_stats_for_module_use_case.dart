import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';

/// Dernière visite et nombre de visites par site d'un module (clé =
/// idBaseSite), calculés sur l'appareil : inclut les saisies hors ligne.
abstract class GetVisitStatsForModuleUseCase {
  Future<Map<int, SiteVisitStats>> execute(int moduleId);
}
