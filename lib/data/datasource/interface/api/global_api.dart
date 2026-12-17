import 'package:gn_mobile_monitoring/data/entity/dataset_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/nomenclature_entity.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/observation.dart';
import 'package:gn_mobile_monitoring/domain/model/observation_detail.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';

abstract class GlobalApi {
  /// Récupère les nomenclatures, datasets et la configuration d'un module
  /// Cette méthode optimise les appels en récupérant tout en une fois
  /// [moduleId] L'identifiant numérique du module
  /// [token] Token d'authentification (optionnel pour certaines requêtes publiques)
  /// Retourne un tuple contenant :
  /// - nomenclatures : Liste des nomenclatures du module
  /// - datasets : Liste des datasets du module
  /// - nomenclatureTypes : Liste des types de nomenclatures uniques
  /// - configuration : Configuration complète du module (réutilisable pour éviter les appels redondants)
  Future<
      ({
        List<NomenclatureEntity> nomenclatures,
        List<DatasetEntity> datasets,
        List<Map<String, dynamic>> nomenclatureTypes,
        Map<String, dynamic> configuration,
      })> getNomenclaturesAndDatasets(int moduleId, {String? token});

  /// Renvoie la configuration complète d'un module
  Future<Map<String, dynamic>> getModuleConfiguration(String moduleCode);

  /// Renvoie les types de sites disponibles.
  ///
  /// [token] est requis par la refonte de monitoring (gn_module_monitoring#748,
  /// routes `/sites/types*` en `login_required`).
  Future<List<Map<String, dynamic>>> getSiteTypes({String? token});

  /// Renvoie un type de site par son identifiant
  Future<Map<String, dynamic>> getSiteTypeById(int idNomenclatureTypeSite,
      {String? token});

  /// Renvoie un type de site par son label
  Future<Map<String, dynamic>> getSiteTypeByLabel(String label,
      {String? token});

  // Methods added for synchronization

  /// Vérifie que le serveur répond ; en cas d'échec, le résultat en donne
  /// la cause (pas de réseau, délai dépassé, connexion refusée…).
  Future<ServerPingResult> checkConnectivity();

  /// Récupère les nomenclatures modifiées depuis la dernière synchronisation
  @Deprecated('Use syncNomenclaturesAndDatasets instead')
  Future<SyncResult> syncNomenclatures(String token, List<String> moduleCodes,
      {DateTime? lastSync});

  /// Récupère et synchronise la configuration globale du serveur
  Future<SyncResult> syncConfiguration(String token, List<String> moduleCodes);

  /// Récupère et synchronise les datasets des modules
  @Deprecated('Use syncNomenclaturesAndDatasets instead')
  Future<SyncResult> syncDatasets(String token, List<String> moduleCodes);

  /// Récupère et synchronise à la fois les nomenclatures et les datasets des modules
  /// [moduleIds] Liste des identifiants numériques des modules à synchroniser
  Future<SyncResult> syncNomenclaturesAndDatasets(
    String token,
    List<int> moduleIds, {
    DateTime? lastSync,
  });
  
  // Methods for sending data to server
  
  /// Envoie une visite au serveur
  /// Returns the created visit's server ID if successful
  Future<Map<String, dynamic>> sendVisit(String token, String moduleCode, BaseVisit visit);
  
  /// Met à jour une visite existante sur le serveur (PATCH)
  /// Returns the updated visit data if successful
  Future<Map<String, dynamic>> updateVisit(String token, String moduleCode, int visitId, BaseVisit visit);
  
  /// Envoie une observation au serveur
  /// Returns the created observation's server ID if successful
  Future<Map<String, dynamic>> sendObservation(String token, String moduleCode, Observation observation);
  
  /// Met à jour une observation existante sur le serveur (PATCH)
  /// Returns the updated observation data if successful
  Future<Map<String, dynamic>> updateObservation(String token, String moduleCode, int observationId, Observation observation);
  
  /// Envoie un détail d'observation au serveur
  /// Returns the created observation detail's server ID if successful
  Future<Map<String, dynamic>> sendObservationDetail(
      String token, String moduleCode, ObservationDetail detail);

  /// Envoie un site au serveur (POST)
  /// Returns the created site's server ID if successful
  Future<Map<String, dynamic>> sendSite(String token, String moduleCode, BaseSite site, {int? moduleId});

  /// Met à jour un site existant sur le serveur (PATCH)
  /// Returns the updated site data if successful
  Future<Map<String, dynamic>> updateSite(String token, String moduleCode, int siteId, BaseSite site);

  /// Envoie un groupe de sites au serveur (POST)
  /// Returns the created site group's server response if successful
  Future<Map<String, dynamic>> sendSiteGroup(String token, String moduleCode, SiteGroup siteGroup, {int? moduleId});

  /// Identifiant serveur d'un objet créé depuis le téléphone, retrouvé par
  /// son UUID ([objectType] : site, sites_group, visit, observation), ou
  /// null s'il n'existe pas sur le serveur. Pour une observation,
  /// [parentVisitId] (identifiant serveur de sa visite) sert de repli sur
  /// les serveurs sans liste des observations. Lève une exception si le
  /// serveur ne répond pas : dans le doute, ne pas recréer (#266).
  Future<int?> findCreatedId(
      String token, String moduleCode, String objectType, String uuid,
      {int? parentVisitId});
}
