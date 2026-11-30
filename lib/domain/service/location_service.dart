import 'package:gn_mobile_monitoring/domain/model/user_location_result.dart';

/// Autorisation de localisation accordée à l'application.
enum LocationPermissionStatus {
  denied,
  deniedForever,
  whileInUse,
  always,
  unableToDetermine,
}

/// Précision demandée pour une position ponctuelle.
enum LocationPrecision {
  /// Une centaine de mètres : suffit pour trier une liste par distance, et
  /// répond plus vite.
  medium,

  /// Précision maximale du capteur : placer un site, suivre sa position.
  best,
}

/// Accès au GPS de l'appareil. Les règles (demander l'autorisation, renoncer
/// si elle est refusée) sont dans `GetUserLocationUseCase` ; l'implémentation
/// se contente de parler au capteur.
abstract class LocationService {
  /// Le service de localisation du téléphone est-il activé ?
  Future<bool> isServiceEnabled();

  /// Autorisation actuelle, sans rien demander à l'utilisateur.
  Future<LocationPermissionStatus> checkPermission();

  /// Demande l'autorisation à l'utilisateur et renvoie sa réponse.
  Future<LocationPermissionStatus> requestPermission();

  /// Position actuelle. Lève une exception si le capteur échoue.
  Future<UserLocationResult> getCurrentPosition({
    LocationPrecision precision = LocationPrecision.best,
  });

  /// Positions successives, pour le suivi en temps réel.
  Stream<UserLocationResult> watchPosition();
}
