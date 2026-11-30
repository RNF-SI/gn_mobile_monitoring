/// Nombre d'observations de chaque visite d'un module (clé = idBaseVisit),
/// pour la colonne `nb_observations` du tableau des visites.
abstract class GetObservationCountByVisitUseCase {
  Future<Map<int, int>> execute(int moduleId);
}
