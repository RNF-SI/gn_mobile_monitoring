import 'package:gn_mobile_monitoring/domain/model/tile_layer_config.dart';

/// Fonds de carte proposés par l'application.
abstract class MapLayersRepository {
  /// Couches de tuiles déclarées dans la configuration de l'application,
  /// dans l'ordre. Liste vide si la configuration est illisible.
  Future<List<TileLayerConfig>> getTileLayers();
}
