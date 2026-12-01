import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_use_case.dart';
import 'package:uuid/uuid.dart';

class CreateSiteUseCaseImpl implements CreateSiteUseCase {
  final SitesRepository _sitesRepository;

  const CreateSiteUseCaseImpl(this._sitesRepository);

  @override
  Future<int> execute(BaseSite site) async {
    // Générer un UUID si aucun n'est fourni
    final siteWithUuid = site.uuidBaseSite == null
        ? site.copyWith(uuidBaseSite: const Uuid().v4())
        : site;

    // Insérer le site en base locale et retourner son ID
    return _sitesRepository.createSite(siteWithUuid);
  }
}
