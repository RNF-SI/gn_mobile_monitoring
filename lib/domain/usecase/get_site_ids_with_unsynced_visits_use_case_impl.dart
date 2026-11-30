import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_ids_with_unsynced_visits_use_case.dart';

class GetSiteIdsWithUnsyncedVisitsUseCaseImpl
    implements GetSiteIdsWithUnsyncedVisitsUseCase {
  final VisitRepository _visitRepository;

  const GetSiteIdsWithUnsyncedVisitsUseCaseImpl(this._visitRepository);

  @override
  Future<Set<int>> execute(int moduleId) =>
      _visitRepository.getSiteIdsWithUnsyncedVisitsForModule(moduleId);
}
