import 'package:gn_mobile_monitoring/domain/model/user_location_result.dart';
import 'package:gn_mobile_monitoring/domain/service/location_service.dart';

export 'package:gn_mobile_monitoring/domain/model/user_location_result.dart';
export 'package:gn_mobile_monitoring/domain/service/location_service.dart'
    show LocationPrecision;

/// Use case pour récupérer la position GPS de l'utilisateur.
abstract class GetUserLocationUseCase {
  /// Récupère la position actuelle de l'utilisateur, en demandant
  /// l'autorisation si elle n'a pas encore été accordée.
  /// Retourne null si le GPS est désactivé, si les permissions sont refusées
  /// ou si le capteur échoue.
  Future<UserLocationResult?> execute({
    LocationPrecision precision = LocationPrecision.best,
  });

  /// Retourne un stream de positions pour le tracking en temps réel.
  /// Le stream émet des UserLocationResult à chaque mise à jour de position.
  Stream<UserLocationResult> watchPosition();

  /// Vérifie si le service GPS est disponible et si les permissions sont accordées.
  Future<bool> isLocationAvailable();
}
