import 'package:gn_mobile_monitoring/domain/model/tile_layer_config.dart';

export 'package:gn_mobile_monitoring/domain/model/tile_layer_config.dart';

/// Use case pour charger les couches de tuiles de la carte.
abstract class LoadMapTileLayersUseCase {
  /// Charge les couches de tuiles depuis la configuration.
  /// Retourne une liste de TileLayerConfig (vide si la configuration est
  /// illisible).
  Future<List<TileLayerConfig>> execute();
}
