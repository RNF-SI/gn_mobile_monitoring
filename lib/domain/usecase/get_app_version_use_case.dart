/// Version de l'application installée (ex. « 1.2.0 »), pour l'affichage.
abstract class GetAppVersionUseCase {
  /// Retourne null si la version est indisponible.
  Future<String?> execute();
}
