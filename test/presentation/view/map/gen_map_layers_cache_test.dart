import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_complements_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case.dart';
import 'package:gn_mobile_monitoring/presentation/view/map/gen_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';

class _MockTileLayers extends Mock implements LoadMapTileLayersUseCase {}

class _MockComplements extends Mock implements GetSiteComplementsUseCase {}

/// GPS piloté par le test.
class _FakeLocation implements GetUserLocationUseCase {
  final positions = StreamController<UserLocationResult>.broadcast();

  @override
  Future<UserLocationResult?> execute(
          {LocationPrecision precision = LocationPrecision.best}) async =>
      const UserLocationResult(position: LatLng(45, 6), accuracy: 5);

  @override
  Future<bool> isLocationAvailable() async => true;

  @override
  Stream<UserLocationResult> watchPosition() => positions.stream;
}

/// La carte se reconstruit à chaque position GPS : les marqueurs ne doivent
/// pas être refaits, sinon la couche de regroupement recalcule tous ses
/// regroupements (24 000 sites sur un gros protocole, #243).
void main() {
  testWidgets('une position GPS ne refait pas les marqueurs', (tester) async {
    final location = _FakeLocation();
    final tiles = _MockTileLayers();
    final complements = _MockComplements();
    when(() => tiles.execute()).thenAnswer((_) async => []);
    when(() => complements.executeForSites(any()))
        .thenAnswer((_) async => {});

    final geojson = jsonEncode([
      for (var i = 0; i < 3; i++)
        {
          'id': i + 1,
          'name': 'Site $i',
          'geom': {
            'type': 'Point',
            'coordinates': [6 + i / 100, 45 + i / 100],
          },
        },
    ]);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        getUserLocationUseCaseProvider.overrideWithValue(location),
        loadMapTileLayersUseCaseProvider.overrideWithValue(tiles),
        getSiteComplementsUseCaseProvider.overrideWithValue(complements),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: GeometriesMapWidget(
              geojsonData: geojson, isModuleSitesMap: true),
        ),
      ),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    List<dynamic> markers() => tester
        .widget<MarkerClusterLayerWidget>(
            find.byType(MarkerClusterLayerWidget))
        .options
        .markers;
    final before = markers();
    expect(before, hasLength(3));

    location.positions.add(
        const UserLocationResult(position: LatLng(45.001, 6.001), accuracy: 5));
    await tester.pump(const Duration(milliseconds: 100));

    expect(identical(markers(), before), isTrue,
        reason: 'mêmes géométries : mêmes marqueurs');

    await location.positions.close();
  });
}
