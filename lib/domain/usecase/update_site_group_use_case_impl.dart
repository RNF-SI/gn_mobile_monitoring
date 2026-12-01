import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_group_use_case.dart';

class UpdateSiteGroupUseCaseImpl implements UpdateSiteGroupUseCase {
  final SitesRepository _sitesRepository;

  const UpdateSiteGroupUseCaseImpl(this._sitesRepository);

  @override
  Future<bool> execute(SiteGroup siteGroup) async {
    try {
      await _sitesRepository.updateSiteGroup(siteGroup);
      return true;
    } catch (e) {
      return false;
    }
  }
}
