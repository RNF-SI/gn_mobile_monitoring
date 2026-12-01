import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/repository/sites_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_use_case.dart';
import 'package:uuid/uuid.dart';

class CreateSiteGroupUseCaseImpl implements CreateSiteGroupUseCase {
  final SitesRepository _sitesRepository;

  const CreateSiteGroupUseCaseImpl(this._sitesRepository);

  @override
  Future<int> execute(SiteGroup siteGroup) async {
    // Générer un UUID si aucun n'est fourni
    final siteGroupWithUuid = siteGroup.uuidSitesGroup == null
        ? siteGroup.copyWith(uuidSitesGroup: const Uuid().v4())
        : siteGroup;

    // Insérer le groupe en base locale et retourner son ID
    return _sitesRepository.createSiteGroup(siteGroupWithUuid);
  }
}
