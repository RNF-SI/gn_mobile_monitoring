import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/data/entity/base_site_entity.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/site_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sites_group_module.dart';

abstract class SitesDatabase {
  /// Methods for handling `TBaseSites`.
  Future<void> clearSites();
  Future<void> insertSites(List<BaseSite> sites);
  Future<void> updateSite(BaseSite site);
  /// Met à jour plusieurs sites en une seule transaction.
  Future<void> updateSites(List<BaseSite> sites);
  Future<void> deleteSite(int siteId);
  Future<List<BaseSite>> getAllSites();

  /// Methods for handling `TSiteComplements`.
  Future<void> clearSiteComplements();
  Future<void> insertSiteComplements(List<SiteComplement> complements);
  Future<void> deleteSiteComplement(int siteId);
  Future<List<SiteComplement>> getAllSiteComplements();
  Future<List<SiteComplement>> getSiteComplementsByModuleId(int moduleId);
  
  Future<bool> siteHasOtherModuleReferences(int siteId, int excludeModuleId);
  Future<bool> siteGroupHasOtherModuleReferences(int siteGroupId, int excludeModuleId);
  Future<void> deleteSiteCompletely(int siteId);

  /// Methods for handling `TSitesGroups`.
  Future<void> clearSiteGroups();
  Future<void> insertSiteGroups(List<SiteGroup> siteGroups);
  Future<void> updateSiteGroup(SiteGroup siteGroup);
  Future<void> deleteSiteGroup(int siteGroupId);
  Future<List<SiteGroup>> getAllSiteGroups();

  Future<List<BaseSite>> getSitesForModule(int moduleId);
  Future<List<SiteGroup>> getSiteGroupsForModule(int moduleId);

  /// Methods for handling CorSitesGroupModules
  Future<void> clearAllSiteGroupModules();
  Future<void> insertSiteGroupModule(SitesGroupModule siteGroupModule);
  Future<void> insertSiteGroupModules(List<SitesGroupModule> modules);
  Future<void> deleteSiteGroupModule(int siteGroupId, int moduleId);
  Future<List<SitesGroupModule>> getAllSiteGroupModules();
  Future<List<SiteGroup>> getSiteGroupsByModuleId(int moduleId);

  /// IDs des modules ayant des sites ou groupes créés localement et pas
  /// encore téléversés.
  Future<Set<int>> getModuleIdsWithUnsyncedSitesOrGroups();
  Future<List<SitesGroupModule>> getSiteGroupModulesBySiteGroupId(int siteGroupId);

  /// Methods for handling CorSitesModules
  Future<void> clearAllSiteModules();
  Future<void> insertSiteModules(List<SiteModule> modules);
  Future<void> deleteSiteModule(int siteId, int moduleId);
  Future<List<SiteModule>> getAllSiteModules();
  Future<List<BaseSite>> getSitesByModuleId(int moduleId);

  /// Sites d'un module sans groupe parent (issue #157)
  Future<List<BaseSite>> getOrphanSitesByModuleId(int moduleId);

  Future<List<SiteModule>> getSiteModulesBySiteId(int siteId);
  
  /// Get sites by site group
  Future<List<BaseSite>> getSitesBySiteGroup(int siteGroupId);

  /// Get sites by site group, filtered on a specific module via cor_site_module
  Future<List<BaseSite>> getSitesBySiteGroupAndModule(
      int siteGroupId, int moduleId);
  
  /// Insert a single site and return its ID
  Future<int> insertSite(BaseSite site);
  
  /// Insert a single site group
  Future<int> insertSiteGroup(SiteGroup siteGroup);
  
  /// Get site modules by module ID
  Future<List<SiteModule>> getSiteModulesByModuleId(int moduleId);
  
  /// Insert a single site-module relationship
  Future<void> insertSiteModule(SiteModule siteModule);
  
  /// Get a site by its ID
  Future<BaseSiteEntity?> getSiteEntityById(int siteId);

  /// Get a site by its ID
  Future<BaseSite?> getSiteById(int siteId);

  /// Get a site group by its ID
  Future<SiteGroup?> getSiteGroupById(int siteGroupId);

  /// Update server site ID after successful sync
  Future<void> updateSiteServerId(int localSiteId, int serverSiteId);

  /// Update server site group ID after successful sync
  Future<void> updateSiteGroupServerId(int localSiteGroupId, int serverSiteGroupId);

  /// Update idSitesGroup references in site complements when a local group gets a server ID
  Future<void> updateSiteComplementsGroupId(int oldGroupId, int newGroupId);

  /// Get site complement by site ID
  Future<SiteComplement?> getSiteComplementBySiteId(int siteId);

  /// Sites et groupes créés sur le téléphone, envoyés ou non (#261, #262).
  Future<List<BaseSite>> getLocallyCreatedSites();
  Future<List<SiteGroup>> getLocallyCreatedSiteGroups();
  Future<int> maxSiteId();
  Future<int> maxSiteGroupId();

  /// Renumérote un site ou un groupe, références comprises ; fusionne dans
  /// [to] s'il existe déjà.
  Future<void> moveSiteId(int from, int to);
  Future<void> moveSiteGroupId(int from, int to);
}
