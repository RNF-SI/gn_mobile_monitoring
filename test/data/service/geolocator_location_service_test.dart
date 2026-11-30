import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gn_mobile_monitoring/data/service/geolocator_location_service.dart';
import 'package:gn_mobile_monitoring/domain/service/location_service.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('chaque autorisation du plugin a son équivalent dans le domaine', () {
    expect(
      {
        for (final permission in LocationPermission.values)
          permission: GeolocatorLocationService.mapPermission(permission),
      },
      {
        LocationPermission.denied: LocationPermissionStatus.denied,
        LocationPermission.deniedForever:
            LocationPermissionStatus.deniedForever,
        LocationPermission.whileInUse: LocationPermissionStatus.whileInUse,
        LocationPermission.always: LocationPermissionStatus.always,
        LocationPermission.unableToDetermine:
            LocationPermissionStatus.unableToDetermine,
      },
    );
  });

  test('la position du plugin devient un résultat du domaine', () {
    final position = Position(
      latitude: 45.2,
      longitude: 5.7,
      timestamp: DateTime(2026),
      accuracy: 12.5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

    final result = GeolocatorLocationService.toResult(position);

    expect(result.position, const LatLng(45.2, 5.7));
    expect(result.accuracy, 12.5);
  });
}
