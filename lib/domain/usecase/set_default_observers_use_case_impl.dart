import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/set_default_observers_use_case.dart';

class SetDefaultObserversUseCaseImpl implements SetDefaultObserversUseCase {
  final ObserversRepository _repository;
  SetDefaultObserversUseCaseImpl(this._repository);

  @override
  Future<void> execute(List<int> ids) => _repository.setDefaultObservers(ids);
}
