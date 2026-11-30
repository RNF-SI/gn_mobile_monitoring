import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gn_mobile_monitoring/core/helpers/format_datetime.dart';
import 'package:gn_mobile_monitoring/core/helpers/json_parser_helper.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/modules_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/sites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/visites_database.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/base_visit_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/cor_visit_observer_mapper.dart';
import 'package:gn_mobile_monitoring/data/db/mapper/t_visit_complement_mapper.dart';
import 'package:gn_mobile_monitoring/data/entity/base_visit_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/cor_visit_observer_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/visit_complement_entity.dart';
import 'package:gn_mobile_monitoring/data/mapper/visit_complement_entity_mapper.dart';
// `VisiteEntityMapper` porte la conversion entité → domaine (normalisation
// des heures). Il définit aussi un `toCompanion()` homonyme de celui du
// mapper de base : ce dernier est donc appliqué explicitement plus bas.
import 'package:gn_mobile_monitoring/data/mapper/visite_entity_mapper.dart'
    as visit_mapper show VisiteEntityMapper, BaseVisitMapper;
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/model/visit_complement.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';

class VisitRepositoryImpl implements VisitRepository {
  final VisitesDatabase _visitesDatabase;
  final SitesDatabase _sitesDatabase;
  final ModulesDatabase _modulesDatabase;

  VisitRepositoryImpl(
      this._visitesDatabase, this._sitesDatabase, this._modulesDatabase);

  /// Construit la visite du domaine à partir de la ligne de la table, avec
  /// ses observateurs et, si [withData], ses données complémentaires (heures
  /// normalisées).
  Future<BaseVisit> _toDomainVisit(TBaseVisit row,
      {bool withData = false}) async {
    final observerIds = await getVisitObservers(row.idBaseVisit);

    Map<String, dynamic>? dataMap;
    if (withData) {
      final complementDb =
          await _visitesDatabase.getVisitComplementById(row.idBaseVisit);
      if (complementDb != null &&
          complementDb.data != null &&
          complementDb.data!.isNotEmpty) {
        // Parseur JSON robuste : gère les compléments mal sérialisés
        dataMap = JsonParserHelper.parseRobust(complementDb.data);
        if (dataMap == null) {
          debugPrint('Échec de tous les parsings pour: ${complementDb.data}');
        }
      }
    }

    final entity = row.toEntity().copyWith(
          observers: observerIds,
          data: _processTimeFieldsInDataMap(dataMap),
        );
    return visit_mapper.VisiteEntityMapper(entity).toDomain();
  }

  /// Entité à écrire en base. L'ID serveur n'est jamais écrit par la
  /// création ou la modification : seul [updateVisitServerId] le fixe.
  BaseVisitEntity _toWritableEntity(BaseVisit visit) =>
      visit_mapper.BaseVisitMapper(visit.copyWith(serverVisitId: null))
          .toEntity();

  @override
  Future<List<BaseVisit>> getAllVisits() async {
    final visits = await _visitesDatabase.getAllVisits();
    final result = <BaseVisit>[];
    for (final visit in visits) {
      result.add(await _toDomainVisit(visit));
    }
    return result;
  }

  @override
  Future<List<BaseVisit>> getVisitsByModuleCode(String moduleCode) async {
    try {
      // 1. Récupérer le module par son code
      final module = await _modulesDatabase.getModuleByCode(moduleCode);
      if (module == null) {
        debugPrint('Module $moduleCode non trouvé');
        return [];
      }

      // 2. Récupérer tous les sites du module
      final sites = await _sitesDatabase.getSitesByModuleId(module.id);
      if (sites.isEmpty) {
        return [];
      }

      // 3. Récupérer les visites de ces sites pour ce module
      final allVisits = <BaseVisit>[];
      for (final site in sites) {
        final visits = await _visitesDatabase.getVisitsBySiteIdAndModuleId(
            site.idBaseSite, module.id);
        for (final visit in visits) {
          allVisits.add(await _toDomainVisit(visit));
        }
      }

      return allVisits;
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération des visites du module $moduleCode: $e');
      return [];
    }
  }

