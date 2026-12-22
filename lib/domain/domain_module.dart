import 'package:gn_mobile_monitoring/domain/usecase/get_observer_list_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_list_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_names_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_names_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_default_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_default_observers_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_known_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_known_observers_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_default_observers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_default_observers_use_case_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/data/data_module.dart';
import 'package:gn_mobile_monitoring/domain/usecase/check_app_update_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/check_app_update_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_app_version_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_app_version_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/install_app_update_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/install_app_update_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/ping_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/ping_server_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_site_groups_to_server_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_visits_to_server_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_unsynced_module_ids_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_unsynced_module_ids_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_ids_with_unsynced_visits_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_ids_with_unsynced_visits_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_group_ids_with_unsynced_visits_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_group_ids_with_unsynced_visits_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_stats_for_module_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_stats_for_module_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_count_by_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_count_by_visit_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_site_complement_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_site_complement_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_api_url_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_token_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_token_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_user_id_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_user_id_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_user_name_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/clear_user_name_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_observation_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_observation_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_visit_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_local_monitoring_database_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_local_monitoring_database_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_observation_detail_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_observation_details_by_observation_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_observation_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_observation_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_visit_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_app_update_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_app_update_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_dismissed_app_version_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_dismissed_app_version_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_dismissed_app_version_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_dismissed_app_version_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_complete_module_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_uninstall_stats_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_permissions_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_permissions_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_uninstall_stats_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/uninstall_module_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/uninstall_module_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/download_module_taxons_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/fetch_modules_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/fetch_modules_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/fetch_site_groups_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/fetch_site_groups_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_api_url_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_complete_module_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_datasets_for_module_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_is_logged_in_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_is_logged_in_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_taxons_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_modules_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_modules_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclature_by_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclature_by_id_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclatures_by_type_code_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclatures_by_type_code_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclatures_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_nomenclatures_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_by_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_by_id_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_detail_by_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_details_by_observation_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observations_by_visit_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observations_by_visit_id_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_groups_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_groups_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_orphan_sites_by_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_orphan_sites_by_module_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_sites_by_site_group_and_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_sites_by_site_group_and_module_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_sites_by_site_group_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_sites_by_site_group_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_suggestion_taxons_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_taxon_by_cd_nom_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_taxons_by_list_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/is_taxon_in_list_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_token_from_local_storage_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_token_from_local_storage_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_id_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_id_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_name_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_name_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_complement_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_complement_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_with_details_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_with_details_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visits_by_site_and_module_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visits_by_site_and_module_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_all_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_all_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_modules_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_modules_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_site_groups_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/incremental_sync_site_groups_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/init_local_monitoring_database_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/init_local_monitoring_database_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/login_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/login_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_observation_detail_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_visit_complement_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_visit_complement_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/search_taxons_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_api_url_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_is_logged_in_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_is_logged_in_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_token_from_local_storage_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_token_from_local_storage_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_user_id_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_user_id_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_user_name_from_local_storage_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_user_name_from_local_storage_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_complete_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_complete_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_sites_to_server_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/sync_sites_to_server_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_last_sync_date_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_observation_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_observation_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_visit_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_group_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_group_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_group_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_group_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_complements_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_complements_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_by_id_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_by_id_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_groups_by_id_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_groups_by_id_usecase_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_with_relations_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_with_relations_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_with_relations_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_with_relations_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/service/map_geometry_service.dart';
import 'package:gn_mobile_monitoring/data/service/map_geometry_service_impl.dart';
import 'package:gn_mobile_monitoring/domain/service/geojson_parser_service.dart';
import 'package:gn_mobile_monitoring/data/service/geojson_parser_service_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_features_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_features_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/find_feature_at_point_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/find_feature_at_point_use_case_impl.dart';

final initLocalMonitoringDataBaseUseCaseProvider =
    Provider<InitLocalMonitoringDataBaseUseCase>((ref) =>
        InitLocalMonitoringDataBaseUseCaseImpl(
            ref.watch(globalDatabaseRepositoryProvider)));

final deleteLocalMonitoringDatabaseUseCaseProvider =
    Provider<DeleteLocalMonitoringDatabaseUseCase>((ref) =>
        DeleteLocalMonitoringDatabaseUseCaseImpl(
            ref.watch(globalDatabaseRepositoryProvider)));

