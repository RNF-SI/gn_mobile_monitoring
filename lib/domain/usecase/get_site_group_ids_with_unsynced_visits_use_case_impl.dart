import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_group_ids_with_unsynced_visits_use_case.dart';

class GetSiteGroupIdsWithUnsyncedVisitsUseCaseImpl
    implements GetSiteGroupIdsWithUnsyncedVisitsUseCase {
  final VisitRepository _visitRepository;

  const GetSiteGroupIdsWithUnsyncedVisitsUseCaseImpl(this._visitRepository);

  @override
  Future<Set<int>> execute(int moduleId) =>
      _visitRepository.getSiteGroupIdsWithUnsyncedVisitsForModule(moduleId);
}
