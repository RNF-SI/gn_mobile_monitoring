/// Sites d'un module qui ont des visites pas encore téléversées (badge
/// orange de la liste des sites).
abstract class GetSiteIdsWithUnsyncedVisitsUseCase {
  Future<Set<int>> execute(int moduleId);
}
