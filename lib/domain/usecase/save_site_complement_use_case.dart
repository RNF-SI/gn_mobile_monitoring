import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';

/// Enregistre (crée ou remplace) le complément d'un site : champs propres
/// au protocole et groupe de rattachement.
abstract class SaveSiteComplementUseCase {
  Future<void> execute(SiteComplement complement);
}
