import 'package:gn_mobile_monitoring/domain/repository/map_layers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case.dart';

/// Implémentation du use case pour charger les couches de tuiles.
class LoadMapTileLayersUseCaseImpl implements LoadMapTileLayersUseCase {
  final MapLayersRepository _mapLayersRepository;

  const LoadMapTileLayersUseCaseImpl(this._mapLayersRepository);

  @override
  Future<List<TileLayerConfig>> execute() async {
    final layers = await _mapLayersRepository.getTileLayers();
    // Une couche sans modèle d'URL ne peut rien afficher : on l'écarte
    return layers.where((layer) => layer.urlTemplate.isNotEmpty).toList();
  }
}
