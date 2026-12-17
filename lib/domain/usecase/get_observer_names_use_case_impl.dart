import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_names_use_case.dart';

class GetObserverNamesUseCaseImpl implements GetObserverNamesUseCase {
  final ObserversRepository _repository;
  GetObserverNamesUseCaseImpl(this._repository);

  @override
  Future<Map<int, String>> execute(Iterable<int> ids) =>
      _repository.getNames(ids);
}
