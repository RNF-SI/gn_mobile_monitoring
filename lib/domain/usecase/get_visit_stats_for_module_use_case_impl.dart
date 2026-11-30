import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_stats_for_module_use_case.dart';

class GetVisitStatsForModuleUseCaseImpl
    implements GetVisitStatsForModuleUseCase {
  final VisitRepository _visitRepository;

  const GetVisitStatsForModuleUseCaseImpl(this._visitRepository);

  @override
  Future<Map<int, SiteVisitStats>> execute(int moduleId) =>
      _visitRepository.getVisitStatsForModule(moduleId);
}
