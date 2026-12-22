/// Personne d'une liste d'observateurs GeoNature (#230).
class Observer {
  final int idRole;
  final String name;

  const Observer({required this.idRole, required this.name});

  @override
  bool operator ==(Object other) =>
      other is Observer && other.idRole == idRole && other.name == name;

  @override
  int get hashCode => Object.hash(idRole, name);

  @override
  String toString() => 'Observer($idRole, $name)';
}

/// Listes d'observateurs déclarées par la configuration d'un module.
///
/// Une liste est désignée par le chemin d'API qui la sert, comme dans la
/// configuration web : `users/menu/<id>` (champ `api`, ou la liste
/// d'observateurs du module) ou `users/menu_from_code/<code>` (`code_list`).
/// Ce chemin sert aussi de clé dans la base locale.
class ObserverLists {
  static const _objects = [
    'sites_group',
    'site',
    'visit',
    'observation',
    'observation_detail',
  ];

  /// Champ dont la valeur est une ou plusieurs personnes.
  static bool isUserField(Map<String, dynamic> field) =>
      field['type_util'] == 'user' || field['type_widget'] == 'observers';

  /// Liste servant le champ [field], ou `null` s'il n'en déclare pas.
  static String? pathFor(Map<String, dynamic> field, {int? idListObserver}) {
    if (!isUserField(field)) return null;
    final api = field['api'];
    if (api is String && api.contains('users/menu')) {
      var path = api.startsWith('/') ? api.substring(1) : api;
      if (path.contains('__MODULE.ID_LIST_OBSERVER')) {
        if (idListObserver == null) return null;
        path = path.replaceAll('__MODULE.ID_LIST_OBSERVER', '$idListObserver');
      }
      return path;
    }
    final code = field['code_list'];
    if (code is String && code.isNotEmpty) return 'users/menu_from_code/$code';
    return idListObserver != null ? 'users/menu/$idListObserver' : null;
  }

  /// Toutes les listes utilisées par la configuration brute d'un module.
  static Set<String> pathsIn(Map<String, dynamic> configuration) {
    final custom = configuration['custom'];
    final rawId =
        custom is Map ? custom['__MODULE.ID_LIST_OBSERVER'] : null;
    final idList = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    final paths = <String>{};
    for (final name in _objects) {
      final object = configuration[name];
      if (object is! Map) continue;
      final generic = object['generic'] is Map ? object['generic'] as Map : {};
      final specific =
          object['specific'] is Map ? object['specific'] as Map : {};
      for (final key in {...generic.keys, ...specific.keys}) {
        final field = <String, dynamic>{
          if (generic[key] is Map) ...Map<String, dynamic>.from(generic[key]),
          if (specific[key] is Map) ...Map<String, dynamic>.from(specific[key]),
        };
        final path = pathFor(field, idListObserver: idList);
        if (path != null) paths.add(path);
      }
    }
    return paths;
  }
}