  @override
  Future<List<BaseVisit>> getVisitsBySiteIdAndModuleId(
      int siteId, int moduleId) async {
    final visits =
        await _visitesDatabase.getVisitsBySiteIdAndModuleId(siteId, moduleId);
    final result = <BaseVisit>[];
    for (final visit in visits) {
      result.add(await _toDomainVisit(visit, withData: true));
    }
    return result;
  }

  @override
  Future<BaseVisit> getVisitById(int id) async {
    final visit = await _visitesDatabase.getVisitById(id);
    return _toDomainVisit(visit);
  }

  @override
  Future<BaseVisit> getVisitWithFullDetails(int id) async {
    final visit = await _visitesDatabase.getVisitById(id);
    return _toDomainVisit(visit, withData: true);
  }

  /// Traite les champs d'heure dans la carte de données
  Map<String, dynamic>? _processTimeFieldsInDataMap(
      Map<String, dynamic>? dataMap) {
    if (dataMap == null) return null;

    final processedMap = <String, dynamic>{};
    dataMap.forEach((key, value) {
      // Si la clé contient "time" et la valeur est une chaîne, normaliser
      if (key.toLowerCase().contains('time') &&
          !key.toLowerCase().contains('date') &&
          value is String) {
        processedMap[key] = normalizeTimeFormat(value);
      } else {
        processedMap[key] = value;
      }
    });
    return processedMap;
  }

  @override
  Future<int> createVisit(BaseVisit visit) async {
    final entity = _toWritableEntity(visit);

    // 1. Insérer la visite de base
    final visitId = await _visitesDatabase
        .insertVisit(BaseVisitEntityMapper(entity).toCompanion());

    // 2. Si des observateurs sont fournis, les enregistrer
    if (entity.observers != null && entity.observers!.isNotEmpty) {
      await saveVisitObservers(visitId, entity.observers!);
    }

    // 3. Si des données complémentaires sont fournies, les enregistrer au
    // format JSON standard
    if (entity.data != null && entity.data!.isNotEmpty) {
      try {
        final processedData = _processTimeFieldsInDataMap(entity.data);
        await saveVisitComplement(VisitComplement(
          idBaseVisit: visitId,
          data: jsonEncode(processedData),
        ));
      } catch (e) {
        debugPrint('Erreur lors de l\'encodage des données en JSON: $e');
        // En cas d'erreur, ne pas bloquer la création de la visite
      }
    }

    return visitId;
  }

  @override
  Future<bool> updateVisit(BaseVisit visit) async {
    final entity = _toWritableEntity(visit);

    // 1. Mettre à jour la visite de base — `toCompanionForUpdate()` préserve
    // `meta_create_date` et actualise `meta_update_date` à maintenant.
    final success = await _visitesDatabase
        .updateVisit(BaseVisitEntityMapper(entity).toCompanionForUpdate());

    if (success) {
      // 2. Mettre à jour les observateurs
      if (entity.observers != null) {
        await saveVisitObservers(entity.idBaseVisit, entity.observers!);
      }

      // 3. Mettre à jour les données complémentaires
      if (entity.data != null) {
        if (entity.data!.isEmpty) {
          // Données vides : supprimer le complément
          await deleteVisitComplementData(entity.idBaseVisit);
        } else {
          try {
            final processedData = _processTimeFieldsInDataMap(entity.data);
            await saveVisitComplement(VisitComplement(
              idBaseVisit: entity.idBaseVisit,
              data: jsonEncode(processedData),
            ));
          } catch (e) {
            debugPrint(
                'Erreur lors de l\'encodage des données en JSON (update): $e');
            // En cas d'erreur, ne pas bloquer la mise à jour de la visite
          }
        }
      }
    }

    return success;
  }

