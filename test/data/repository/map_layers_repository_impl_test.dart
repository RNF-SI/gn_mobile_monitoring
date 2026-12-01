import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/repository/map_layers_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/tile_layer_config.dart';

/// Bundle d'assets en mémoire : `assets/settings.json` sans lire le disque.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this._files);

  final Map<String, String> _files;

  @override
  Future<ByteData> load(String key) async {
    final content = _files[key];
    if (content == null) throw FlutterError('Asset absent : $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }
}

void main() {
  Future<List<TileLayerConfig>> layersFrom(Map<String, String> files) =>
      MapLayersRepositoryImpl(bundle: _FakeBundle(files)).getTileLayers();

  test('lit les couches de assets/settings.json, dans l\'ordre', () async {
    final layers = await layersFrom({
      MapLayersRepositoryImpl.settingsAsset: jsonEncode({
        'layers': [
          {
            'name': 'IGN',
            'urlTemplate': 'https://ign/{z}/{x}/{y}',
            'attribution': '© IGN',
          },
          {'name': 'OSM', 'urlTemplate': 'https://osm/{z}/{x}/{y}'},
        ],
      }),
    });

    expect(layers, const [
      TileLayerConfig(
        name: 'IGN',
        urlTemplate: 'https://ign/{z}/{x}/{y}',
        attribution: '© IGN',
      ),
      TileLayerConfig(name: 'OSM', urlTemplate: 'https://osm/{z}/{x}/{y}'),
    ]);
  });

  test('valeurs par défaut pour les clés manquantes', () async {
    final layers = await layersFrom({
      MapLayersRepositoryImpl.settingsAsset: jsonEncode({
        'layers': [<String, dynamic>{}],
      }),
    });

    expect(layers.single,
        const TileLayerConfig(name: 'Layer', urlTemplate: '', attribution: ''));
  });

  test('pas de clé layers : liste vide', () async {
    expect(await layersFrom({MapLayersRepositoryImpl.settingsAsset: '{}'}),
        isEmpty);
  });

  test('fichier illisible ou absent : liste vide', () async {
    expect(
        await layersFrom({MapLayersRepositoryImpl.settingsAsset: 'pas du json'}),
        isEmpty);
    expect(await layersFrom({}), isEmpty);
  });
}
