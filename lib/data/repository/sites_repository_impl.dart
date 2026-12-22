import 'package:gn_mobile_monitoring/core/errors/app_logger.dart';
import 'dart:math';
import 'package:gn_mobile_monitoring/core/utils/error_message_helper.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/sites_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/modules_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/sites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/visites_database.dart';
import 'package:gn_mobile_monitoring/data/entity/base_site_entity.dart';
import 'package:gn_mobile_monitoring/data/mapper/base_site_entity_mapper.dart';
import 'package:gn_mobile_monitoring/data/mapper/site_group_entity_mapper.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/site_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sites_group_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_conflict.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';

class SitesRepositoryImpl implements SitesRepository {
  final SitesApi api;
  final SitesDatabase database;
  final ModulesDatabase modulesDatabase;
  final VisitesDatabase visitesDatabase;

  SitesRepositoryImpl(
      this.api, this.database, this.modulesDatabase, this.visitesDatabase);

  @override
  Future<SyncResult> incrementalSyncSitesWithConflictHandling(
      String token) async {
    // Variables pour les métriques et conflits
    final List<SyncConflict> allConflicts = [];
    int itemsProcessed = 0;
    int itemsAdded = 0;
    int itemsUpdated = 0;
    int itemsDeleted = 0;
    int itemsSkipped = 0;
    int itemsLocalPending = 0;

    try {
      // Récupérer tous les modules téléchargés
      final modules = await modulesDatabase.getDownloadedModules();

      // Traiter chaque module individuellement
      for (final module in modules) {
        if (module.moduleCode == null) continue;

        print('=== Synchronisation du module ${module.moduleCode} ===');

        // Groupes créés sur le téléphone : rapprochés de ceux du serveur
        // avant d'écrire les compléments des sites, qui les référencent.
        await _reconcileSiteGroupsBeforeSites(module.moduleCode!, token);

        // 1. Récupérer les sites LOCAUX pour CE MODULE spécifiquement
        var localSiteModules =
            await database.getSiteModulesByModuleId(module.id);
        var localSiteIdsForModule =
            localSiteModules.map((sm) => sm.idSite).toSet();

        // Récupérer les détails des sites locaux pour ce module, en une
        // lecture (une par site : 24 000 requêtes, #243).
        Future<List<BaseSite>> loadLocalSites() async => [
              for (final site in await database.getAllSites())
                if (localSiteIdsForModule.contains(site.idBaseSite)) site,
            ];

        var localSitesForModule = await loadLocalSites();

        print(
            'Sites locaux pour le module ${module.moduleCode}: ${localSitesForModule.length}');

        // 2. Récupérer les sites DISTANTS pour CE MODULE
        Map<String, dynamic> remoteSitesData;
        List<BaseSite> remoteSites;
        List<SiteComplement> remoteSiteComplements;

        try {
          remoteSitesData =
              await api.fetchEnrichedSitesForModule(module.moduleCode!, token);
          final List<Map<String, dynamic>> enrichedSites =
              (remoteSitesData['enriched_sites'] as List)
                  .cast<Map<String, dynamic>>();

          remoteSites = enrichedSites
              .map((json) => BaseSiteEntity.fromJson(json).toDomain())
              .toList();

          remoteSiteComplements = (remoteSitesData['site_complements'] as List)
              .cast<SiteComplement>();

          print(
              'Sites distants pour le module ${module.moduleCode}: ${remoteSites.length}');
        } catch (e) {
          final errorMessage = ErrorMessageHelper.formatError(
              'la synchronisation des sites', e,
              moduleCode: module.moduleCode);
          print(errorMessage);
          continue;
        }

        // 3. Créer les ensembles d'IDs pour la comparaison
        final remoteSiteIds = remoteSites.map((s) => s.idBaseSite).toSet();

        // Sites créés sur le téléphone : rapprochés du serveur par
        // l'identifiant qu'il leur a donné, jamais par leur numéro local.
        // Échec : on ne compare pas ce module, la comparaison écraserait
        // ou doublerait les sites créés sur le téléphone.
        final bool reconciled;
        try {
          reconciled = await _reconcileLocallyCreatedSites(remoteSiteIds);
        } catch (e) {
          print('Sites créés sur le téléphone non rapprochés '
              '(${module.moduleCode}) : $e');
          continue;
        }
        if (reconciled) {
          localSiteModules =
              await database.getSiteModulesByModuleId(module.id);
          localSiteIdsForModule =
              localSiteModules.map((sm) => sm.idSite).toSet();
          localSitesForModule = await loadLocalSites();
        }

        // 4. Identifier les changements pour CE MODULE

        // Sites à ajouter : existent sur le serveur mais pas localement pour ce module
        final sitesToAdd = remoteSites
            .where((s) => !localSiteIdsForModule.contains(s.idBaseSite))
            .toList();

        // Sites à supprimer : existent localement pour ce module mais plus sur le serveur
        // Exclure les sites créés localement (jamais synchronisés) car ils n'ont jamais existé sur le serveur
        final sitesToDelete = localSitesForModule
            .where((s) =>
                !remoteSiteIds.contains(s.idBaseSite) &&
                !(s.isLocal == true && s.serverSiteId == null))
            .toList();

        // Sites locaux en attente de téléversement : créés localement et pas encore synchronisés
        final localPendingUpload = localSitesForModule
            .where((s) => s.isLocal == true && s.serverSiteId == null)
            .toList();
        itemsLocalPending += localPendingUpload.length;

        // Sites à mettre à jour : existent des deux côtés
        final sitesToUpdate = remoteSites
            .where((s) => localSiteIdsForModule.contains(s.idBaseSite))
            .toList();

        print(
            'Module ${module.moduleCode} - À ajouter: ${sitesToAdd.length}, À supprimer: ${sitesToDelete.length}, À mettre à jour: ${sitesToUpdate.length}, Locaux en attente: ${localPendingUpload.length}');

        // 5. Gérer les suppressions avec détection de conflits
        for (final site in sitesToDelete) {
          // Re-vérifier s'il y a encore des visites (elles pourraient avoir été supprimées depuis le dernier conflit)
          final visits = await visitesDatabase.getVisitsBySite(site.idBaseSite);

          if (visits.isNotEmpty) {
            // Créer un conflit seulement s'il y a encore des visites
            final conflict = SyncConflict(
              conflictType: ConflictType.deletedReference,
              entityType: 'site',
              entityId: site.idBaseSite.toString(),
              affectedField: null,
              localValue: null,
              remoteValue: null,
              localModifiedAt: DateTime.now(),
              remoteModifiedAt: DateTime.now(),
              resolutionStrategy: ConflictResolutionStrategy.userDecision,
              message:
                  'Site "${site.baseSiteName}" supprimé du module ${module.moduleCode} mais a ${visits.length} visite(s)',
              localData: {
                'siteId': site.idBaseSite,
                'siteName': site.baseSiteName,
                'moduleCode': module.moduleCode,
                'moduleName': module.moduleLabel,
                'visitCount': visits.length,
                'lastVisitDate':
                    visits.isNotEmpty ? visits.first.visitDateMin : null,
              },
              remoteData: {},
              severity: ConflictSeverity.high,
              navigationPath: '/module/${module.id}/site/${site.idBaseSite}',
              referencedEntityType: 'visit',
              referencedEntityId:
                  visits.isNotEmpty ? visits.first.idBaseVisit.toString() : '',
              referencesCount: visits.length,
            );
            allConflicts.add(conflict);
            itemsSkipped++;
            print(
                'Conflit maintenu pour le site ${site.idBaseSite} : ${visits.length} visite(s) toujours présente(s)');
          } else {
            // Plus de visites - le conflit peut être résolu automatiquement
            print(
                'Site ${site.idBaseSite} : plus de visites, suppression automatique du site');

            // Supprimer la relation site-module
            await database.deleteSiteModule(site.idBaseSite, module.id);

            // Vérifier si le site appartient à d'autres modules avant suppression complète
            final hasOtherReferences = await database
                .siteHasOtherModuleReferences(site.idBaseSite, module.id);

            if (!hasOtherReferences) {
              // Le site n'est lié à aucun autre module, on peut le supprimer complètement
              await database.deleteSiteCompletely(site.idBaseSite);
              print(
                  'Site ${site.idBaseSite} supprimé complètement (pas d\'autres références de modules)');
              itemsDeleted++;
            } else {
              // Le site est encore lié à d'autres modules, on ne supprime que la relation
              print(
                  'Site ${site.idBaseSite} conservé (lié à d\'autres modules), relation supprimée uniquement');
            }
          }
        }

        // 6. Ajouter les nouveaux sites, par lots. Un site peut déjà
        // exister pour un autre module : seul le lien est alors ajouté.
        if (sitesToAdd.isNotEmpty) {
          final knownIds =
              (await database.getAllSites()).map((s) => s.idBaseSite).toSet();
          await database.insertSites([
            for (final site in sitesToAdd)
              if (knownIds.add(site.idBaseSite)) site,
          ]);
          await database.insertSiteModules([
            for (final site in sitesToAdd)
              SiteModule(idSite: site.idBaseSite, idModule: module.id),
          ]);
          itemsAdded += sitesToAdd.length;
        }

        // 7. Mettre à jour les sites existants avec la version de l'API
        // (isLocal = false) : un site téléversé puis récupéré depuis l'API
        // n'est plus modifiable.
        await database.updateSites(sitesToUpdate);
        itemsUpdated += sitesToUpdate.length;

        // 8. Gérer les site complements pour ce module
        // Récupérer directement les compléments des sites de ce module via la base de données
        final existingComplementsForModule =
            await database.getSiteComplementsByModuleId(module.id);

        final existingComplementsMap = Map.fromEntries(
            existingComplementsForModule.map((c) => MapEntry(c.idBaseSite, c)));

        // Compléments nouveaux ou modifiés, écrits ensemble à la fin.
        final complementsToWrite = <SiteComplement>[];
        for (final complement in remoteSiteComplements) {
          final existing = existingComplementsMap[complement.idBaseSite];
          if (existing == null) {
            // Nouveau complément pour ce site
            complementsToWrite.add(complement);
          } else if (existing != complement) {
            // Complément modifié - détailler les changements
            bool hasChanges = false;
            final changes = <String>[];

            if (existing.idSitesGroup != complement.idSitesGroup) {
              changes.add(
                  'id_sites_group: ${existing.idSitesGroup} -> ${complement.idSitesGroup}');
              hasChanges = true;
            }

            // Propriétés modifiées côté serveur (web, autre module) : le site
            // n'étant pas modifiable sur le téléphone, la version serveur
            // fait foi.
            if (existing.data != complement.data) {
              changes.add('propriétés');
              hasChanges = true;
            }

            if (hasChanges) {
              complementsToWrite.add(complement);
              print(
                  'Site ${complement.idBaseSite} mis à jour - ${changes.join(', ')}');
            }
          }
        }
        await database.insertSiteComplements(complementsToWrite);

        itemsProcessed += remoteSites.length;
      }

      print('=== Résumé de la synchronisation ===');
      print(
          'Traités: $itemsProcessed, Ajoutés: $itemsAdded, Mis à jour: $itemsUpdated, Supprimés: $itemsDeleted, Locaux en attente: $itemsLocalPending, Conflits: ${allConflicts.length}');

      if (allConflicts.isNotEmpty) {
        return SyncResult.withConflicts(
          itemsProcessed: itemsProcessed,
          itemsAdded: itemsAdded,
          itemsUpdated: itemsUpdated,
          itemsDeleted: itemsDeleted,
          itemsSkipped: itemsSkipped,
          itemsLocalPending: itemsLocalPending,
          itemsFailed: 0,
          conflicts: allConflicts,
          errorMessage:
              'Certains sites ont des références locales dans différents modules',
        );
      } else {
        return SyncResult.success(
          itemsProcessed: itemsProcessed,
          itemsAdded: itemsAdded,
          itemsUpdated: itemsUpdated,
          itemsDeleted: itemsDeleted,
          itemsSkipped: itemsSkipped,
          itemsLocalPending: itemsLocalPending,
        );
      }
    } catch (error) {
      print('Erreur lors de la synchronisation module par module: $error');
      return SyncResult.failure(
        errorMessage: 'Erreur: $error',
      );
    }
  }

