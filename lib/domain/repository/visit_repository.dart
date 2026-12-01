import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/model/visit_complement.dart';

/// Accès aux visites stockées sur l'appareil.
///
/// Le contrat ne manipule que des modèles du domaine : les entités et
/// mappers de la couche data (tables Drift, `BaseVisitEntity`…) restent
/// dans son implémentation.
abstract class VisitRepository {
  /// Get all visits
  Future<List<BaseVisit>> getAllVisits();

  /// Get all visits for a specific module
  Future<List<BaseVisit>> getVisitsByModuleCode(String moduleCode);

  /// Get all visits for a specific site and module, with their complement
  /// data
  Future<List<BaseVisit>> getVisitsBySiteIdAndModuleId(
      int siteId, int moduleId);

  /// Get a specific visit by ID (with its observers, without complement data)
  Future<BaseVisit> getVisitById(int id);

  /// Get a visit with complete details (observers and complement data)
  Future<BaseVisit> getVisitWithFullDetails(int id);

  /// Create a new visit, with its observers and complement data.
  /// `serverVisitId` is ignored: a visit created on the device is not on the
  /// server yet.
  /// Returns the ID of the created visit
  Future<int> createVisit(BaseVisit visit);

  /// Update an existing visit, with its observers and complement data.
  /// `serverVisitId` is ignored: only [updateVisitServerId] sets it.
  /// Returns true if the update was successful
  Future<bool> updateVisit(BaseVisit visit);

  /// Delete a visit and its complement if it exists
  /// Returns true if the deletion was successful
  Future<bool> deleteVisit(int id);

  /// Get visit complement data as raw JSON string
  /// Returns null if no complement exists
  Future<String?> getVisitComplementData(int visitId);

  /// Get the visit complement
  /// Returns null if no complement exists
  Future<VisitComplement?> getVisitComplement(int visitId);

  /// Save visit complement data as raw JSON string
  /// Creates new or updates existing complement
  Future<void> saveVisitComplementData(int visitId, String data);

  /// Save the visit complement
  /// Creates new or updates existing complement
  Future<void> saveVisitComplement(VisitComplement complement);

  /// Delete visit complement data
  Future<void> deleteVisitComplementData(int visitId);

  /// IDs (id_role) of the observers of a visit
  Future<List<int>> getVisitObservers(int visitId);

  /// Save observers for a visit (replaces all existing observers)
  Future<void> saveVisitObservers(int visitId, List<int> observerIds);

  /// Add a single observer to a visit
  Future<int> addVisitObserver(int visitId, int observerId);

  /// Remove all observers from a visit
  Future<void> clearVisitObservers(int visitId);

  /// Update visit with server ID for sync tracking
  /// Used when a visit is successfully created on server but observations fail
  Future<void> updateVisitServerId(int localVisitId, int serverId);

  /// IDs of the modules having at least one local visit not uploaded yet
  Future<Set<int>> getModuleIdsWithUnsyncedVisits();

  /// IDs of the sites of a module having visits not uploaded yet
  Future<Set<int>> getSiteIdsWithUnsyncedVisitsForModule(int moduleId);

  /// IDs of the site groups of a module holding at least one site with a
  /// visit not uploaded yet
  Future<Set<int>> getSiteGroupIdsWithUnsyncedVisitsForModule(int moduleId);

  /// Last visit and visit count per site (key = idBaseSite) for a module,
  /// computed from the local cache (includes offline entries)
  Future<Map<int, SiteVisitStats>> getVisitStatsForModule(int moduleId);

  /// Number of observations per visit (key = idBaseVisit) for a module
  Future<Map<int, int>> getObservationCountByVisitForModule(int moduleId);
}
