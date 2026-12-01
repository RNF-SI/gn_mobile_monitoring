/// Groupes de sites d'un module dont au moins un site a une visite pas
/// encore téléversée (badge orange sans déplier le groupe).
abstract class GetSiteGroupIdsWithUnsyncedVisitsUseCase {
  Future<Set<int>> execute(int moduleId);
}