  @override
  Future<void> fetchSitesForModule(String moduleCode, String token) async {
    try {
      // Récupérer le module par son code
      final module = await modulesDatabase.getModuleByCode(moduleCode);
      if (module == null) {
        throw Exception('Module $moduleCode not found');
      }

      // Récupérer les sites enrichis pour ce module
      final watch = Stopwatch()..start();
      final enrichedData =
          await api.fetchEnrichedSitesForModule(moduleCode, token);
      final fetched = watch.elapsed;

      final List<Map<String, dynamic>> enrichedSites =
          (enrichedData['enriched_sites'] as List).cast<Map<String, dynamic>>();

      final List<SiteComplement> moduleSiteComplements =
          (enrichedData['site_complements'] as List).cast<SiteComplement>();

      // Écritures groupées : trois requêtes par site (lecture, écriture,
      // lien au module) prenaient 12 s pour 24 000 sites sur PC, bien plus
      // sur téléphone (#243).
      final knownIds =
          (await database.getAllSites()).map((s) => s.idBaseSite).toSet();
      final linkedIds = (await database.getSiteModulesByModuleId(module.id))
          .map((l) => l.idSite)
          .toSet();
      final toInsert = <BaseSite>[];
      final links = <SiteModule>[];
      for (final siteJson in enrichedSites) {
        final domainSite = BaseSiteEntity.fromJson(siteJson).toDomain();
        if (knownIds.add(domainSite.idBaseSite)) {
          toInsert.add(domainSite);
        } else {
          // Le site existe, le mettre à jour
          // Un site récupéré depuis l'API a isLocal = false (non modifiable)
          await database.updateSite(domainSite);
        }
        // Lien site-module, sauf s'il existe déjà
        if (linkedIds.add(domainSite.idBaseSite)) {
          links.add(SiteModule(
            idSite: domainSite.idBaseSite,
            idModule: module.id,
          ));
        }
      }
      await database.insertSites(toInsert);
      await database.insertSiteModules(links);
      await database.insertSiteComplements(moduleSiteComplements);

      // Durées réseau et base séparées : sur un gros protocole (#243),
      // c'est ce qui dit où part le temps chez l'utilisateur.
      AppLogger().i(
          'Module $moduleCode : ${enrichedSites.length} sites, '
          'serveur ${fetched.inMilliseconds} ms, '
          'enregistrement ${(watch.elapsed - fetched).inMilliseconds} ms',
          tag: 'sync');
    } catch (error) {
      print('Error fetching sites for module $moduleCode: $error');
      throw Exception('Failed to fetch sites for module $moduleCode');
    }
  }