final loginUseCaseProvider = Provider<LoginUseCase>(
    (ref) => LoginUseCaseImpl(ref.watch(authenticationRepositoryProvider)));

final pingServerUseCaseProvider = Provider<PingServerUseCase>((ref) =>
    PingServerUseCaseImpl(ref.watch(serverReachabilityRepositoryProvider)));

final getIsLoggedInFromLocalStorageUseCaseProvider =
    Provider<GetIsLoggedInFromLocalStorageUseCase>((ref) =>
        GetIsLoggedInFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final setIsLoggedInFromLocalStorageUseCaseProvider =
    Provider<SetIsLoggedInFromLocalStorageUseCase>((ref) =>
        SetIsLoggedInFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final getUserIdFromLocalStorageUseCaseProvider =
    Provider<GetUserIdFromLocalStorageUseCase>((ref) =>
        GetUserIdFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final setUserIdFromLocalStorageUseCaseProvider =
    Provider<SetUserIdFromLocalStorageUseCase>((ref) =>
        SetUserIdFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final getUserNameFromLocalStorageUseCaseProvider =
    Provider<GetUserNameFromLocalStorageUseCase>((ref) =>
        GetUserNameFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final setUserNameFromLocalStorageUseCaseProvider =
    Provider<SetUserNameFromLocalStorageUseCase>((ref) =>
        SetUserNameFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final getModulesUseCaseProvider = Provider<GetModulesUseCase>(
    (ref) => GetModulesUseCaseImpl(ref.watch(modulesRepositoryProvider)));

final setTokenFromLocalStorageUseCaseProvider =
    Provider<SetTokenFromLocalStorageUseCase>((ref) =>
        SetTokenFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final getTokenFromLocalStorageUseCaseProvider =
    Provider<GetTokenFromLocalStorageUseCase>((ref) =>
        GetTokenFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final clearUserIdFromLocalStorageUseCaseProvider =
    Provider<ClearUserIdFromLocalStorageUseCase>((ref) =>
        ClearUserIdFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final clearUserNameFromLocalStorageUseCaseProvider =
    Provider<ClearUserNameFromLocalStorageUseCase>((ref) =>
        ClearUserNameFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final clearTokenFromLocalStorageUseCaseProvider =
    Provider<ClearTokenFromLocalStorageUseCase>((ref) =>
        ClearTokenFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final getApiUrlFromLocalStorageUseCaseProvider =
    Provider<GetApiUrlFromLocalStorageUseCase>((ref) =>
        GetApiUrlFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final setApiUrlFromLocalStorageUseCaseProvider =
    Provider<SetApiUrlFromLocalStorageUseCase>((ref) =>
        SetApiUrlFromLocalStorageUseCaseImpl(ref.watch(localStorageProvider)));

final clearApiUrlFromLocalStorageUseCaseProvider =
    Provider<ClearApiUrlFromLocalStorageUseCase>((ref) =>
        ClearApiUrlFromLocalStorageUseCaseImpl(
            ref.watch(localStorageProvider)));

final checkAppUpdateUseCaseProvider = Provider<CheckAppUpdateUseCase>(
    (ref) => CheckAppUpdateUseCaseImpl(
          ref.watch(appUpdateRepositoryProvider),
          ref.watch(appInfoServiceProvider),
        ));

final getAppVersionUseCaseProvider = Provider<GetAppVersionUseCase>(
    (ref) => GetAppVersionUseCaseImpl(ref.watch(appInfoServiceProvider)));

final downloadAppUpdateUseCaseProvider = Provider<DownloadAppUpdateUseCase>(
    (ref) =>
        DownloadAppUpdateUseCaseImpl(ref.watch(appUpdateRepositoryProvider)));

final installAppUpdateUseCaseProvider = Provider<InstallAppUpdateUseCase>(
    (ref) =>
        InstallAppUpdateUseCaseImpl(ref.watch(appUpdateRepositoryProvider)));

final getDismissedAppVersionUseCaseProvider =
    Provider<GetDismissedAppVersionUseCase>((ref) =>
        GetDismissedAppVersionUseCaseImpl(ref.watch(localStorageProvider)));

final setDismissedAppVersionUseCaseProvider =
    Provider<SetDismissedAppVersionUseCase>((ref) =>
        SetDismissedAppVersionUseCaseImpl(ref.watch(localStorageProvider)));

final downloadCompleteModuleUseCaseProvider =
    Provider<DownloadCompleteModuleUseCase>(
        (ref) => DownloadCompleteModuleUseCaseImpl(
              ref.watch(modulesRepositoryProvider),
            ));

final uninstallModuleUseCaseProvider = Provider<UninstallModuleUseCase>(
    (ref) => UninstallModuleUseCaseImpl(ref.watch(modulesRepositoryProvider)));

final getModuleUninstallStatsUseCaseProvider =
    Provider<GetModuleUninstallStatsUseCase>((ref) =>
        GetModuleUninstallStatsUseCaseImpl(
            ref.watch(modulesRepositoryProvider)));

final getObserverListUseCaseProvider = Provider<GetObserverListUseCase>(
    (ref) => GetObserverListUseCaseImpl(ref.watch(observersRepositoryProvider)));

final getObserverNamesUseCaseProvider = Provider<GetObserverNamesUseCase>(
    (ref) =>
        GetObserverNamesUseCaseImpl(ref.watch(observersRepositoryProvider)));

final getKnownObserversUseCaseProvider = Provider<GetKnownObserversUseCase>(
    (ref) =>
        GetKnownObserversUseCaseImpl(ref.watch(observersRepositoryProvider)));

final getDefaultObserversUseCaseProvider =
    Provider<GetDefaultObserversUseCase>((ref) =>
        GetDefaultObserversUseCaseImpl(ref.watch(observersRepositoryProvider)));

final setDefaultObserversUseCaseProvider =
    Provider<SetDefaultObserversUseCase>((ref) =>
        SetDefaultObserversUseCaseImpl(ref.watch(observersRepositoryProvider)));

final getModulePermissionsUseCaseProvider =
    Provider<GetModulePermissionsUseCase>((ref) =>
        GetModulePermissionsUseCaseImpl(ref.watch(modulesRepositoryProvider)));

final getSiteGroupsUseCaseProvider = Provider<GetSiteGroupsUseCase>(
    (ref) => GetSiteGroupsUseCaseImpl(ref.watch(sitesRepositoryProvider)));

final fetchModulesUseCaseProvider = Provider<FetchModulesUseCase>(
  (ref) => FetchModulesUseCaseImpl(
    ref.watch(modulesRepositoryProvider),
  ),
);

final fetchSiteGroupsUseCaseProvider = Provider<FetchSiteGroupsUseCase>(
  (ref) => FetchSiteGroupsUseCaseImpl(
    ref.watch(sitesRepositoryProvider),
  ),
);

final incrementalSyncModulesUseCaseProvider =
    Provider<IncrementalSyncModulesUseCase>(
  (ref) => IncrementalSyncModulesUseCaseImpl(
    ref.watch(modulesRepositoryProvider),
  ),
);

final incrementalSyncSiteGroupsUseCaseProvider =
    Provider<IncrementalSyncSiteGroupsUseCase>(
  (ref) => IncrementalSyncSiteGroupsUseCaseImpl(
    ref.watch(sitesRepositoryProvider),
  ),
);

final incrementalSyncAllUseCaseProvider = Provider<IncrementalSyncAllUseCase>(
  (ref) => IncrementalSyncAllUseCaseImpl(
    ref.watch(syncRepositoryProvider),
  ),
);

final getLastSyncDateUseCaseProvider = Provider<GetLastSyncDateUseCase>(
  (ref) => GetLastSyncDateUseCaseImpl(
    ref.watch(syncRepositoryProvider),
  ),
);

final updateLastSyncDateUseCaseProvider = Provider<UpdateLastSyncDateUseCase>(
  (ref) => UpdateLastSyncDateUseCaseImpl(
    ref.watch(syncRepositoryProvider),
  ),
);

final getVisitWithDetailsUseCaseProvider = Provider<GetVisitWithDetailsUseCase>(
  (ref) => GetVisitWithDetailsUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final createVisitUseCaseProvider = Provider<CreateVisitUseCase>(
  (ref) => CreateVisitUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final updateVisitUseCaseProvider = Provider<UpdateVisitUseCase>(
  (ref) => UpdateVisitUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final deleteVisitUseCaseProvider = Provider<DeleteVisitUseCase>(
  (ref) => DeleteVisitUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final getVisitComplementUseCaseProvider = Provider<GetVisitComplementUseCase>(
  (ref) => GetVisitComplementUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final saveVisitComplementUseCaseProvider = Provider<SaveVisitComplementUseCase>(
  (ref) => SaveVisitComplementUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

// Observations use cases
final getObservationsByVisitIdUseCaseProvider =
    Provider<GetObservationsByVisitIdUseCase>(
  (ref) => GetObservationsByVisitIdUseCaseImpl(
      ref.watch(observationsRepositoryProvider)),
);

final createObservationUseCaseProvider = Provider<CreateObservationUseCase>(
  (ref) =>
      CreateObservationUseCaseImpl(ref.watch(observationsRepositoryProvider)),
);

final updateObservationUseCaseProvider = Provider<UpdateObservationUseCase>(
  (ref) =>
      UpdateObservationUseCaseImpl(ref.watch(observationsRepositoryProvider)),
);

final deleteObservationUseCaseProvider = Provider<DeleteObservationUseCase>(
  (ref) =>
      DeleteObservationUseCaseImpl(ref.watch(observationsRepositoryProvider)),
);

// Sites use cases
final createSiteUseCaseProvider = Provider<CreateSiteUseCase>(
  (ref) => CreateSiteUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

final updateSiteUseCaseProvider = Provider<UpdateSiteUseCase>(
  (ref) => UpdateSiteUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

final deleteSiteUseCaseProvider = Provider<DeleteSiteUseCase>(
  (ref) => DeleteSiteUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

// Sites Group use cases
final createSiteGroupUseCaseProvider = Provider<CreateSiteGroupUseCase>(
  (ref) => CreateSiteGroupUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

final updateSiteGroupUseCaseProvider = Provider<UpdateSiteGroupUseCase>(
  (ref) => UpdateSiteGroupUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

final deleteSiteGroupUseCaseProvider = Provider<DeleteSiteGroupUseCase>(
  (ref) => DeleteSiteGroupUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);


// ObservationDetail Providers
final getObservationDetailsByObservationIdUseCaseProvider =
    Provider<GetObservationDetailsByObservationIdUseCase>(
  (ref) => GetObservationDetailsByObservationIdUseCaseImpl(
      ref.watch(observationDetailsRepositoryImplProvider)),
);

final getObservationDetailByIdUseCaseProvider =
    Provider<GetObservationDetailByIdUseCase>(
  (ref) => GetObservationDetailByIdUseCaseImpl(
      ref.watch(observationDetailsRepositoryImplProvider)),
);

final saveObservationDetailUseCaseProvider =
    Provider<SaveObservationDetailUseCase>(
  (ref) => SaveObservationDetailUseCaseImpl(
      ref.watch(observationDetailsRepositoryImplProvider)),
);

final deleteObservationDetailUseCaseProvider =
    Provider<DeleteObservationDetailUseCase>(
  (ref) => DeleteObservationDetailUseCaseImpl(
      ref.watch(observationDetailsRepositoryImplProvider)),
);

final deleteObservationDetailsByObservationIdUseCaseProvider =
    Provider<DeleteObservationDetailsByObservationIdUseCase>(
  (ref) => DeleteObservationDetailsByObservationIdUseCaseImpl(
      ref.watch(observationDetailsRepositoryImplProvider)),
);

// UseCase pour récupérer un module complet depuis la base locale
final getCompleteModuleUseCaseProvider = Provider<GetCompleteModuleUseCase>(
  (ref) => GetCompleteModuleUseCaseImpl(ref.watch(modulesRepositoryProvider)),
);

// UseCase pour récupérer toutes les nomenclatures
final getNomenclaturesUseCaseProvider = Provider<GetNomenclaturesUseCase>(
  (ref) => GetNomenclaturesUseCaseImpl(ref.watch(modulesRepositoryProvider)),
);

// UseCase pour récupérer une nomenclature par son ID
final getNomenclatureByIdUseCaseProvider = Provider<GetNomenclatureByIdUseCase>(
  (ref) => GetNomenclatureByIdUseCaseImpl(
      ref.watch(getNomenclaturesUseCaseProvider)),
);

// UseCase pour récupérer les sites associés à un groupe de sites
final getSitesBySiteGroupUseCaseProvider = Provider<GetSitesBySiteGroupUseCase>(
  (ref) => GetSitesBySiteGroupUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

// UseCase pour récupérer les sites d'un groupe filtrés par module
final getSitesBySiteGroupAndModuleUseCaseProvider =
    Provider<GetSitesBySiteGroupAndModuleUseCase>(
  (ref) => GetSitesBySiteGroupAndModuleUseCaseImpl(
      ref.watch(sitesRepositoryProvider)),
);

// UseCase pour récupérer les sites orphelins (sans groupe) d'un module (#157)
final getOrphanSitesByModuleUseCaseProvider =
    Provider<GetOrphanSitesByModuleUseCase>(
  (ref) =>
      GetOrphanSitesByModuleUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

final getVisitsBySiteAndModuleUseCaseProvider =
    Provider<GetVisitsBySiteAndModuleUseCase>(
  (ref) =>
      GetVisitsBySiteAndModuleUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final getObservationByIdUseCaseProvider = Provider<GetObservationByIdUseCase>(
  (ref) =>
      GetObservationByIdUseCaseImpl(ref.watch(observationsRepositoryProvider)),
);

// Provider pour le cas d'utilisation des nomenclatures par type
final getNomenclaturesByTypeCodeUseCaseProvider =
    Provider<GetNomenclaturesByTypeCodeUseCase>(
  (ref) => GetNomenclaturesByTypeCodeUseCaseImpl(
      ref.watch(modulesRepositoryProvider)),
);

final downloadModuleTaxonsUseCaseProvider =
    Provider<DownloadModuleTaxonsUseCase>(
  (ref) => DownloadModuleTaxonsUseCaseImpl(ref.watch(taxonRepositoryProvider)),
);

final getModuleTaxonsUseCaseProvider = Provider<GetModuleTaxonsUseCase>(
  (ref) => GetModuleTaxonsUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

final getTaxonsByListIdUseCaseProvider = Provider<GetTaxonsByListIdUseCase>(
  (ref) => GetTaxonsByListIdUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

final getTaxonByCdNomUseCaseProvider = Provider<GetTaxonByCdNomUseCase>(
  (ref) => GetTaxonByCdNomUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

final searchTaxonsUseCaseProvider = Provider<SearchTaxonsUseCase>(
  (ref) => SearchTaxonsUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

final isTaxonInListUseCaseProvider = Provider<IsTaxonInListUseCase>(
  (ref) => IsTaxonInListUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

final getSuggestionTaxonsUseCaseProvider =
    Provider<GetSuggestionTaxonsUseCase>(
  (ref) => GetSuggestionTaxonsUseCaseImpl(
    ref.watch(taxonRepositoryProvider),
  ),
);

// Provider pour le cas d'utilisation des datasets
final getDatasetsForModuleUseCaseProvider =
    Provider<GetDatasetsForModuleUseCase>(
  (ref) => GetDatasetsForModuleUseCaseImpl(
    ref.watch(modulesRepositoryProvider),
  ),
);

// Téléversement (appareil vers serveur), dans l'ordre : groupes de sites,
// sites, puis visites avec leurs observations
final syncSiteGroupsToServerUseCaseProvider =
    Provider<SyncSiteGroupsToServerUseCase>(
  (ref) => SyncSiteGroupsToServerUseCaseImpl(
    ref.watch(upstreamSyncRepositoryProvider),
  ),
);

final syncSitesToServerUseCaseProvider = Provider<SyncSitesToServerUseCase>(
  (ref) => SyncSitesToServerUseCaseImpl(
    ref.watch(upstreamSyncRepositoryProvider),
  ),
);

final syncVisitsToServerUseCaseProvider = Provider<SyncVisitsToServerUseCase>(
  (ref) => SyncVisitsToServerUseCaseImpl(
    ref.watch(upstreamSyncRepositoryProvider),
  ),
);

final syncCompleteUseCaseProvider = Provider<SyncCompleteUseCase>(
  (ref) => SyncCompleteUseCaseImpl(
    ref.watch(syncRepositoryProvider),
    ref.watch(getModulesUseCaseProvider),
    ref.watch(syncSitesToServerUseCaseProvider),
  ),
);

// Provider pour le service de géométrie de carte
final mapGeometryServiceProvider = Provider<MapGeometryService>(
  (ref) => const MapGeometryServiceImpl(),
);

// Provider pour récupérer les compléments de sites
final getSiteComplementsUseCaseProvider = Provider<GetSiteComplementsUseCase>(
  (ref) => GetSiteComplementsUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

// Provider pour récupérer un site par son ID
final getSiteByIdUseCaseProvider = Provider<GetSiteByIdUseCase>(
  (ref) => GetSiteByIdUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

// Provider pour récupérer un groupe de sites par son ID
final getSiteGroupByIdUseCaseProvider = Provider<GetSiteGroupsByIdUseCase>(
  (ref) => GetSiteGroupsByIdUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);

// Provider pour créer un site avec ses relations (module et complément)
final createSiteWithRelationsUseCaseProvider = Provider<CreateSiteWithRelationsUseCase>(
  (ref) => CreateSiteWithRelationsUseCaseImpl(
    ref.watch(createSiteUseCaseProvider),
    ref.watch(sitesRepositoryProvider),
  ),
);

// Provider pour créer un groupe de sites avec ses relations (module)
final createSiteGroupWithRelationsUseCaseProvider = Provider<CreateSiteGroupWithRelationsUseCase>(
  (ref) => CreateSiteGroupWithRelationsUseCaseImpl(
    ref.watch(createSiteGroupUseCaseProvider),
    ref.watch(sitesRepositoryProvider),
  ),
);

// ============================================================================
// Providers pour la carte (Map)
// ============================================================================

// Provider pour le service de parsing GeoJSON
final geoJsonParserServiceProvider = Provider<GeoJsonParserService>(
  (ref) => const GeoJsonParserServiceImpl(),
);

// Provider pour charger les features de la carte
final loadMapFeaturesUseCaseProvider = Provider<LoadMapFeaturesUseCase>(
  (ref) => LoadMapFeaturesUseCaseImpl(ref.watch(geoJsonParserServiceProvider)),
);

// Provider pour charger les couches de tuiles
final loadMapTileLayersUseCaseProvider = Provider<LoadMapTileLayersUseCase>(
  (ref) => LoadMapTileLayersUseCaseImpl(ref.watch(mapLayersRepositoryProvider)),
);

// Provider pour récupérer la position utilisateur
final getUserLocationUseCaseProvider = Provider<GetUserLocationUseCase>(
  (ref) => GetUserLocationUseCaseImpl(ref.watch(locationServiceProvider)),
);

// Provider pour trouver une feature à un point donné
final findFeatureAtPointUseCaseProvider = Provider<FindFeatureAtPointUseCase>(
  (ref) => FindFeatureAtPointUseCaseImpl(ref.watch(mapGeometryServiceProvider)),
);

// ============================================================================
// Saisies non téléversées et statistiques locales (badges, colonnes des listes)
// ============================================================================

final getUnsyncedModuleIdsUseCaseProvider =
    Provider<GetUnsyncedModuleIdsUseCase>(
  (ref) => GetUnsyncedModuleIdsUseCaseImpl(
    ref.watch(visitRepositoryProvider),
    ref.watch(sitesRepositoryProvider),
  ),
);

final getSiteIdsWithUnsyncedVisitsUseCaseProvider =
    Provider<GetSiteIdsWithUnsyncedVisitsUseCase>(
  (ref) =>
      GetSiteIdsWithUnsyncedVisitsUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final getSiteGroupIdsWithUnsyncedVisitsUseCaseProvider =
    Provider<GetSiteGroupIdsWithUnsyncedVisitsUseCase>(
  (ref) => GetSiteGroupIdsWithUnsyncedVisitsUseCaseImpl(
      ref.watch(visitRepositoryProvider)),
);

final getVisitStatsForModuleUseCaseProvider =
    Provider<GetVisitStatsForModuleUseCase>(
  (ref) =>
      GetVisitStatsForModuleUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

final getObservationCountByVisitUseCaseProvider =
    Provider<GetObservationCountByVisitUseCase>(
  (ref) =>
      GetObservationCountByVisitUseCaseImpl(ref.watch(visitRepositoryProvider)),
);

// Complément d'un site (champs propres au protocole)
final saveSiteComplementUseCaseProvider = Provider<SaveSiteComplementUseCase>(
  (ref) => SaveSiteComplementUseCaseImpl(ref.watch(sitesRepositoryProvider)),
);
