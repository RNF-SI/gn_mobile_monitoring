import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_unsynced_module_ids_use_case.dart';

class GetUnsyncedModuleIdsUseCaseImpl implements GetUnsyncedModuleIdsUseCase {
  final VisitRepository _visitRepository;
  final SitesRepository _sitesRepository;

  const GetUnsyncedModuleIdsUseCaseImpl(
      this._visitRepository, this._sitesRepository);

  @override
  Future<Set<int>> execute() async {
    return {
      ...await _visitRepository.getModuleIdsWithUnsyncedVisits(),
      ...await _sitesRepository.getModuleIdsWithUnsyncedSitesOrGroups(),
    };
  }
}