  @override
  Future<void> fetchSiteGroupsForModule(String moduleCode, String token) async {
    try {
      // Récupérer le module par son code
      final module = await modulesDatabase.getModuleByCode(moduleCode);
      if (module == null) {
        throw Exception('Module $moduleCode not found');
      }

      // Récupérer les groupes de sites pour ce module
      final watch = Stopwatch()..start();
      final siteGroups = await api.fetchSiteGroupsForModule(moduleCode, token);
      final fetched = watch.elapsed;

      // Groupes déjà présents, lus une seule fois : relire tous les groupes
      // pour chacun rendait l'enregistrement quadratique (2 000 groupes :
      // 4 millions de lignes lues, #243). Écritures groupées ensuite.
      final knownIds = (await database.getAllSiteGroups())
          .map((g) => g.idSitesGroup)
          .toSet();
      final toInsert = <SiteGroup>[];
      final links = <SitesGroupModule>[];
      for (final siteGroup in siteGroups) {
        final domainSiteGroup = siteGroup.siteGroup.toDomain();
        if (knownIds.add(domainSiteGroup.idSitesGroup)) {
          toInsert.add(domainSiteGroup);
        } else {
          // Le groupe existe (partagé avec un autre module) : mise à jour
          await database.updateSiteGroup(domainSiteGroup);
        }
        links.add(SitesGroupModule(
          idSitesGroup: domainSiteGroup.idSitesGroup,
          idModule: module.id,
        ));
      }
      await database.insertSiteGroups(toInsert);
      await database.insertSiteGroupModules(links);

      AppLogger().i(
          'Module $moduleCode : ${siteGroups.length} groupes, '
          'serveur ${fetched.inMilliseconds} ms, '
          'enregistrement ${(watch.elapsed - fetched).inMilliseconds} ms',
          tag: 'sync');
    } catch (error) {
      print('Error fetching site groups for module $moduleCode: $error');
      final errorStr = error.toString().toLowerCase();
      if (errorStr.contains('403') || errorStr.contains('forbidden')) {
        print('Module $moduleCode ne supporte pas les groupes de sites (403). Continuing.');
        return;
      }
      throw Exception('Failed to fetch site groups for module $moduleCode');
    }
  }

  @override
  Future<void> fetchSiteGroupsAndSitesGroupModules(String token) async {
    try {
      // Récupérer uniquement les modules téléchargés
      final modules = await modulesDatabase.getDownloadedModules();

      if (modules.isEmpty) {
        print(
            'Aucun module téléchargé trouvé, récupération des groupes de sites ignorée');
        return;
      }

      // Maps to store unique site groups and the relationships to modules
      final Map<int, SiteGroup> uniqueSiteGroups = {};
      final List<SitesGroupModule> sitesGroupModules = [];

      // Pour chaque module téléchargé, récupérer ses groupes de sites
      print(
          'Récupération des groupes de sites pour ${modules.length} modules téléchargés');
      for (final module in modules) {
        if (module.moduleCode == null) continue;

        try {
          // Fetch site groups for this module using the new method
          final siteGroups =
              await api.fetchSiteGroupsForModule(module.moduleCode!, token);

          // Add site groups to our map and create site-group-module relationships
          for (final siteGroup in siteGroups) {
            final domainSiteGroup = siteGroup.siteGroup.toDomain();
            uniqueSiteGroups[domainSiteGroup.idSitesGroup] = domainSiteGroup;

            // Create site-group-module relationship
            sitesGroupModules.add(SitesGroupModule(
              idSitesGroup: domainSiteGroup.idSitesGroup,
              idModule: module.id,
            ));
          }
        } catch (e) {
          print(
              'Error fetching site groups for module ${module.moduleCode}: $e');
          // Continue with next module instead of failing completely
          continue;
        }
      }

      // Save unique site groups to database
      await database.clearSiteGroups();
      await database.insertSiteGroups(uniqueSiteGroups.values.toList());

      // Save site-group-module relationships
      await database.clearAllSiteGroupModules();
      await database.insertSiteGroupModules(sitesGroupModules);
    } catch (error) {
      print('Error fetching site groups: $error');
      throw Exception('Failed to fetch site groups');
    }
  }

