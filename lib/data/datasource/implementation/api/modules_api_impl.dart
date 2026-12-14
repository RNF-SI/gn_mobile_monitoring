import 'package:dio/dio.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/base_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/modules_api.dart';
import 'package:gn_mobile_monitoring/data/entity/module_complement_entity.dart';
import 'package:gn_mobile_monitoring/data/entity/module_entity.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';

class ModulesApiImpl extends BaseApi implements ModulesApi {
  ModulesApiImpl({super.dio});

  /// Checks if a module has sufficient CRUVED permissions
  /// Returns true if any of the CRUVED values is greater than 0
  bool _hasModulePermissions(Map<String, dynamic> cruved) {
    // Check if any of the CRUVED values is greater than 0
    return cruved.values.any((value) => value is num && value > 0);
  }

  @override
  Future<(List<ModuleEntity>, List<ModuleComplementEntity>)> getModules(
      String token) async {
    try {
      final response = await dio.get(
        '/monitorings/modules',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        
        List<dynamic> modulesList;
        
        // Gérer différents formats de réponse API
        if (data is List) {
          // Si la réponse est directement une liste
          modulesList = data;
        } else if (data is Map<String, dynamic>) {
          // Si la réponse est un objet, chercher la liste dans différentes clés possibles
          if (data.containsKey('modules')) {
            modulesList = data['modules'] as List<dynamic>;
          } else if (data.containsKey('data')) {
            modulesList = data['data'] as List<dynamic>;
          } else if (data.containsKey('results')) {
            modulesList = data['results'] as List<dynamic>;
          } else {
            // Si aucune clé connue, essayer de traiter l'objet comme un module unique
            modulesList = [data];
          }
        } else {
          throw Exception('Unexpected response format: ${data.runtimeType}');
        }
        
        final modules = <ModuleEntity>[];
        final moduleComplements = <ModuleComplementEntity>[];

        for (var item in modulesList) {
          final json = item as Map<String, dynamic>;

          // Check CRUVED permissions
          final cruved = json['cruved'] as Map<String, dynamic>?;
          if (!_hasModulePermissions(cruved ?? {})) {
            continue; // Skip this module if no permissions
          }

          // Extract module data
          final moduleJson = {
              'id_module': json['id_module'],
              'module_code': json['module_code'],
              'module_label': json['module_label'],
              'module_picto': json['module_picto'],
              'module_desc': json['module_desc'],
              'module_group': json['module_group'],
              'module_path': json['module_path'],
              'module_external_url': json['module_external_url'],
              'module_target': json['module_target'],
              'module_comment': json['module_comment'],
              'active_frontend': json['active_frontend'],
              'active_backend': json['active_backend'],
              'module_doc_url': json['module_doc_url'],
              'module_order': json['module_order'],
              'ng_module': json['ng_module'],
              'meta_create_date': json['meta_create_date'],
              'meta_update_date': json['meta_update_date'],
              'cruved': json['cruved'],
            };
            modules.add(ModuleEntity.fromJson(moduleJson));

            // Extract module complement data
            final complementJson = {
              'id_module': json['id_module'],
              'uuid_module_complement': json['uuid_module_complement'],
              'id_list_observer': json['id_list_observer'],
              'id_list_taxonomy': json['id_list_taxonomy'],
              'b_synthese': json['b_synthese'],
              'taxonomy_display_field_name':
                  json['taxonomy_display_field_name'],
              'b_draw_sites_group': json['b_draw_sites_group'],
              'data': json['data'],
              'configuration': json['configuration'],
            };
            moduleComplements
                .add(ModuleComplementEntity.fromJson(complementJson));
          }

        return (modules, moduleComplements);
      } else {
        throw Exception(
            'Failed to load modules with status code: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Error fetching modules: $e');
    }
  }

  @override
  Future<Map<int, Map<PermissionObject, PermissionScopes>>>
      getModulePermissions(String token) async {
    final response = await dio.get(
      '/gn_commons/modules',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    if (response.statusCode != 200 || response.data is! List) {
      throw Exception(
          'Droits des modules indisponibles (statut ${response.statusCode})');
    }
    return parseModulePermissions(response.data as List);
  }

  /// Comme le web (`PermissionService.setModulePermissions`) : portées de
  /// l'objet de permission, à défaut celles du module.
  static Map<int, Map<PermissionObject, PermissionScopes>>
      parseModulePermissions(List<dynamic> modules) {
    int scope(Map? cruved, String action) {
      final v = cruved?[action];
      return v is num ? v.toInt() : (v == true ? 3 : 0);
    }

    PermissionScopes scopes(Map? cruved) => PermissionScopes(
          create: scope(cruved, 'C'),
          read: scope(cruved, 'R'),
          update: scope(cruved, 'U'),
          delete: scope(cruved, 'D'),
        );

    final out = <int, Map<PermissionObject, PermissionScopes>>{};
    for (final m in modules) {
      if (m is! Map || m['id_module'] is! int) continue;
      final objects = <String, Map>{
        for (final o in (m['objects'] as List? ?? const []))
          if (o is Map && o['code_object'] is String && o['cruved'] is Map)
            o['code_object'] as String: o['cruved'] as Map,
      };
      out[m['id_module'] as int] = {
        for (final object in PermissionObject.values)
          object: scopes(objects[object.code] ?? m['cruved'] as Map?),
      };
    }
    return out;
  }
}
