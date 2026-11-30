/// Informations sur l'application installée (numéro de version, de build).
abstract class AppInfoService {
  /// Version affichée, ex. « 1.2.0 ».
  Future<String> getVersion();

  /// Numéro de build (versionCode Android), ex. « 4 ».
  Future<String> getBuildNumber();
}