  @override
  Future<bool> deleteVisit(int id) async {
    try {
      await _visitesDatabase.deleteVisitWithComplement(id);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String?> getVisitComplementData(int visitId) async {
    final complement = await _visitesDatabase.getVisitComplementById(visitId);
    return complement?.data;
  }

  @override
  Future<VisitComplement?> getVisitComplement(int visitId) async {
    final complement = await _visitesDatabase.getVisitComplementById(visitId);
    if (complement == null) {
      return null;
    }
    return TVisitComplementMapper.toEntity(complement).toDomain();
  }

  /// Sauvegarde les données complémentaires d'une visite
  /// [visitId] - ID de la visite
  /// [data] - Chaîne de données au format JSON à sauvegarder
  @override
  Future<void> saveVisitComplementData(int visitId, String data) async {
    // Vérifier que les données sont au format JSON valide
    String validJsonData = data;
    try {
      final decoded = jsonDecode(data);
      validJsonData = jsonEncode(decoded); // Garantit un format JSON standard
    } catch (e) {
      debugPrint('Erreur lors de la validation JSON: $e');
      // En cas d'erreur, utiliser les données telles quelles
    }

    await saveVisitComplement(
        VisitComplement(idBaseVisit: visitId, data: validJsonData));
  }

  @override
  Future<void> saveVisitComplement(VisitComplement complement) async {
    final companionObj = TVisitComplementMapper.toCompanion(
      VisitComplementEntity(
        idBaseVisit: complement.idBaseVisit,
        data: complement.data,
      ),
    );

    try {
      await _visitesDatabase.insertVisitComplement(companionObj);
    } catch (_) {
      // Insertion refusée (contrainte d'unicité) : mise à jour
      await _visitesDatabase.updateVisitComplement(companionObj);
    }
  }

  @override
  Future<void> deleteVisitComplementData(int visitId) async {
    await _visitesDatabase.deleteVisitComplement(visitId);
  }

  @override
  Future<List<int>> getVisitObservers(int visitId) async {
    final observers = await _visitesDatabase.getVisitObservers(visitId);
    return observers
        .map((observer) => CorVisitObserverMapper.toEntity(observer).idRole)
        .toList();
  }

  @override
  Future<void> saveVisitObservers(int visitId, List<int> observerIds) async {
    final observerCompanions = observerIds
        .map((idRole) => CorVisitObserverMapper.toCompanion(
              CorVisitObserverEntity(
                idBaseVisit: visitId,
                idRole: idRole,
                uniqueIdCoreVisitObserver: '',
              ),
            ))
        .toList();
    await _visitesDatabase.replaceVisitObservers(visitId, observerCompanions);
  }

  @override
  Future<int> addVisitObserver(int visitId, int observerId) async {
    final entity = CorVisitObserverEntity(
      idBaseVisit: visitId,
      idRole: observerId,
      uniqueIdCoreVisitObserver:
          '', // L'ID sera généré automatiquement par la base de données
    );
    return _visitesDatabase
        .insertVisitObserver(CorVisitObserverMapper.toCompanion(entity));
  }

  @override
  Future<void> clearVisitObservers(int visitId) async {
    await _visitesDatabase.deleteVisitObservers(visitId);
  }

  @override
  Future<void> updateVisitServerId(int localVisitId, int serverId) async {
    await _visitesDatabase.updateVisitServerId(localVisitId, serverId);
  }

  @override
  Future<Set<int>> getModuleIdsWithUnsyncedVisits() =>
      _visitesDatabase.getModuleIdsWithUnsyncedVisits();

  @override
  Future<Set<int>> getSiteIdsWithUnsyncedVisitsForModule(int moduleId) =>
      _visitesDatabase.getSiteIdsWithUnsyncedVisitsForModule(moduleId);

  @override
  Future<Set<int>> getSiteGroupIdsWithUnsyncedVisitsForModule(int moduleId) =>
      _visitesDatabase.getSiteGroupIdsWithUnsyncedVisitsForModule(moduleId);

  @override
  Future<Map<int, SiteVisitStats>> getVisitStatsForModule(int moduleId) =>
      _visitesDatabase.getVisitStatsForModule(moduleId);

  @override
  Future<Map<int, int>> getObservationCountByVisitForModule(int moduleId) =>
      _visitesDatabase.getObservationCountByVisitForModule(moduleId);
}