  /// Rapproche les sites créés sur le téléphone de ceux du serveur
  /// (#261, #262). Un site créé sur le téléphone a un numéro local, qui peut
  /// être celui d'un autre site du serveur ; seul l'identifiant que le
  /// serveur lui a donné à l'envoi (serverSiteId) le désigne.
  ///
  /// 1. Numéro local porté aussi par un autre site du serveur : le site du
  ///    téléphone change de numéro, au lieu d'être écrasé par ce site.
  /// 2. Site envoyé, revenu du serveur : il prend son identifiant serveur,
  ///    avec ses visites encore à envoyer, au lieu d'apparaître en double
  ///    avec un faux conflit « supprimé du module ».
  ///
  /// Renvoie true si un site a changé de numéro.
  Future<bool> _reconcileLocallyCreatedSites(Set<int> remoteIds) async {
    if (remoteIds.isEmpty) return false;
    final created = await database.getLocallyCreatedSites();
    if (created.isEmpty) return false;
    var changed = false;
    var next = max(await database.maxSiteId(), remoteIds.reduce(max)) + 1;
    final current = <int, int>{};
    for (final s in created) {
      if (remoteIds.contains(s.idBaseSite) && s.serverSiteId != s.idBaseSite) {
        await database.moveSiteId(s.idBaseSite, next);
        current[s.idBaseSite] = next++;
        changed = true;
      }
    }
    for (final s in created) {
      final serverId = s.serverSiteId;
      if (serverId == null || !remoteIds.contains(serverId)) continue;
      final id = current[s.idBaseSite] ?? s.idBaseSite;
      if (id == serverId) continue;
      await database.moveSiteId(id, serverId);
      changed = true;
    }
    return changed;
  }

  /// Même rapprochement pour les groupes de sites.
  Future<bool> _reconcileLocallyCreatedSiteGroups(Set<int> remoteIds) async {
    if (remoteIds.isEmpty) return false;
    final created = await database.getLocallyCreatedSiteGroups();
    if (created.isEmpty) return false;
    var changed = false;
    var next =
        max(await database.maxSiteGroupId(), remoteIds.reduce(max)) + 1;
    final current = <int, int>{};
    for (final g in created) {
      if (remoteIds.contains(g.idSitesGroup) &&
          g.serverSiteGroupId != g.idSitesGroup) {
        await database.moveSiteGroupId(g.idSitesGroup, next);
        current[g.idSitesGroup] = next++;
        changed = true;
      }
    }
    for (final g in created) {
      final serverId = g.serverSiteGroupId;
      if (serverId == null || !remoteIds.contains(serverId)) continue;
      final id = current[g.idSitesGroup] ?? g.idSitesGroup;
      if (id == serverId) continue;
      await database.moveSiteGroupId(id, serverId);
      changed = true;
    }
    return changed;
  }

  /// Les compléments des sites du serveur désignent les groupes par leur
  /// identifiant serveur : les groupes créés sur le téléphone sont
  /// rapprochés avant, sinon un groupe local qui porte le même numéro
  /// qu'un groupe du serveur recevrait ses sites.
  Future<void> _reconcileSiteGroupsBeforeSites(
      String moduleCode, String token) async {
    try {
      if ((await database.getLocallyCreatedSiteGroups()).isEmpty) return;
      final groups = await api.fetchSiteGroupsForModule(moduleCode, token);
      await _reconcileLocallyCreatedSiteGroups(
          groups.map((g) => g.siteGroup.idSitesGroup).toSet());
    } catch (e) {
      print('Rapprochement des groupes créés sur le téléphone ($moduleCode) '
          'reporté : $e');
    }
  }

