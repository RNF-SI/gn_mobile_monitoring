import 'package:gn_mobile_monitoring/domain/service/location_service.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case.dart';

/// Implémentation du use case pour la localisation utilisateur.
class GetUserLocationUseCaseImpl implements GetUserLocationUseCase {
  final LocationService _locationService;

  const GetUserLocationUseCaseImpl(this._locationService);

  @override
  Future<UserLocationResult?> execute({
    LocationPrecision precision = LocationPrecision.best,
  }) async {
    try {
      // GPS désactivé : pas de position
      if (!await _locationService.isServiceEnabled()) {
        return null;
      }

      // Demander l'autorisation si elle n'a pas encore été donnée
      var permission = await _locationService.checkPermission();
      if (permission == LocationPermissionStatus.denied) {
        permission = await _locationService.requestPermission();
        if (permission == LocationPermissionStatus.denied) {
          return null;
        }
      }

      // Refus définitif : inutile de redemander
      if (permission == LocationPermissionStatus.deniedForever) {
        return null;
      }

      return await _locationService.getCurrentPosition(precision: precision);
    } catch (_) {
      // Capteur indisponible : la position reste inconnue
      return null;
    }
  }

  @override
  Stream<UserLocationResult> watchPosition() =>
      _locationService.watchPosition();

  @override
  Future<bool> isLocationAvailable() async {
    try {
      if (!await _locationService.isServiceEnabled()) return false;

      final permission = await _locationService.checkPermission();
      return permission == LocationPermissionStatus.always ||
          permission == LocationPermissionStatus.whileInUse;
    } catch (_) {
      return false;
    }
  }
}
