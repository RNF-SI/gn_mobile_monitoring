import 'package:drift/drift.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/cor_site_module_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/cor_sites_group_module_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/t_base_site_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/t_site_complement_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/t_sites_group_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/tables/cor_site_module.dart';
import 'package:gn_mobile_monitoring/data/db/tables/cor_sites_group_module.dart';
import 'package:gn_mobile_monitoring/data/db/tables/t_base_sites.dart';
import 'package:gn_mobile_monitoring/data/db/tables/t_sites_complements.dart';
import 'package:gn_mobile_monitoring/data/db/tables/t_sites_groups.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/site_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sites_group_module.dart';

part 'sites_dao.g.dart';

@DriftAccessor(tables: [
  TBaseSites,
  TSiteComplements,
  TSitesGroups,
  CorSitesGroupModuleTable,
  CorSiteModuleTable
])
class SitesDao extends DatabaseAccessor<AppDatabase> with _$SitesDaoMixin {
  SitesDao(super.db);

  /// Operations for TBaseSites

  // Fetch all sites
  Future<List<BaseSite>> getAllSites() async {
    final dbSites = await select(tBaseSites).get();
    return dbSites.map((e) => e.toDomain()).toList();
  }
  // Get site by ID
  Future<BaseSite?> getSitesById(int siteId) async {
    final query = select(tBaseSites)
      ..where((tbl) => tbl.idBaseSite.equals(siteId));
    final result = await query.getSingleOrNull();
    if (result == null) return null;
    return result.toDomain();
  }
  
  // Get site table by ID
  Future<TBaseSite?> getSiteById(int siteId) async {
     return await (select(tBaseSites)
          ..where((tbl) => tbl.idBaseSite.equals(siteId)))
        .getSingleOrNull();
  }

  // Get site entity by ID
  Future<TBaseSite?> getSiteEntityById(int siteId) async {
     return await (select(tBaseSites)
          ..where((tbl) => tbl.idBaseSite.equals(siteId)))
        .getSingleOrNull();
  }


    /// Récupère les données complémentaires d'un site
  Future<TSiteComplement?> getSiteComplementById(
      int siteId) async {
    return await (select(tSiteComplements)
          ..where((tbl) => tbl.idBaseSite.equals(siteId)))
        .getSingleOrNull();
  }