  @override
  Future<SyncResult> incrementalSyncSiteGroupsWithConflictHandling(
      String token) async {
    // Variables pour les métriques et conflits
    final List<SyncConflict> allConflicts = [];
    int itemsProcessed = 0;
    int itemsAdded = 0;
    int itemsUpdated = 0;
    int itemsDeleted = 0;
    int itemsSkipped = 0;
    int itemsLocalPending = 0;

    try {
      // Récupérer uniquement les modules téléchargés
      final modules = await modulesDatabase.getDownloadedModules();

      if (modules.isEmpty) {
        print(
            'Aucun module téléchargé trouvé, synchronisation des groupes de sites ignorée');
        return SyncResult.success(
          itemsProcessed: 0,
          itemsAdded: 0,
          itemsUpdated: 0,
          itemsSkipped: 0,
        );
      }

      // Traiter chaque module individuellement
      for (final module in modules) {
        if (module.moduleCode == null) continue;

        print(
            '=== Synchronisation groupes de sites module ${module.moduleCode} ===');

        // NOTE: Les compléments de sites sont mis à jour lors de la synchronisation des sites
        // qui précède cette synchronisation des groupes de sites dans le processus complet

        // 1. Récupérer les groupes de sites LOCAUX pour CE MODULE spécifiquement
        var localSiteGroupsForModule =
            await database.getSiteGroupsByModuleId(module.id);
        var localSiteGroupIdsForModule =
            localSiteGroupsForModule.map((sg) => sg.idSitesGroup).toSet();

        print(
            'Groupes de sites locaux pour le module ${module.moduleCode}: ${localSiteGroupsForModule.length}');

        // 2. Récupérer les groupes de sites DISTANTS pour CE MODULE
        List<SiteGroup> remoteSiteGroups;
        bool fetchFailed = false;

        try {
          final siteGroups =
              await api.fetchSiteGroupsForModule(module.moduleCode!, token);

          remoteSiteGroups =
              siteGroups.map((sg) => sg.siteGroup.toDomain()).toList();

          print(
              'Groupes de sites distants pour le module ${module.moduleCode}: ${remoteSiteGroups.length}');
        } catch (e) {
          final errorMessage = ErrorMessageHelper.formatError(
              'la synchronisation des groupes de sites', e,
              moduleCode: module.moduleCode);
          print(errorMessage);
          fetchFailed = true;
          remoteSiteGroups = [];
        }

        // Protection : une erreur de fetch ne doit JAMAIS supprimer le local.
        // De même, si le serveur renvoie 0 groupes alors qu'on en a localement,
        // c'est suspect (panne silencieuse, permissions, incident réseau) : on
        // skippe le diff pour ce module. L'utilisateur peut toujours forcer un
        // re-téléchargement complet du module si c'est vraiment intentionnel
        // côté serveur.
        if (fetchFailed) {
          print(
              'Module ${module.moduleCode}: fetch des groupes en échec, '
              'skip du diff (${localSiteGroupsForModule.length} groupes locaux '
              'préservés).');
          continue;
        }
        if (remoteSiteGroups.isEmpty && localSiteGroupsForModule.isNotEmpty) {
          print(
              'Module ${module.moduleCode}: le serveur renvoie 0 groupes '
              'alors qu\'on en a ${localSiteGroupsForModule.length} '
              'localement. Skip défensif du diff.');
          continue;
        }

        // 3. Créer les ensembles d'IDs pour la comparaison
        final remoteSiteGroupIds =
            remoteSiteGroups.map((sg) => sg.idSitesGroup).toSet();

        final bool reconciled;
        try {
          reconciled =
              await _reconcileLocallyCreatedSiteGroups(remoteSiteGroupIds);
        } catch (e) {
          print('Groupes créés sur le téléphone non rapprochés '
              '(${module.moduleCode}) : $e');
          continue;
        }
        if (reconciled) {
          localSiteGroupsForModule =
              await database.getSiteGroupsByModuleId(module.id);
          localSiteGroupIdsForModule =
              localSiteGroupsForModule.map((sg) => sg.idSitesGroup).toSet();
        }

        // 4. Identifier les changements pour CE MODULE

        // Groupes de sites à ajouter : existent sur le serveur mais pas localement pour ce module
        final siteGroupsToAdd = remoteSiteGroups
            .where(
                (sg) => !localSiteGroupIdsForModule.contains(sg.idSitesGroup))
            .toList();

        // Groupes de sites à supprimer : existent localement pour ce module mais plus sur le serveur
        // Exclure les groupes créés localement (jamais synchronisés) car ils n'ont jamais existé sur le serveur
        final siteGroupsToDelete = localSiteGroupsForModule
            .where((sg) =>
                !remoteSiteGroupIds.contains(sg.idSitesGroup) &&
                !(sg.isLocal == true && sg.serverSiteGroupId == null))
            .toList();

        // Groupes de sites locaux en attente de téléversement : créés localement et pas encore synchronisés
        final localSiteGroupsPendingUpload = localSiteGroupsForModule
            .where((sg) => sg.isLocal == true && sg.serverSiteGroupId == null)
            .toList();
        itemsLocalPending += localSiteGroupsPendingUpload.length;

        // Groupes de sites à mettre à jour : existent des deux côtés
        final siteGroupsToUpdate = remoteSiteGroups
            .where((sg) => localSiteGroupIdsForModule.contains(sg.idSitesGroup))
            .toList();

        print(
            'Module ${module.moduleCode} - À ajouter: ${siteGroupsToAdd.length}, À supprimer: ${siteGroupsToDelete.length}, À mettre à jour: ${siteGroupsToUpdate.length}, Locaux en attente: ${localSiteGroupsPendingUpload.length}');

        // 5. Gérer les suppressions des groupes de sites - pas de conflit car la suppression
        // d'un groupe n'entraine pas de perte de données (les sites restent, seul id_sites_group devient NULL)
        for (final siteGroup in siteGroupsToDelete) {
          print(
              'Suppression du groupe de sites ${siteGroup.idSitesGroup} du module ${module.moduleCode}');

          // Supprimer la relation groupe-module
          await database.deleteSiteGroupModule(
              siteGroup.idSitesGroup, module.id);

          // Vérifier si le groupe appartient à d'autres modules avant suppression complète
          final hasOtherReferences =
              await database.siteGroupHasOtherModuleReferences(
                  siteGroup.idSitesGroup, module.id);

          if (!hasOtherReferences) {
            // Le groupe n'est lié à aucun autre module, on peut le supprimer complètement
            // Note: Les compléments de sites ont déjà été mis à jour lors de la synchronisation des sites (qui précède celle des groupes)
            await database.deleteSiteGroup(siteGroup.idSitesGroup);
            print(
                'Groupe de sites ${siteGroup.idSitesGroup} supprimé complètement (pas d\'autres références de modules)');
            itemsDeleted++;
          } else {
            // Le groupe est encore lié à d'autres modules, on ne supprime que la relation
            print(
                'Groupe de sites ${siteGroup.idSitesGroup} conservé (lié à d\'autres modules), relation supprimée uniquement');
          }
        }

        // 6. Ajouter les nouveaux groupes de sites. Un groupe peut déjà
        // exister pour un autre module : seul le lien est alors ajouté.
        // Groupes existants lus une fois (une fois par groupe ajouté :
        // quadratique, #243), écritures groupées.
        if (siteGroupsToAdd.isNotEmpty) {
          final knownIds = (await database.getAllSiteGroups())
              .map((g) => g.idSitesGroup)
              .toSet();
          await database.insertSiteGroups([
            for (final siteGroup in siteGroupsToAdd)
              if (knownIds.add(siteGroup.idSitesGroup)) siteGroup,
          ]);
          await database.insertSiteGroupModules([
            for (final siteGroup in siteGroupsToAdd)
              SitesGroupModule(
                idSitesGroup: siteGroup.idSitesGroup,
                idModule: module.id,
              ),
          ]);
          itemsAdded += siteGroupsToAdd.length;
        }

        // 7. Mettre à jour les groupes existants
        for (final siteGroup in siteGroupsToUpdate) {
          await database.updateSiteGroup(siteGroup);
          itemsUpdated++;
        }

        itemsProcessed += remoteSiteGroups.length;
      }

      print('=== Résumé de la synchronisation des groupes de sites ===');
      print(
          'Traités: $itemsProcessed, Ajoutés: $itemsAdded, Mis à jour: $itemsUpdated, Supprimés: $itemsDeleted, Locaux en attente: $itemsLocalPending, Conflits: ${allConflicts.length}');

      if (allConflicts.isNotEmpty) {
        return SyncResult.withConflicts(
          itemsProcessed: itemsProcessed,
          itemsAdded: itemsAdded,
          itemsUpdated: itemsUpdated,
          itemsDeleted: itemsDeleted,
          itemsSkipped: itemsSkipped,
          itemsLocalPending: itemsLocalPending,
          itemsFailed: 0,
          conflicts: allConflicts,
          errorMessage:
              'Certains groupes de sites ont des références locales dans différents modules',
        );
      } else {
        return SyncResult.success(
          itemsProcessed: itemsProcessed,
          itemsAdded: itemsAdded,
          itemsUpdated: itemsUpdated,
          itemsDeleted: itemsDeleted,
          itemsSkipped: itemsSkipped,
          itemsLocalPending: itemsLocalPending,
        );
      }
    } catch (error) {
      print(
          'Erreur lors de la synchronisation des groupes de sites par module: $error');
      return SyncResult.failure(
        errorMessage: 'Erreur: $error',
      );
    }
  }

