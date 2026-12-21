# Historique des versions publiées

Ce document liste les versions de l'app mobile publiées officiellement, avec les informations nécessaires au déploiement côté serveur GeoNature.

> 💡 **Tu cherches juste la valeur à saisir dans le champ « Code de version » de l'admin GeoNature ?** Elle est publiée pour chaque release dans la section [Versions](#versions) ci-dessous (colonne **Code de version**). Pour la dernière release `v1.4.0`, c'est `7`.

## Comment utiliser ce document

Chaque entrée décrit une release :

- **Nom de la release** : tel qu'affiché sur GitHub. Ne coïncide pas forcément avec le tag Git (ex. release `v1.0.0` publiée sur le tag `v1.0.0-geonature-2.17`).
- **Tag Git** : identifiant immuable de la release, utilisé dans les URLs GitHub et pour nommer l'APK attaché.
- **Code de version** : valeur à saisir dans **Administration > Autres > Applications mobiles** du serveur GeoNature, champ « Code de version ». Correspond au `buildNumber` de `pubspec.yaml` (partie après le `+`). Le serveur ne notifie l'utilisateur d'une mise à jour que si le code distant est **strictement supérieur** au code installé.
- **GeoNature core** : lignes majeures GeoNature sur lesquelles l'APK est validé.
- **Module `gn_module_monitoring`** : version minimale du module serveur. Vérifiée automatiquement par l'app avant chaque téléchargement de module.

## Versions

### v1.4.0

- **Date** : 2026-12 (à compléter à la publication)
- **Code de version** : `7`
- **GeoNature core** : 2.17.x et 2.18.x (module monitoring 1.3.x et 1.4.0)
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.4.0-geonature-2.17-2.18`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.4.0-geonature-2.17-2.18)
- **APK** : `monitoring-v1.4.0-geonature-2.17-2.18.apk`
- **Nom du paquet** : `org.reserves_naturelles.monitoring` (inchangé)

Mise à jour de la v1.3.1 (même paquet, même signature ; la base locale passe au schéma 33). Droits du web appliqués (créations et jeux de données proposés selon le compte, #257). Plusieurs observateurs, observateurs par défaut, noms affichés (#230, #258). Téléversement interrompu : bilan réel, reprise sans perte ni doublon (#253, #261-#267). Tous les champs du protocole dans les formulaires, dont le jeu de données de la visite (#270). Gros protocoles : 24 000 sites téléchargés et affichés sur téléphone (#243). Aide dans l'application. Distance des aires faites de transects (#259, #260). Après l'installation, faire « Mettre à jour les données » pour récupérer les listes d'observateurs et les droits. Voir les [notes de release](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.4.0-geonature-2.17-2.18).

### v1.3.1

- **Date** : 2026-12-01
- **Code de version** : `6`
- **GeoNature core** : 2.17.x et refonte du module monitoring (GeoNature 2.18)
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.3.1-geonature-2.17-2.18`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.3.1-geonature-2.17-2.18)
- **APK** : `monitoring-v1.3.1-geonature-2.17-2.18.apk`
- **Nom du paquet** : `org.reserves_naturelles.monitoring` (inchangé)

Mise à jour de la v1.3.0 (même paquet, même signature). Recherche de taxons : pastille « valide » (verte) ou « synonyme » (orange) devant chaque résultat, liste des résultats plus haute. Voir les [notes de release](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.3.1-geonature-2.17-2.18).

### v1.3.0

- **Date** : 2026-12-01
- **Code de version** : `5`
- **GeoNature core** : 2.17.x et refonte du module monitoring (GeoNature 2.18)
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.3.0-geonature-2.17-2.18`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.3.0-geonature-2.17-2.18)
- **APK** : `monitoring-v1.3.0-geonature-2.17-2.18.apk`
- **Nom du paquet** : `org.reserves_naturelles.monitoring` (inchangé)

Mise à jour de la v1.2.0 (même paquet, même signature). Saisie : listes de nomenclatures restreintes comme sur le web, recherche de taxons au format web (synonymes discernables), confirmation avant de quitter un formulaire modifié, défilement jusqu'au champ en erreur, décimaux et négatifs acceptés. Synchronisation : message précis quand le serveur est injoignable. Liste des sites lisible sur petit écran. Code réorganisé en Clean Architecture. Voir les [notes de release complètes](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.3.0-geonature-2.17-2.18).

### v1.2.0

- **Date** : 2026-10-21
- **Code de version** : `4`
- **GeoNature core** : 2.17.x et refonte du module monitoring (GeoNature 2.18)
- **Module `gn_module_monitoring`** : ≥ 1.2.6 (validé sur 1.3.1 et sur la refonte)
- **Tag Git** : [`v1.2.0-geonature-2.17-2.18`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.2.0-geonature-2.17-2.18)
- **APK** : `monitoring-v1.2.0-geonature-2.17-2.18.apk`
- **Nom du paquet** : `org.reserves_naturelles.monitoring` (nouveau)

**Nouvelle installation, pas une mise à jour** : nouvel identifiant et nouvelle clé de signature, l'app s'installe à côté de l'ancienne (envoyer toutes les données avec l'ancienne version avant de la désinstaller). Côté admin GeoNature, mettre à jour le **Nom du paquet**. Compatibilité avec la refonte du module monitoring, champs propres aux types de site, envoi des sites sans écraser les données d'autres modules, formulaires alignés sur le web. Voir les [notes de release complètes](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.2.0-geonature-2.17-2.18).

### v1.1.1

- **Date** : 2026-05-19
- **Code de version** : `3`
- **GeoNature core** : 2.17.x
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.1.1-geonature-2.17`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.1.1-geonature-2.17)
- **APK** : `monitoring-v1.1.1-geonature-2.17.apk`
- **Branche de support** : `support/geonature-2.17`

