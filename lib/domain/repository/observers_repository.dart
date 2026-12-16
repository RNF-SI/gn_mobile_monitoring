import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Listes d'observateurs des modules (#230).
abstract class ObserversRepository {
  /// Télécharge les listes [listPaths]. Une liste indisponible garde sa
  /// version locale. Renvoie le nombre de listes mises à jour.
  Future<int> syncLists(String token, Set<String> listPaths);

  Future<List<Observer>> getList(String listPath);

  /// Noms connus des personnes [ids] (affichage).
  Future<Map<int, String>> getNames(Iterable<int> ids);
}
