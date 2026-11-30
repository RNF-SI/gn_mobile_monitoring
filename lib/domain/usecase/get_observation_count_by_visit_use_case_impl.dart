import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_count_by_visit_use_case.dart';

class GetObservationCountByVisitUseCaseImpl
    implements GetObservationCountByVisitUseCase {
  final VisitRepository _visitRepository;

  const GetObservationCountByVisitUseCaseImpl(this._visitRepository);

  @override
  Future<Map<int, int>> execute(int moduleId) =>
      _visitRepository.getObservationCountByVisitForModule(moduleId);
}
