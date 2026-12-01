/// Modules qui ont des saisies locales à téléverser : visites, ou sites et
/// groupes de sites créés sur l'appareil et pas encore envoyés (#204).
abstract class GetUnsyncedModuleIdsUseCase {
  Future<Set<int>> execute();
}
