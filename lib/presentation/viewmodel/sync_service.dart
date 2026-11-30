import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/core/errors/app_logger.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_conflict.dart' as domain;
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart' as domain;
import 'package:gn_mobile_monitoring/domain/usecase/get_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_token_from_local_storage_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_all_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_complete_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_sites_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/presentation/state/sync_status.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/modules_utilisateur_viewmodel.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/datasets_service.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/nomenclature_service.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/site_group_utilisateur_viewmodel.dart';

/// Provider pour la version du cache - incrémenté après chaque sync pour forcer le rafraîchissement
final cacheVersionProvider = StateProvider<int>((ref) => 0);

/// Compteur incrémenté à chaque mutation locale de visite (création, mise à
/// jour, suppression), et à la création ou suppression d'un site ou d'un
/// groupe de sites local (#204). Les providers qui dépendent de l'état "saisies non
/// téléversées" (ex: badge orange sur les modules de la home, modale de
/// téléversement) le watchent pour se rafraîchir sans dépendre d'une
/// invalidation côté navigation.
final localVisitsCounterProvider = StateProvider<int>((ref) => 0);

/// Provider pour le service de synchronisation
final syncServiceProvider =
    StateNotifierProvider<SyncService, SyncStatus>((ref) {
  final getTokenUseCase = ref.read(getTokenFromLocalStorageUseCaseProvider);
  final syncUseCase = ref.read(incrementalSyncAllUseCaseProvider);
  final getLastSyncDateUseCase = ref.read(getLastSyncDateUseCaseProvider);
  final updateLastSyncDateUseCase = ref.read(updateLastSyncDateUseCaseProvider);
  final syncCompleteUseCase = ref.read(syncCompleteUseCaseProvider);

  return SyncService(
    getTokenUseCase,
    syncUseCase,
    getLastSyncDateUseCase,
    updateLastSyncDateUseCase,
    syncCompleteUseCase,
    syncSiteGroupsToServerUseCase:
        ref.read(syncSiteGroupsToServerUseCaseProvider),
    syncSitesToServerUseCase: ref.read(syncSitesToServerUseCaseProvider),
    syncVisitsToServerUseCase: ref.read(syncVisitsToServerUseCaseProvider),
  );
});

/// Service qui gère la synchronisation des données
class SyncService extends StateNotifier<SyncStatus> {
  final GetTokenFromLocalStorageUseCase _getTokenUseCase;
  final IncrementalSyncAllUseCase _syncUseCase;
  final GetLastSyncDateUseCase _getLastSyncDateUseCase;
  final UpdateLastSyncDateUseCase _updateLastSyncDateUseCase;
  final SyncCompleteUseCase _syncCompleteUseCase;

  Timer? _autoSyncTimer;
  bool _isSyncing = false;

  // Stockage des résultats de synchronisation par étape pour conserver les informations détaillées
  final Map<String, domain.SyncResult> _syncResults = {};

  // Stockage des résultats des dernières synchronisations par type (temporairement désactivé)
  // SyncResult? _lastDownstreamSync;
  // SyncResult? _lastUpstreamSync;

  // Liste globale de tous les conflits pour les retrouver même après changement d'état
  final List<domain.SyncConflict> allConflicts = [];

  // Téléversement : groupes de sites, sites, puis visites
  final SyncSiteGroupsToServerUseCase _syncSiteGroupsToServerUseCase;
  final SyncSitesToServerUseCase _syncSitesToServerUseCase;
  final SyncVisitsToServerUseCase _syncVisitsToServerUseCase;

  // Date de la dernière synchronisation complète
  DateTime? _lastFullSync;

  // Clé pour la date de dernière synchronisation complète
  static const String fullSyncKey = 'full_sync';

  // Durée entre deux synchronisations complètes automatiques (1 semaine)
  static const Duration fullSyncInterval = Duration(days: 7);

  SyncService(
    this._getTokenUseCase,
    this._syncUseCase,
    this._getLastSyncDateUseCase,
    this._updateLastSyncDateUseCase,
    this._syncCompleteUseCase, {
    required SyncSiteGroupsToServerUseCase syncSiteGroupsToServerUseCase,
    required SyncSitesToServerUseCase syncSitesToServerUseCase,
    required SyncVisitsToServerUseCase syncVisitsToServerUseCase,
  })  : _syncSiteGroupsToServerUseCase = syncSiteGroupsToServerUseCase,
        _syncSitesToServerUseCase = syncSitesToServerUseCase,
        _syncVisitsToServerUseCase = syncVisitsToServerUseCase,
        super(SyncStatus.initial()) {
    // Initialiser la date de dernière synchro complète
    _initLastFullSyncDate();
  }

  /// Initialise le service avec la surveillance du délai (pas de sync automatique)
  /// À appeler après la création du provider
  void initialize(WidgetRef ref) {
    initializeTimerMonitoring(ref);
  }

  /// Démarre une synchronisation complète des données
  /// Détermine si une synchronisation complète est nécessaire en fonction de la date de dernière synchronisation
  bool isFullSyncNeeded() {
    final now = DateTime.now();
    return _lastFullSync == null ||
        now.isAfter(_lastFullSync!.add(fullSyncInterval));
  }