Release de correctifs sur la ligne GeoNature 2.17.x. Ajout de la **carte des sites pour les modules sans groupes de sites**, virtualisation de l'onglet Sites (`ListView.builder`) pour les performances, et plusieurs correctifs carte/GPS (crash sur bounds dégénérés, `autoDispose` du MapViewModel et fuite GPS, titres de groupes cliquables). Voir les [notes de release complètes](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.1.1-geonature-2.17).

### v1.1.0

- **Date** : 2026-04-30
- **Code de version** : `2`
- **GeoNature core** : 2.17.x
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.1.0-geonature-2.17`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.1.0-geonature-2.17)
- **APK** : `monitoring-v1.1.0-geonature-2.17.apk`
- **Branche de support** : `support/geonature-2.17`

Deuxième release sur la ligne GeoNature 2.17.x. Renommage de l'app en **Monitoring** avec nouveau logo, badges orange pour visualiser les saisies non synchronisées, désinstallation de modules depuis le menu détail, refonte des appels d'API de synchronisation (alignement sur les endpoints `/refacto/` du module serveur), et une trentaine de correctifs de saisie. Voir les [notes de release complètes](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.1.0-geonature-2.17).

### v1.0.0

- **Date** : 2026-04-14
- **Code de version** : `1`
- **GeoNature core** : ≥ 2.16.x
- **Module `gn_module_monitoring`** : ≥ 1.2.6
- **Tag Git** : [`v1.0.0-geonature-2.17`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.0.0-geonature-2.17)
- **APK** : `monitoring-v1.0.0-geonature-2.17.apk`
- **Branche de support** : `support/geonature-2.17`

Première release stable de l'app mobile monitoring. Saisie hors-ligne des sites, groupes de sites, visites et observations, avec géométries Point / LineString / Polygon éditables sur carte et synchronisation manuelle vers GeoNature. Le suffixe `-geonature-2.17` du tag est un héritage du processus de build — la release elle-même est validée pour GeoNature ≥ 2.16.x.

### v1.0.0-geonature-2.16 (snapshot interne)

- **Date** : 2026-04-13
- **Code de version** : `1`
- **GeoNature core** : 2.16.x
- **Module `gn_module_monitoring`** : ≥ 1.2.0
- **Tag Git uniquement** : [`v1.0.0-geonature-2.16`](https://github.com/RNF-SI/gn_mobile_monitoring/releases/tag/v1.0.0-geonature-2.16) (pas d'APK publié — voir note ci-dessous)
- **Branche de support** : `support/geonature-2.16`

Tag figeant l'état du code avant la bascule `develop` vers la compat GeoNature 2.17. Aucune évolution majeure de code entre ce tag et la release `v1.0.0` ne remet en cause la compatibilité avec un serveur GeoNature 2.16 : les changements apportés sont soit client-side (picker de géométrie, calcul de distance), soit des correctifs de synchronisation qui bénéficient aux deux lignes majeures. Un serveur en GeoNature 2.16.x peut utiliser l'APK de la release `v1.0.0` sans incompatibilité identifiée à ce jour (non testé en conditions réelles contre une instance 2.16).

## Bonnes pratiques pour une future release

1. Incrémenter `version:` dans `pubspec.yaml` **y compris le `buildNumber`** (partie après `+`). Si la version installée chez un utilisateur est `1.0.0+1` et que la nouvelle release reste à `1.0.0+1`, l'update in-app ne sera **pas** proposée.
2. Mettre à jour la matrice de compat dans `README.md` et ce document.
3. Publier l'APK en tant que **GitHub Release** (pas seulement un tag Git), avec :
   - Tag Git : `v<X.Y.Z>-geonature-<M.m>` (convention interne de build)
   - Nom de la release : libre (ex. `v<X.Y.Z>`), à choisir selon la communication voulue côté utilisateur
   - Nom de l'asset APK : `monitoring-v<X.Y.Z>-geonature-<M.m>.apk`
   - Rappel du code de version dans la description.
4. Communiquer aux admins GeoNature le nouveau code de version à saisir côté admin.
5. Avant de publier : campagne E2E sur téléphone (12 protocoles, GeoNature 2.18 et 2.17, droits), test gros volume après une release importante, et mise à jour par-dessus la version précédente avec des saisies en attente (voir [E2E_REAL_API_TESTS.md](E2E_REAL_API_TESTS.md#campagne-avant-une-release)).
6. Vérifier à la main, sur téléphone, avec l'APK de la release : en mode avion, « Mettre à jour les données » doit échouer avec « Aucun réseau : le téléphone n'est connecté ni au Wi-Fi ni aux données mobiles. » ; mode avion coupé, la même mise à jour doit réussir. La détection du réseau du téléphone est le seul maillon de la vérification de connexion que les tests automatiques simulent (le reste est couvert par `global_api_connectivity_real_network_test.dart`).
