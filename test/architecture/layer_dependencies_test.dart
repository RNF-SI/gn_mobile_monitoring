// Garde-fou d'architecture : vérifie la règle de dépendance de la Clean
// Architecture en lisant les imports de `lib/`.
//
//   presentation  ──►  domain  ◄──  data
//        │                ▲            │
//        └──────►  core ──┘◄───────────┘
//
// - `domain` ne dépend de rien d'autre que de lui-même (ni `data`, ni
//   `presentation`, ni `core`, ni Flutter, ni un plugin).
// - `presentation` passe par le domaine (use cases, modèles, services du
//   domaine) et n'importe jamais `data` ni un paquet d'infrastructure.
// - `data` implémente les contrats du domaine et ignore `presentation`.
// - `core` (outils partagés) peut lire les modèles du domaine, jamais `data`
//   ni `presentation`.
//
// Seule exception : `lib/domain/domain_module.dart`, le module d'injection,
// qui relie les use cases à leurs implémentations.
//
// Un échec liste chaque import fautif. La correction n'est jamais d'ajouter
// une exception ici : créer le contrat dans `domain/` (repository ou
// service), l'implémenter dans `data/`, l'exposer par un use case.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _package = 'package:gn_mobile_monitoring/';

/// Module d'injection : seul fichier du domaine autorisé à importer `data` et
/// Riverpod.
const _domainInjectionModule = 'domain/domain_module.dart';

/// Paquets autorisés dans le domaine : annotations de génération de code et
/// bibliothèques Dart pures (types valeur, identifiants).
const _domainAllowedPackages = {
  'freezed_annotation',
  'json_annotation',
  'latlong2',
  'uuid',
  'collection',
  'meta',
};

/// Bibliothèques `dart:` autorisées dans le domaine (aucune entrée/sortie,
/// aucune dépendance à la plateforme).
const _domainAllowedDartLibraries = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

/// Paquets d'infrastructure (réseau, stockage, capteurs, système) : leur
/// place est dans `data`, derrière un contrat du domaine.
const _infrastructurePackages = {
  'connectivity_plus',
  'device_info_plus',
  'dio',
  'drift',
  'geolocator',
  'http',
  'open_filex',
  'package_info_plus',
  'path_provider',
  'shared_preferences',
  'sqlite3',
  'sqlite3_flutter_libs',
};

class _Import {
  _Import(this.file, this.line, this.uri, this.target);

  /// Fichier importateur, relatif à `lib/` (ex. `domain/usecase/foo.dart`).
  final String file;
  final int line;

  /// URI telle qu'écrite dans le code.
  final String uri;

  /// Pour un import interne : chemin cible relatif à `lib/`. Sinon `null`.
  final String? target;

  String? get targetLayer => target == null ? null : _layerOf(target!);

  /// Nom du paquet externe (`dio`, `flutter`…), ou `null`.
  String? get externalPackage {
    if (target != null || !uri.startsWith('package:')) return null;
    return uri.substring('package:'.length).split('/').first;
  }

  @override
  String toString() => 'lib/$file:$line  →  $uri';
}

String _layerOf(String libRelativePath) {
  final segments = libRelativePath.split('/');
  return segments.length == 1 ? 'root' : segments.first;
}

/// Résout `a/b/../c.dart` en `a/c.dart`.
String _normalize(String path) {
  final out = <String>[];
  for (final segment in path.split('/')) {
    if (segment == '.' || segment.isEmpty) continue;
    if (segment == '..') {
      if (out.isNotEmpty) out.removeLast();
      continue;
    }
    out.add(segment);
  }
  return out.join('/');
}

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
);

List<_Import> _collectImports() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    fail('Dossier lib/ introuvable : lancer le test depuis la racine du projet.');
  }

  final imports = <_Import>[];
  final files = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) =>
          !f.path.endsWith('.g.dart') && !f.path.endsWith('.freezed.dart'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final relative =
        file.path.replaceAll(r'\', '/').replaceFirst(RegExp(r'^(\./)?lib/'), '');
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final match = _directive.firstMatch(lines[i]);
      if (match == null) continue;
      final uri = match.group(1)!;

      String? target;
      if (uri.startsWith(_package)) {
        target = uri.substring(_package.length);
      } else if (!uri.startsWith('package:') && !uri.startsWith('dart:')) {
        final dir = relative.contains('/')
            ? relative.substring(0, relative.lastIndexOf('/'))
            : '';
        target = _normalize(dir.isEmpty ? uri : '$dir/$uri');
      }
      imports.add(_Import(relative, i + 1, uri, target));
    }
  }
  return imports;
}

