import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/module_uninstall_stats.dart';
import 'package:gn_mobile_monitoring/domain/model/sites_group_module.dart';

abstract class ModulesDatabase {
  // Module operations
  Future<void> clearModules();
  Future<void> insertModules(List<Module> modules);
  Future<void> updateModule(Module module);
  Future<List<Module>> getAllModules();
  Future<String> getModuleCodeFromIdModule(int moduleId);
  Future<void> markModuleAsDownloaded(int moduleId);

  // Module Complement operations
  Future<void> insertModuleComplements(
      List<ModuleComplement> moduleComplements);
  Future<ModuleComplement?> getModuleComplementById(int moduleId);
  Future<ModuleComplement?> getModuleComplementByModuleCode(String moduleCode);
  Future<List<ModuleComplement>> getAllModuleComplements();
  Future<void> updateModuleComplement(ModuleComplement moduleComplement);
  Future<void> updateModuleComplementConfiguration(
      int moduleId, String configuration);

  // Combined operations
  Future<void> clearAllData();

  /// Droits de l'utilisateur par module (#257).
  Future<void> replaceModulePermissions(
      Map<int, Map<PermissionObject, PermissionScopes>> byModule);
  Future<ModulePermissions> getModulePermissions(int moduleId);
  Future<void> deleteModuleWithComplement(int moduleId);

  // CorSiteModule operations
  Future<void> clearCorSiteModules(int moduleId);
  // Future<void> insertCorSiteModules(List<CorSiteModules> sites);

  // CorSitesGroupModule operations
  Future<void> clearSitesGroupModules(int moduleId);
  Future<void> insertSitesGroupModules(List<SitesGroupModule> siteGroups);

  // Module-Dataset relationship operations
  Future<void> associateModuleWithDataset(int moduleId, int datasetId);
  Future<void> clearDatasetAssociationsForModule(int moduleId);
  Future<List<int>> getDatasetIdsForModule(int moduleId);

  // Configuration operations
  Future<int?> getModuleTaxonomyListId(int moduleId);

  Future<List<Module>> getModules();
  
  /// Récupère uniquement les informations de base d'un module sans ses relations
  Future<Module?> getModuleById(int moduleId);
  
  /// Récupère un module complet avec tous ses sites et groupes de sites associés
  Future<Module> getModuleWithRelationsById(int moduleId);
  
  /// Récupère uniquement les modules marqués comme téléchargés
  /// Ces modules ont leur configuration et données associées téléchargées localement
  Future<List<Module>> getDownloadedModules();
  
  Future<Module?> getModuleIdByLabel(String moduleLabel);
  Future<Module?> getModuleByCode(String moduleCode);

  /// Nombre de sites n'appartenant qu'à ce module (et qui seront supprimés
  /// à la désinstallation). Utilisé par les stats pré-désinstallation.
  Future<int> countExclusiveSitesForModule(int moduleId);

  /// Stats à afficher avant désinstallation : agrégation de comptages
  /// répartis sur plusieurs tables (visites, observations, sites).
  Future<ModuleUninstallStats> getUninstallStats(int moduleId);

  /// Désinstalle un module en transaction : suppression des visites,
  /// observations, sites/groupes/datasets exclusifs, et reset de
  /// `downloaded` à false. Voir [ModulesDao.uninstallModule] pour le détail.
  Future<void> uninstallModule(int moduleId);
}
