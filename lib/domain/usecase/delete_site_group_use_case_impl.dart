import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_group_use_case.dart';

class DeleteSiteGroupUseCaseImpl implements DeleteSiteGroupUseCase {
  final SitesRepository _sitesRepository;

  const DeleteSiteGroupUseCaseImpl(this._sitesRepository);

  @override
  Future<bool> execute(int siteGroupId) async {
    try {
      await _sitesRepository.deleteSiteGroup(siteGroupId);
      return true;
    } catch (e) {
      return false;
    }
  }
}
