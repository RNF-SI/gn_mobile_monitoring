import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_known_observers_use_case.dart';

class GetKnownObserversUseCaseImpl implements GetKnownObserversUseCase {
  final ObserversRepository _repository;
  GetKnownObserversUseCaseImpl(this._repository);

  @override
  Future<List<Observer>> execute() => _repository.getAll();
}