  // Insert multiple sites
  Future<void> insertSites(List<BaseSite> sites) async {
    final dbEntities = sites.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.insertAll(tBaseSites, dbEntities);
    });
  }

  // Insert a single site and return its ID
  Future<int> insertSite(BaseSite site) async {
    final dbEntity = site.toDatabaseEntity();
    return await into(tBaseSites).insert(dbEntity);
  }

  // Update a single site
  Future<void> updateSite(BaseSite site) async {
    final dbEntity = site.toDatabaseEntity();
    await update(tBaseSites).replace(dbEntity);
  }

  // Update several sites in one batch
  Future<void> updateSites(List<BaseSite> sites) async {
    final dbEntities = sites.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.replaceAll(tBaseSites, dbEntities);
    });
  }

  // Delete a single site
  Future<void> deleteSite(int siteId) async {
    await (delete(tBaseSites)..where((tbl) => tbl.idBaseSite.equals(siteId)))
        .go();
  }

  // Clear all sites
  Future<void> clearSites() async {
    try {
      await delete(tBaseSites).go();
    } catch (e) {
      throw Exception("Failed to clear sites: ${e.toString()}");
    }
  }

  /// Operations for TSiteComplements

  // Fetch all site complements
  Future<List<SiteComplement>> getAllComplements() async {
    final dbComplements = await select(tSiteComplements).get();
    return dbComplements.map((e) => e.toDomain()).toList();
  }

  // Insert multiple site complements
  Future<void> insertComplements(List<SiteComplement> complements) async {
    final dbEntities = complements.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.insertAll(tSiteComplements, dbEntities, mode: InsertMode.insertOrReplace);
    });
  }

  // Clear all site complements
  Future<void> clearComplements() async {
    try {
      await delete(tSiteComplements).go();
    } catch (e) {
      throw Exception("Failed to clear site complements: ${e.toString()}");
    }
  }

  /// Récupère un site avec ses données complémentaires
  Future<Map<String, dynamic>> getSiteWithComplement(
      int siteId) async {
    final site = await getSiteById(siteId);
    if (site == null) {
      throw Exception('Site not found');
    }

    final complement = await getSiteComplementById(siteId);

    return {
      'observation': site,
      'complement': complement,
    };
  }
  
  
  // Delete a site complement
  Future<void> deleteSiteComplement(int siteId) async {
    try {
      await (delete(tSiteComplements)
            ..where((tbl) => tbl.idBaseSite.equals(siteId)))
          .go();
    } catch (e) {
      throw Exception("Failed to delete site complement for site $siteId: ${e.toString()}");
    }
  }

  /// Operations for TSitesGroups
  
   // Get site group by ID
  Future<SiteGroup?> getSiteGroupById(int siteGroupId) async {
    final query = select(tSitesGroups)
      ..where((tbl) => tbl.idSitesGroup.equals(siteGroupId));
    final result = await query.getSingleOrNull();
    if (result == null) return null;
    return result.toDomain();
  }

  // Fetch all site groups
  Future<List<SiteGroup>> getAllGroups() async {
    final dbGroups = await select(tSitesGroups).get();
    return dbGroups.map((e) => e.toDomain()).toList();
  }

  // Insert a single site^group and return its ID
  Future<int> insertSiteGroup(SiteGroup siteGroup) async {
    final dbEntity = siteGroup.toDatabaseEntity();
    return await into(tSitesGroups).insert(dbEntity);
  }
  
  // Insert multiple site groups
  Future<void> insertGroups(List<SiteGroup> groups) async {
    final dbEntities = groups.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.insertAll(tSitesGroups, dbEntities);
    });
  }

  // Update a single site group
  Future<void> updateSiteGroup(SiteGroup siteGroup) async {
    final dbEntity = siteGroup.toDatabaseEntity();
    await update(tSitesGroups).replace(dbEntity);
  }

  // Delete a single site group
  Future<void> deleteSiteGroup(int siteGroupId) async {
    await transaction(() async {
      // Sans quoi l'association reste et pointe vers un groupe disparu.
      await (delete(corSitesGroupModuleTable)
            ..where((tbl) => tbl.idSitesGroup.equals(siteGroupId)))
          .go();
      await (delete(tSitesGroups)
            ..where((tbl) => tbl.idSitesGroup.equals(siteGroupId)))
          .go();
    });
  }

  // Clear all site groups
  Future<void> clearGroups() async {
    try {
      await delete(tSitesGroups).go();
    } catch (e) {
      throw Exception("Failed to clear site groups: ${e.toString()}");
    }
  }

  Future<List<BaseSite>> getSitesForModule(int moduleId) async {
    // TODO: Implement this
    return [];
  }

  // Fetch all site groups for a specific module
  Future<List<SiteGroup>> getGroupsForModule(int moduleId) async {
    // TODO: Implement this
    return [];
  }

  Future<int> insertSiteGroupModule(SitesGroupModule siteGroupModule) async {
    final dbEntity = siteGroupModule.toDatabaseEntity();
    return await into(corSitesGroupModuleTable).insert(dbEntity);
  }

  Future<void> insertSitesGroupModules(List<SitesGroupModule> modules) async {
    final dbEntities = modules.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.insertAll(corSitesGroupModuleTable, dbEntities);
    });
  }

  Future<void> deleteSiteGroupModule(int siteGroupId, int moduleId) async {
    await (delete(corSitesGroupModuleTable)
          ..where((tbl) =>
              tbl.idSitesGroup.equals(siteGroupId) &
              tbl.idModule.equals(moduleId)))
        .go();
  }

  Future<List<SitesGroupModule>> getAllSiteGroupModules() async {
    final results = await select(corSitesGroupModuleTable).get();
    return results
        .map((e) => SitesGroupModule(
              idSitesGroup: e.idSitesGroup,
              idModule: e.idModule,
            ))
        .toList();
  }

  Future<void> clearSitesGroupModules() async {
    try {
      await delete(corSitesGroupModuleTable).go();
    } catch (e) {
      throw Exception("Failed to clear site group modules: ${e.toString()}");
    }
  }

  /// IDs des modules ayant au moins un site ou un groupe de sites créé sur
  /// l'appareil et pas encore téléversé (isLocal sans ID serveur).
  /// Complète `getModuleIdsWithUnsyncedVisits` : un site ou un groupe créé
  /// sans visite doit aussi rendre son module « à téléverser » (#204).
  Future<Set<int>> getModuleIdsWithUnsyncedSitesOrGroups() async {
    final sitesQuery = selectOnly(corSiteModuleTable, distinct: true).join([
      innerJoin(tBaseSites,
          tBaseSites.idBaseSite.equalsExp(corSiteModuleTable.idBaseSite)),
    ])
      ..addColumns([corSiteModuleTable.idModule])
      ..where(tBaseSites.isLocal.equals(true) & tBaseSites.serverSiteId.isNull());
    final groupsQuery =
        selectOnly(corSitesGroupModuleTable, distinct: true).join([
      innerJoin(
          tSitesGroups,
          tSitesGroups.idSitesGroup
              .equalsExp(corSitesGroupModuleTable.idSitesGroup)),
    ])
          ..addColumns([corSitesGroupModuleTable.idModule])
          ..where(tSitesGroups.isLocal.equals(true) &
              tSitesGroups.serverSiteGroupId.isNull());

    final siteModules = (await sitesQuery.get())
        .map((r) => r.read(corSiteModuleTable.idModule));
    final groupModules = (await groupsQuery.get())
        .map((r) => r.read(corSitesGroupModuleTable.idModule));
    return {...siteModules, ...groupModules}.whereType<int>().toSet();
  }

  Future<List<SiteGroup>> getGroupsByModuleId(int moduleId) async {
    // Jointure interne : une association vers un groupe absent est ignorée.
    final query = select(corSitesGroupModuleTable).join([
      innerJoin(
          tSitesGroups,
          tSitesGroups.idSitesGroup
              .equalsExp(corSitesGroupModuleTable.idSitesGroup))
    ]);
    query.where(corSitesGroupModuleTable.idModule.equals(moduleId));
    final results = await query.map((row) => row.readTable(tSitesGroups)).get();
    return results.map((e) => e.toDomain()).toList();
  }
  
  Future<List<SitesGroupModule>> getSiteGroupModulesBySiteGroupId(int siteGroupId) async {
    final query = select(corSitesGroupModuleTable)
      ..where((tbl) => tbl.idSitesGroup.equals(siteGroupId));
    final results = await query.get();
    return results
        .map((e) => SitesGroupModule(
              idSitesGroup: e.idSitesGroup,
              idModule: e.idModule,
            ))
        .toList();
  }

  Future<List<BaseSite>> getSitesByModuleId(int moduleId) async {
    // Jointure interne : une association vers un site absent est ignorée.
    final query = select(corSiteModuleTable).join([
      innerJoin(tBaseSites,
          tBaseSites.idBaseSite.equalsExp(corSiteModuleTable.idBaseSite))
    ]);
    query.where(corSiteModuleTable.idModule.equals(moduleId));
    final results = await query.map((row) => row.readTable(tBaseSites)).get();
    return results.map((e) => e.toDomain()).toList();
  }

  /// Sites du module qui n'appartiennent à aucun groupe.
  /// Correspond à la vue "Sites" sur GeoNature web quand des groupes existent
  /// aussi : ces sites doivent apparaître dans un onglet dédié (issue #157).
  ///
  /// Un site est considéré orphelin si :
  ///   - il n'a pas d'entrée dans t_sites_complements, OU
  ///   - son id_sites_group est NULL dans t_sites_complements.
  Future<List<BaseSite>> getOrphanSitesByModuleId(int moduleId) async {
    final query = select(tBaseSites).join([
      innerJoin(
          corSiteModuleTable,
          corSiteModuleTable.idBaseSite.equalsExp(tBaseSites.idBaseSite) &
              corSiteModuleTable.idModule.equals(moduleId)),
      leftOuterJoin(tSiteComplements,
          tSiteComplements.idBaseSite.equalsExp(tBaseSites.idBaseSite)),
    ]);
    query.where(tSiteComplements.idSitesGroup.isNull());
    final results = await query.map((row) => row.readTable(tBaseSites)).get();
    return results.map((e) => e.toDomain()).toList();
  }

  Future<List<SiteModule>> getAllSiteModules() async {
    final results = await select(corSiteModuleTable).get();
    return results
        .map((e) => SiteModule(
              idSite: e.idBaseSite,
              idModule: e.idModule,
            ))
        .toList();
  }

  Future<void> insertSitesModules(List<SiteModule> modules) async {
    final dbEntities = modules.map((e) => e.toDatabaseEntity()).toList();
    await batch((batch) {
      batch.insertAll(corSiteModuleTable, dbEntities);
    });
  }
  
  Future<void> insertSiteModule(SiteModule module) async {
    final dbEntity = module.toDatabaseEntity();
    await into(corSiteModuleTable).insert(dbEntity);
  }

  Future<void> deleteSiteModule(int siteId, int moduleId) async {
    await (delete(corSiteModuleTable)
          ..where((tbl) =>
              tbl.idBaseSite.equals(siteId) & tbl.idModule.equals(moduleId)))
        .go();
  }

  Future<void> clearSitesModules() async {
    try {
      await delete(corSiteModuleTable).go();
    } catch (e) {
      throw Exception("Failed to clear site modules: ${e.toString()}");
    }
  }
  
  Future<List<SiteModule>> getSiteModulesByModuleId(int moduleId) async {
    final query = select(corSiteModuleTable)
      ..where((tbl) => tbl.idModule.equals(moduleId));
    final results = await query.get();
    return results
        .map((e) => SiteModule(
              idSite: e.idBaseSite,
              idModule: e.idModule,
            ))
        .toList();
  }
  
  Future<List<SiteModule>> getSiteModulesBySiteId(int siteId) async {
    final query = select(corSiteModuleTable)
      ..where((tbl) => tbl.idBaseSite.equals(siteId));
    final results = await query.get();
    return results
        .map((e) => SiteModule(
              idSite: e.idBaseSite,
              idModule: e.idModule,
            ))
        .toList();
  }

  /// Check if a site belongs to other modules besides the specified one
  Future<bool> siteHasOtherModuleReferences(int siteId, int excludeModuleId) async {
    final query = select(corSiteModuleTable)
      ..where((tbl) => tbl.idBaseSite.equals(siteId) & tbl.idModule.isNotValue(excludeModuleId));
    final results = await query.get();
    return results.isNotEmpty;
  }

  /// Check if a site group belongs to other modules besides the specified one
  Future<bool> siteGroupHasOtherModuleReferences(int siteGroupId, int excludeModuleId) async {
    final query = select(corSitesGroupModuleTable)
      ..where((tbl) => tbl.idSitesGroup.equals(siteGroupId) & tbl.idModule.isNotValue(excludeModuleId));
    final results = await query.get();
    return results.isNotEmpty;
  }

  /// Delete a site completely with all its related data (respects FK constraints)
  Future<void> deleteSiteCompletely(int siteId) async {
    // Delete site complement first (FK constraint)
    await deleteSiteComplement(siteId);
    
    // Then delete the site itself
    await deleteSite(siteId);
  }


  /// Get all sites that belong to a specific site group
  Future<List<BaseSite>> getSitesBySiteGroup(int siteGroupId) async {
    final query = select(tBaseSites).join([
      leftOuterJoin(
          tSiteComplements,
          tSiteComplements.idBaseSite.equalsExp(tBaseSites.idBaseSite))
    ]);
    query.where(tSiteComplements.idSitesGroup.equals(siteGroupId));
    final results = await query.map((row) => row.readTable(tBaseSites)).get();
    return results.map((e) => e.toDomain()).toList();
  }

  /// Get sites that belong to a site group AND are associated with a module
  /// via cor_site_module. Used when listing a site group's sites in the context
  /// of a given module (mirrors what GeoNature web does).
  Future<List<BaseSite>> getSitesBySiteGroupAndModule(
      int siteGroupId, int moduleId) async {
    final query = select(tBaseSites).join([
      innerJoin(
          tSiteComplements,
          tSiteComplements.idBaseSite.equalsExp(tBaseSites.idBaseSite) &
              tSiteComplements.idSitesGroup.equals(siteGroupId)),
      innerJoin(
          corSiteModuleTable,
          corSiteModuleTable.idBaseSite.equalsExp(tBaseSites.idBaseSite) &
              corSiteModuleTable.idModule.equals(moduleId)),
    ]);
    final results = await query.map((row) => row.readTable(tBaseSites)).get();
    return results.map((e) => e.toDomain()).toList();
  }

  /// Get site complements for sites belonging to a specific module
  Future<List<SiteComplement>> getSiteComplementsByModuleId(int moduleId) async {
    final query = select(tSiteComplements).join([
      leftOuterJoin(
          corSiteModuleTable,
          corSiteModuleTable.idBaseSite.equalsExp(tSiteComplements.idBaseSite))
    ]);
    query.where(corSiteModuleTable.idModule.equals(moduleId));
    final results = await query.map((row) => row.readTable(tSiteComplements)).get();
    return results.map((e) => e.toDomain()).toList();
  }

  /// Updates the server site ID after successful sync
  Future<void> updateSiteServerId(int localSiteId, int serverSiteId) async {
    await (update(tBaseSites)..where((tbl) => tbl.idBaseSite.equals(localSiteId)))
        .write(TBaseSitesCompanion(
      serverSiteId: Value(serverSiteId),
    ));
  }

  /// Updates the server site group ID after successful sync
  Future<void> updateSiteGroupServerId(int localSiteGroupId, int serverSiteGroupId) async {
    await (update(tSitesGroups)..where((tbl) => tbl.idSitesGroup.equals(localSiteGroupId)))
        .write(TSitesGroupsCompanion(
      serverSiteGroupId: Value(serverSiteGroupId),
    ));
  }

  /// Updates idSitesGroup references in site complements when a local group gets a server ID
  Future<void> updateSiteComplementsGroupId(int oldGroupId, int newGroupId) async {
    await (update(tSiteComplements)..where((tbl) => tbl.idSitesGroup.equals(oldGroupId)))
        .write(TSiteComplementsCompanion(
      idSitesGroup: Value(newGroupId),
    ));
  }

  // ---------------------------------------------------------------------------
  // Renumérotation (#261, #262)
  // ---------------------------------------------------------------------------

  /// Sites et groupes créés sur le téléphone (envoyés ou non).
  Future<List<BaseSite>> getLocallyCreatedSites() async {
    final rows = await (select(tBaseSites)
          ..where((t) => t.isLocal.equals(true)))
        .get();
    return rows.map((e) => e.toDomain()).toList();
  }

  Future<List<SiteGroup>> getLocallyCreatedSiteGroups() async {
    final rows = await (select(tSitesGroups)
          ..where((t) => t.isLocal.equals(true)))
        .get();
    return rows.map((e) => e.toDomain()).toList();
  }

  Future<int> maxSiteId() async {
    final max = tBaseSites.idBaseSite.max();
    final row = await (selectOnly(tBaseSites)..addColumns([max])).getSingle();
    return row.read(max) ?? 0;
  }

  Future<int> maxSiteGroupId() async {
    final max = tSitesGroups.idSitesGroup.max();
    final row = await (selectOnly(tSitesGroups)..addColumns([max])).getSingle();
    return row.read(max) ?? 0;
  }

  /// Donne au site [from] l'identifiant [to], avec ses visites, son
  /// complément, ses modules et ses types. Si un site [to] existe déjà (copie
  /// téléchargée du même site), [from] y est fusionné : ses visites et ses
  /// modules passent sur [to], le reste de [from] est supprimé.
  Future<void> moveSiteId(int from, int to) async {
    if (from == to) return;
    final app = attachedDatabase;
    await transaction(() async {
      final targetExists = await getSitesById(to) != null;

      await (update(app.tBaseVisits)..where((t) => t.idBaseSite.equals(from)))
          .write(TBaseVisitsCompanion(idBaseSite: Value(to)));

      final targetComplement = await (select(tSiteComplements)
            ..where((t) => t.idBaseSite.equals(to)))
          .getSingleOrNull();
      if (targetExists || targetComplement != null) {
        await (delete(tSiteComplements)
              ..where((t) => t.idBaseSite.equals(from)))
            .go();
      } else {
        await (update(tSiteComplements)
              ..where((t) => t.idBaseSite.equals(from)))
            .write(TSiteComplementsCompanion(idBaseSite: Value(to)));
      }

      // Pas de clé unique sur ces tables dans les bases existantes : on
      // vérifie avant d'ajouter.
      final modules = await (select(corSiteModuleTable)
            ..where((t) => t.idBaseSite.equals(from)))
          .get();
      final targetModules = (await (select(corSiteModuleTable)
                ..where((t) => t.idBaseSite.equals(to)))
              .get())
          .map((m) => m.idModule)
          .toSet();
      for (final m in modules) {
        if (targetModules.add(m.idModule)) {
          await into(corSiteModuleTable).insert(
              CorSiteModuleTableCompanion.insert(
                  idBaseSite: to, idModule: m.idModule));
        }
      }
      await (delete(corSiteModuleTable)
            ..where((t) => t.idBaseSite.equals(from)))
          .go();

      final types = await (select(app.corSiteTypeTable)
            ..where((t) => t.idBaseSite.equals(from)))
          .get();
      final targetTypes = (await (select(app.corSiteTypeTable)
                ..where((t) => t.idBaseSite.equals(to)))
              .get())
          .map((t) => t.idNomenclatureTypeSite)
          .toSet();
      for (final t in types) {
        if (targetTypes.add(t.idNomenclatureTypeSite)) {
          await into(app.corSiteTypeTable).insert(
              CorSiteTypeTableCompanion.insert(
                  idBaseSite: to,
                  idNomenclatureTypeSite: t.idNomenclatureTypeSite));
        }
      }
      await (delete(app.corSiteTypeTable)
            ..where((t) => t.idBaseSite.equals(from)))
          .go();

      if (targetExists) {
        await (delete(tBaseSites)..where((t) => t.idBaseSite.equals(from)))
            .go();
      } else {
        await (update(tBaseSites)..where((t) => t.idBaseSite.equals(from)))
            .write(TBaseSitesCompanion(idBaseSite: Value(to)));
      }
    });
  }

  /// Même chose pour un groupe de sites : ses sites (compléments) et ses
  /// modules suivent.
  Future<void> moveSiteGroupId(int from, int to) async {
    if (from == to) return;
    await transaction(() async {
      final targetExists = await getSiteGroupById(to) != null;

      await (update(tSiteComplements)
            ..where((t) => t.idSitesGroup.equals(from)))
          .write(TSiteComplementsCompanion(idSitesGroup: Value(to)));

      final modules = await (select(corSitesGroupModuleTable)
            ..where((t) => t.idSitesGroup.equals(from)))
          .get();
      final targetModules = (await (select(corSitesGroupModuleTable)
                ..where((t) => t.idSitesGroup.equals(to)))
              .get())
          .map((m) => m.idModule)
          .toSet();
      for (final m in modules) {
        if (targetModules.add(m.idModule)) {
          await into(corSitesGroupModuleTable).insert(
              CorSitesGroupModuleTableCompanion.insert(
                  idSitesGroup: to, idModule: m.idModule));
        }
      }
      await (delete(corSitesGroupModuleTable)
            ..where((t) => t.idSitesGroup.equals(from)))
          .go();

      if (targetExists) {
        await (delete(tSitesGroups)
              ..where((t) => t.idSitesGroup.equals(from)))
            .go();
      } else {
        await (update(tSitesGroups)
              ..where((t) => t.idSitesGroup.equals(from)))
            .write(TSitesGroupsCompanion(idSitesGroup: Value(to)));
      }
    });
  }
}
