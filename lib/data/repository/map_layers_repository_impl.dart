import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gn_mobile_monitoring/domain/model/tile_layer_config.dart';
import 'package:gn_mobile_monitoring/domain/repository/map_layers_repository.dart';

/// Lit les fonds de carte dans `assets/settings.json` (clé `layers`).
class MapLayersRepositoryImpl implements MapLayersRepository {
  static const String settingsAsset = 'assets/settings.json';

  /// Bundle d'assets lu (celui de l'application par défaut).
  final AssetBundle? bundle;

  const MapLayersRepositoryImpl({this.bundle});

  @override
  Future<List<TileLayerConfig>> getTileLayers() async {
    try {
      final jsonString =
          await (bundle ?? rootBundle).loadString(settingsAsset);
      final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;
      final layers = jsonData['layers'] as List<dynamic>? ?? [];

      return layers
          .map<TileLayerConfig>((e) => TileLayerConfig(
                name: e['name'] as String? ?? 'Layer',
                urlTemplate: e['urlTemplate'] as String? ?? '',
                attribution: e['attribution'] as String? ?? '',
              ))
          .toList();
    } catch (e) {
      debugPrint('MapLayersRepository: Erreur chargement $settingsAsset: $e');
      return [];
    }
  }
}
