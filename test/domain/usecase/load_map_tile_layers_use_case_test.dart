import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/repository/map_layers_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/load_map_tile_layers_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockMapLayersRepository extends Mock implements MapLayersRepository {}

void main() {
  late MockMapLayersRepository repository;
  late LoadMapTileLayersUseCase useCase;

  setUp(() {
    repository = MockMapLayersRepository();
    useCase = LoadMapTileLayersUseCaseImpl(repository);
  });

  test('renvoie les couches de la configuration', () async {
    const layers = [
      TileLayerConfig(name: 'IGN', urlTemplate: 'https://ign/{z}/{x}/{y}'),
      TileLayerConfig(name: 'OSM', urlTemplate: 'https://osm/{z}/{x}/{y}'),
    ];
    when(() => repository.getTileLayers()).thenAnswer((_) async => layers);

    expect(await useCase.execute(), layers);
  });

  test('écarte les couches sans modèle d\'URL', () async {
    when(() => repository.getTileLayers()).thenAnswer((_) async => const [
          TileLayerConfig(name: 'Vide', urlTemplate: ''),
          TileLayerConfig(name: 'OSM', urlTemplate: 'https://osm/{z}/{x}/{y}'),
        ]);

    final layers = await useCase.execute();

    expect(layers.map((l) => l.name), ['OSM']);
  });

  test('configuration vide : aucune couche', () async {
    when(() => repository.getTileLayers()).thenAnswer((_) async => const []);

    expect(await useCase.execute(), isEmpty);
  });
}