void _expectNone(Iterable<_Import> violations, String rule) {
  final list = violations.toList();
  if (list.isEmpty) return;
  fail('$rule\n'
      '${list.length} import(s) à corriger :\n'
      '${list.map((v) => '  - $v').join('\n')}\n');
}

void main() {
  late List<_Import> imports;

  setUpAll(() {
    imports = _collectImports();
  });

  Iterable<_Import> from(String layer) =>
      imports.where((i) => _layerOf(i.file) == layer);

  test('le scan lit bien les fichiers de lib/', () {
    // Évite qu'un changement de répertoire de travail fasse passer toutes les
    // règles « à vide ».
    expect(from('domain'), isNotEmpty);
    expect(from('data'), isNotEmpty);
    expect(from('presentation'), isNotEmpty);
  });

  group('domain', () {
    test('ne dépend ni de data, ni de presentation, ni de core', () {
      _expectNone(
        from('domain').where((i) => i.file != _domainInjectionModule).where(
            (i) =>
                i.targetLayer != null &&
                i.targetLayer != 'domain'),
        'Le domaine ne connaît que lui-même. Un use case dépend d\'un '
        'contrat de `domain/repository` ou `domain/service`, jamais d\'une '
        'source de données, d\'une entité ou d\'un mapper de `data`.',
      );
    });

    test('n\'utilise ni Flutter ni aucun plugin', () {
      _expectNone(
        from('domain').where((i) => i.file != _domainInjectionModule).where(
            (i) {
          final package = i.externalPackage;
          if (package != null) return !_domainAllowedPackages.contains(package);
          if (i.uri.startsWith('dart:')) {
            return !_domainAllowedDartLibraries.contains(i.uri);
          }
          return false;
        }),
        'Le domaine reste du Dart pur. GPS, fichiers, réseau, infos '
        'd\'application : déclarer un contrat dans `domain/service` ou '
        '`domain/repository` et l\'implémenter dans `data`.',
      );
    });

    test('le module d\'injection ne relie que des implémentations de data',
        () {
      _expectNone(
        imports.where((i) => i.file == _domainInjectionModule).where((i) =>
            i.targetLayer == 'presentation' || i.targetLayer == 'core'),
        '`domain_module.dart` déclare les providers des use cases et des '
        'services du domaine ; il n\'importe ni `presentation` ni `core`.',
      );
    });
  });

  group('presentation', () {
    test('n\'importe jamais data', () {
      _expectNone(
        from('presentation').where((i) => i.targetLayer == 'data'),
        'Une vue ou un viewmodel n\'accède pas aux sources de données ni aux '
        'repositories : passer par un use case exposé dans '
        '`domain/domain_module.dart`.',
      );
    });

    test('n\'utilise aucun paquet d\'infrastructure', () {
      _expectNone(
        from('presentation')
            .where((i) => _infrastructurePackages.contains(i.externalPackage)),
        'Réseau, base locale, GPS, infos système : la présentation les '
        'obtient par un use case, pas en appelant le plugin.',
      );
    });
  });

  group('data', () {
    test('ne dépend pas de presentation', () {
      _expectNone(
        from('data').where((i) => i.targetLayer == 'presentation'),
        'La couche data implémente les contrats du domaine ; elle ne '
        'connaît ni les vues ni les viewmodels.',
      );
    });
  });

  group('core', () {
    test('ne dépend ni de data ni de presentation', () {
      _expectNone(
        from('core').where((i) =>
            i.targetLayer == 'data' || i.targetLayer == 'presentation'),
        '`core` regroupe des outils partagés par toutes les couches : il '
        'peut lire les modèles du domaine, rien de plus.',
      );
    });
  });
}
