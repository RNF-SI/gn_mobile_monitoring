import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:gn_mobile_monitoring/core/helpers/module_config_normalizer.dart';
import 'package:gn_mobile_monitoring/core/utils/error_message_helper.dart';
import 'package:gn_mobile_monitoring/core/errors/app_logger.dart';
import 'package:gn_mobile_monitoring/core/errors/exceptions/network_exception.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/base_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/monitoring_routes.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/observation_details_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/observations_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/server_ping_mapper.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/sites_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/visits_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/global_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observation_details_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observations_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/sites_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/visits_api.dart';
import 'package:gn_mobile_monitoring/data/entity/dataset_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/nomenclature_entity.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/observation.dart';
import 'package:gn_mobile_monitoring/domain/model/observation_detail.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/model/server_ping_result.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_result.dart';

class GlobalApiImpl extends BaseApi implements GlobalApi {
  final Connectivity _connectivity;
  final VisitsApi _visitsApi;
  final ObservationsApi _observationsApi;
  final ObservationDetailsApi _observationDetailsApi;
  final SitesApi _sitesApi;
  final MonitoringApiModeResolver _modeResolver;

  GlobalApiImpl({
    super.dio,
    Connectivity? connectivity,
    VisitsApi? visitsApi,
    ObservationsApi? observationsApi,
    ObservationDetailsApi? observationDetailsApi,
    SitesApi? sitesApi,
    MonitoringApiModeResolver modeResolver = const MonitoringApiModeResolver(),
  })  : _modeResolver = modeResolver,
        _connectivity = connectivity ?? Connectivity(),
        _visitsApi = visitsApi ?? VisitsApiImpl(),
        _observationsApi = observationsApi ?? ObservationsApiImpl(),
        _observationDetailsApi =
            observationDetailsApi ?? ObservationDetailsApiImpl(),
        _sitesApi = sitesApi ?? SitesApiImpl();

