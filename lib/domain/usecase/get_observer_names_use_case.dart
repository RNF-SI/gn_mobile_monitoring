/// Noms des personnes déjà choisies, pour l'affichage (#230).
abstract class GetObserverNamesUseCase {
  Future<Map<int, String>> execute(Iterable<int> ids);
}