  /// Démarre une synchronisation complète des données (téléchargement depuis le serveur)
  /// Ce type de synchronisation est pour récupérer les données du serveur vers l'appareil mobile
  Future<SyncStatus> syncFromServer(
    WidgetRef ref, {
    bool syncConfiguration = true,
    bool syncNomenclatures = true,
    bool syncTaxons = true,
    bool syncObservers = true,
    bool syncModules = true,
    bool syncSites = true,
    bool syncSiteGroups = true,
    bool isManualSync =
        true, // Indique si cette synchronisation est déclenchée manuellement
  }) async {
    if (_isSyncing) {
      return state; // Ne pas synchroniser si déjà en cours
    }

    _isSyncing = true;
    AppLogger().i('Démarrage de la synchronisation complète des données', tag: 'SYNC');

    // Réinitialiser les résultats et conflits au début d'une nouvelle synchronisation complète
    _syncResults.clear();
    allConflicts
        .clear(); // Vider la liste des conflits pour éviter les conflits fantômes

    final List<SyncStep> completedSteps = [];
    final List<SyncStep> failedSteps = [];
    // On n'utilise pas ici une liste de conflits locale
    // car nous utilisons la liste globale allConflicts de la classe
    final List<String> errorMessages =
        []; // Pour collecter les messages d'erreur
    int totalItemsProcessed = 0;
    int totalItemsToProcess = _countTotalSteps(
      syncConfiguration,
      syncNomenclatures,
      syncTaxons,
      syncObservers,
      syncModules: syncModules,
      syncSites: syncSites,
      syncSiteGroups: syncSiteGroups,
    );

    try {
      final token = await _getTokenUseCase.execute();

      if (token == null) {
        _isSyncing = false;
        final newState = SyncStatus.failure(
          errorMessage: 'Utilisateur non connecté',
          completedSteps: [],
          failedSteps: [],
          itemsProcessed: 0,
          itemsTotal: 0,
        ).copyWith(currentSyncType: SyncType.downstream);
        state = newState;
        return newState;
      }

      // Initialiser le statut de synchronisation (type downstream = téléchargement)
      state = SyncStatus.inProgress(
        currentStep: _getFirstStep(
          syncConfiguration,
          syncNomenclatures,
          syncTaxons,
          syncObservers,
          syncModules: syncModules,
          syncSites: syncSites,
          syncSiteGroups: syncSiteGroups,
        ),
        completedSteps: [],
        itemsProcessed: 0,
        itemsTotal: totalItemsToProcess,
      ).copyWith(currentSyncType: SyncType.downstream);

      // Synchroniser la configuration
      if (syncConfiguration) {
        state = SyncStatus.inProgress(
          currentStep: SyncStep.configuration,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Configuration",
          additionalInfo: "Téléchargement de la configuration",
        ).copyWith(currentSyncType: SyncType.downstream);

        try {
          final configResult = await _executeSingleSync(token, 'configuration');
          if (configResult.success) {
            completedSteps.add(SyncStep.configuration);

            // Générer un résumé des étapes complétées jusqu'à présent
            final syncSummary = _buildIncrementalSyncSummary(completedSteps);

            // Mettre à jour l'état avec le résumé
            state = SyncStatus.inProgress(
              currentStep: SyncStep.configuration,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Configuration",
              additionalInfo: syncSummary,
            );
          } else {
            failedSteps.add(SyncStep.configuration);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.configuration);
          totalItemsProcessed += 1;
          AppLogger().e('Échec de la synchronisation de la configuration', tag: 'SYNC', error: e);
        }
      }

      // Synchroniser les nomenclatures
      bool nomenclatureStepDone = false;
      if (syncNomenclatures && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.nomenclatures,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Nomenclatures",
          additionalInfo: currentSummary,
        );

        try {
          final nomResult =
              await _executeSingleSync(token, 'nomenclatures_datasets');

          // Vérifier pour les conflits spécifiquement
          if (nomResult.conflicts != null && nomResult.conflicts!.isNotEmpty) {
            // On a des conflits mais on continue le processus
            AppLogger().w('Conflits de nomenclatures détectés', tag: 'SYNC', error: 'Nombre: ${nomResult.conflicts!.length}');

            // Stocker les conflits pour une utilisation ultérieure
            allConflicts.addAll(nomResult.conflicts!);

            // Ajouter un message d'erreur pour les nomenclatures
            if (nomResult.errorMessage != null) {
              errorMessages.add(nomResult.errorMessage!);
            }

            // Ajouter quand même l'étape comme complétée
            completedSteps.add(SyncStep.nomenclatures);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);

            // Ajouter une information sur les conflits dans le résumé
            final conflictInfo = nomResult.errorMessage != null
                ? "$updatedSummary\n\nDes nomenclatures supprimées sont référencées par d'autres entités."
                : updatedSummary;

            // Continuer avec l'état en cours - on montrera les conflits à la fin
            state = SyncStatus.inProgress(
              currentStep: SyncStep.nomenclatures,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Nomenclatures",
              itemsAdded: nomResult.itemsAdded,
              itemsUpdated: nomResult.itemsUpdated,
              itemsSkipped: nomResult.itemsSkipped,
              itemsDeleted: nomResult.itemsDeleted,
              additionalInfo: conflictInfo,
            );
          } else if (nomResult.success) {
            completedSteps.add(SyncStep.nomenclatures);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.nomenclatures,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Nomenclatures",
              itemsAdded: nomResult.itemsAdded,
              itemsUpdated: nomResult.itemsUpdated,
              itemsSkipped: nomResult.itemsSkipped,
              itemsDeleted: nomResult.itemsDeleted,
              additionalInfo: updatedSummary,
            );
          } else {
            failedSteps.add(SyncStep.nomenclatures);

            // Ajouter le message d'erreur
            if (nomResult.errorMessage != null) {
              errorMessages.add(nomResult.errorMessage!);
            }
          }
          totalItemsProcessed += 1;
          nomenclatureStepDone = true;
        } catch (e) {
          failedSteps.add(SyncStep.nomenclatures);
          totalItemsProcessed += 1;
          AppLogger().e('Échec de la synchronisation des nomenclatures', tag: 'SYNC', error: e);
          errorMessages
              .add('Erreur lors de la synchronisation des nomenclatures: $e');
        }
      }

      // Invalider tous les caches si la synchro des nomenclatures a été faite
      if (nomenclatureStepDone) {
        // Vider le cache des nomenclatures
        ref.read(nomenclatureServiceProvider.notifier).clearCache();
        ref.read(datasetServiceProvider).clearAllCache();

        // Forcer le rechargement de tous les providers liés au cache
        ref.invalidate(nomenclatureServiceProvider);
        ref.invalidate(userModuleListeViewModelStateNotifierProvider);
        ref.invalidate(siteGroupViewModelStateNotifierProvider);

        // Invalider tous les providers de type family qui dépendent des nomenclatures
        // Cela forcera le rechargement des nomenclatures dans les formulaires
        try {
          // Nous ne pouvons pas invalider directement les providers family,
          // mais ils seront invalidés automatiquement à leur prochaine utilisation
          // grâce à l'utilisation de autoDispose
          debugPrint(
              'Les providers autoDispose.family seront actualisés automatiquement à leur prochaine utilisation');
        } catch (e) {
          debugPrint(
              'Erreur lors de l\'invalidation des providers de nomenclature: $e');
        }

        debugPrint(
            'Tous les caches ont été invalidés après mise à jour des données');
        
        // Incrémenter la version du cache pour forcer le rafraîchissement des providers family
        ref.read(cacheVersionProvider.notifier).update((state) => state + 1);
      }

      // Synchroniser les observateurs
      if (syncObservers && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.observers,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Observateurs",
          additionalInfo: currentSummary,
        );

        try {
          final observersResult = await _executeSingleSync(token, 'observers');
          if (observersResult.success) {
            completedSteps.add(SyncStep.observers);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.observers,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Observateurs",
              itemsAdded: observersResult.itemsAdded,
              itemsUpdated: observersResult.itemsUpdated,
              itemsSkipped: observersResult.itemsSkipped,
              additionalInfo: updatedSummary,
            );
          } else {
            failedSteps.add(SyncStep.observers);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.observers);
          totalItemsProcessed += 1;
          AppLogger().e('Échec de la synchronisation des observateurs', tag: 'SYNC', error: e);
        }
      }

      // Synchroniser les modules AVANT les taxons
      // (les taxons ont besoin des modules pour déterminer quelles listes télécharger)
      if (syncModules && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.modules,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Modules de suivi",
          additionalInfo: currentSummary.isNotEmpty
              ? "$currentSummary\n\nTéléchargement des modules, formulaires et configurations..."
              : "Téléchargement des modules, formulaires et configurations...",
        );

        try {
          final modulesResult = await _executeSingleSync(token, 'modules');
          if (modulesResult.success) {
            completedSteps.add(SyncStep.modules);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.modules,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Modules de suivi",
              itemsAdded: modulesResult.itemsAdded,
              itemsUpdated: modulesResult.itemsUpdated,
              itemsSkipped: modulesResult.itemsSkipped,
              additionalInfo: updatedSummary,
            );
          } else {
            failedSteps.add(SyncStep.modules);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.modules);
          totalItemsProcessed += 1;
          AppLogger().e('Échec de la synchronisation des modules', tag: 'SYNC', error: e);
        }
      }

      // Synchroniser les taxons APRÈS les modules
      // (syncTaxons a besoin des modules téléchargés et de leur idListTaxonomy)
      if (syncTaxons && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.taxons,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Référentiel taxonomique",
          additionalInfo: currentSummary,
        );

        try {
          AppLogger().d('Démarrage de la synchronisation des taxons', tag: 'SYNC');
          final taxonsResult = await _executeSingleSync(token, 'taxons');
          if (taxonsResult.success) {
            AppLogger().i('Synchronisation des taxons terminée avec succès', tag: 'SYNC', error: 'Ajoutés: ${taxonsResult.itemsAdded}, Mis à jour: ${taxonsResult.itemsUpdated}');
            completedSteps.add(SyncStep.taxons);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.taxons,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Référentiel taxonomique",
              itemsAdded: taxonsResult.itemsAdded,
              itemsUpdated: taxonsResult.itemsUpdated,
              itemsSkipped: taxonsResult.itemsSkipped,
              additionalInfo: updatedSummary,
            );
          } else {
            AppLogger().e('Échec de la synchronisation des taxons', tag: 'SYNC', error: taxonsResult.errorMessage);
            failedSteps.add(SyncStep.taxons);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.taxons);
          totalItemsProcessed += 1;
          AppLogger().e('Exception lors de la synchronisation des taxons', tag: 'SYNC', error: e);
        }
      }

      // Synchroniser les sites
      if (syncSites && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.sites,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Sites",
          additionalInfo: currentSummary.isNotEmpty
              ? "$currentSummary\n\nTéléchargement des sites..."
              : "Téléchargement des sites...",
        );

        try {
          final sitesResult = await _executeSingleSync(token, 'sites');
          if (sitesResult.success) {
            completedSteps.add(SyncStep.sites);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.sites,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Sites",
              itemsAdded: sitesResult.itemsAdded,
              itemsUpdated: sitesResult.itemsUpdated,
              itemsSkipped: sitesResult.itemsSkipped,
              additionalInfo: updatedSummary,
            );
          } else {
            failedSteps.add(SyncStep.sites);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.sites);
          totalItemsProcessed += 1;
          AppLogger().e('Échec de la synchronisation des sites', tag: 'SYNC', error: e);
        }
      }

      // Synchroniser les groupes de sites
      if (syncSiteGroups && _isSyncing) {
        // Mise à jour du résumé avec les étapes déjà complétées
        final currentSummary = _buildIncrementalSyncSummary(completedSteps);

        state = SyncStatus.inProgress(
          currentStep: SyncStep.siteGroups,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Groupes de sites",
          additionalInfo: currentSummary.isNotEmpty
              ? "$currentSummary\n\nTéléchargement des groupes de sites..."
              : "Téléchargement des groupes de sites...",
        );

        try {
          final siteGroupsResult =
              await _executeSingleSync(token, 'siteGroups');
          if (siteGroupsResult.success) {
            completedSteps.add(SyncStep.siteGroups);

            // Mise à jour avec le nouveau résumé incluant cette étape
            final updatedSummary = _buildIncrementalSyncSummary(completedSteps);
            state = SyncStatus.inProgress(
              currentStep: SyncStep.siteGroups,
              completedSteps: completedSteps,
              itemsProcessed: totalItemsProcessed + 1,
              itemsTotal: totalItemsToProcess,
              currentEntityName: "Groupes de sites",
              itemsAdded: siteGroupsResult.itemsAdded,
              itemsUpdated: siteGroupsResult.itemsUpdated,
              itemsSkipped: siteGroupsResult.itemsSkipped,
              additionalInfo: updatedSummary,
            );
          } else {
            failedSteps.add(SyncStep.siteGroups);
          }
          totalItemsProcessed += 1;
        } catch (e) {
          failedSteps.add(SyncStep.siteGroups);
          totalItemsProcessed += 1;
          debugPrint(
              'Erreur lors de la synchronisation des groupes de sites: $e');
        }
      }

      // Générer un résumé des statistiques de synchronisation
      final syncSummary = getSyncSummary();

      // Construire l'état final avec le résumé des statistiques
      // IMPORTANT: Les conflits peuvent être perdus ou remplacés dans l'état, vérifions dans notre collection globale
      if (_syncResults.containsKey('taxons') &&
          _syncResults['taxons']!.conflicts != null &&
          _syncResults['taxons']!.conflicts!.isNotEmpty) {
        debugPrint(
            'Récupération de ${_syncResults["taxons"]!.conflicts!.length} conflits du résultat de synchronisation des taxons');
        // Assurons-nous que tous les conflits sont bien dans notre liste globale
        allConflicts.addAll(_syncResults['taxons']!.conflicts!);
      }

      // Dédupliquer les conflits basés sur une clé unique
      // La clé sera composée du type d'entité, de l'ID d'entité, du champ affecté et du type de conflit
      final Map<String, domain.SyncConflict> uniqueConflicts = {};
      for (final conflict in allConflicts) {
        final key =
            '${conflict.entityType}_${conflict.entityId}_${conflict.affectedField ?? "NA"}_${conflict.conflictType.name}_${conflict.referencedEntityType ?? "NA"}_${conflict.referencedEntityId ?? "NA"}';
        // Ajouter seulement si la clé n'existe pas déjà
        if (!uniqueConflicts.containsKey(key)) {
          uniqueConflicts[key] = conflict;
          debugPrint('Ajout du conflit unique: $key');
        } else {
          debugPrint('Conflit dupliqué ignoré: $key');
        }
      }

      // Remplacer la liste des conflits par les conflits uniques
      allConflicts.clear();
      allConflicts.addAll(uniqueConflicts.values);

      debugPrint(
          'Synchronisation terminée. Conflits uniques: ${allConflicts.length}, Messages d\'erreur: ${errorMessages.length}');

      if (allConflicts.isNotEmpty) {
        debugPrint(
            'Affichage des conflits détectés: ${allConflicts.length} conflits');
        for (var i = 0; i < allConflicts.length; i++) {
          final conflict = allConflicts[i];
          debugPrint(
              'Conflit $i: Type=${conflict.conflictType}, EntityType=${conflict.entityType}, EntityId=${conflict.entityId}, Path=${conflict.navigationPath ?? "null"}');
        }

        // Déterminer le message adapté selon le type de conflit
        String conflictMessage = "Des conflits ont été détectés";
        final hasTaxonConflicts =
            allConflicts.any((c) => c.referencedEntityType == 'taxon');
        final hasNomenclatureConflicts =
            allConflicts.any((c) => c.referencedEntityType == 'nomenclature');

        if (hasTaxonConflicts && hasNomenclatureConflicts) {
          conflictMessage +=
              ": Certains taxons et nomenclatures supprimés sont encore référencés par des entités.";
        } else if (hasTaxonConflicts) {
          conflictMessage +=
              ": Certains taxons supprimés sont encore référencés par des observations.";
        } else if (hasNomenclatureConflicts) {
          conflictMessage +=
              ": Certaines nomenclatures supprimées sont encore référencées par des entités.";
        } else {
          conflictMessage +=
              ": Certaines entités supprimées sont encore référencées par d'autres entités.";
        }

        // Des conflits ont été détectés
        final newState = SyncStatus.conflictDetected(
          conflicts: allConflicts,
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          additionalInfo: syncSummary.isNotEmpty
              ? "$syncSummary\n\n$conflictMessage"
              : conflictMessage,
        );

        state = newState;
        debugPrint(
            'Nouvel état après synchronisation: ${state.state}, avec ${state.conflicts?.length ?? 0} conflits');
      } else if (failedSteps.isNotEmpty || errorMessages.isNotEmpty) {
        // Certaines étapes ont échoué ou ont des messages d'erreur
        String errorMsg;

        if (errorMessages.isNotEmpty) {
          // Utiliser les messages d'erreur collectés qui sont plus détaillés
          errorMsg = errorMessages.join('\n');
        } else {
          // Retomber sur le comportement par défaut si pas de messages d'erreur
          errorMsg = failedSteps.map((step) {
            return 'Erreur ${_stepToLabel(step)}';
          }).join('\n');
        }

        state = SyncStatus.failure(
          errorMessage: errorMsg,
          completedSteps: completedSteps,
          failedSteps: failedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          additionalInfo: syncSummary.isNotEmpty ? syncSummary : null,
        ).copyWith(currentSyncType: SyncType.downstream);
      } else {
        // Tout s'est bien passé
        DateTime now = DateTime.now();
        // On ne définit pas encore lastSync, il sera défini seulement si c'est une synchro complète
        state = SyncStatus.success(
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          additionalInfo: syncSummary.isNotEmpty ? syncSummary : null,
        ).copyWith(currentSyncType: SyncType.downstream);

        // Si c'était une synchronisation complète, mettre à jour la date de dernière synchro
        final isFullSync = _isFullSync(
            syncConfiguration, syncNomenclatures, syncTaxons, syncObservers,
            syncModules: syncModules,
            syncSites: syncSites,
            syncSiteGroups: syncSiteGroups);

        // Mise à jour de la date de synchronisation complète
        if (isFullSync) {
          await _updateLastFullSyncDate();

          // Mise à jour du statut avec la nouvelle date de synchronisation
          state = state.copyWith(
            lastSync:
                now, // Afficher la date de dernière synchro seulement si elle était complète
          );

          // Reprogrammer la surveillance du délai après une mise à jour des données réussie
          scheduleTimerMonitoring(ref);
        } else {
          // Sinon, simplement mettre à jour l'affichage du temps restant
          _updateStateWithTimeRemaining();

          // Ne pas mettre à jour la date de dernière synchronisation dans l'interface
          // car ce n'était pas une synchronisation complète
        }
      }

      _isSyncing = false;
      return state;
    } catch (e) {
      AppLogger().e('Erreur inattendue lors de la synchronisation', tag: 'SYNC', error: e);

      // Mettre à jour l'état en cas d'erreur
      final newState = SyncStatus.failure(
        errorMessage: 'Erreur inattendue lors de la synchronisation: $e',
        completedSteps: completedSteps,
        failedSteps: _getEnabledSteps(
          syncConfiguration,
          syncNomenclatures,
          syncTaxons,
          syncObservers,
          syncModules: syncModules,
          syncSites: syncSites,
          syncSiteGroups: syncSiteGroups,
        ).where((step) => !completedSteps.contains(step)).toList(),
        itemsProcessed: totalItemsProcessed,
        itemsTotal: totalItemsToProcess,
      ).copyWith(currentSyncType: SyncType.downstream);

      state = newState;
      _isSyncing = false;
      return newState;
    }
  }

  /// Exécute une seule étape de synchronisation
  Future<domain.SyncResult> _executeSingleSync(String token, String stepKey,
      {String? moduleCode}) async {
    debugPrint('Démarrage de _executeSingleSync pour l\'étape: $stepKey');

    // Nettoyer les conflits existants pour ce type d'entité au début de la synchronisation
    // pour éviter que d'anciens conflits persistent après résolution manuelle
    switch (stepKey) {
      case 'sites':
        allConflicts.removeWhere((conflict) => conflict.entityType == 'site');
        debugPrint('Nettoyage des anciens conflits de sites');
        break;
      case 'siteGroups':
        allConflicts
            .removeWhere((conflict) => conflict.entityType == 'siteGroup');
        debugPrint('Nettoyage des anciens conflits de groupes de sites');
        break;
      case 'nomenclatures':
      case 'nomenclatures_datasets':
        allConflicts.removeWhere(
            (conflict) => conflict.referencedEntityType == 'nomenclature');
        debugPrint('Nettoyage des anciens conflits de nomenclatures');
        break;
      case 'taxons':
        allConflicts.removeWhere(
            (conflict) => conflict.referencedEntityType == 'taxon');
        debugPrint('Nettoyage des anciens conflits de taxons');
        break;
    }

    final Map<String, dynamic> params = {
      'syncConfiguration': false,
      'syncNomenclatures': false,
      'syncTaxons': false,
      'syncObservers': false,
      'syncModules': false,
      'syncSites': false,
      'syncSiteGroups': false,
      'syncVisitsToServer': false,
      'syncObservationsToServer': false,
      'syncObservationDetailsToServer': false,
    };

    // Activer uniquement l'étape spécifiée
    switch (stepKey) {
      case 'configuration':
        params['syncConfiguration'] = true;
        break;
      case 'nomenclatures':
      case 'nomenclatures_datasets':
        params['syncNomenclatures'] = true;
        break;
      case 'taxons':
        params['syncTaxons'] = true;
        break;
      case 'observers':
        params['syncObservers'] = true;
        break;
      case 'modules':
        params['syncModules'] = true;
        break;
      case 'sites':
        params['syncSites'] = true;
        break;
      case 'siteGroups':
        params['syncSiteGroups'] = true;
        break;
      case 'visitsToServer':
        params['syncVisitsToServer'] = true;
        break;
      case 'observationsToServer':
        params['syncObservationsToServer'] = true;
        break;
      case 'observationDetailsToServer':
        params['syncObservationDetailsToServer'] = true;
        break;
    }

    // Si c'est une synchronisation de données vers le serveur, utiliser un cas spécial
    if (params['syncVisitsToServer'] ||
        params['syncObservationsToServer'] ||
        params['syncObservationDetailsToServer']) {
      if (moduleCode == null) {
        return domain.SyncResult.failure(
          errorMessage: 'Module code is required for server upload operations',
        );
      }

      domain.SyncResult result;
      if (params['syncVisitsToServer']) {
        result = await _syncVisitsToServerUseCase.execute(token, moduleCode);
      } else if (params['syncObservationsToServer']) {
        // Normalement, pour syncObservationsToServer, il faudrait un ID de visite
        // Mais comme on ne l'a pas ici, on enverra une erreur
        return domain.SyncResult.failure(
          errorMessage:
              'Visit ID is required for observation upload operations',
        );
      } else {
        // Normalement, pour syncObservationDetailsToServer, il faudrait un ID d'observation
        // Mais comme on ne l'a pas ici, on enverra une erreur
        return domain.SyncResult.failure(
          errorMessage:
              'Observation ID is required for observation detail upload operations',
        );
      }

      // Stocker le résultat et le retourner
      _syncResults[stepKey] = result;
      return result;
    }

    // Pour les autres types de synchronisation, utiliser le cas normal
    final results = await _syncUseCase.execute(
      token,
      syncConfiguration: params['syncConfiguration'],
      syncNomenclatures: params['syncNomenclatures'],
      syncTaxons: params['syncTaxons'],
      syncObservers: params['syncObservers'],
      syncModules: params['syncModules'],
      syncSites: params['syncSites'],
      syncSiteGroups: params['syncSiteGroups'],
    );

    // Retourner le résultat de cette étape
    if (results.containsKey(stepKey)) {
      final result = results[stepKey]!;

      // Vérifier si le résultat contient des conflits et les traiter immédiatement
      if (result.conflicts != null && result.conflicts!.isNotEmpty) {
        debugPrint(
            'Conflits détectés lors de l\'étape $stepKey: ${result.conflicts!.length} conflits');

        // Pour le débogage - afficher plus de détails sur les conflits
        for (var i = 0; i < result.conflicts!.length; i++) {
          final conflict = result.conflicts![i];
          debugPrint(
              'Conflit $i: Type=${conflict.conflictType}, EntityType=${conflict.entityType}, EntityId=${conflict.entityId}, Path=${conflict.navigationPath}');
        }

        // Mise à jour immédiate de l'état avec les conflits
        // Pour tous les types de synchronisation, pas seulement les nomenclatures
        String entityName;
        SyncStep currentStep;

        switch (stepKey) {
          case 'nomenclatures_datasets':
          case 'nomenclatures':
            entityName = "Nomenclatures";
            currentStep = SyncStep.nomenclatures;
            break;
          case 'taxons':
            entityName = "Taxons";
            currentStep = SyncStep.taxons;
            break;
          case 'observers':
            entityName = "Observateurs";
            currentStep = SyncStep.observers;
            break;
          case 'modules':
            entityName = "Modules";
            currentStep = SyncStep.modules;
            break;
          case 'sites':
            entityName = "Sites";
            currentStep = SyncStep.sites;
            break;
          case 'siteGroups':
            entityName = "Groupes de sites";
            currentStep = SyncStep.siteGroups;
            break;
          case 'visitsToServer':
            entityName = "Visites (envoi)";
            currentStep = SyncStep.visitsToServer;
            break;
          case 'observationsToServer':
            entityName = "Observations (envoi)";
            currentStep = SyncStep.observationsToServer;
            break;
          case 'observationDetailsToServer':
            entityName = "Détails d'observations (envoi)";
            currentStep = SyncStep.observationDetailsToServer;
            break;
          default:
            entityName = "Configuration";
            currentStep = SyncStep.configuration;
        }

        // Création du nouvel état
        final newState = SyncStatus.conflictDetected(
          conflicts: result.conflicts!,
          completedSteps: [_getStepFromKey(stepKey)],
          itemsProcessed: 1,
          itemsTotal: 1,
          itemsAdded: result.itemsAdded,
          itemsUpdated: result.itemsUpdated,
          itemsSkipped: result.itemsSkipped,
          itemsDeleted: result.itemsDeleted,
          additionalInfo: result.errorMessage ??
              "Des références supprimées sont référencées par d'autres entités.",
          currentEntityName: entityName,
          currentStep: currentStep,
        );

        // Log de l'état avant et après la mise à jour
        debugPrint('État avant mise à jour: ${state.state.toString()}');
        state = newState;
        debugPrint('État après mise à jour: ${state.state.toString()}');
        debugPrint(
            'Nombre de conflits dans le nouvel état: ${state.conflicts?.length ?? 0}');

        // IMPORTANT: Ajouter les conflits à la liste globale pour pouvoir les retrouver
        // dans le résultat final même si l'état est ensuite modifié
        if (result.conflicts != null && result.conflicts!.isNotEmpty) {
          // Cette ligne est critique pour s'assurer que les conflits sont propagés au processus principal
          allConflicts.addAll(result.conflicts!);
          debugPrint(
              'Ajout de ${result.conflicts!.length} conflits au total, maintenant ${allConflicts.length} conflits');
        }
      }

      // Si ce sont des nomenclatures et qu'il y a des conflits, assurons-nous que l'état est correctement mis à jour
      if ((stepKey == 'nomenclatures' ||
              stepKey == 'nomenclatures_datasets' ||
              stepKey == 'taxons') &&
          result.conflicts != null &&
          result.conflicts!.isNotEmpty) {
        // Forcer une mise à jour de l'état après un court délai pour s'assurer que les changements sont appliqués
        Future.delayed(const Duration(milliseconds: 100), () {
          if (state.state != SyncState.conflictDetected) {
            debugPrint(
                'Forçage de la mise à jour de l\'état pour afficher les conflits');

            // Créer explicitement un nouvel état avec les conflits
            final newState = SyncStatus.conflictDetected(
              conflicts: result.conflicts!,
              completedSteps: [_getStepFromKey(stepKey)],
              itemsProcessed: 1,
              itemsTotal: 1,
              itemsAdded: result.itemsAdded,
              itemsUpdated: result.itemsUpdated,
              itemsSkipped: result.itemsSkipped,
              itemsDeleted: result.itemsDeleted,
              additionalInfo: result.errorMessage ??
                  "Des références supprimées sont toujours utilisées par des entités.",
              currentEntityName:
                  stepKey == "taxons" ? "Taxons" : "Nomenclatures",
              currentStep: stepKey == "taxons"
                  ? SyncStep.taxons
                  : SyncStep.nomenclatures,
            );

            state = newState;
          }
        });
      }

      // Stocker le résultat pour une utilisation ultérieure
      _syncResults[stepKey] = result;
      return result;
    } else {
      final failureResult = domain.SyncResult.failure(
        errorMessage: 'Résultat manquant pour l\'étape $stepKey',
      );
      _syncResults[stepKey] = failureResult;
      return failureResult;
    }
  }

  /// Convertit une clé de synchronisation en étape de synchronisation
  SyncStep _getStepFromKey(String stepKey) {
    switch (stepKey) {
      case 'configuration':
        return SyncStep.configuration;
      case 'nomenclatures':
      case 'nomenclatures_datasets':
        return SyncStep.nomenclatures;
      case 'taxons':
        return SyncStep.taxons;
      case 'observers':
        return SyncStep.observers;
      case 'modules':
        return SyncStep.modules;
      case 'sites':
        return SyncStep.sites;
      case 'siteGroups':
        return SyncStep.siteGroups;
      case 'visitsToServer':
        return SyncStep.visitsToServer;
      case 'observationsToServer':
        return SyncStep.observationsToServer;
      case 'observationDetailsToServer':
        return SyncStep.observationDetailsToServer;
      default:
        return SyncStep.configuration; // Valeur par défaut
    }
  }

  /// Nettoie tous les conflits en mémoire (utile après résolution manuelle)
  void clearAllConflicts() {
    allConflicts.clear();
    debugPrint('Tous les conflits ont été supprimés du cache');
  }

  /// Nettoie les conflits d'un type spécifique (utile après résolution manuelle)
  void clearConflictsForEntityType(String entityType) {
    final initialCount = allConflicts.length;
    allConflicts.removeWhere((conflict) => conflict.entityType == entityType);
    final removedCount = initialCount - allConflicts.length;
    if (removedCount > 0) {
      debugPrint(
          '$removedCount conflit(s) de type $entityType supprimé(s) du cache');
    }
  }

  /// Résout un conflit de synchronisation
  Future<void> resolveConflict(domain.SyncConflict conflict) async {
    if (_isSyncing) {
      return; // Ne pas résoudre les conflits pendant la synchronisation
    }

    try {
      // Code pour résoudre le conflit (à implémenter dans le repository)

      // Mettre à jour l'état
      final conflicts = state.conflicts ?? [];
      final remainingConflicts = conflicts
          .cast<domain.SyncConflict>()
          .where((c) => c.entityId != conflict.entityId)
          .toList();

      if (remainingConflicts.isEmpty) {
        // Tous les conflits sont résolus
        state = SyncStatus.success(
          completedSteps: state.completedSteps,
          itemsProcessed: state.itemsProcessed,
          lastSync: DateTime.now(),
        );
      } else {
        // Il reste des conflits à résoudre
        state = SyncStatus.conflictDetected(
          conflicts: remainingConflicts,
          completedSteps: state.completedSteps,
          itemsProcessed: state.itemsProcessed,
          itemsTotal: state.itemsTotal,
        );
      }
    } catch (e) {
      AppLogger().e('Échec de la résolution du conflit', tag: 'SYNC', error: e);
    }
  }

  /// Arrête la surveillance du délai
  void stopTimerMonitoring() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  /// Initialise la date de dernière synchronisation complète
  /// depuis le stockage persistant via le use case
  Future<void> _initLastFullSyncDate() async {
    try {
      // Utiliser le use case pour récupérer la date
      _lastFullSync = await _getLastSyncDateUseCase.execute(fullSyncKey);

      // Si c'est la première fois, initialiser avec une date qui forcera une synchro complète bientôt
      _lastFullSync ??= DateTime.now().subtract(const Duration(days: 5));
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération de la date de dernière synchronisation: $e');
      _lastFullSync = null;
    }

    // Mettre à jour l'état pour afficher le temps restant
    _updateStateWithTimeRemaining();
  }

  /// Met à jour la date de dernière synchronisation complète en utilisant le use case
  Future<void> _updateLastFullSyncDate() async {
    final now = DateTime.now();
    _lastFullSync = now;

    try {
      // Utiliser le use case pour sauvegarder la date
      await _updateLastSyncDateUseCase.execute(fullSyncKey, now);
    } catch (e) {
      debugPrint(
          'Erreur lors de la sauvegarde de la date de dernière synchronisation: $e');
    }

    // Mettre à jour l'état pour afficher le temps restant actualisé
    _updateStateWithTimeRemaining();
  }

  /// Met à jour l'état avec le temps restant avant la prochaine synchronisation complète
  void _updateStateWithTimeRemaining() {
    final currentState = state;

    // Calculer le temps restant
    String? timeRemaining = _getTimeRemainingText();

    // Mettre à jour l'état avec le temps restant
    state = SyncStatus(
      state: currentState.state,
      currentStep: currentState.currentStep,
      completedSteps: currentState.completedSteps,
      failedSteps: currentState.failedSteps,
      itemsProcessed: currentState.itemsProcessed,
      itemsTotal: currentState.itemsTotal,
      progress: currentState.progress,
      errorMessage: currentState.errorMessage,
      lastSync: currentState.lastSync,
      conflicts: currentState.conflicts,
      lastUpdated: DateTime.now(),
      currentEntityName: currentState.currentEntityName,
      currentEntityTotal: currentState.currentEntityTotal,
      currentEntityProcessed: currentState.currentEntityProcessed,
      itemsAdded: currentState.itemsAdded,
      itemsUpdated: currentState.itemsUpdated,
      itemsSkipped: currentState.itemsSkipped,
      additionalInfo: currentState.additionalInfo,
      nextFullSyncInfo: timeRemaining,
      currentSyncType:
          currentState.currentSyncType, // Préserver le type de synchronisation
    );
  }

  /// Retourne un texte indiquant le temps restant avant que la synchronisation
  /// mise à jour des données soit requise (manuelle)
  String? _getTimeRemainingText() {
    if (_lastFullSync == null) {
      return "Mise à jour des données requise";
    }

    final now = DateTime.now();
    final nextFullSync = _lastFullSync!.add(fullSyncInterval);

    if (now.isAfter(nextFullSync)) {
      return "Mise à jour des données requise";
    }

    final remaining = nextFullSync.difference(now);

    // Formatage convivial
    if (remaining.inDays > 1) {
      return "Mise à jour des données requise dans ${remaining.inDays} jours";
    } else if (remaining.inDays == 1) {
      return "Mise à jour des données requise demain";
    } else if (remaining.inHours > 1) {
      return "Mise à jour des données requise dans ${remaining.inHours} heures";
    } else if (remaining.inMinutes > 1) {
      return "Mise à jour des données requise dans ${remaining.inMinutes} minutes";
    } else {
      return "Mise à jour des données requise maintenant";
    }
  }

  /// Planifie la surveillance du délai de synchronisation (sans synchronisation automatique)
  void scheduleTimerMonitoring(WidgetRef ref) {
    // Arrêter tout timer existant
    _autoSyncTimer?.cancel();

    // Planifier une vérification quotidienne pour mettre à jour l'affichage du décompte
    _autoSyncTimer = Timer.periodic(const Duration(hours: 6), (_) {
      if (!_isSyncing) {
        // Mettre à jour seulement l'affichage, AUCUNE synchronisation automatique
        _updateStateWithTimeRemaining();
      }
    });
  }

  /// Démarre la surveillance du délai après l'initialisation (pas de sync automatique)
  void initializeTimerMonitoring(WidgetRef ref) {
    // Attendre que l'initialisation soit terminée
    Timer(const Duration(seconds: 2), () {
      scheduleTimerMonitoring(ref);
    });
  }

  /// Démarre le téléversement des données vers le serveur (envoi des données locales)
  /// Ce type de synchronisation est pour envoyer les données de l'appareil mobile vers le serveur
  /// Les données sont supprimées de l'appareil seulement après confirmation de réception par le serveur
  Future<SyncStatus> syncToServer(
    WidgetRef ref, {
    required String moduleCode,
    bool isManualSync = true,
  }) async {
    if (_isSyncing) {
      return state; // Ne pas synchroniser si déjà en cours
    }

    _isSyncing = true;
    debugPrint('Démarrage de syncToServer pour le module $moduleCode');

    // Réinitialiser les résultats au début d'une nouvelle synchronisation
    _syncResults.clear();

    final List<SyncStep> completedSteps = [];
    final List<SyncStep> failedSteps = [];
    // N'utilisons pas de liste locale pour les conflits
    final List<String> errorMessages = [];
    int totalItemsProcessed = 0;
    int totalItemsToProcess = 1; // Une seule étape pour cette synchronisation

    // Déclarer result ici pour qu'il soit accessible partout
    domain.SyncResult? result;

    try {
      final token = await _getTokenUseCase.execute();

      if (token == null) {
        _isSyncing = false;
        final newState = SyncStatus.failure(
          errorMessage: 'Utilisateur non connecté',
          completedSteps: [],
          failedSteps: [],
          itemsProcessed: 0,
          itemsTotal: 0,
        ).copyWith(currentSyncType: SyncType.upload);
        state = newState;
        return newState;
      }

      // Initialiser le statut de synchronisation
      totalItemsToProcess = 3; // Groupes de sites + Sites + Visites
      state = SyncStatus.inProgress(
        currentStep: SyncStep.siteGroupsToServer,
        completedSteps: [],
        itemsProcessed: 0,
        itemsTotal: totalItemsToProcess,
        currentEntityName: "Groupes de sites (envoi)",
      ).copyWith(currentSyncType: SyncType.upload);

      // Log avant de commencer le téléversement
      debugPrint('Démarrage du téléversement - module: $moduleCode');

      // Déclarer les résultats ici pour le résumé final
      domain.SyncResult? siteGroupsResult;
      domain.SyncResult? sitesResult;

      try {
        // ÉTAPE 1: Synchroniser les groupes de sites avant les sites
        // Les sites référencent les groupes (id_sites_group), il faut d'abord envoyer les groupes
        debugPrint('Démarrage de la synchronisation des groupes de sites vers le serveur');
        siteGroupsResult =
            await _syncSiteGroupsToServerUseCase.execute(token, moduleCode);

        if (siteGroupsResult.success) {
          completedSteps.add(SyncStep.siteGroupsToServer);
          debugPrint('Groupes de sites synchronisés avec succès: ${siteGroupsResult.itemsAdded} ajoutés');
        } else {
          failedSteps.add(SyncStep.siteGroupsToServer);
          if (siteGroupsResult.errorMessage != null) {
            errorMessages.add('Groupes de sites: ${siteGroupsResult.errorMessage}');
          }
          debugPrint('Erreur lors de la synchronisation des groupes de sites: ${siteGroupsResult.errorMessage}');
          // On continue quand même avec les sites et visites
        }
        totalItemsProcessed += 1;

        // Mettre à jour la progression
        state = SyncStatus.inProgress(
          currentStep: SyncStep.sitesToServer,
          completedSteps: List.from(completedSteps),
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Sites (envoi)",
        ).copyWith(currentSyncType: SyncType.upload);

        // ÉTAPE 2: Synchroniser les sites avant les visites
        // Les visites peuvent référencer des sites créés localement qui n'ont pas encore d'ID serveur
        debugPrint('Démarrage de la synchronisation des sites vers le serveur');
        sitesResult = await _syncSitesToServerUseCase.execute(token, moduleCode);

        if (sitesResult.success) {
          completedSteps.add(SyncStep.sitesToServer);
          debugPrint('Sites synchronisés avec succès: ${sitesResult.itemsAdded} ajoutés, ${sitesResult.itemsUpdated} mis à jour');
        } else {
          failedSteps.add(SyncStep.sitesToServer);
          if (sitesResult.errorMessage != null) {
            errorMessages.add('Sites: ${sitesResult.errorMessage}');
          }
          debugPrint('Erreur lors de la synchronisation des sites: ${sitesResult.errorMessage}');
          // On continue quand même avec les visites
        }
        totalItemsProcessed += 1;

        // Mettre à jour la progression
        state = SyncStatus.inProgress(
          currentStep: SyncStep.visitsToServer,
          completedSteps: List.from(completedSteps),
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          currentEntityName: "Visites (envoi)",
        ).copyWith(currentSyncType: SyncType.upload);

        // ÉTAPE 3: Synchroniser les visites
        debugPrint(
            'Démarrage de la synchronisation des visites vers le serveur');

        // Statistiques détaillées de l'envoi des visites
        result = await _syncVisitsToServerUseCase.execute(token, moduleCode);

        // Ajouter les statistiques
        if (result.success) {
          completedSteps.add(SyncStep.visitsToServer);

          debugPrint(
              'Synchronisation des visites vers le serveur terminée avec succès');
          debugPrint(
              'Statistiques: ${result.itemsAdded} ajoutées, ${result.itemsDeleted} supprimées');
        } else {
          failedSteps.add(SyncStep.visitsToServer);
          if (result.errorMessage != null) {
            errorMessages.add('Visites: ${result.errorMessage}');
          }
          debugPrint(
              'Échec de la synchronisation des visites vers le serveur: ${result.errorMessage}');
        }
        totalItemsProcessed += 1;
      } catch (e) {
        failedSteps.add(SyncStep.visitsToServer);
        totalItemsProcessed += 1;
        debugPrint(
            'Erreur lors de la synchronisation des visites vers le serveur: $e');
        errorMessages.add('Erreur: $e');
      }

      // Générer un résumé des statistiques de synchronisation ascendante
      final syncSummary = _buildUpstreamSyncSummary(result, sitesResult: sitesResult, siteGroupsResult: siteGroupsResult);

      // Mettre à jour la date de dernière synchronisation
      if (isManualSync && completedSteps.isNotEmpty) {
        await _updateLastSyncDateUseCase.execute(fullSyncKey, DateTime.now());
        _lastFullSync = DateTime.now();
      }

      // Construire l'état final
      SyncStatus newState;

      if (errorMessages.isNotEmpty || failedSteps.isNotEmpty) {
        // Des erreurs se sont produites
        newState = SyncStatus.failure(
          errorMessage: errorMessages.isNotEmpty
              ? errorMessages.join('\n')
              : "Des erreurs se sont produites lors de la synchronisation",
          completedSteps: completedSteps,
          failedSteps: failedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          additionalInfo: syncSummary,
        ).copyWith(currentSyncType: SyncType.upload);
      } else {
        // Tout s'est bien passé
        // Vider et recharger tous les caches après une synchronisation ascendante réussie
        ref.read(nomenclatureServiceProvider.notifier).clearCache();
        ref.read(datasetServiceProvider).clearAllCache();

        // Forcer le rechargement de tous les providers liés au cache qui sont utilisés dans l'application
        // Cela va forcer un rechargement des données depuis la base de données locale
        ref.invalidate(nomenclatureServiceProvider);
        ref.invalidate(userModuleListeViewModelStateNotifierProvider);
        ref.invalidate(siteGroupViewModelStateNotifierProvider);

        // Invalider tous les providers de type family qui dépendent des nomenclatures
        // Cela forcera le rechargement des nomenclatures dans les formulaires
        try {
          // Les providers autoDispose.family seront automatiquement invalidés à leur prochaine utilisation
          debugPrint(
              'Les providers autoDispose.family seront actualisés automatiquement à leur prochaine utilisation');
        } catch (e) {
          debugPrint(
              'Erreur lors de l\'invalidation des providers de nomenclature: $e');
        }

        debugPrint(
            'Tous les caches ont été invalidés après synchronisation ascendante - module: $moduleCode');
        
        // Incrémenter la version du cache pour forcer le rafraîchissement des providers family
        ref.read(cacheVersionProvider.notifier).update((state) => state + 1);

        newState = SyncStatus.success(
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          additionalInfo: syncSummary,
        ).copyWith(currentSyncType: SyncType.upload);
      }

      state = newState;
      _isSyncing = false;
      return newState;
    } catch (e) {
      // Gérer les erreurs globales
      AppLogger().e('Erreur générale lors de la synchronisation ascendante', tag: 'SYNC', error: e);

      final newState = SyncStatus.failure(
        errorMessage: 'Erreur lors de la synchronisation ascendante: $e',
        completedSteps: completedSteps,
        failedSteps: failedSteps,
        itemsProcessed: totalItemsProcessed,
        itemsTotal: totalItemsToProcess,
      ).copyWith(currentSyncType: SyncType.upload);

      state = newState;
      _isSyncing = false;
      return newState;
    }
  }

  /// Vérifie si les paramètres correspondent à une synchronisation complète
  bool _isFullSync(
    bool syncConfiguration,
    bool syncNomenclatures,
    bool syncTaxons,
    bool syncObservers, {
    bool syncModules = true,
    bool syncSites = true,
    bool syncSiteGroups = true,
  }) {
    return syncConfiguration &&
        syncNomenclatures &&
        syncTaxons &&
        syncObservers &&
        syncModules &&
        syncSites &&
        syncSiteGroups;
  }

  /// Effectue une synchronisation complète automatique
  Future<void> _performFullSync(WidgetRef ref) async {
    if (_isSyncing) return;

    try {
      await syncFromServer(
        ref,
        syncConfiguration: true,
        syncNomenclatures: true,
        syncTaxons: true,
        syncObservers: true,
        syncModules: true,
        syncSites: true,
        syncSiteGroups: true,
        isManualSync: false, // C'est une synchronisation automatique
      );
    } catch (e) {
      AppLogger().e('Échec de la synchronisation complète automatique', tag: 'SYNC', error: e);
    }
  }

  /// Effectue une synchronisation complète (téléchargement + envoi)
  /// Version BETA simple avec un seul bouton
  Future<SyncStatus> syncComplete(WidgetRef ref) async {
    if (_isSyncing) {
      return state; // Ne pas synchroniser si déjà en cours
    }

    _isSyncing = true;
    debugPrint('Démarrage de la synchronisation complète (BETA)');

    // Réinitialiser les résultats au début d'une nouvelle synchronisation
    _syncResults.clear();

    final List<SyncStep> completedSteps = [];
    final List<SyncStep> failedSteps = [];
    final List<String> errorMessages = [];
    int totalItemsProcessed = 0;
    int totalItemsToProcess = 2; // Étape 1: Téléchargement, Étape 2: Envoi

    try {
      final token = await _getTokenUseCase.execute();

      if (token == null) {
        _isSyncing = false;
        final newState = SyncStatus.failure(
          errorMessage: 'Utilisateur non connecté',
          completedSteps: [],
          failedSteps: [],
          itemsProcessed: 0,
          itemsTotal: 0,
        );
        state = newState;
        return newState;
      }

      // Initialiser le statut de synchronisation
      state = SyncStatus.inProgress(
        currentStep: SyncStep.configuration,
        completedSteps: [],
        itemsProcessed: 0,
        itemsTotal: totalItemsToProcess,
        currentEntityName: "Synchronisation complète en cours...",
      );

      // === ÉTAPE 1: SYNCHRONISATION DESCENDANTE (TÉLÉCHARGEMENT) ===
      debugPrint('Étape 1: Mise à jour des données (téléchargement)');

      state = state.copyWith(
        currentEntityName: "Téléchargement des données depuis le serveur...",
      );

      try {
        final downloadResult = await syncFromServer(
          ref,
          syncConfiguration: true,
          syncNomenclatures: true,
          syncTaxons: true,
          syncObservers: true,
          syncModules: true,
          syncSites: true,
          syncSiteGroups: true,
          isManualSync: true,
        );

        if (downloadResult.state == SyncState.success ||
            downloadResult.state == SyncState.conflictDetected) {
          completedSteps.addAll([
            SyncStep.configuration,
            SyncStep.nomenclatures,
            SyncStep.taxons,
            SyncStep.observers,
            SyncStep.modules,
            SyncStep.sites,
            SyncStep.siteGroups,
          ]);
          debugPrint('Étape 1 terminée avec succès');
        } else {
          failedSteps.addAll([
            SyncStep.configuration,
            SyncStep.nomenclatures,
            SyncStep.taxons,
            SyncStep.observers,
            SyncStep.modules,
            SyncStep.sites,
            SyncStep.siteGroups,
          ]);
          if (downloadResult.errorMessage != null) {
            errorMessages.add('Téléchargement: ${downloadResult.errorMessage}');
          }
          debugPrint('Échec de l\'étape 1: ${downloadResult.errorMessage}');
        }
        totalItemsProcessed += 1;
      } catch (e) {
        failedSteps.addAll([
          SyncStep.configuration,
          SyncStep.nomenclatures,
          SyncStep.taxons,
          SyncStep.observers,
          SyncStep.modules,
          SyncStep.sites,
          SyncStep.siteGroups,
        ]);
        totalItemsProcessed += 1;
        AppLogger().e('Échec du téléchargement de données', tag: 'SYNC', error: e);
        errorMessages.add('Téléchargement: $e');
      }

      // === ÉTAPE 2: SYNCHRONISATION ASCENDANTE (ENVOI) ===
      debugPrint('Étape 2: Synchronisation ascendante (envoi)');

      state = state.copyWith(
        currentStep: SyncStep.visitsToServer,
        currentEntityName: "Envoi des données vers le serveur...",
        currentSyncType: SyncType.upload,
        itemsProcessed: 1,
      );

      try {
        // Note: Cache des échecs supprimé - les éléments échoués seront automatiquement retentés

        // Utiliser le nouveau use case pour la synchronisation complète
        final uploadResult = await _syncCompleteUseCase.execute(token);

        if (uploadResult.success) {
          completedSteps.add(SyncStep.visitsToServer);
          debugPrint('Étape 2 terminée avec succès');
        } else {
          failedSteps.add(SyncStep.visitsToServer);
          if (uploadResult.errorMessage != null) {
            errorMessages.add('Envoi: ${uploadResult.errorMessage}');
          }
          if (uploadResult.itemsFailed > 0) {
            errorMessages
                .add('Envoi: ${uploadResult.itemsFailed} éléments ont échoué');
          }
          debugPrint('Échec de l\'étape 2: ${uploadResult.errorMessage}');
        }

        totalItemsProcessed += 1;
      } catch (e) {
        failedSteps.add(SyncStep.visitsToServer);
        totalItemsProcessed += 1;
        AppLogger().e('Échec de l\'envoi des données vers le serveur', tag: 'SYNC', error: e);
        errorMessages.add('Envoi: $e');
      }

      // Générer un résumé des statistiques de synchronisation
      final syncSummary = getSyncSummary();

      // Déterminer l'état final
      if (errorMessages.isNotEmpty) {
        // Il y a eu des erreurs
        String errorMsg = errorMessages.join('\n\n');

        final newState = SyncStatus.failure(
          errorMessage: errorMsg,
          completedSteps: completedSteps,
          failedSteps: failedSteps,
          itemsProcessed: totalItemsProcessed,
          itemsTotal: totalItemsToProcess,
          additionalInfo: syncSummary.isNotEmpty ? syncSummary : null,
        ).copyWith(currentSyncType: SyncType.upload);

        state = newState;
        _isSyncing = false;
        return newState;
      } else {
        // Tout s'est bien passé
        await _updateLastFullSyncDate();

        // Vider et recharger tous les caches après une synchronisation complète réussie
        ref.read(nomenclatureServiceProvider.notifier).clearCache();
        ref.read(datasetServiceProvider).clearAllCache();

        // Forcer le rechargement de tous les providers liés au cache qui sont utilisés dans l'application
        // Cela va forcer un rechargement des données depuis la base de données locale
        ref.invalidate(nomenclatureServiceProvider);
        ref.invalidate(userModuleListeViewModelStateNotifierProvider);
        ref.invalidate(siteGroupViewModelStateNotifierProvider);

        // Invalider tous les providers de type family qui dépendent des nomenclatures
        // Cela forcera le rechargement des nomenclatures dans les formulaires
        try {
          // Les providers autoDispose.family seront automatiquement invalidés à leur prochaine utilisation
          debugPrint(
              'Les providers autoDispose.family seront actualisés automatiquement à leur prochaine utilisation');
        } catch (e) {
          debugPrint(
              'Erreur lors de l\'invalidation des providers de nomenclature: $e');
        }

        // Pour les providers family, nous allons les invalider lors de leur prochaine utilisation
        // Les providers de type family ne peuvent pas être invalidés globalement
        // Ils seront rechargés automatiquement lorsqu'ils seront accédés avec leurs paramètres spécifiques
        debugPrint(
            'Tous les caches ont été invalidés après synchronisation complète');
        
        // Incrémenter la version du cache pour forcer le rafraîchissement des providers family
        ref.read(cacheVersionProvider.notifier).update((state) => state + 1);

        final newState = SyncStatus.success(
          completedSteps: completedSteps,
          itemsProcessed: totalItemsProcessed,
          additionalInfo: syncSummary.isNotEmpty ? syncSummary : null,
          lastSync: DateTime.now(),
        ).copyWith(currentSyncType: SyncType.upload);

        state = newState;
        _isSyncing = false;
        return newState;
      }
    } catch (e) {
      AppLogger().e('Erreur inattendue lors de la synchronisation complète', tag: 'SYNC', error: e);

      final newState = SyncStatus.failure(
        errorMessage:
            'Erreur inattendue lors de la synchronisation complète: $e',
        completedSteps: completedSteps,
        failedSteps: failedSteps,
        itemsProcessed: totalItemsProcessed,
        itemsTotal: totalItemsToProcess,
      );

      state = newState;
      _isSyncing = false;
      return newState;
    }
  }

  /// Récupère la première étape de synchronisation en fonction des paramètres
  SyncStep _getFirstStep(
    bool syncConfiguration,
    bool syncNomenclatures,
    bool syncTaxons,
    bool syncObservers, {
    bool syncModules = true,
    bool syncSites = true,
    bool syncSiteGroups = true,
    bool syncVisitsToServer = false,
  }) {
    if (syncConfiguration) return SyncStep.configuration;
    if (syncNomenclatures) return SyncStep.nomenclatures;
    if (syncTaxons) return SyncStep.taxons;
    if (syncObservers) return SyncStep.observers;
    if (syncModules) return SyncStep.modules;
    if (syncSites) return SyncStep.sites;
    if (syncSiteGroups) return SyncStep.siteGroups;
    if (syncVisitsToServer) return SyncStep.visitsToServer;

    return SyncStep.configuration; // Valeur par défaut
  }

  /// Compte le nombre total d'étapes à synchroniser
  int _countTotalSteps(
    bool syncConfiguration,
    bool syncNomenclatures,
    bool syncTaxons,
    bool syncObservers, {
    bool syncModules = true,
    bool syncSites = true,
    bool syncSiteGroups = true,
    bool syncVisitsToServer = false,
  }) {
    int count = 0;
    if (syncConfiguration) count++;
    if (syncNomenclatures) count++;
    if (syncTaxons) count++;
    if (syncObservers) count++;
    if (syncModules) count++;
    if (syncSites) count++;
    if (syncSiteGroups) count++;
    if (syncVisitsToServer) count++;

    return count;
  }

  /// Récupère la liste des étapes activées
  List<SyncStep> _getEnabledSteps(
    bool syncConfiguration,
    bool syncNomenclatures,
    bool syncTaxons,
    bool syncObservers, {
    bool syncModules = true,
    bool syncSites = true,
    bool syncSiteGroups = true,
    bool syncVisitsToServer = false,
  }) {
    final steps = <SyncStep>[];
    if (syncConfiguration) steps.add(SyncStep.configuration);
    if (syncNomenclatures) steps.add(SyncStep.nomenclatures);
    if (syncTaxons) steps.add(SyncStep.taxons);
    if (syncObservers) steps.add(SyncStep.observers);
    if (syncModules) steps.add(SyncStep.modules);
    if (syncSites) steps.add(SyncStep.sites);
    if (syncSiteGroups) steps.add(SyncStep.siteGroups);
    if (syncVisitsToServer) steps.add(SyncStep.visitsToServer);

    return steps;
  }

  /// Convertit une étape en clé de résultat
  String _stepToKey(SyncStep step) {
    switch (step) {
      case SyncStep.configuration:
        return 'configuration';
      case SyncStep.nomenclatures:
        return 'nomenclatures';
      case SyncStep.taxons:
        return 'taxons';
      case SyncStep.observers:
        return 'observers';
      case SyncStep.modules:
        return 'modules';
      case SyncStep.sites:
        return 'sites';
      case SyncStep.siteGroups:
        return 'siteGroups';
      case SyncStep.siteGroupsToServer:
        return 'siteGroupsToServer';
      case SyncStep.sitesToServer:
        return 'sitesToServer';
      case SyncStep.visitsToServer:
        return 'visitsToServer';
      case SyncStep.observationsToServer:
        return 'observationsToServer';
      case SyncStep.observationDetailsToServer:
        return 'observationDetailsToServer';
    }
  }

  /// Convertit une étape en libellé
  String _stepToLabel(SyncStep step) {
    switch (step) {
      case SyncStep.configuration:
        return 'configuration';
      case SyncStep.nomenclatures:
        return 'nomenclatures';
      case SyncStep.taxons:
        return 'taxons';
      case SyncStep.observers:
        return 'observateurs';
      case SyncStep.modules:
        return 'modules';
      case SyncStep.sites:
        return 'sites';
      case SyncStep.siteGroups:
        return 'groupes de sites';
      case SyncStep.siteGroupsToServer:
        return 'envoi des groupes de sites';
      case SyncStep.sitesToServer:
        return 'envoi des sites';
      case SyncStep.visitsToServer:
        return 'envoi des visites';
      case SyncStep.observationsToServer:
        return 'envoi des observations';
      case SyncStep.observationDetailsToServer:
        return 'envoi des détails d\'observation';
    }
  }

  /// Génère les statistiques de synchronisation pour une étape donnée
  String _getSyncStatsForStep(String stepKey) {
    if (!_syncResults.containsKey(stepKey)) {
      return "Aucune donnée";
    }

    final result = _syncResults[stepKey]!;

    if (!result.success) {
      return "Échec";
    }

    final syncTotal = result.itemsAdded + result.itemsUpdated;
    final deletedPart =
        result.itemsDeleted > 0 ? ", ${result.itemsDeleted} supprimés" : "";
    final localPendingPart = result.itemsLocalPending > 0
        ? ", ${result.itemsLocalPending} locaux en attente de téléversement"
        : "";
    return "$syncTotal éléments (${result.itemsAdded} ajoutés, ${result.itemsUpdated} mis à jour, ${result.itemsSkipped} ignorés$deletedPart$localPendingPart)";
  }

  /// Génère un résumé des statistiques de synchronisation pour les étapes complétées
  String _buildIncrementalSyncSummary(List<SyncStep> completedSteps) {
    if (completedSteps.isEmpty || _syncResults.isEmpty) {
      return "En cours de synchronisation...";
    }

    final List<String> summaryLines = [];
    summaryLines.add("Éléments déjà synchronisés:");

    // Synthétiser les statistiques globales
    int totalAdded = 0;
    int totalUpdated = 0;
    int totalSkipped = 0;

    // Ajouter les infos pour les modules si terminé
    if (completedSteps.contains(SyncStep.modules) &&
        _syncResults.containsKey('modules')) {
      final stats = _syncResults['modules']!;
      summaryLines.add("• Modules: ${_formatSyncStats(stats)}");
      totalAdded += stats.itemsAdded.round();
      totalUpdated += stats.itemsUpdated.round();
      totalSkipped += stats.itemsSkipped.round();
    }

    // Ajouter les infos pour les taxons si terminé
    if (completedSteps.contains(SyncStep.taxons) &&
        _syncResults.containsKey('taxons')) {
      final stats = _syncResults['taxons']!;
      summaryLines.add("• Taxons: ${_formatSyncStats(stats)}");
      totalAdded += stats.itemsAdded.round();
      totalUpdated += stats.itemsUpdated.round();
      totalSkipped += stats.itemsSkipped.round();
    }

    // Ajouter les infos pour les sites si terminé
    if (completedSteps.contains(SyncStep.sites) &&
        _syncResults.containsKey('sites')) {
      final stats = _syncResults['sites']!;
      summaryLines.add("• Sites: ${_formatSyncStats(stats)}");
      totalAdded += stats.itemsAdded.round();
      totalUpdated += stats.itemsUpdated.round();
      totalSkipped += stats.itemsSkipped.round();
    }

    // Ajouter les infos pour les groupes de sites si terminé
    if (completedSteps.contains(SyncStep.siteGroups) &&
        _syncResults.containsKey('siteGroups')) {
      final stats = _syncResults['siteGroups']!;
      summaryLines.add("• Groupes de sites: ${_formatSyncStats(stats)}");
      totalAdded += stats.itemsAdded.round();
      totalUpdated += stats.itemsUpdated.round();
      totalSkipped += stats.itemsSkipped.round();
    }

    // Ajouter les infos pour les nomenclatures si terminé
    if (completedSteps.contains(SyncStep.nomenclatures)) {
      if (_syncResults.containsKey('nomenclatures_datasets')) {
        final stats = _syncResults['nomenclatures_datasets']!;
        summaryLines.add("• Nomenclatures: ${_formatSyncStats(stats)}");
        totalAdded += stats.itemsAdded.round();
        totalUpdated += stats.itemsUpdated.round();
        totalSkipped += stats.itemsSkipped.round();
      } else if (_syncResults.containsKey('nomenclatures')) {
        final stats = _syncResults['nomenclatures']!;
        summaryLines.add("• Nomenclatures: ${_formatSyncStats(stats)}");
        totalAdded += stats.itemsAdded.round();
        totalUpdated += stats.itemsUpdated.round();
        totalSkipped += stats.itemsSkipped.round();
      }
    }

    // Ajouter les infos pour les observateurs si terminé
    if (completedSteps.contains(SyncStep.observers) &&
        _syncResults.containsKey('observers')) {
      final stats = _syncResults['observers']!;
      summaryLines.add("• Observateurs: ${_formatSyncStats(stats)}");
      totalAdded += stats.itemsAdded.round();
      totalUpdated += stats.itemsUpdated.round();
      totalSkipped += stats.itemsSkipped.round();
    }

    // Si aucune étape complétée n'a d'informations disponibles
    if (summaryLines.length <= 1) {
      return "En cours de synchronisation...";
    }

    // Ajouter un résumé total en tête
    if (totalAdded > 0 || totalUpdated > 0) {
      // Variables pour collecter les statistiques totales
      int totalDeleted = 0;

      // Parcourir les résultats pour collecter le total des suppressions
      for (var step in completedSteps) {
        final stepKey = _stepToKey(step);
        if (_syncResults.containsKey(stepKey)) {
          totalDeleted += _syncResults[stepKey]!.itemsDeleted;
        }
      }

      final deletedPart = totalDeleted > 0 ? ", $totalDeleted supprimés" : "";
      summaryLines.insert(1,
          "• TOTAL: ${totalAdded + totalUpdated} éléments ($totalAdded ajoutés, $totalUpdated mis à jour, $totalSkipped ignorés$deletedPart)");
    }

    return summaryLines.join("\n");
  }

  /// Formate les statistiques de synchronisation pour une étape donnée
  String _formatSyncStats(domain.SyncResult result) {
    if (!result.success) {
      return "Échec";
    }

    final syncTotal = result.itemsAdded + result.itemsUpdated;
    final deletedPart =
        result.itemsDeleted > 0 ? ", ${result.itemsDeleted} supprimés" : "";
    final localPendingPart = result.itemsLocalPending > 0
        ? ", ${result.itemsLocalPending} locaux en attente de téléversement"
        : "";
    return "$syncTotal éléments (${result.itemsAdded} ajoutés, ${result.itemsUpdated} mis à jour, ${result.itemsSkipped} ignorés$deletedPart$localPendingPart)";
  }

  /// Génère un résumé complet des statistiques de synchronisation
  String getSyncSummary() {
    final List<String> summaryLines = [];

    if (_syncResults.containsKey('modules')) {
      summaryLines.add("• Modules: ${_getSyncStatsForStep('modules')}");
    }

    if (_syncResults.containsKey('taxons')) {
      summaryLines.add("• Taxons: ${_getSyncStatsForStep('taxons')}");
    }

    if (_syncResults.containsKey('sites')) {
      summaryLines.add("• Sites: ${_getSyncStatsForStep('sites')}");
    }

    if (_syncResults.containsKey('siteGroups')) {
      summaryLines
          .add("• Groupes de sites: ${_getSyncStatsForStep('siteGroups')}");
    }

    if (_syncResults.containsKey('nomenclatures_datasets')) {
      summaryLines.add(
          "• Nomenclatures: ${_getSyncStatsForStep('nomenclatures_datasets')}");
    } else if (_syncResults.containsKey('nomenclatures')) {
      summaryLines
          .add("• Nomenclatures: ${_getSyncStatsForStep('nomenclatures')}");
    }

    if (_syncResults.containsKey('observers')) {
      summaryLines.add("• Observateurs: ${_getSyncStatsForStep('observers')}");
    }

    if (summaryLines.isEmpty) {
      return "";
    }

    return "Résumé de la synchronisation:\n${summaryLines.join("\n")}";
  }

  /// Construit un résumé détaillé pour le téléversement (envoi vers serveur)
  /// avec les statistiques par type d'objet
  String _buildUpstreamSyncSummary(domain.SyncResult? result, {domain.SyncResult? sitesResult, domain.SyncResult? siteGroupsResult}) {
    final List<String> summaryLines = [];
    summaryLines.add("Résumé du téléversement:");

    // Compteurs globaux incluant groupes + sites + visites
    int grandTotalAdded = 0;
    int grandTotalUpdated = 0;
    int grandTotalSkipped = 0;
    int grandTotalDeleted = 0;

    // --- Groupes de sites ---
    if (siteGroupsResult != null) {
      final groupsAdded = siteGroupsResult.itemsAdded;
      final groupsUpdated = siteGroupsResult.itemsUpdated;
      final groupsSkipped = siteGroupsResult.itemsSkipped;

      summaryLines.add(
          "• Groupes de sites: ${_formatUpstreamStats(groupsAdded, groupsUpdated, groupsSkipped, 0)}");

      grandTotalAdded += groupsAdded;
      grandTotalUpdated += groupsUpdated;
      grandTotalSkipped += groupsSkipped;
    }

    // --- Sites ---
    if (sitesResult != null) {
      final sitesAdded = sitesResult.itemsAdded;
      final sitesUpdated = sitesResult.itemsUpdated;
      final sitesSkipped = sitesResult.itemsSkipped;

      summaryLines.add(
          "• Sites: ${_formatUpstreamStats(sitesAdded, sitesUpdated, sitesSkipped, 0)}");

      grandTotalAdded += sitesAdded;
      grandTotalUpdated += sitesUpdated;
      grandTotalSkipped += sitesSkipped;
    }

    // --- Visites / Observations / Détails ---
    if (result != null) {
      if (result.data != null && result.data!.isNotEmpty) {
        final visitesAdded = result.data!['visits_added'] as int? ?? 0;
        final observationsAdded = result.data!['observations_added'] as int? ?? 0;
        final detailsAdded =
            result.data!['observation_details_added'] as int? ?? 0;

        final visitesDeleted = result.data!['visits_deleted'] as int? ?? 0;
        final observationsDeleted =
            result.data!['observations_deleted'] as int? ?? 0;
        final detailsDeleted =
            result.data!['observation_details_deleted'] as int? ?? 0;

        summaryLines.add(
            "• Visites: ${_formatUpstreamStats(visitesAdded, 0, 0, visitesDeleted)}");
        summaryLines.add(
            "• Observations: ${_formatUpstreamStats(observationsAdded, 0, 0, observationsDeleted)}");
        summaryLines.add(
            "• Détails d'observations: ${_formatUpstreamStats(detailsAdded, 0, 0, detailsDeleted)}");

        grandTotalAdded += result.itemsAdded;
        grandTotalUpdated += result.itemsUpdated;
        grandTotalSkipped += result.itemsSkipped;
        grandTotalDeleted += result.itemsDeleted;
      } else {
        // Fallback avec estimation
        final totalAdded = result.itemsAdded;
        final totalUpdated = result.itemsUpdated;
        final totalDeleted = result.itemsDeleted;
        final totalSkipped = result.itemsSkipped;

        final visitesRatio = 0.2;
        final observationsRatio = 0.3;

        final visitesAdded = (totalAdded * visitesRatio).round();
        final observationsAdded = (totalAdded * observationsRatio).round();
        final detailsAdded = totalAdded - visitesAdded - observationsAdded;

        final visitesUpdated = (totalUpdated * visitesRatio).round();
        final observationsUpdated = (totalUpdated * observationsRatio).round();
        final detailsUpdated =
            totalUpdated - visitesUpdated - observationsUpdated;

        final visitesSkipped = (totalSkipped * visitesRatio).round();
        final observationsSkipped = (totalSkipped * observationsRatio).round();
        final detailsSkipped =
            totalSkipped - visitesSkipped - observationsSkipped;

        final visitesDeleted = totalDeleted;

        summaryLines.add(
            "• Visites (estimation): ${_formatUpstreamStats(visitesAdded, visitesUpdated, visitesSkipped, visitesDeleted)}");
        summaryLines.add(
            "• Observations (estimation): ${_formatUpstreamStats(observationsAdded, observationsUpdated, observationsSkipped, 0)}");
        summaryLines.add(
            "• Détails d'observations (estimation): ${_formatUpstreamStats(detailsAdded, detailsUpdated, detailsSkipped, 0)}");

        grandTotalAdded += totalAdded;
        grandTotalUpdated += totalUpdated;
        grandTotalSkipped += totalSkipped;
        grandTotalDeleted += totalDeleted;
      }
    }

    // Vérifier s'il y a eu quelque chose à synchroniser
    if (grandTotalAdded == 0 &&
        grandTotalUpdated == 0 &&
        grandTotalDeleted == 0 &&
        grandTotalSkipped == 0) {
      summaryLines.clear();
      summaryLines.add("Résumé du téléversement:");
      summaryLines.add("• Aucune donnée n'a été trouvée à synchroniser");
      return summaryLines.join("\n");
    }

    // Total
    summaryLines.add("");
    summaryLines.add(
        "• TOTAL: ${_formatUpstreamStats(grandTotalAdded, grandTotalUpdated, grandTotalSkipped, grandTotalDeleted)}");

    // Note explicative
    final allSuccess = (result == null || result.success) && (sitesResult == null || sitesResult.success);
    if (allSuccess) {
      summaryLines.add("");
      summaryLines.add("✅ Synchronisation terminée avec succès");
    } else {
      summaryLines.add("");
      summaryLines.add("⚠️ Synchronisation terminée avec des erreurs");
    }

    return summaryLines.join("\n");
  }

  /// Formate les statistiques pour la synchronisation ascendante
  String _formatUpstreamStats(
      int added, int updated, int skipped, int deleted) {
    if (added == 0 && updated == 0 && skipped == 0 && deleted == 0) {
      return "Aucune donnée";
    }

    // Format compatible avec _buildSyncSummary : "X éléments (Y ajoutés, Z mis à jour, W ignorés, V supprimés)"
    // IMPORTANT: Toujours inclure toutes les parties pour que le regex fonctionne
    final total = added + updated + skipped + deleted;

    String result =
        "$total éléments ($added ajoutés, $updated mis à jour, $skipped ignorés";
    if (deleted > 0) {
      result += ", $deleted supprimés";
    }
    result += ")";

    return result;
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