  @override
  Future<void> incrementalSyncSiteGroupsAndSitesGroupModules(
      String token) async {
    try {
      // Récupérer uniquement les modules marqués comme téléchargés
      final modules = await modulesDatabase.getDownloadedModules();

      if (modules.isEmpty) {
        print(
            'Aucun module téléchargé trouvé, synchronisation des groupes de sites ignorée');
        return;
      }

      // Get existing site groups to determine what's new
      final existingSiteGroups = await database.getAllSiteGroups();
      final existingSiteGroupIds =
          existingSiteGroups.map((sg) => sg.idSitesGroup).toSet();

      // Get existing site group modules to determine what relationships are new
      final existingSiteGroupModules = await database.getAllSiteGroupModules();
      final existingSiteGroupModuleKeys = existingSiteGroupModules
          .map((sgm) => '${sgm.idSitesGroup}_${sgm.idModule}')
          .toSet();

      // Maps to store site groups and relationships data
      final Map<int, SiteGroup> remoteSiteGroups = {};
      final Map<String, SitesGroupModule> remoteSiteGroupModuleMap = {};
      final Set<int> remotelyAccessibleSiteGroupIds = {};

      // For each module, fetch its site groups
      print(
          'Synchronisation des groupes de sites pour ${modules.length} modules téléchargés');

      // Modules dont le fetch a échoué OU qui ont renvoyé 0 alors qu'on avait
      // du local : on exclut leurs groupes locaux du calcul "à supprimer".
      // Une sync ratée ne doit jamais détruire de données.
      final Set<int> skippedModuleIds = {};

      for (final module in modules) {
        if (module.moduleCode == null) continue;

        try {
          print(
              'Fetching site groups for module: ${module.moduleCode} (${module.moduleLabel})');

          // Fetch site groups for this module
          final siteGroups =
              await api.fetchSiteGroupsForModule(module.moduleCode!, token);

          print(
              'Found ${siteGroups.length} site groups for module ${module.moduleCode}');

          // Protection : si le serveur renvoie 0 alors qu'on a du local pour
          // ce module, on ne fait pas confiance au diff (incident silencieux).
          if (siteGroups.isEmpty) {
            final localCountForModule = existingSiteGroupModules
                .where((sgm) => sgm.idModule == module.id)
                .length;
            if (localCountForModule > 0) {
              print(
                  'Module ${module.moduleCode}: serveur renvoie 0 groupes '
                  'alors qu\'on en a $localCountForModule localement. '
                  'Skip défensif.');
              skippedModuleIds.add(module.id);
              continue;
            }
          }

          // Process all site groups from remote API
          for (final siteGroup in siteGroups) {
            final domainSiteGroup = siteGroup.siteGroup.toDomain();
            remoteSiteGroups[domainSiteGroup.idSitesGroup] = domainSiteGroup;
            remotelyAccessibleSiteGroupIds.add(domainSiteGroup.idSitesGroup);

            // Create site-group-module relationship key
            final relationshipKey =
                '${domainSiteGroup.idSitesGroup}_${module.id}';
            remoteSiteGroupModuleMap[relationshipKey] = SitesGroupModule(
              idSitesGroup: domainSiteGroup.idSitesGroup,
              idModule: module.id,
            );
          }
        } catch (e) {
          print(
              'Error incrementally fetching site groups for module ${module.moduleCode}: $e');
          // Exclure ce module du calcul de suppression pour préserver son local
          skippedModuleIds.add(module.id);
          continue;
        }
      }

      // Track site group IDs that are associated with downloaded modules,
      // EN EXCLUANT les modules dont le fetch a échoué ou a renvoyé un
      // "0 suspect" : leurs groupes locaux ne doivent pas être candidats
      // à suppression.
      final Set<int> downloadedModuleSiteGroupIds = {};
      for (final module in modules) {
        if (skippedModuleIds.contains(module.id)) continue;
        final siteGroupModulesForThisModule =
            existingSiteGroupModules.where((sgm) => sgm.idModule == module.id);
        downloadedModuleSiteGroupIds.addAll(
            siteGroupModulesForThisModule.map((sgm) => sgm.idSitesGroup));
      }

      // 1. Identify site groups to ADD (exist remotely but not locally)
      final siteGroupsToAdd = remoteSiteGroups.values
          .where((sg) => !existingSiteGroupIds.contains(sg.idSitesGroup))
          .toList();

      // 2. Identify site groups to DELETE (exist locally in downloaded modules but no longer accessible remotely)
      final siteGroupsToDelete = downloadedModuleSiteGroupIds
          .where((siteGroupId) =>
              !remotelyAccessibleSiteGroupIds.contains(siteGroupId))
          .toList();

      // 3. Identify site groups to UPDATE (exist both locally and remotely)
      final siteGroupsToUpdate = remoteSiteGroups.values
          .where((sg) => existingSiteGroupIds.contains(sg.idSitesGroup))
          .toList();

      // 4. Identify site-group-module relationships to ADD and DELETE
      final siteGroupModulesToAdd =
          remoteSiteGroupModuleMap.values.where((sgm) {
        final key = '${sgm.idSitesGroup}_${sgm.idModule}';
        return !existingSiteGroupModuleKeys.contains(key);
      }).toList();

      // Only delete site-group-module relationships for downloaded modules,
      // et jamais pour un module dont le fetch a échoué (skippedModuleIds).
      final siteGroupModulesToDelete = existingSiteGroupModules.where((sgm) {
        // Only consider relationships for downloaded modules
        if (!modules.any((m) => m.id == sgm.idModule)) {
          return false;
        }
        if (skippedModuleIds.contains(sgm.idModule)) {
          return false;
        }
        final key = '${sgm.idSitesGroup}_${sgm.idModule}';
        return !remoteSiteGroupModuleMap.containsKey(key);
      }).toList();

      print(
          'À ajouter: ${siteGroupsToAdd.length} groupes de sites, ${siteGroupModulesToAdd.length} relations groupe-module');
      print(
          'Groupes de sites à supprimer des modules téléchargés: ${siteGroupsToDelete.length}');
      print(
          'Relations groupe-module à supprimer: ${siteGroupModulesToDelete.length}');
      print('À mettre à jour: ${siteGroupsToUpdate.length} groupes de sites');

      // 5. Perform database operations

      // Delete site-group-module relationships first
      for (final relationship in siteGroupModulesToDelete) {
        await database.deleteSiteGroupModule(
            relationship.idSitesGroup, relationship.idModule);
      }

      // Now check which site groups can be completely deleted (no remaining module associations)
      for (final siteGroupId in siteGroupsToDelete) {
        print('Vérification suppression groupe de sites $siteGroupId');

        // Check if the site group is still linked to any module
        final remainingSiteGroupModules =
            await database.getSiteGroupModulesBySiteGroupId(siteGroupId);

        if (remainingSiteGroupModules.isEmpty) {
          // This site group isn't linked to any module anymore, completely remove it
          // Note: Les compléments de sites ont déjà été mis à jour lors de la synchronisation des sites (qui précède celle des groupes)
          await database.deleteSiteGroup(siteGroupId);
          print(
              'Groupe de sites $siteGroupId supprimé - plus lié à aucun module');
        } else {
          print(
              'Groupe de sites $siteGroupId conservé - encore lié à ${remainingSiteGroupModules.length} module(s)');
        }
      }

      // Add new site groups
      if (siteGroupsToAdd.isNotEmpty) {
        await database.insertSiteGroups(siteGroupsToAdd);
      }

      // Add new site-group-module relationships
      if (siteGroupModulesToAdd.isNotEmpty) {
        await database.insertSiteGroupModules(siteGroupModulesToAdd);
      }

      // Update existing site groups
      for (final siteGroup in siteGroupsToUpdate) {
        await database.updateSiteGroup(siteGroup);
      }

      print(
          'Synchronisation incrémentale des groupes de sites terminée pour tous les modules téléchargés');
    } catch (error) {
      print('Erreur lors de la synchronisation des groupes de sites: $error');
      throw Exception('Failed to incrementally sync site groups');
    }
  }