  @override
  Future<
      ({
        List<NomenclatureEntity> nomenclatures,
        List<DatasetEntity> datasets,
        List<Map<String, dynamic>> nomenclatureTypes,
        Map<String, dynamic> configuration,
      })> getNomenclaturesAndDatasets(int moduleId, {String? token}) async {
    try {
      final logger = AppLogger();
      
      // Préparer les headers si un token est fourni
      final headers = token != null ? {'Authorization': 'Bearer $token'} : null;
      
      // Requêtes légères : une instance Dio avec timeout raisonnable suffit
      final dioInstance = createDio(receiveTimeout: const Duration(seconds: 30));

      // Étape 1a : récupérer module_code (payload minimal, pas de relations sérialisées)
      // Le token doit être fourni pour éviter une redirection 302 vers la page de login
      final moduleResponse = await dioInstance.get(
        '/monitorings/module/$moduleId',
        queryParameters: {'depth': 0},
        options: headers != null ? Options(headers: headers) : null,
      );

      // 204 (No Content) signifie qu'il n'y a pas de données disponibles,
      // mais c'est un cas valide (pas une erreur)
      if (moduleResponse.statusCode == 204) {
        logger.i(
          'Module $moduleId: réponse 204 (No Content) - aucune nomenclature ou dataset disponible. '
          'Le module peut être téléchargé normalement.',
          tag: 'sync',
        );
        // Même avec 204, on peut récupérer la configuration
        final moduleData = moduleResponse.data as Map<String, dynamic>?;
        final moduleCode = moduleData?['module_code'] as String?;

        // Essayer de récupérer quand même la configuration
        Map<String, dynamic> config = {};
        if (moduleCode != null) {
          try {
            final configResponse =
                await _getModuleConfig(moduleCode, token: token);
            if (configResponse.statusCode == 200) {
              config = configResponse.data as Map<String, dynamic>;
            }
          } catch (e) {
            logger.w('Impossible de récupérer la configuration pour $moduleCode: $e', tag: 'sync');
          }
        }

        return (
          nomenclatures: <NomenclatureEntity>[],
          datasets: <DatasetEntity>[],
          nomenclatureTypes: <Map<String, dynamic>>[],
          configuration: config,
        );
      }

      if (moduleResponse.statusCode != 200) {
        throw Exception(
            'Failed to fetch module $moduleId. Status code: ${moduleResponse.statusCode}');
      }

      final moduleData = moduleResponse.data as Map<String, dynamic>;
      final moduleCode = moduleData['module_code'] as String?;
      if (moduleCode == null) {
        throw Exception('Module code not found in module data for module $moduleId');
      }

      // Étape 1b : récupérer la liste d'IDs des datasets. Depuis la refonte
      // monitoring (#513), `/module/<id>` les renvoie directement ; sinon on
      // passe par l'endpoint "object" legacy (pattern de l'UI web ≤ 1.3.x,
      // scalable sur backend à sérialisation lente car `field_name=module_code`
      // empêche l'expansion des relations côté SQLAlchemy)
      final List<int> datasetIds = [];
      void addDatasetIds(Object? rawIds) {
        if (rawIds is! List) return;
        for (final id in rawIds) {
          if (id is int) {
            datasetIds.add(id);
          } else if (id is String) {
            final parsed = int.tryParse(id);
            if (parsed != null) datasetIds.add(parsed);
          }
        }
      }

      // Comme le champ « Jeu de données » du formulaire de visite web
      // (`creatable_in_module` de la config générique) : seulement les jeux
      // où l'utilisateur peut saisir des visites de ce module (#257, #255,
      // #256). À défaut de réponse exploitable, tous les jeux du module.
      final creatable = await _fetchCreatableDatasetIds(
          dioInstance, moduleCode, headers);
      try {
        if (creatable != null) {
          datasetIds.addAll(creatable);
        } else if (moduleData['datasets'] is List) {
          addDatasetIds(moduleData['datasets']);
        } else {
          final objectResponse = await dioInstance.get(
            '/monitorings/object/$moduleCode/module',
            queryParameters: {'depth': 0, 'field_name': 'module_code'},
            options: headers != null ? Options(headers: headers) : null,
          );
          if (objectResponse.statusCode == 200 && objectResponse.data != null) {
            final data = objectResponse.data as Map<String, dynamic>;
            // Les IDs sont sous `properties.datasets` (fallback racine par précaution)
            final props = (data['properties'] is Map<String, dynamic>)
                ? data['properties'] as Map<String, dynamic>
                : data;
            addDatasetIds(props['datasets']);
          }
        }
      } catch (e) {
        logger.w(
          'Impossible de récupérer la liste des datasets pour $moduleCode: $e',
          tag: 'sync',
        );
      }

      // Étape 1c : fetch de chaque dataset en parallèle, avec concurrence limitée
      // pour éviter de saturer le connection pool HTTP et le serveur.
      final List<DatasetEntity> datasets = [];
      const int chunkSize = 10;
      for (var i = 0; i < datasetIds.length; i += chunkSize) {
        final chunk = datasetIds.sublist(
          i,
          (i + chunkSize < datasetIds.length) ? i + chunkSize : datasetIds.length,
        );
        await Future.wait(chunk.map((id) async {
          try {
            final resp = await dioInstance.get(
              '/monitorings/util/dataset/$id',
              options: headers != null ? Options(headers: headers) : null,
            );
            if (resp.statusCode == 200 && resp.data is Map<String, dynamic>) {
              datasets.add(
                DatasetEntity.fromJson(resp.data as Map<String, dynamic>),
              );
            } else {
              logger.w('Dataset $id: statut ${resp.statusCode}, ignoré', tag: 'sync');
            }
          } catch (e) {
            logger.w('Erreur fetch dataset $id: $e', tag: 'sync');
          }
        }));
      }

      // Étape 2 : Récupérer la configuration du module pour obtenir les types de nomenclatures
      // Cette configuration sera également retournée pour éviter un appel redondant
      final configResponse = await _getModuleConfig(moduleCode, token: token);
      
      final Map<String, dynamic> config;
      if (configResponse.statusCode == 200) {
        config = configResponse.data as Map<String, dynamic>;
      } else {
        logger.w(
          'Module $moduleCode: Impossible de récupérer la configuration (status: ${configResponse.statusCode}). '
          'Les nomenclatures ne pourront pas être récupérées.',
          tag: 'sync',
        );
        // Retourner les datasets sans nomenclatures mais avec une config vide
        return (
          nomenclatures: <NomenclatureEntity>[],
          datasets: datasets,
          nomenclatureTypes: <Map<String, dynamic>>[],
          configuration: <String, dynamic>{},
        );
      }
      
      // Extraire les types de nomenclatures depuis config.data.nomenclature
      final List<String> nomenclatureTypeCodes = [];
      if (config.containsKey('data') && 
          config['data'] is Map &&
          (config['data'] as Map).containsKey('nomenclature') &&
          (config['data'] as Map)['nomenclature'] is List) {
        final data = config['data'] as Map<String, dynamic>;
        final nomenclatureList = data['nomenclature'] as List<dynamic>;
        nomenclatureTypeCodes.addAll(
          nomenclatureList.whereType<String>(),
        );
      }

      // Étape 3 : Récupérer les nomenclatures pour chaque type
      final List<NomenclatureEntity> allNomenclatures = [];
      final Map<int, Map<String, dynamic>> uniqueTypeData = {};

      // Récupérer les nomenclatures en parallèle pour optimiser les performances
      // Note: Les nomenclatures GeoNature sont généralement publiques et n'ont pas besoin du token
      await Future.wait(
        nomenclatureTypeCodes.map((typeCode) async {
          try {
            final nomenclatureResponse = await dio.get(
              '/nomenclatures/nomenclature/$typeCode',
              // Optionnel: ajouter le token si nécessaire pour certaines instances
              // options: headers != null ? Options(headers: headers) : null,
            );

            if (nomenclatureResponse.statusCode == 200) {
              final nomenclatureData = nomenclatureResponse.data as Map<String, dynamic>;
              
              // Extraire les valeurs (values) de la réponse
              if (nomenclatureData.containsKey('values') && 
                  nomenclatureData['values'] is List) {
                final values = nomenclatureData['values'] as List<dynamic>;
                
                for (var valueJson in values) {
                  try {
                    final nomenclature = NomenclatureEntity.fromJson(
                      valueJson as Map<String, dynamic>,
                    );
                    allNomenclatures.add(nomenclature);

                    // Ajouter le type de nomenclature si pas déjà vu
                    if (!uniqueTypeData.containsKey(nomenclature.idType)) {
                      uniqueTypeData[nomenclature.idType] = {
                        'idType': nomenclature.idType,
                        'mnemonique': nomenclature.codeType ?? 
                                     nomenclatureData['mnemonique'] ?? 
                                     typeCode,
                      };
                    }
                  } catch (e) {
                    logger.w(
                      'Erreur lors du parsing d\'une nomenclature pour le type $typeCode: $e',
                      tag: 'sync',
                    );
                  }
                }
              }
            } else {
              logger.w(
                'Module $moduleCode: Impossible de récupérer les nomenclatures pour le type $typeCode '
                '(status: ${nomenclatureResponse.statusCode})',
                tag: 'sync',
              );
            }
          } catch (e) {
            logger.w(
              'Erreur lors de la récupération des nomenclatures pour le type $typeCode: $e',
              tag: 'sync',
            );
            // Continuer avec les autres types
          }
        }),
      );

      logger.i(
        'Module $moduleCode (ID: $moduleId): ${datasets.length} datasets et '
        '${allNomenclatures.length} nomenclatures récupérés depuis ${nomenclatureTypeCodes.length} types. '
        'Configuration également récupérée.',
        tag: 'sync',
      );

      return (
        nomenclatures: allNomenclatures,
        datasets: datasets,
        nomenclatureTypes: uniqueTypeData.values.toList(),
        configuration: config,
      );
    } catch (e) {
      throw Exception(
          'Error fetching data for module $moduleId: ${e.toString()}');
    }
  }

