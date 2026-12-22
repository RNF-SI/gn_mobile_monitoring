import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Personnes proposées par un champ observateur (#230).
abstract class GetObserverListUseCase {
  Future<List<Observer>> execute(String listPath);
}
