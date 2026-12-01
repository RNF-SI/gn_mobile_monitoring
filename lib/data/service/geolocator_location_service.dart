import 'package:geolocator/geolocator.dart';
import 'package:gn_mobile_monitoring/domain/model/user_location_result.dart';
import 'package:gn_mobile_monitoring/domain/service/location_service.dart';
import 'package:latlong2/latlong.dart';

/// [LocationService] adossé au plugin `geolocator`.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermissionStatus> checkPermission() async =>
      mapPermission(await Geolocator.checkPermission());

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      mapPermission(await Geolocator.requestPermission());

  @override
  Future<UserLocationResult> getCurrentPosition({
    LocationPrecision precision = LocationPrecision.best,
  }) async {
    final position = await Geolocator.getCurrentPosition(
      // Précision maximale : réglages par défaut du plugin
      locationSettings: precision == LocationPrecision.medium
          ? const LocationSettings(accuracy: LocationAccuracy.medium)
          : null,
    );
    return toResult(position);
  }

  @override
  Stream<UserLocationResult> watchPosition() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 2, // mise à jour tous les 2 m
      ),
    ).map(toResult);
  }

  /// Traduit l'autorisation du plugin dans le vocabulaire du domaine.
  static LocationPermissionStatus mapPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.denied:
        return LocationPermissionStatus.denied;
      case LocationPermission.deniedForever:
        return LocationPermissionStatus.deniedForever;
      case LocationPermission.whileInUse:
        return LocationPermissionStatus.whileInUse;
      case LocationPermission.always:
        return LocationPermissionStatus.always;
      case LocationPermission.unableToDetermine:
        return LocationPermissionStatus.unableToDetermine;
    }
  }

  static UserLocationResult toResult(Position position) => UserLocationResult(
        position: LatLng(position.latitude, position.longitude),
        accuracy: position.accuracy,
      );
}
