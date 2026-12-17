import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Toutes les personnes des listes d'observateurs téléchargées.
abstract class GetKnownObserversUseCase {
  Future<List<Observer>> execute();
}