  // Helper method to provide a default mnemonique for known type IDs
  // Conservée pour une utilisation future lors de la récupération des nomenclatures
  // ignore: unused_element
  String _getMnemoniqueFallback(int idType) {
    // Map of known type IDs to their mnemoniques
    final knownTypes = {
      117: 'TYPE_MEDIA',
      116: 'TYPE_SITE',
      118: 'TYPE_OBSERVATION',
      119: 'TYPE_VISIT',
      120: 'TYPE_PERMISSION',
    };

    return knownTypes[idType] ?? 'TYPE_$idType';
  }

  @override
  Future<Map<String, dynamic>> getModuleConfiguration(String moduleCode) async {
    try {
      final response = await _getModuleConfig(moduleCode);

      // 204 (No Content) signifie qu'il n'y a pas de configuration disponible,
      // mais c'est un cas valide - retourner une configuration minimale valide
      if (response.statusCode == 204) {
        final logger = AppLogger();
        logger.i(
          'Module $moduleCode: réponse 204 (No Content) pour la configuration. '
          'Retour d\'une configuration minimale valide.',
          tag: 'sync',
        );
        // Retourner une configuration minimale mais valide pour éviter les erreurs de parsing
        return {
          'module': {'children_types': [], 'label': 'Module'},
          'site': {'label': 'Site', 'label_list': 'Sites'},
          'sites_group': {'label': 'Groupe de sites', 'label_list': 'Groupes de sites'},
        };
      }

      if (response.statusCode == 200) {
        final data = response.data;
        if (data == null || (data is Map && data.isEmpty)) {
          // Si les données sont null ou vides, retourner une config minimale
          return {
            'module': {'children_types': [], 'label': 'Module'},
            'site': {'label': 'Site', 'label_list': 'Sites'},
            'sites_group': {'label': 'Groupe de sites', 'label_list': 'Groupes de sites'},
          };
        }
        return data as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to fetch configuration for module $moduleCode. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(
          'Error fetching configuration for module $moduleCode: $e');
    }
  }

  @override
  Future<int?> findCreatedId(
      String token, String moduleCode, String objectType, String uuid,
      {int? parentVisitId}) async {
    final type = MonitoringObjectType.values
        .firstWhere((t) => t.legacyName == objectType);
    final uuidField = {
      MonitoringObjectType.site: 'uuid_base_site',
      MonitoringObjectType.sitesGroup: 'uuid_sites_group',
      MonitoringObjectType.visit: 'uuid_base_visit',
      MonitoringObjectType.observation: 'uuid_observation',
      MonitoringObjectType.observationDetail: 'uuid_observation_detail',
    }[type]!;
    final routes = await _modeResolver.resolve(dio, token, moduleCode);
    final response = await dio.get(
      '${routes.readBase}/$moduleCode/${type.currentName}',
      queryParameters: {uuidField: uuid},
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        validateStatus: (status) => status == 200 || status == 404,
      ),
    );
    if (response.statusCode == 200 && response.data is Map) {
      final items = (response.data['items'] as List?) ?? const [];
      for (final item in items) {
        if (item is Map && item[uuidField] == uuid) {
          return (item[type.pk] as num?)?.toInt();
        }
      }
      return null;
    }
    // Monitoring 1.3 : pas de liste des observations, on regarde celles de
    // la visite.
    if (type == MonitoringObjectType.observation && parentVisitId != null) {
      final visit = await dio.get(
        '/monitorings/object/$moduleCode/visit/$parentVisitId',
        queryParameters: {'depth': 1},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      // Les observations de la visite n'y portent pas leur UUID : on lit
      // chacune (peu nombreuses par visite).
      final children =
          (visit.data['children']?['observation'] as List?) ?? const [];
      for (final child in children) {
        if (child is! Map) continue;
        final id = ((child['id'] ?? child['properties']?[type.pk]) as num?)
            ?.toInt();
        if (id == null) continue;
        final observation = await dio.get(
          '/monitorings/object/$moduleCode/observation/$id',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        if (observation.data['properties']?[uuidField] == uuid) return id;
      }
      return null;
    }
    throw Exception('Impossible de vérifier sur le serveur si '
        '$objectType $uuid existe déjà (${response.statusCode})');
  }

  /// Configuration d'un module : nouvelle API si le serveur l'expose (format
  /// `fields`, gn_module_monitoring#748), sinon route legacy `/config/<module>`.
  /// Le corps est ramené au format historique ([normalizeModuleConfig]).
  Future<Response<dynamic>> _getModuleConfig(String moduleCode,
      {String? token}) async {
    final routes = await _modeResolver.resolve(dio, token, moduleCode);
    final paths = routes.configPaths(moduleCode);
    for (var i = 0;; i++) {
      try {
        final response = await dio.get(paths[i], options: _authOptions(token));
        final data = response.data;
        if (data is Map<String, dynamic>) {
          response.data = normalizeModuleConfig(data);
        }
        return response;
      } on DioException catch (e) {
        if (i == paths.length - 1 || e.response?.statusCode != 404) rethrow;
      }
    }
  }

  /// En-tête d'authentification, ou `null` (options par défaut) sans jeton.
  Options? _authOptions(String? token) => token == null
      ? null
      : Options(headers: {'Authorization': 'Bearer $token'});

  @override
  Future<List<Map<String, dynamic>>> getSiteTypes({String? token}) async {
    try {
      final response = await dio.get('/monitorings/sites/types',
          options: _authOptions(token));

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>;
        return items.map((item) => item as Map<String, dynamic>).toList();
      } else {
        throw Exception(
            'Failed to fetch site types. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching site types: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getSiteTypeById(int idNomenclatureTypeSite,
      {String? token}) async {
    try {
      final response = await dio.get(
          '/monitorings/sites/types/$idNomenclatureTypeSite',
          options: _authOptions(token));

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to fetch site type with ID $idNomenclatureTypeSite. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(
          'Error fetching site type with ID $idNomenclatureTypeSite: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getSiteTypeByLabel(String label,
      {String? token}) async {
    try {
      final response = await dio.get('/monitorings/sites/types/label',
          queryParameters: {'label_fr': label}, options: _authOptions(token));

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to fetch site type with label $label. Status code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching site type with label $label: $e');
    }
  }

  @override
  Future<ServerPingResult> checkConnectivity() async {
    try {
      // Vérifier la connectivité réseau
      final connectivityResults = await _connectivity.checkConnectivity();
      if (connectivityResults.contains(ConnectivityResult.none) ||
          connectivityResults.isEmpty) {
        return const ServerPingResult(ServerPingStatus.noNetwork);
      }

      // Utiliser l'endpoint des types de sites pour vérifier si le serveur est
      // accessible. Délais courts, connexion comprise (60 s par défaut) ; 15 s
      // car 5 s ne suffisaient pas derrière un proxy d'entreprise.
      const timeout = Duration(seconds: 15);
      final response = await createDio(
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
      ).get(
        '/monitorings/sites/types',
        options: Options(
          // Sans cet en-tête, une route `login_required` redirige (302) vers
          // la page de connexion du frontend au lieu de répondre 401.
          headers: {'Accept': 'application/json'},
          validateStatus: (status) => true,
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      );

      // Toute réponse HTTP prouve que le serveur répond. Un code d'erreur
      // (401/403 de la refonte de monitoring, gn_module_monitoring#748, 500,
      // redirection d'une passerelle d'authentification…) n'est pas un
      // problème de réseau : la requête de synchronisation qui suit le
      // remontera avec son vrai code au lieu d'un « pas de connexion ».
      return ServerPingResult(ServerPingStatus.reachable,
          statusCode: response.statusCode);
    } on DioException catch (e) {
      final result = serverPingResultFromDioException(e);
      AppLogger().w('Test de connectivité : ${result.unreachableMessage}',
          tag: 'sync');
      return result;
    } catch (e) {
      AppLogger().w('Test de connectivité en échec : $e', tag: 'sync');
      return ServerPingResult(ServerPingStatus.unexpectedError,
          detail: '$e');
    }
  }

  @override
  Future<SyncResult> syncNomenclaturesAndDatasets(
    String token,
    List<int> moduleIds, {
    DateTime? lastSync,
  }) async {
    try {
      // Vérifier la connectivité
      if (!(await checkConnectivity()).reachable) {
        throw NetworkException('Aucune connexion réseau disponible');
      }

      int itemsProcessed = 0;
      int itemsAdded = 0;
      int itemsUpdated = 0;
      int itemsSkipped = 0;
      List<String> errors = [];
      final Map<int, Map<String, dynamic>> allUniqueTypeData = {};

      // Synchroniser les nomenclatures et datasets pour chaque module
      // On réutilise la méthode getNomenclaturesAndDatasets qui implémente correctement
      // le nouveau flux avec récupération de la configuration et des nomenclatures
      for (final moduleId in moduleIds) {
        try {
          // Utiliser getNomenclaturesAndDatasets qui gère tout le flux
          // Passer le token pour les requêtes authentifiées
          final data = await getNomenclaturesAndDatasets(moduleId, token: token);

          // Compter les nomenclatures
          itemsProcessed += data.nomenclatures.length;
          if (lastSync == null) {
            itemsAdded += data.nomenclatures.length;
          } else {
            itemsUpdated += data.nomenclatures.length;
          }

          // Ajouter les types de nomenclatures uniques
          for (var typeData in data.nomenclatureTypes) {
            final idType = typeData['idType'] as int;
            if (!allUniqueTypeData.containsKey(idType)) {
              allUniqueTypeData[idType] = typeData;
            }
          }

          // Compter les datasets
          itemsProcessed += data.datasets.length;
          // Les datasets sont considérés comme des mises à jour
          // car ils sont liés aux modules déjà téléchargés
          itemsUpdated += data.datasets.length;
        } catch (e) {
          itemsSkipped++;
          errors.add('Module $moduleId: ${e.toString()}');
        }
      }

      // Ajouter les types uniques au compte total
      itemsProcessed += allUniqueTypeData.length;
      if (lastSync == null) {
        itemsAdded += allUniqueTypeData.length;
      } else {
        itemsUpdated += allUniqueTypeData.length;
      }

      if (errors.isNotEmpty) {
        return SyncResult.failure(
          errorMessage:
              'Erreurs lors de la synchronisation:\n${errors.join('\n')}',
          itemsProcessed: itemsProcessed,
          itemsAdded: itemsAdded,
          itemsUpdated: itemsUpdated,
          itemsSkipped: itemsSkipped,
        );
      }

      return SyncResult.success(
        itemsProcessed: itemsProcessed,
        itemsAdded: itemsAdded,
        itemsUpdated: itemsUpdated,
        itemsSkipped: itemsSkipped,
      );
    } on DioException catch (e) {
      return SyncResult.failure(
        errorMessage: 'Erreur réseau: ${e.message}',
      );
    } catch (e) {
      return SyncResult.failure(
        errorMessage:
            'Erreur lors de la synchronisation des nomenclatures et datasets: $e',
      );
    }
  }

  @override
  @Deprecated('Use syncNomenclaturesAndDatasets instead')
  Future<SyncResult> syncNomenclatures(
    String token,
    List<String> moduleCodes, {
    DateTime? lastSync,
  }) async {
    // Cette méthode est dépréciée, elle ne peut plus fonctionner avec le nouvel endpoint
    // qui nécessite des moduleIds. Retourner une erreur explicite.
    return SyncResult.failure(
      errorMessage: 'syncNomenclatures est dépréciée. Utilisez syncNomenclaturesAndDatasets avec des moduleIds.',
    );
  }

  @override
  @Deprecated('Use syncNomenclaturesAndDatasets instead')
  Future<SyncResult> syncDatasets(
      String token, List<String> moduleCodes) async {
    // Cette méthode est dépréciée, elle ne peut plus fonctionner avec le nouvel endpoint
    // qui nécessite des moduleIds. Retourner une erreur explicite.
    return SyncResult.failure(
      errorMessage: 'syncDatasets est dépréciée. Utilisez syncNomenclaturesAndDatasets avec des moduleIds.',
    );
  }

  @override
  Future<SyncResult> syncConfiguration(
      String token, List<String> moduleCodes) async {
    try {
      // Vérifier la connectivité
      if (!(await checkConnectivity()).reachable) {
        throw NetworkException('Aucune connexion réseau disponible');
      }

      int itemsProcessed = 0;
      int itemsAdded = 0;
      int itemsUpdated = 0;
      int itemsSkipped = 0;
      List<String> errors = [];

      // Log des modules à synchroniser
      debugPrint('Synchronisation de la configuration pour ${moduleCodes.length} modules: ${moduleCodes.join(', ')}');
      
      // Synchroniser la configuration pour chaque module
      for (final moduleCode in moduleCodes) {
        debugPrint('Synchronisation configuration du module: $moduleCode');
        try {
          final response = await _getModuleConfig(moduleCode, token: token);

          if (response.statusCode == 200) {
            itemsProcessed++;
            // On considère que c'est une mise à jour puisque le module était déjà téléchargé
            itemsUpdated++;
            debugPrint('Configuration synchronisée avec succès pour le module: $moduleCode');
          } else {
            itemsSkipped++;
            final errorMsg = 'Module $moduleCode: Erreur serveur lors de la synchronisation de la configuration (code ${response.statusCode})';
            errors.add(errorMsg);
            debugPrint('Erreur de synchronisation configuration: $errorMsg');
          }
        } catch (e) {
          itemsSkipped++;
          final errorMessage = ErrorMessageHelper.formatError(
            'la synchronisation de la configuration', 
            e, 
            moduleCode: moduleCode
          );
          errors.add(errorMessage);
          // Log détaillé pour le debugging
          debugPrint('Erreur de synchronisation configuration pour module $moduleCode: $e');
        }
      }

      if (errors.isNotEmpty) {
        return SyncResult.failure(
          errorMessage:
              'Erreurs lors de la synchronisation:\n${errors.join('\n')}',
          itemsProcessed: itemsProcessed,
          itemsUpdated: itemsUpdated,
          itemsSkipped: itemsSkipped,
        );
      }

      return SyncResult.success(
        itemsProcessed: itemsProcessed,
        itemsAdded: itemsAdded,
        itemsUpdated: itemsUpdated,
        itemsSkipped: itemsSkipped,
      );
    } on DioException catch (e) {
      return SyncResult.failure(
        errorMessage: 'Erreur réseau: ${e.message}',
      );
    } catch (e) {
      return SyncResult.failure(
        errorMessage:
            'Erreur lors de la synchronisation de la configuration: $e',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> sendVisit(
      String token, String moduleCode, BaseVisit visit) async {
    return _visitsApi.sendVisit(token, moduleCode, visit);
  }

  @override
  Future<Map<String, dynamic>> updateVisit(
      String token, String moduleCode, int visitId, BaseVisit visit) async {
    return _visitsApi.updateVisit(token, moduleCode, visitId, visit);
  }

  @override
  Future<Map<String, dynamic>> sendObservation(
      String token, String moduleCode, Observation observation) async {
    return _observationsApi.sendObservation(token, moduleCode, observation);
  }

  @override
  Future<Map<String, dynamic>> updateObservation(
      String token, String moduleCode, int observationId, Observation observation) async {
    return _observationsApi.updateObservation(token, moduleCode, observationId, observation);
  }

  @override
  Future<Map<String, dynamic>> sendObservationDetail(
      String token, String moduleCode, ObservationDetail detail) async {
    return _observationDetailsApi.sendObservationDetail(
        token, moduleCode, detail);
  }

  @override
  Future<Map<String, dynamic>> sendSite(
      String token, String moduleCode, BaseSite site, {int? moduleId}) async {
    return _sitesApi.sendSite(token, moduleCode, site, moduleId: moduleId);
  }

  @override
  Future<Map<String, dynamic>> updateSite(
      String token, String moduleCode, int siteId, BaseSite site) async {
    return _sitesApi.updateSite(token, moduleCode, siteId, site);
  }

  @override
  Future<Map<String, dynamic>> sendSiteGroup(
      String token, String moduleCode, SiteGroup siteGroup, {int? moduleId}) async {
    return _sitesApi.sendSiteGroup(token, moduleCode, siteGroup, moduleId: moduleId);
  }

  /// Jeux de données dans lesquels l'utilisateur peut créer des visites du
  /// module : `POST /meta/datasets` avec `create = <module>.MONITORINGS_VISITES`,
  /// la requête du formulaire web. Refus du serveur (401/403) : aucun jeu,
  /// comme sur le web. `null` si le serveur ne répond pas exploitablement
  /// (on retombe alors sur les jeux du module).
  Future<List<int>?> _fetchCreatableDatasetIds(
      Dio dio, String moduleCode, Map<String, dynamic>? headers) async {
    try {
      final response = await dio.post(
        '/meta/datasets',
        data: {'create': '$moduleCode.MONITORINGS_VISITES'},
        options: Options(
          headers: headers,
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      if (response.statusCode == 401 || response.statusCode == 403) {
        return const [];
      }
      if (response.statusCode != 200 || response.data is! List) return null;
      return [
        for (final d in response.data as List)
          if (d is Map && d['id_dataset'] is int) d['id_dataset'] as int,
      ];
    } catch (e) {
      AppLogger().w('Jeux de données ouverts à la saisie indisponibles pour '
          '$moduleCode : $e', tag: 'sync');
      return null;
    }
  }
}