  @override
  Future<List<SiteGroup>> getSiteGroups() async {
    try {
      final groups = await database.getAllSiteGroups();
      return groups;
    } catch (error) {
      print('Error getting site groups: $error');
      throw Exception('Failed to get site groups');
    }
  }

    @override
  Future<SiteGroup?> getSiteGroupsById(int siteGroupId) async {
     try {
      return await database.getSiteGroupById(siteGroupId);
    } catch (error) {
      print('Error getting site group: $error');
      throw Exception('Failed to get site group');
    }
  }


  @override
  Future<List<BaseSite>> getSitesBySiteGroup(int siteGroupId) async {
    try {
      return await database.getSitesBySiteGroup(siteGroupId);
    } catch (error) {
      print('Error getting sites by site group: $error');
      throw Exception('Failed to get sites by site group');
    }
  }

  @override
  Future<List<BaseSite>> getSitesBySiteGroupAndModule(
      int siteGroupId, int moduleId) async {
    try {
      return await database.getSitesBySiteGroupAndModule(
          siteGroupId, moduleId);
    } catch (error) {
      print('Error getting sites by site group and module: $error');
      throw Exception('Failed to get sites by site group and module');
    }
  }

  @override
  Future<List<BaseSite>> getOrphanSitesByModuleId(int moduleId) async {
    try {
      return await database.getOrphanSitesByModuleId(moduleId);
    } catch (error) {
      print('Error getting orphan sites by module: $error');
      throw Exception('Failed to get orphan sites by module');
    }
  }

  @override
  Future<List<SiteComplement>> getAllSiteComplements() async {
    try {
      return await database.getAllSiteComplements();
    } catch (error) {
      print('Error getting all site complements: $error');
      throw Exception('Failed to get all site complements');
    }
  }

  @override
  Future<BaseSite?> getSiteById(int siteId) async {
    try {
      return await database.getSiteById(siteId);
    } catch (error) {
      print('Error getting site by id: $error');
      throw Exception('Failed to get site by id');
    }
  }

  @override
  Future<SiteGroup?> getSiteGroupById(int siteGroupId) async {
    try {
      return await database.getSiteGroupById(siteGroupId);
    } catch (error) {
      print('Error getting site group by id: $error');
      throw Exception('Failed to get site group by id');
    }
  }

