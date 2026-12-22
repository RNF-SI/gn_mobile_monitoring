import 'package:dio/dio.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/base_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observers_api.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

class ObserversApiImpl extends BaseApi implements ObserversApi {
  ObserversApiImpl({super.dio});

  @override
  Future<List<Observer>> fetchList(String token, String listPath) async {
    final response = await dio.get(
      '/$listPath',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    if (response.statusCode != 200 || response.data is! List) {
      throw Exception('Liste d\'observateurs $listPath indisponible '
          '(statut ${response.statusCode})');
    }
    return parseObservers(response.data as List);
  }

  /// Lignes `{id_role, nom_complet, nom_role, prenom_role}` de UsersHub.
  static List<Observer> parseObservers(List<dynamic> rows) => [
        for (final row in rows)
          if (row is Map && row['id_role'] is int)
            Observer(
              idRole: row['id_role'] as int,
              name: (row['nom_complet'] as String?)?.trim().isNotEmpty == true
                  ? (row['nom_complet'] as String).trim()
                  : [row['prenom_role'], row['nom_role']]
                      .whereType<String>()
                      .join(' ')
                      .trim(),
            ),
      ];
}
