import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_use_case.dart';

class DeleteSiteUseCaseImpl implements DeleteSiteUseCase {
  final SitesRepository _sitesRepository;

  const DeleteSiteUseCaseImpl(this._sitesRepository);

  @override
  Future<bool> execute(int siteId) async {
    try {
      await _sitesRepository.deleteSite(siteId);
      return true;
    } catch (e) {
      return false;
    }
  }
}
