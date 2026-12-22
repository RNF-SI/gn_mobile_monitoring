/// Enregistre les observateurs par défaut des nouvelles saisies.
abstract class SetDefaultObserversUseCase {
  Future<void> execute(List<int> ids);
}
