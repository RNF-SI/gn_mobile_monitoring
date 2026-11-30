/// Lance l'installation de l'APK de mise à jour téléchargé.
abstract class InstallAppUpdateUseCase {
  /// [apkPath] : chemin local renvoyé par `DownloadAppUpdateUseCase`.
  Future<void> execute(String apkPath);
}
