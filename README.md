# Monitoring Mobile

**Vos protocoles de suivi GeoNature, sur le terrain, même sans réseau.**

Monitoring Mobile est l'application Android du module Monitoring de GeoNature.

- **Hors connexion** : modules, listes, taxons et sites sont téléchargés sur le téléphone ; toute la saisie se fait sans réseau
- **Envoi différé** : on saisit sur le terrain, on envoie plus tard, au retour du réseau, avec un bilan par type d'objet ; un envoi coupé se relance sans perte ni doublon
- **Droits du web** : l'appli ne propose que les créations et les jeux de données que GeoNature autorise au compte connecté
- **Gros protocoles** : testé avec 2 000 groupes et 24 000 sites sur un téléphone
- **Mêmes protocoles que le web** : les formulaires sont construits depuis la configuration du module Monitoring, sans développement par protocole
- **Carte et GPS** : retrouver ses sites, tracer points, lignes et polygones
- **Saisie enchaînée** : plusieurs observations à la suite, sans revenir en arrière
- **Mises à jour automatiques** : l'appli propose la nouvelle version déposée sur votre serveur GeoNature
- **Aide intégrée** : menu ☰ → « Aide » explique les observateurs, les droits, un téléversement interrompu et la reprise sans doublon

[**Télécharger la dernière version (APK)**](../../releases/latest)

![Le parcours en 5 étapes : 1. télécharger son protocole avec réseau, 2. retrouver son site sur la carte avec le GPS, 3. saisir visites et observations hors ligne, 4. envoyer au retour du réseau, 5. retrouver ses données dans GeoNature](docs/images/readme/parcours.png)

## ⚙️ Comment ça marche

Tout part de GeoNature et tout y revient. Le protocole est configuré dans le module Monitoring ; l'appli le télécharge au bureau, la saisie se fait sur le terrain sans réseau, puis les données sont téléversées au retour du réseau.

