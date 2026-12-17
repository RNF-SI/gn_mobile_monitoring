import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:gn_mobile_monitoring/domain/repository/observers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observer_list_use_case.dart';

class GetObserverListUseCaseImpl implements GetObserverListUseCase {
  final ObserversRepository _repository;
  GetObserverListUseCaseImpl(this._repository);

  @override
  Future<List<Observer>> execute(String listPath) =>
      _repository.getList(listPath);
}
