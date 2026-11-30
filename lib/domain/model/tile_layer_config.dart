/// Configuration d'une couche de tuiles de carte.
class TileLayerConfig {
  final String name;
  final String urlTemplate;
  final String attribution;

  const TileLayerConfig({
    required this.name,
    required this.urlTemplate,
    this.attribution = '',
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileLayerConfig &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          urlTemplate == other.urlTemplate &&
          attribution == other.attribution;

  @override
  int get hashCode => name.hashCode ^ urlTemplate.hashCode ^ attribution.hashCode;
}
