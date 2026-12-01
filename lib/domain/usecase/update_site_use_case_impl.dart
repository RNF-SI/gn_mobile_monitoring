import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_site_use_case.dart';

class UpdateSiteUseCaseImpl implements UpdateSiteUseCase {
  final SitesRepository _sitesRepository;

  const UpdateSiteUseCaseImpl(this._sitesRepository);

  @override
  Future<bool> execute(BaseSite site) async {
    try {
      await _sitesRepository.updateSite(site);
      return true;
    } catch (e) {
      return false;
    }
  }
}
