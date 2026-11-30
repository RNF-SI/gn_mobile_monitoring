import 'package:latlong2/latlong.dart';

/// Résultat de la récupération de la position utilisateur.
class UserLocationResult {
  final LatLng position;

  /// Précision horizontale estimée, en mètres.
  final double accuracy;

  const UserLocationResult({
    required this.position,
    required this.accuracy,
  });
}
