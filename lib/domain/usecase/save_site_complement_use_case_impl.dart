import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_site_complement_use_case.dart';

class SaveSiteComplementUseCaseImpl implements SaveSiteComplementUseCase {
  final SitesRepository _sitesRepository;

  const SaveSiteComplementUseCaseImpl(this._sitesRepository);

  @override
  Future<void> execute(SiteComplement complement) =>
      _sitesRepository.saveSiteComplement(complement);
}
