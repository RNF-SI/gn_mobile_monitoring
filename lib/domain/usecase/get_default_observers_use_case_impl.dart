import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_default_observers_use_case.dart';

class GetDefaultObserversUseCaseImpl implements GetDefaultObserversUseCase {
  final ObserversRepository _repository;
  GetDefaultObserversUseCaseImpl(this._repository);

  @override
  Future<List<int>> execute() => _repository.getDefaultObservers();
}