![Le cycle des données : GeoNature, où le protocole est configuré et où les données reviennent ; Télécharger, au bureau avec réseau ; Saisir, sur le terrain sans réseau ; Téléverser, au retour du réseau, avec les erreurs détectées à l'envoi et expliquées](docs/images/readme/cycle.png)

### Ce qui circule entre GeoNature et le téléphone

- **Téléchargement** (à l'installation du module, puis « Mettre à jour les données ») : configuration du module, nomenclatures, jeux de données ouverts en saisie, taxons, listes d'observateurs, droits du compte, types de sites, groupes de sites et sites. L'appli rappelle la mise à jour au bout de 7 jours.
- **Saisie**, sur le téléphone, sans réseau : groupes de sites, sites et géométries, visites, observations et détails d'observation. Les sites venus du serveur se consultent mais ne se modifient pas.
- **Téléversement**, au retour du réseau, module par module et dans l'ordre (groupes de sites, sites, visites, observations). Les visites et observations ne sont supprimées du téléphone qu'après confirmation du serveur ; les groupes de sites et sites envoyés sont ensuite verrouillés. Un envoi interrompu se relance : seul ce qui reste part, et ce que le serveur a déjà reçu n'est pas renvoyé.

![Les trois temps : téléchargement de GeoNature vers le téléphone, saisie sur le téléphone sans réseau, téléversement du téléphone vers GeoNature, avec ce qui circule à chaque étape](docs/images/readme/ce_qui_circule.png)

### Carte et GPS

La position GPS pré-remplit le point d'un nouveau site, qu'on ajuste sur la carte. Les lignes et polygones se tracent sommet par sommet (les polygones qui se croisent sont refusés avant l'envoi). La carte des sites montre tous les sites du groupe sur fond OpenStreetMap.

![Placer un site et ajuster sa position, tracer un transect, carte des sites d'un groupe](docs/images/readme/carte_gps.png)

### Après l'envoi

Avant l'envoi, l'appli prévient de ce qui va partir et de ce qui ne sera plus modifiable. Une fois reçues par le serveur, les saisies quittent le téléphone. Les sites et groupes envoyés sont verrouillés : un cadenas explique qu'ils se modifient désormais depuis GeoNature web.

![L'avertissement avant l'envoi, un site avant et après l'envoi, le cadenas qui explique le verrouillage](docs/images/readme/apres_envoi.png)

## 🔁 Une configuration, deux outils

Le même fichier de configuration donne le formulaire web et le formulaire mobile. Les règles du protocole (champs masqués selon les réponses, valeurs recopiées d'un champ à l'autre) s'appliquent aussi hors ligne.

![À gauche, le formulaire de création d'un passage POPAmphibien dans Monitoring web ; à droite, le même formulaire dans Monitoring Mobile](docs/images/readme/config_web_mobile.png)

Les règles « change » écrites en JavaScript dans la configuration sont rejouées en Dart, sans moteur JavaScript : masquer ou exiger un champ, remplir un champ à partir d'un autre. La plupart passent, pas toutes.

![POPAmphibien : « Non » masque des champs ; « Compté » : le maximum recopie le minimum ; trois exemples de règles tirées de vraies configurations](docs/images/readme/formulaires_dynamiques.png)

## 🧩 Les types de champs

![Les 11 types de champs gérés, vus dans POPAmphibien : pré-rempli, texte court, liste, date, heure, choix unique, choix multiple, texte libre, espèce, nombres, géométrie](docs/images/readme/types_de_champs.png)

Le détail des widgets et des limites est dans la [vue d'ensemble des fonctionnalités](./docs/FEATURES_OVERVIEW.md).

## ✅ Fiabilité : tests et protocoles

**Les règles des protocoles se comportent comme sur le web.** Les 104 expressions des protocoles de [protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi) (champs masqués ou rendus obligatoires selon les réponses) sont rejouées sur 1 330 cas et comparées au résultat du moteur JavaScript du module web ([`test/fixtures/js_expressions_corpus.json`](./test/fixtures/js_expressions_corpus.json)).

| Niveau | Quand | Ce qui est vérifié |
|---|---|---|
| Plus de 2 000 tests unitaires et de widgets | à chaque push et pull request vers `develop` et `main` | formulaires, règles, stockage local, synchronisation, performances sur 24 000 sites |
| 57 scénarios E2E sur émulateur Android, serveur simulé | idem | parcours complets avec des extraits réels de 7 protocoles |
| 29 scénarios E2E sur téléphone contre un vrai GeoNature | avant chaque release, sur GeoNature 2.18 et 2.17 | connexion, téléchargement, saisie, envoi, droits de 13 comptes, plusieurs observateurs, envois coupés puis relancés |
| Aller-retour complet sur 12 protocoles | avant chaque release | téléchargement, saisie, envoi, puis contrôle des données sur le serveur : POPAmphibien, POPReptile, STOM, Nidification du Gypaète barbu, Écrevisses à pattes blanches, Blaireautières, ChronoVentaire, Osmodermes, Craves, Apollons, Lichens bio-indicateurs, Ligne de lecture |
| Gros volume (2 000 groupes, 24 000 sites) | après chaque release importante | téléchargement, ouverture du module, listes et cartes sur téléphone |

**Couverture des protocoles.** Sur les 35 protocoles du dépôt [PnX-SI/protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi), 32 se saisissent entièrement (91 %) et 3 avec réserves (liste d'habitats vide). Une limite touche presque tous les protocoles : pas d'ajout de photos (#232). Plusieurs observateurs se choisissent dans la liste du module, avec des observateurs par défaut réglables dans le menu (#230), et l'app ne propose que les créations que le web autorise au compte connecté (#257). Le détail, protocole par protocole, est dans [la compatibilité des modules](./docs/MODULES_COMPATIBILITY.md).

## Compatibilité des versions

| Version app mobile | GeoNature core | Monitoring serveur (min) | Code de version (à saisir côté admin GeoNature) |
|---|---|---|---|
| `v1.4.0-geonature-2.17-2.18` | 2.17.x et 2.18.x | ≥ 1.2.6 | `7` |
| `v1.3.1-geonature-2.17-2.18` | 2.17.x et refonte monitoring (2.18) | ≥ 1.2.6 | `6` |
| `v1.3.0-geonature-2.17-2.18` | 2.17.x et refonte monitoring (2.18) | ≥ 1.2.6 | `5` |
| `v1.2.0-geonature-2.17-2.18` | 2.17.x et refonte monitoring (2.18) | ≥ 1.2.6 | `4` |
| `v1.1.1-geonature-2.17` | 2.17.x | ≥ 1.2.6 | `3` |
| `v1.1.0-geonature-2.17` | 2.17.x | ≥ 1.2.6 | `2` |
| `v1.0.0-geonature-2.17` | 2.17.x | 1.2.6 | `1` |

Le **code de version** est la valeur à renseigner côté admin GeoNature (voir [Déploiement](#-déploiement-et-mise-à-jour)). Pour l'historique complet des releases, voir [`docs/VERSIONS.md`](./docs/VERSIONS.md).

L'application vérifie automatiquement la version du module Monitoring sur le serveur GeoNature avant chaque téléchargement de module. Si la version est inférieure à la version minimale requise, le téléchargement est bloqué avec un message explicatif.

Chaque ligne majeure GeoNature a sa propre branche de support : `support/geonature-2.17` et `support/geonature-2.16` pour les hotfixes. Le développement courant sur `develop` cible la prochaine compat.

## 📋 Prérequis

- Android 7.0 minimum
- GeoNature 2.17.x ou 2.18.x, module Monitoring ≥ 1.2.6 (voir matrice ci-dessus ; GeoNature 2.16 : v1.0.0)
- Compte utilisateur avec droits sur les modules

## 🚀 Installation

### Application Android
Téléchargez la dernière version APK depuis les [Releases](../../releases). Une nouvelle version s'installe par-dessus la précédente (même paquet, même signature depuis la v1.2.0) : les saisies sont conservées.

### Depuis les sources
```bash
# Cloner le repository
git clone https://github.com/RNF-SI/gn_mobile_monitoring/
cd gn_mobile_monitoring

# Installer les dépendances
flutter pub get

# Générer le code
flutter pub run build_runner build --delete-conflicting-outputs

# Lancer l'application
flutter run
```

## ⚙️ Configuration

1. Lancer l'application
2. Saisir l'URL de votre instance GeoNature
3. Se connecter avec ses identifiants GeoNature
4. Télécharger les modules de Monitoring souhaités

## 🛠️ Développement

L'application utilise Flutter 3.47.7 (Dart 3.13.5) et suit une architecture Clean Architecture.

Les vues et viewmodels (`lib/presentation`) passent toujours par un use case (`lib/domain/usecase`), qui ne dépend que des contrats du domaine (`lib/domain/repository`, `lib/domain/service`) ; leurs implémentations (base locale, API, GPS, plugins) sont dans `lib/data`. Le test [`test/architecture/layer_dependencies_test.dart`](./test/architecture/layer_dependencies_test.dart) vérifie ces règles de dépendance à chaque `flutter test`.

### Documentation
- [Vue d'ensemble des fonctionnalités](./docs/FEATURES_OVERVIEW.md) — types de widgets, droits, synchronisation, aide, limitations
- [Compatibilité des modules](./docs/MODULES_COMPATIBILITY.md) — état de chaque protocole de suivi (configuration, tests automatisés, retours terrain)
- [Expressions JavaScript supportées](./docs/JAVASCRIPT_EXPRESSIONS.md) — documentation technique des expressions JS
- [Routes serveur utilisées](./docs/API_ROUTES.md) — appels de l'app à GeoNature, selon la version de monitoring
- [Tests E2E réels](./docs/E2E_REAL_API_TESTS.md) — bancs GeoNature en Docker, campagne avant une release, gros volume
- [Historique des versions](./docs/VERSIONS.md) — codes de version et compatibilité de chaque release

Outils d'éditeur (VS Code, Cursor), écrits en janvier 2025 et non tenus à jour : [Tâches](./TASKS.md), [Snippets](./SNIPPETS.md), [.cursorrules](./CURSORRULES.md), [Fichiers de Prompts](./PROMPTS.md).

## 🧪 Tests

### Tests unitaires
```bash
make test              # Exécute les tests unitaires
make test-unit         # Alias pour les tests unitaires
```

### Tests d'intégration
Les tests d'intégration vérifient l'interaction avec les API réelles de GeoNature.

#### Configuration
1. Copier le fichier de configuration : `cp .env.test.example .env.test`
2. Configurer avec des identifiants réels (déjà configuré pour POPAmphibien/POPReptile)

#### Exécution
```bash
make test-integration              # Tests d'intégration avec vraies requêtes HTTP
make test-integration-manual       # Validation rapide de la configuration
```

Pour plus de détails, voir [la documentation des tests d'intégration](./test/integration/README.md).

#### Tests E2E contre un vrai serveur GeoNature
Tests qui pilotent l'app sur un téléphone Android contre une vraie API GeoNature
(login, navigation module, CRUD sites/visites/observations).

```bash
.github/geonature-e2e/up.sh                  # GeoNature de test en Docker, port 5000
.github/geonature-e2e/run_on_phone.sh ~/e2e_logs POPAmphibien,POPReptile POPReptile
./run_real_e2e_tests.sh --device=<id> auth   # ou un seul scénario : auth | module | sites | visits | …
```

Voir [la documentation des tests E2E réels](./docs/E2E_REAL_API_TESTS.md) pour la
configuration, la campagne avant une release, la procédure après reboot et le
troubleshooting.

## 🔄 CI/CD

Le projet utilise GitHub Actions pour l'intégration continue, sur chaque push
et chaque pull request vers `develop` et `main` :
- `flutter_tests.yml` : analyse statique (`flutter analyze`) et tests unitaires
  et de widgets, avec la couverture envoyée à Codecov
- `e2e_tests.yml` : scénarios E2E simulés (`integration_test/scenarios/`) sur
  un émulateur Android

Les scénarios contre un vrai serveur GeoNature (`integration_test/scenarios_real/`)
se lancent en local, sur un téléphone et un GeoNature local. Le workflow
`e2e_real_tests.yml` (GeoNature en Docker, programmé le lundi) n'est pas encore
fiable : son premier lancement a dépassé le délai de 2 h. Les tests d'intégration HTTP
(`test/integration/`) se lancent en local (voir plus haut).

## 🧾 SBOM et Dependency-Track

Le script `scripts/generate-sbom.sh` produit un SBOM CycloneDX 1.6 (JSON) des
dépendances Dart/Flutter dans `sbom/`. Le graphe vient de `flutter pub deps`,
et les empreintes SHA-256 viennent de `pubspec.lock`. L'outillage Python est
installé dans un venv local, `.sbom-tools/`. Les dépendances natives Android
(Gradle) ne sont pas couvertes.

Le workflow [.github/workflows/sbom.yml](.github/workflows/sbom.yml) le lance
à chaque release publiée (ou manuellement). Il envoie le SBOM dans
Dependency-Track et le conserve comme artefact du workflow. Il utilise les
secrets `DT_URL` et `DT_API_KEY`.

Génération manuelle :

```bash
flutter pub get
scripts/generate-sbom.sh               # dépendances de production uniquement
scripts/generate-sbom.sh --avec-dev    # + dev_dependencies (build_runner, mockito…)

# Envoi vers Dependency-Track (projet gn_mobile_monitoring-dart)
DT_URL=https://dependencytrack.reserves-naturelles.org DT_API_KEY=… \
  scripts/generate-sbom.sh --envoi
```

Le script utilise deux notions de version distinctes :

- **`DT_VERSION`** (défaut `prod`) : la version du *projet* dans
  Dependency-Track, qui représente l'environnement. Elle reste fixe :
  chaque envoi remplace le SBOM de `gn_mobile_monitoring-dart@prod`, sans
  créer un nouveau projet à chaque release.
- **`APP_VERSION`** : la version applicative inscrite dans le SBOM
  (composant racine). En CI, c'est le tag de la release. Par défaut, c'est
  le champ `version` du `pubspec.yaml`.

Autres variables : `DT_PROJET`, le préfixe des projets (défaut : nom du dépôt).

## 📦 Déploiement et mise à jour

### Publier une nouvelle version

1. Passer `version:` de `pubspec.yaml` à la nouvelle version, **code de version compris** (partie après le `+`), et compléter le tableau ci-dessus et [`docs/VERSIONS.md`](./docs/VERSIONS.md).
2. Tests : suite unitaire, campagne E2E sur téléphone et test de mise à jour par-dessus la version précédente (voir [la campagne avant une release](./docs/E2E_REAL_API_TESTS.md#campagne-avant-une-release)).
3. Compiler l'APK signé avec un JDK 17 (`android/key.properties` et la clé de publication sont nécessaires) :
   ```bash
   flutter pub get
   flutter build apk --release --config-only   # régénère les plugins sans integration_test
   (cd android && JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 ./gradlew app:assembleRelease)
   ```
   Vérifier que le certificat est celui de la version précédente (`apksigner verify --print-certs`) et le code de version (`aapt2 dump badging`).
4. Fusionner `develop` dans `main`, poser le tag `v<X.Y.Z>-geonature-2.17-2.18` sur le commit de fusion et créer la release GitHub avec l'APK `monitoring-v<X.Y.Z>-geonature-2.17-2.18.apk`.

### Configurer le serveur GeoNature

Pour que les utilisateurs soient notifiés des mises à jour, l'administrateur du serveur GeoNature doit :

1. **Créer le dossier et le fichier de configuration** :
   ```bash
   mkdir -p <GEONATURE>/backend/media/mobile/monitoring/
   echo '{}' > <GEONATURE>/backend/media/mobile/monitoring/settings.json
   ```

2. **Déposer l'APK** (téléchargé depuis les releases GitHub) :
   ```bash
   cp monitoring-v<X.Y.Z>-geonature-<M.m>.apk <GEONATURE>/backend/media/mobile/monitoring/monitoring.apk
   ```

   > ⚠️ **Le nom du fichier sur le serveur doit correspondre EXACTEMENT au champ « Chemin relatif » de l'admin** (étape 3). L'app construit l'URL de téléchargement directement à partir de ce chemin — un nom différent → 404 → la mise à jour reste bloquée en chargement chez l'utilisateur.
   >
   > La convention est de renommer en `monitoring.apk` (URL stable d'une release à l'autre, le chemin admin ne change jamais — seul le **Code de version** est à incrémenter à chaque release).

3. **Enregistrer l'application** dans l'admin GeoNature :
   - Aller dans **Administration > Autres > Applications mobiles**
   - Créer une entrée avec :

   | Champ | Valeur |
   |-------|--------|
   | Code application | `MONITORING` |
   | Chemin relatif de l'APK | `monitoring/monitoring.apk` |
   | Nom du paquet | `org.reserves_naturelles.monitoring` (depuis la v1.2.0) |
   | Code de version | Valeur publiée avec chaque release — voir le tableau [Compatibilité des versions](#compatibilité-des-versions) ou [`docs/VERSIONS.md`](./docs/VERSIONS.md). Pour la release `v1.4.0`, c'est `7`. |

   > ⚠️ **Code de version** : ne pas confondre avec le nom de version (`1.0.0`). C'est un entier strictement croissant, fixé à la compilation (buildNumber de `pubspec.yaml`), que l'admin doit saisir tel quel. L'app ne propose une mise à jour que si la valeur admin est **strictement supérieure** à celle de l'APK installé.

4. **Mettre à jour** : lors d'une nouvelle version, **remplacer le fichier `monitoring.apk`** sur le serveur (en renommant le nouvel APK téléchargé) et incrémenter le **Code de version** dans l'admin. Le chemin relatif reste inchangé.

L'application vérifie automatiquement au lancement et après chaque synchronisation si une mise à jour est disponible.

## 🤝 Contribution

Les contributions sont bienvenues ! N'hésitez pas à ouvrir une issue ou proposer une PR.

## 🐛 Support

Pour tout problème ou question, ouvrir une issue sur ce repository.

---

## 🇪🇺 Financement

<img src="assets/logos/bloc_marque_ue_life_biodiv.jpg" alt="Cofinancé par l’Union européenne — programme LIFE — BIODIV’FRANCE" width="600">

> **Cofinancé par l’Union européenne. Les points de vue et les opinions exprimés sont toutefois ceux des auteurs et ne reflètent pas nécessairement ceux de l’Union européenne ou de CINEA. Ni l’Union européenne ni l’autorité chargée de l’octroi de la subvention ne peuvent en être tenues pour responsables.**

Réalisé dans le cadre du projet LIFE BIODIV’FRANCE<br>
Coordonné par l’Office Français de la Biodiversité, ce projet rassemble un consortium de 31 participants. Il accompagne la mise en œuvre de la stratégie nationale pour la biodiversité en travaillant sur 5 cibles : les territoires, aires protégées, filières, citoyens et acteurs de la formation.

---