  @override
  Future<List<BaseSite>> getLocalSitesByModuleCode(String moduleCode) async {
    try {
      print('[getLocalSitesByModuleCode] Recherche sites locaux pour module: $moduleCode');

      // 1. Récupérer le module par son code
      final modules = await modulesDatabase.getDownloadedModules();
      print('[getLocalSitesByModuleCode] Modules téléchargés: ${modules.map((m) => '${m.moduleCode}(id=${m.id})').join(', ')}');

      final module = modules.where((m) => m.moduleCode == moduleCode).firstOrNull;

      if (module == null) {
        print('[getLocalSitesByModuleCode] Module $moduleCode non trouvé dans les modules téléchargés');
        return [];
      }

      print('[getLocalSitesByModuleCode] Module trouvé: ${module.moduleCode} avec id=${module.id}');

      // 2. Récupérer les site_modules pour ce module
      final siteModules = await database.getSiteModulesByModuleId(module.id);
      final siteIds = siteModules.map((sm) => sm.idSite).toSet();
      print('[getLocalSitesByModuleCode] Site_modules pour module.id=${module.id}: ${siteIds.length} sites (IDs: ${siteIds.join(', ')})');

      // 3. Récupérer les sites et filtrer ceux qui sont locaux
      final localSites = <BaseSite>[];
      for (final siteId in siteIds) {
        final site = await database.getSiteById(siteId);
        if (site != null) {
          print('[getLocalSitesByModuleCode] Site $siteId: isLocal=${site.isLocal}, serverSiteId=${site.serverSiteId}');
          if (site.isLocal == true) {
            localSites.add(site);
          }
        } else {
          print('[getLocalSitesByModuleCode] Site $siteId non trouvé dans la base');
        }
      }

      print('[getLocalSitesByModuleCode] Sites locaux trouvés: ${localSites.length}');

      return localSites;
    } catch (error) {
      print('Error getting local sites by module code: $error');
      throw Exception('Failed to get local sites by module code');
    }
  }

  @override
  Future<void> updateSiteServerId(int localSiteId, int serverSiteId) async {
    try {
      await database.updateSiteServerId(localSiteId, serverSiteId);
    } catch (error) {
      print('Error updating site server id: $error');
      throw Exception('Failed to update site server id');
    }
  }

  @override
  Future<List<SiteGroup>> getLocalSiteGroupsByModuleCode(String moduleCode) async {
    try {
      print('[getLocalSiteGroupsByModuleCode] Recherche groupes de sites locaux pour module: $moduleCode');

      // 1. Récupérer le module par son code
      final modules = await modulesDatabase.getDownloadedModules();
      final module = modules.where((m) => m.moduleCode == moduleCode).firstOrNull;

      if (module == null) {
        print('[getLocalSiteGroupsByModuleCode] Module $moduleCode non trouvé dans les modules téléchargés');
        return [];
      }

      print('[getLocalSiteGroupsByModuleCode] Module trouvé: ${module.moduleCode} avec id=${module.id}');

      // 2. Récupérer les groupes de sites pour ce module
      final siteGroups = await database.getSiteGroupsByModuleId(module.id);
      print('[getLocalSiteGroupsByModuleCode] Groupes de sites pour module.id=${module.id}: ${siteGroups.length}');

      // 3. Filtrer ceux qui sont locaux
      final localSiteGroups = siteGroups.where((g) => g.isLocal == true).toList();
      print('[getLocalSiteGroupsByModuleCode] Groupes de sites locaux trouvés: ${localSiteGroups.length}');

      return localSiteGroups;
    } catch (error) {
      print('Error getting local site groups by module code: $error');
      throw Exception('Failed to get local site groups by module code');
    }
  }

  @override
  Future<void> updateSiteGroupServerId(int localSiteGroupId, int serverSiteGroupId) async {
    try {
      await database.updateSiteGroupServerId(localSiteGroupId, serverSiteGroupId);
    } catch (error) {
      print('Error updating site group server id: $error');
      throw Exception('Failed to update site group server id');
    }
  }

  @override
  Future<void> updateSiteComplementsGroupId(int oldGroupId, int newGroupId) async {
    try {
      await database.updateSiteComplementsGroupId(oldGroupId, newGroupId);
    } catch (error) {
      print('Error updating site complements group id: $error');
      throw Exception('Failed to update site complements group id');
    }
  }

  @override
  Future<SiteComplement?> getSiteComplementBySiteId(int siteId) async {
    try {
      return await database.getSiteComplementBySiteId(siteId);
    } catch (error) {
      print('Error getting site complement by site id: $error');
      throw Exception('Failed to get site complement by site id');
    }
  }

  // Écritures locales (saisie sur l'appareil). Les erreurs de la base
  // remontent telles quelles : ce sont les use cases qui décident de les
  // propager ou de les convertir en échec.

  @override
  Future<int> createSite(BaseSite site) => database.insertSite(site);

  @override
  Future<void> updateSite(BaseSite site) => database.updateSite(site);

  @override
  Future<void> deleteSite(int siteId) => database.deleteSite(siteId);

  @override
  Future<void> linkSiteToModule(int siteId, int moduleId) =>
      database.insertSiteModule(SiteModule(idSite: siteId, idModule: moduleId));

  @override
  Future<void> saveSiteComplement(SiteComplement complement) =>
      database.insertSiteComplements([complement]);

  @override
  Future<int> createSiteGroup(SiteGroup siteGroup) =>
      database.insertSiteGroup(siteGroup);

  @override
  Future<void> updateSiteGroup(SiteGroup siteGroup) =>
      database.updateSiteGroup(siteGroup);

  @override
  Future<void> deleteSiteGroup(int siteGroupId) =>
      database.deleteSiteGroup(siteGroupId);

  @override
  Future<void> linkSiteGroupToModule(int siteGroupId, int moduleId) =>
      database.insertSiteGroupModule(
          SitesGroupModule(idSitesGroup: siteGroupId, idModule: moduleId));

  @override
  Future<Set<int>> getModuleIdsWithUnsyncedSitesOrGroups() =>
      database.getModuleIdsWithUnsyncedSitesOrGroups();
}
