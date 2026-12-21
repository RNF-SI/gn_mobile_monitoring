# Vue d'ensemble des fonctionnalités - GeoNature Mobile Monitoring

Ce document présente les capacités et limitations de l'application mobile GeoNature pour le monitoring de la biodiversité.

> 💡 Pour la documentation technique détaillée des expressions JavaScript (`hidden`, `required`, règles `change`), voir [JAVASCRIPT_EXPRESSIONS.md](JAVASCRIPT_EXPRESSIONS.md)

## 🆕 Dernières Améliorations (Décembre 2026 — `v1.4.0+7`)

### `v1.4.0`
- ✅ **Aide dans l'application** : menu ☰ → « Aide », en rubriques ; le bilan d'un téléversement incomplet et le message « Aucun jeu de données » y renvoient (voir [Aide](#-aide-dans-lapplication)).
- ✅ **Permissions du web** (#257) : l'app ne propose que les créations et les jeux de données que le web autorise au compte connecté (voir [Permissions](#-permissions-257)).
- ✅ **Plusieurs observateurs** (#230) : choix dans la liste d'observateurs du module, utilisateur connecté coché d'office et pouvant se retirer, personnes reprises d'une saisie enchaînée selon `keep`, **observateurs par défaut** réglés dans le menu ; observateur principal et déterminateur choisis dans la liste ; noms affichés (voir [Champs « personne »](#champs--personne---observateurs-observateur-principal-déterminateur-230)).
- ✅ **Téléversements interrompus** (#263, #265, #267) : bilan qui dit ce qui est parti et ce qui reste sur le téléphone ; une visite créée sans ses observations reste à envoyer ; un site attend que son groupe soit envoyé.
- ✅ **Pas de doublon ni de confusion** (#261, #262, #266, #253) : un site créé sur le téléphone n'est plus doublé ni confondu avec un site du serveur au téléchargement ; un objet dont la réponse du serveur s'est perdue n'est pas renvoyé (recherche par UUID). Testé sur téléphone en coupant le serveur à chaque étape (2.17.6 et 2.18.0).
- ✅ **Tous les champs du protocole dans les formulaires** (#270) : comme sur le web (monitoring 1.3 et 1.4), un champ qui a un widget est affiché même s'il n'est pas dans `display_properties`, qui ne sert plus qu'à l'ordre. Exemple : « Commentaires » apparaît enfin sur les visites de craves, chronoventaire, osmodermes et ligne_lecture. Seul écart restant : les **médias** (photos), que l'app ne sait pas encore envoyer, ne sont pas proposés.
- ✅ **Écrevisses** : une liste d'observateurs déclarée par un identifiant numérique (`code_list: 1`) ne fait plus disparaître les champs de base du site et de la visite (régression trouvée avant sortie).
- ✅ **Champ « Modules » des groupes** : il n'est plus demandé (le web le préremplit avec le module courant, l'app rattache le groupe au module à l'envoi) ; il bloquait l'enregistrement d'un groupe POP ou blaireau depuis #270.
- ✅ **Visite d'un protocole sans observations** (craves, apollons, osmodermes) : après « Enregistrer », la fiche de la visite remplace le formulaire ; « Retour » ne ramène plus au formulaire rempli.
- ✅ **Noms des observateurs dans le tableau des visites** d'un site (#258), au lieu de « 2 observateurs ».
- ✅ **Gros protocoles** (#243) : sites et groupes téléchargés par pages de 1 000 (24 000 sites d'un bloc : 154 s au serveur, au-delà du délai de l'app, d'où l'échec) et enregistrés par lots (avant : relecture de tous les groupes pour chaque groupe, trois requêtes par site). Sur PC, enregistrement de 2 000 groupes et 24 000 sites : 18 s → 0,8 s ; « Mettre à jour les données » : 4,6 s → 1,6 s. Sur téléphone (Pixel 6a, 2 000 groupes, 24 000 sites) : téléchargement complet en ~85 s, dont 74 s d'attente du serveur. Corrigés au passage : module marqué téléchargé avant ses sites (« Ouvrir » sur un module vide), liste de l'accueil qui lisait tous les sites à chaque rafraîchissement (écran figé), index des sites par groupe (migration 33), tri des groupes et marqueurs de la carte recalculés à chaque reconstruction ou position GPS. Le journal donne les durées serveur / enregistrement / ouverture. Banc : `.github/geonature-e2e/big_volume.sh`, `test/perf/`, scénario `real_big_volume_e2e_test.dart`.

### `v1.3.1`
- ✅ **Recherche de taxons** : pastille « valide » (verte, nom en gras) ou « synonyme » (orange, nom en gris) devant chaque résultat ; liste des résultats plus haute.

### `v1.3.0`
- ✅ **Recherche de taxons affichée comme sur le web** : chaque résultat donne le nom valide, le rang et le code (`Triturus alpestris = Ichthyosaura alpestris (Laurenti, 1768) - [ES - 121]`), les synonymes ne sont plus indiscernables.
- ✅ **Listes de nomenclatures restreintes comme sur le web** : `filters` (datalist) et `cd_nomenclatures` (widget nomenclature) sont appliqués. Exemple : le stade de vie de POPAmphibien ne propose plus que les 6 stades du protocole au lieu de toute la nomenclature STADE_VIE.

### Depuis `v1.1.1`
- ✅ **Correctifs des formulaires (audit septembre 2026)**, vérifiés contre le module web 1.3.0 et les configurations réelles de [protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi) (voir [Bugs corrigés](#bugs-corrigés-audit-septembre-2026)) :
  - nouvel **interpréteur JavaScript** pour `hidden`, `required` et les règles `change` : parenthèses, `!( … )`, `'2' == 2`, comparaisons avec un champ vide, `includes()`, arithmétique… donnent le même résultat que sur le web ;
  - enregistrement des visites avec une nomenclature simple (erreur « `_Map` is not a subtype of `num?` », module blaireautière) ;
  - widget `multiselect` (cases à cocher) et choix du groupe de sites à la création d'un site depuis l'onglet Sites ;
  - valeurs fixes des champs masqués (`hidden: true` + `value`, ex. taxon unique) enregistrées ;
  - nomenclatures à choix multiple conservées à l'enregistrement (observations, sites, groupes) ; clé web `multi_select` reconnue ;
  - règles `change` conservées au format d'origine (plus de perte des `const`/`patchValue` hors `if`) ;
  - contexte des expressions aligné sur le web : taxon en objet (`value.cd_nom.cd_nom`), `meta.nomenclatures`.
- ✅ Version de l'application affichée en bas de l'écran d'accueil (« Monitoring vX.Y.Z »)
- ✅ Dialogue « Informations sur la version » : version installée (lue via `package_info_plus`) en plus de la compatibilité avec le module monitoring
- ✅ Page Financeurs : l'AppBar suit le thème de l'app (suppression du vert codé en dur)

### Release `v1.1.1` (2026-05-19)
- ✅ Carte des sites pour les modules **sans groupes de sites** (+ UX de chargement)
- ✅ Onglet Sites virtualisé (`ListView.builder`) — meilleures performances sur les gros modules
- ✅ Correctifs carte : crash sur bounds dégénérés, `autoDispose` du MapViewModel, fuite GPS
- ✅ Titres de groupes cliquables, labels et FAB sur la vue groupes

### Release `v1.1.0` (2026-04-30)
- ✅ Renommage de l'app en **Monitoring** avec nouveau logo
- ✅ Badges orange pour visualiser les saisies non synchronisées
- ✅ Désinstallation de modules depuis le menu détail
- ✅ Refonte des appels d'API de synchronisation (endpoints `/refacto/` du module serveur)
- ✅ Modules mixtes : onglets **Groupes** + **Sites** (sites sans groupe parent) sur la page module (#157)
- ✅ Déterminateur (`datalist` + `type_util: "user"` mono) choisi dans la liste d'observateurs, vide au départ comme sur le web (#230)
- ✅ `min`/`max` d'un `NumberField` pouvant référencer un autre champ (`"min": "({value}) => value.count_min"`)
- ✅ Pré-remplissage aligné sur le web : seul `value` pré-remplit un champ (`default` est ignoré)

### Saisie et visualisation de géométrie de site (`v1.0.0`)
L'app gère désormais la création et l'édition de géométries de site directement depuis le mobile — fini le besoin de passer par l'interface web pour tracer une aire.

- ✅ Support `Point`, `LineString`, `Polygon` (et les variantes `Multi*` en lecture)
- ✅ Picker plein écran avec OSM en fond de carte, sommets numérotés, validation auto des polygones
- ✅ Détection et refus des polygones auto-intersectés avant envoi serveur
- ✅ Mini-carte en lecture seule sur la page de détail d'un site, avec bouton « Ajuster sur la carte »
- ✅ Calcul de distance GPS → site avec support `Point`, `LineString`, `Polygon`, `MultiPoint`, `MultiLineString`, `MultiPolygon`
- ✅ Aire sans contour propre située d'après ses sites du protocole, tous types de géométrie compris (transects POPReptile, issue #259)
- ✅ Marker bleu `Icons.my_location` superposé sur le picker et les mini-cartes pour situer l'utilisateur
- ✅ Indicateur « Calcul… » avec spinner pendant l'acquisition GPS (au lieu d'un badge qui disparaît)
- ✅ Liste des aires : badge « Calcul… » tant que la position GPS ou les géométries se chargent, puis la distance, ou « Position inconnue » pour une aire sans contour ni site du protocole (issue #260)

### Synchronisation plus robuste
- ✅ Remapping à la volée des `id_sites_group` lors du push d'un site pour éviter les conflits serveur
- ✅ Normalisation du champ `modules` des groupes de sites (corrige un bug qui rendait les groupes invisibles côté web)
- ✅ Menu burger `Mettre à jour les données` / `Téléversement` testés en E2E réel contre un GeoNature local

### Infrastructure de tests
- ✅ **29 scénarios E2E réels** (22 fichiers dans `integration_test/scenarios_real/`) contre un GeoNature local : auth, module, sites, groupes, visites, observations, synchronisation, aller-retour complet sur n'importe quel protocole, droits (13 comptes, #257), plusieurs observateurs (#230), téléversements coupés (#263-#267), gros volume (#243). Avant une release, ils tournent sur téléphone pour 12 protocoles, sur GeoNature 2.18 et 2.17 (voir [E2E_REAL_API_TESTS.md](E2E_REAL_API_TESTS.md#campagne-avant-une-release))
- ✅ **57 scénarios E2E mock** (12 fichiers dans `integration_test/scenarios/`, dont 19 de non-régression des formulaires dans `audit_bugs_e2e_test.dart`) avec bases in-memory et interceptor Dio, lancés sur émulateur Pixel 6 (API 35) via `scripts/run_device_test.sh`
- ✅ Helpers communs pour dismiss de dialogs bloquants et attente de fin de sync post-login
- ✅ **Plus de 2 000 tests unitaires et de widgets** (`flutter test test/`, décembre 2026), dont un corpus de 1 330 évaluations d'expressions comparées à JavaScript (`test/fixtures/js_expressions_corpus.json`), des tests de performance sur 24 000 sites (`test/perf/`) et un garde-fou d'architecture (`test/architecture/`)

### Expressions conditionnelles et règles de changement (rappel)
L'application supporte les **validations conditionnelles dynamiques** avec évaluation des expressions JavaScript pour `required` et `hidden` (astérisque rouge mis à jour en temps réel, champs cachés ignorés par la validation), ainsi que les **règles `change`** (mise à jour automatique de champs, ex. `presence = "Non"` → `cd_nom` fixé).

**Exemple d'utilisation :**
```json
{
  "Heure_debut": {
    "type_widget": "time",
    "attribut_label": "Heure de début",
    "required": "({value}) => value.accessibility === 'Oui'",
    "hidden": "({value}) => value.accessibility === 'Non'"
  }
}
```

## 🚀 Types de Champs Supportés

> ℹ️ **Où déclarer les attributs ?** Les attributs `value`, `min`, `max`, `description`, `code_nomenclature_type`, `filters` et les expressions `required` ne sont lus que dans la partie **`specific`** de la configuration d'un objet. Pour un champ `generic`, seuls `attribut_label`, `type_widget`, `type_util`, `hidden`, `required` (booléen uniquement), `api`, `multiple`, `values`, `change`… sont conservés (voir la section « Limitations Connues »).

### 📝 Champs de Base

#### TextField - Saisie de texte simple
```json
{
  "participants_nom": {
    "type_widget": "text",
    "attribut_label": "Participant(s) nom",
    "required": false
  }
}
```

#### TextField_multiline - Saisie de texte multiligne
```json
{
  "comments": {
    "type_widget": "textarea",
    "attribut_label": "Commentaire",
    "required": false
  }
}
```

#### NumberField - Saisie numérique avec validation
```json
{
  "temperature": {
    "type_widget": "number",
    "attribut_label": "Température de l'air (°C)",
    "required": true,
    "min": 0,
    "max": 60
  }
}
```

- ✅ `min` / `max` : nombre, chaîne numérique (`"5"`) ou référence à un autre champ (`"({value}) => value.count_min"`). Toute autre expression est ignorée (la borne est désactivée).
- ✅ **Décimaux et négatifs** acceptés, comme sur le web : `12.5`, `12,5` (virgule) et `-3.5`. Une valeur entière est enregistrée en entier, une valeur décimale en décimal. Clavier numérique avec signe moins et séparateur décimal.
- ✅ `step` (PnX-SI/GeoNature#4478) : la valeur doit vérifier `(valeur - min) % step == 0` (base 0 sans `min`). `step: 1` impose des entiers et retire le séparateur décimal du clavier.

### 🎯 Champs de Sélection

#### DropdownButton - Liste déroulante simple
```json
{
  "periode": {
    "type_widget": "select",
    "values": ["Nocturne", "Diurne"],
    "attribut_label": "Période",
    "required": true
  }
}
```
`values` accepte des chaînes ou des objets `{"value": ..., "label": ...}`. La valeur est stockée sous forme de chaîne.

#### DatalistField - Sélection avec recherche
```json
{
  "methode_prospection": {
    "type_widget": "datalist",
    "multiple": true,
    "attribut_label": "Méthode de prospection",
    "values": ["Par observation directe", "Par plaques"],
    "required": "({value}) => value.accessibility === 'Oui'",
    "hidden": "({value}) => value.accessibility === 'Non'"
  }
}
```

Comportement selon la configuration :

| Configuration datalist | Rendu | Statut |
|------------------------|-------|--------|
| `values` statiques, `multiple: false` | Autocomplete avec recherche | ✅ |
| `values` statiques, `multiple: true` | Liste de cases à cocher (valeurs stockées en `List<String>`) | ✅ (⚠️ `required` non bloquant, voir limitations) |
| `api: "nomenclatures/nomenclature/XXX"` ou `type_util: "nomenclature"` | Redirigé vers **NomenclatureSelector** | ✅ |
| `type_util: "user"` | Choix dans la liste d'observateurs du module, une personne ou plusieurs selon `multiple` (voir [Champs « personne »](#champs--personne---observateurs-observateur-principal-déterminateur-230)) | ✅ |
| `type_util: "taxonomy"` | Redirigé vers **TaxonSelector** | ✅ |
| `type_util: "dataset"` | Redirigé vers **DatasetSelector** | ✅ |
| Autre `api` (habitats, listes monitoring…) | Liste **vide** : les données d'API ne sont pas chargées | ❌ |
| `values` en objets avec d'autres clés que `value`/`label` (`keyValue`/`keyLabel`) | Libellés vides | ❌ |

#### RadioButton - Boutons radio pour choix unique
```json
{
  "chevelu_racinaire": {
    "type_widget": "radio",
    "values": ["oui", "non"],
    "required": true,
    "value": "non",
    "attribut_label": "Chevelu racinaire"
  }
}
```
- ✅ Disposition horizontale automatique si ≤ 4 options courtes, verticale sinon
- ⚠️ `values` doit contenir des scalaires : un objet `{"value", "label"}` est affiché tel quel (`{value: …, label: …}`) — sauf pour un champ taxonomique en radio (`cd_nom` avec `values` `[{value: <cd_nom>, label}]`), qui est géré

#### Checkbox - Cases à cocher
```json
{
  "en_vol": {
    "type_widget": "bool_checkbox",
    "attribut_label": "Observé en vol",
    "description": "Observé en vol",
    "value": false
  }
}
```
- ✅ `checkbox` est accepté comme alias de `bool_checkbox`
- ℹ️ La case est initialisée à `false` si aucune `value` n'est fournie (la clé `default` est ignorée) : la valeur `false` est donc toujours enregistrée
- ⚠️ Pas de validation `required` sur une case à cocher

### 📅 Champs Date/Heure

#### DatePicker - Sélecteur de date
```json
{
  "visit_date_min": {
    "type_widget": "date",
    "attribut_label": "Date du passage",
    "required": true
  }
}
```
- ✅ Stockage `YYYY-MM-DD`, affichage `jj/MM/aaaa` (formulaire et pages de détail)
- ✅ `type_util: "date"` sans `type_widget` → DatePicker
- ✅ `visit_date_min` ne peut pas être dans le futur
- ⚠️ Plage de sélection limitée à 2000–2100 ; pas de contrôle `visit_date_max ≥ visit_date_min`
- ⚠️ En édition, une date existante est affichée brute (`2026-05-01…`) tant qu'elle n'est pas re-sélectionnée

#### TimePicker - Sélecteur d'heure
```json
{
  "time_start": {
    "type_widget": "time",
    "attribut_label": "Heure de début",
    "required": "({value}) => value.accessibility === 'Oui'"
  }
}
```
Valeur stockée au format `HH:MM`.

### 🧬 Champs Spécialisés GeoNature

#### TaxonSelector - Sélection d'espèces avec recherche
```json
{
  "cd_nom": {
    "type_widget": "taxonomy",
    "attribut_label": "Espèce observée",
    "multiple": false,
    "id_list": "__MODULE.ID_LIST_TAXONOMY",
    "application": "TaxHub",
    "required": true,
    "type_util": "taxonomy"
  }
}
```
- ✅ Recherche hors-ligne dans les taxons téléchargés (à partir de 3 caractères), filtrée par la liste du champ (`id_list` ou `api: "taxref/allnamebylist/<id>"`) sinon par `__MODULE.ID_LIST_TAXONOMY`
- ✅ Suggestions (chips) issues de la liste taxonomique quand le champ est vide
- ✅ **Résultats affichés comme sur le web** (autocomplétion TaxHub) : `nom trouvé = nom valide - [rang - code]`, nom valide (avec auteur) en italique. Un synonyme se distingue ainsi du nom valide, même quand ils partagent le nom vernaculaire (ex. `Ichthyosaura alpestris apuanus = Ichthyosaura alpestris apuana (Bonaparte, 1839) - [SSES - 1017213]`) :
  - une ligne par nom scientifique (synonymes compris, code `cd_nom`) et une ligne vernaculaire pour le seul taxon valide (code `cd_ref`) ;
  - pastille de statut devant chaque ligne : « valide » (verte, nom en gras) ou « synonyme » (orange, nom en gris), propre au mobile ; la liste occupe jusqu'à 40 % de la hauteur de l'écran ;
  - recherche sans accents ni casse sur toute la ligne (un synonyme se trouve aussi par son nom valide ou par son code), tri par pertinence (trigrammes, comme `similarity()` de PostgreSQL) puis noms valides d'abord, 20 lignes au plus ;
  - une fois le taxon choisi, le champ affiche son nom valide avec auteur ; le code enregistré reste le `cd_nom` de la ligne choisie ;
  - `taxonomy_display_field_name` ne s'applique plus à la recherche (le web ne l'y utilise pas) ;
  - le rang n'est stocké qu'à partir de cette version : avant une nouvelle synchronisation des taxons, la ligne affiche `[code]` sans le rang ;
  - lignes, pertinence et ordre identiques au web sur 29 recherches : voir [`scripts/protocoles_audit`](../scripts/protocoles_audit/README.md).
- ✅ Valeur stockée : `cd_nom` (entier)
- ❌ `multiple: true` non supporté (sélection d'un seul taxon)
- ⚠️ En page de détail, seul le champ nommé `cd_nom` est résolu en nom de taxon ; un autre champ taxonomique affiche le `cd_nom` brut

#### NomenclatureSelector - Nomenclatures GeoNature

**Sélection simple** (dropdown) :
```json
{
  "id_nomenclature_statut_observation": {
    "type_widget": "nomenclature",
    "attribut_label": "Statut d'observation",
    "code_nomenclature_type": "STATUT_OBS",
    "required": true,
    "type_util": "nomenclature"
  }
}
```

ou avec API :
```json
{
  "id_nomenclature_typ_denbr": {
    "type_widget": "datalist",
    "attribut_label": "Type de dénombrement",
    "api": "nomenclatures/nomenclature/TYP_DENBR",
    "application": "GeoNature",
    "keyValue": "id_nomenclature",
    "keyLabel": "label_fr",
    "data_path": "values",
    "type_util": "nomenclature",
    "required": "({value}) => value.presence === 'Oui'",
    "hidden": "({value}) => value.presence === 'Non'"
  }
}
```

- ✅ Type de nomenclature déduit de `code_nomenclature_type`, sinon de l'`api` (`nomenclatures/nomenclature/<TYPE>`)
- ✅ Libellé affiché : `label_fr` → `label_default` → `cd_nomenclature` (`keyLabel` / `keyValue` / `data_path` sont ignorés)
- ✅ Valeur envoyée au serveur : `id_nomenclature` (entier)
- ✅ Liste restreinte comme sur le web (GeoNature 2.17) :
  - widget `datalist` + `filters` (ex. `{"cd_nomenclature": ["Co", "Es"]}`, ou sur `label_fr`, `label_default`, `mnemonique`…) : seules les valeurs listées sont proposées, **dans l'ordre du filtre** ;
  - widget `nomenclature` + `cd_nomenclatures` (ex. `["0", "1", "2", "3"]`) : seuls ces codes sont proposés ; `filters` n'y est pas lu, pas plus que sur le web ;
  - une valeur déjà enregistrée qui sort de la liste reste proposée en fin de liste, pour ne pas l'effacer en modifiant une donnée ancienne ;
  - écarts avec le web : un code répété dans `filters` n'apparaît qu'une fois ; avec `cd_nomenclatures`, le web trie par `label_default`, le mobile garde l'ordre de la liste téléchargée ;
  - libellés affichés identiques au web sur 50 des 51 champs restreints de protocoles_suivi (le 51ᵉ, RHOMEOFlore, utilise un type de nomenclature propre au protocole, absent du serveur de test) : voir [`scripts/protocoles_audit`](../scripts/protocoles_audit/README.md).

**Sélection multiple** (checkboxes) :
```json
{
  "methode_de_prospection": {
    "type_widget": "datalist",
    "attribut_label": "Méthode(s) de prospection",
    "api": "nomenclatures/nomenclature/METHODE_PROSPECTION",
    "application": "GeoNature",
    "keyValue": "id_nomenclature",
    "keyLabel": "label_fr",
    "multiple": true,
    "data_path": "values",
    "type_util": "nomenclature",
    "required": "({value}) => value.accessibility === 'Oui'",
    "hidden": "({value}) => value.accessibility === 'Non'"
  }
}
```

**Compatibilité avec `required` et `hidden` :**
- ✅ Visibilité conditionnelle avec `hidden` (expressions JavaScript)
- ✅ Astérisque et message « requis » dynamiques avec `required`
- ⚠️ Le message « requis » est **informatif** : il ne bloque pas l'enregistrement (le sélecteur multiple n'est pas un `FormField`)
- ✅ Sélection multiple déclarée par `multiple: true` (datalist) ou `multi_select: true` (widget `nomenclature` du web)
- ✅ Liste d'IDs conservée à l'enregistrement pour tous les objets (corrigé en septembre 2026 : les champs `id_nomenclature_*` des observations, sites et groupes perdaient leur sélection)
- ✅ Les valeurs sélectionnées sont sauvegardées dans un tableau d'IDs de nomenclatures et affichées par libellés en page de détail

> 📘 **Documentation complète** : Voir [MULTIPLE_NOMENCLATURE_SELECTOR.md](MULTIPLE_NOMENCLATURE_SELECTOR.md) pour plus de détails sur la sélection multiple de nomenclatures.

#### DatasetSelector - Sélection de jeux de données
```json
{
  "id_dataset": {
    "type_widget": "dataset",
    "type_util": "dataset",
    "hidden": "({meta}) => meta.dataset && Object.keys(meta.dataset).length == 1"
  }
}
```
- ✅ Détection par `type_widget: "dataset"` ou `type_util: "dataset"`
- ✅ Jeux de données du module où le compte connecté peut saisir des visites, comme le web (voir [Permissions](#-permissions-257)) ; hors ligne, **sélection automatique s'il n'y en a qu'un**
- ✅ Affiché même si le protocole ne le cite pas dans `display_properties` (#270) : on choisit le jeu de données de la visite quand le module en a plusieurs
- ✅ Pour une visite, si aucun jeu n'est choisi, le premier jeu du module est utilisé à l'enregistrement
- ℹ️ L'expression `hidden` ci-dessus ne masque pas le champ : `meta.dataset` n'est pas fourni (le web ne le renseigne que par effet de bord de cache). Le champ reste visible et pré-sélectionné s'il n'y a qu'un jeu de données

#### Champs « personne » : observateurs, observateur principal, déterminateur (#230)
Tous les champs qui désignent des personnes se choisissent dans la **liste d'observateurs du module**, comme sur le web :
- `"type_widget": "observers"` (ou champ nommé `observers`) : plusieurs personnes ;
- `"type_widget": "datalist"` + `"type_util": "user"` : une personne (ex. « Observateur principal » `id_inventor`, « Déterminateur »), ou plusieurs si `multiple` / `multi_select` (ex. « Déterminateurs » des Pelotes de réjection).

```json
{
  "observers": {
    "type_widget": "observers",
    "type_util": "user",
    "code_list": "obsocctax",
    "multi_select": true,
    "attribut_label": "Observateurs",
    "required": true
  },
  "id_inventor": {
    "type_widget": "datalist",
    "type_util": "user",
    "api": "users/menu/__MODULE.ID_LIST_OBSERVER",
    "keyValue": "id_role",
    "attribut_label": "Observateur principal",
    "required": true
  }
}
```

Comportement :
- **Liste utilisée** : celle du champ, comme le web : `api` (`users/menu/<id>`), sinon `code_list` (`users/menu_from_code/<code>`), sinon la liste du module (`__MODULE.ID_LIST_OBSERVER`). Les listes sont téléchargées avec le module et à chaque « Mettre à jour les données » (étape « Observateurs »), et utilisables hors ligne.
- **Création** : les **observateurs** (quel que soit leur widget) et l'**observateur principal** (`id_inventor`) partent de l'utilisateur connecté, coché d'office ; on ajoute les personnes qui accompagnent (dialogue à cases, recherche au-delà de 8 personnes) et on peut se décocher soi-même (saisie pour un autre). S'il n'est pas dans la liste, l'utilisateur connecté y est ajouté. Les autres champs « personne » (déterminateur, descripteur, opérateur…) restent **vides, à choisir**, comme sur le web.
- **Observateurs par défaut** (menu ☰ → « Observateurs par défaut ») : on choisit une fois les personnes avec qui on part sur le terrain, parmi toutes les listes d'observateurs téléchargées. Elles sont cochées d'office, avec l'utilisateur connecté, dans les observateurs de chaque nouvelle saisie, si la liste du protocole les propose ; on peut les retirer au cas par cas. Elles ne touchent ni le déterminateur ni l'observateur principal, ni une saisie déjà enregistrée qu'on modifie. Réglage propre au téléphone, effacé à la déconnexion. Le web n'a pas d'équivalent.
- **Saisies enchaînées** (« Enchaîner les saisies ») : comme sur le web, les champs listés dans `keep` de la configuration sont repris d'une saisie à la suivante (ex. `observers` des visites de POPAmphibien, `determiner` des observations STERF) ; les autres repartent de zéro (observateurs : utilisateur connecté et observateurs par défaut).
- **Modification, pages de détail et tableau des visites d'un site** : noms affichés, tels que UsersHub les donne (`nom_complet`) (#258). Une personne absente des listes téléchargées (module téléchargé avec une version antérieure à la v1.4.0, personne retirée de la liste) s'affiche « Observateur #id » jusqu'au prochain « Mettre à jour les données ».
- **Champ obligatoire vidé** : l'enregistrement est bloqué (« Choisissez au moins une personne »).
- **Observateurs facultatifs vidés** (ex. Craves) : la visite est enregistrée sans observateur, comme sur le web. Observateurs absents du formulaire (champ caché) : l'utilisateur connecté.
- **Écart volontaire avec le web** : GeoNature 2.18 (monitoring 1.4) ne coche plus l'utilisateur connecté dans les observateurs d'une nouvelle visite (2.17 le faisait) ; l'app continue de le cocher. Écrevisses et Osmodermes donnent un numéro de liste dans `code_list` : le web n'y trouve aucune personne, l'app prend la liste du module.
- **Liste pas encore téléchargée** (module téléchargé avec une version précédente) : message invitant à mettre à jour les données ; l'utilisateur connecté reste proposé.
- **Droits** : le serveur applique les droits « mes données » aux observateurs. Une visite saisie sur le mobile avec un collègue comme observateur est visible et modifiable par ce collègue sur le web s'il a la portée 1 (vérifié par `real_observers_e2e_test`).

#### Champs non supportés
- ❌ **`medias`** : le parseur le mappe vers `MediaUploadField`, mais aucun widget n'existe → il est rendu comme un **simple champ texte** (aucun upload de fichier/photo)
- ❌ **`html`** : exclu du formulaire (comme sur le web)
- ℹ️ **Tout `type_widget` inconnu** (ou absent sur un champ `specific`) → champ texte simple

## 🔐 Permissions (#257)

L'app propose les mêmes créations que le web, compte par compte.

- **Droits lus sur le serveur** : à chaque synchronisation des modules, les droits du compte connecté par module et par objet (groupes de sites, sites, visites) sont lus dans `/gn_commons/modules`, la route utilisée par le web, et gardés sur le téléphone (hors ligne).
- **Boutons de création** (groupe, site, visite, observation, complément, propositions d'enchaîner, carte) : affichés seulement si le droit de création (C) a une portée supérieure à 0, comme le bouton « Ajouter » du web. Droits jamais reçus (serveur ancien, première ouverture hors ligne) : rien n'est masqué, le serveur tranche à l'envoi.
- **Jeux de données** : seuls ceux où le compte peut saisir des visites du module sont proposés (`POST /meta/datasets` avec `create = <module>.MONITORINGS_VISITES`, la requête du formulaire web). Aucun : message clair au lieu d'un formulaire impossible à enregistrer. Visite modifiée dont le jeu n'est plus ouvert : il faut en choisir un autre.
- **Lecture** : les groupes et sites listés sont ceux que le serveur renvoie au compte (portées 1, 2, 3, droits hérités d'un groupe d'utilisateurs).
- **Changement de compte** : les droits du compte précédent sont effacés à la déconnexion.
- **Modification et suppression** : inchangées, limitées aux objets créés sur le téléphone et pas encore envoyés (choix de synchronisation) ; visites et observations ne sont jamais téléchargées.

**Comparaison au web** : banc `.github/geonature-e2e/permissions/` (13 comptes aux droits différents : lecture seule, « mes données », mon organisme, tout, sans jeu de données, sans module, droits hérités d'un groupe…). `web_reference.py` relève ce que le web autorise et vérifie que le serveur accepte ou refuse comme il l'annonce ; le test sur téléphone `real_permissions_e2e_test` vérifie, compte par compte, que l'app propose les mêmes créations, jeux de données, groupes et sites. Vert sur GeoNature 2.17.6 et 2.18.0. Plusieurs observateurs aux droits différents : `real_observers_e2e_test` (voir [Champs « personne »](#champs--personne---observateurs-observateur-principal-déterminateur-230)). Mode d'emploi dans le README du banc.

## 🔄 Synchronisation : téléchargement et téléversement

Deux actions du menu ☰ :
- **« Mettre à jour les données »** (serveur → téléphone) : modules, configuration, nomenclatures, taxons, jeux de données, listes d'observateurs, droits, groupes de sites et sites. Les visites et observations ne sont jamais téléchargées.
- **« Téléversement »** (téléphone → serveur) : module par module, dans l'ordre groupes de sites, sites, visites, observations, détails.

### Téléversement interrompu (#263, #265, #267)
- **Bilan réel** : pour chaque type de saisie, « Envoyés à GeoNature » et « Restent sur ce téléphone », calculés objet par objet (plus de chiffres estimés). Titre « Téléversement incomplet » ou « non effectué » au lieu de « Échec », avec une phrase qui dit où sont les données ; « Que faire ? » ouvre l'aide.
- **Visite à moitié envoyée** (#265) : une visite créée sur le serveur dont les observations ne sont pas toutes parties reste « à téléverser » ; la reprise envoie les observations restantes sur la même visite, et ses observations restent protégées sur le téléphone.
- **Site d'un groupe pas encore envoyé** (#267) : le site attend que son groupe créé sur le téléphone soit envoyé, au lieu de partir avec l'identifiant local du groupe.
- Les visites et observations envoyées sont supprimées du téléphone seulement après confirmation du serveur ; les groupes et sites envoyés restent, verrouillés.

### Réponse perdue : pas de doublon (#266, #253)
- Chaque groupe, site, visite et observation porte un UUID créé sur le téléphone, envoyé dans `properties` (`uuid_sites_group`, `uuid_base_site`, `uuid_base_visit`, `uuid_observation`) et gardé par le serveur.
- Avant chaque création, l'app note l'envoi en cours (`app_metadata`, clé `upload_in_flight:`). Si la réponse se perd (coupure, appel reçu), la reprise cherche d'abord l'objet sur le serveur par son UUID (listes filtrées par `uuid_*` ; sur monitoring 1.3, lecture des observations de la visite une à une) et reprend son identifiant au lieu de le recréer.

### Objets créés sur le téléphone et « Mettre à jour les données » (#261, #262)
- Un groupe ou un site créé sur le téléphone est rapproché de sa version serveur par l'identifiant que le serveur lui a donné (`server_site_id`, `server_site_group_id`), plus par son numéro local : il n'apparaît qu'une fois, sans faux conflit (#261).
- Si son numéro local est déjà celui d'un autre site ou groupe du serveur, il est renuméroté avant le téléchargement, avec ses visites, compléments et rattachements : il n'est plus écrasé (#262).

**Tests sur téléphone** : coupures du serveur à chaque étape par `integration_test/tools/flaky_proxy.py` (7 pendant l'envoi des groupes et sites, 7 pendant les visites et observations) et scénario #261, verts sur GeoNature 2.17.6 et 2.18.0 (voir [E2E_REAL_API_TESTS.md](E2E_REAL_API_TESTS.md)).

## ❓ Aide dans l'application

Menu ☰ → **« Aide »** : rubriques dépliables, écrites pour les personnes qui saisissent sur le terrain.

| Rubrique | Contenu | Ouverte depuis |
|---|---|---|
| Saisir sur le terrain, envoyer au retour | Parcours télécharger → saisir hors ligne → téléverser ; durée du téléchargement d'un gros protocole | menu |
| Observateurs (#230, #258) | Utilisateur coché d'office, « Ajouter / retirer », observateurs par défaut, déterminateur à choisir, enchaînement, numéro affiché au lieu d'un nom | menu |
| Pourquoi je ne peux pas créer… (#257) | Boutons selon les droits du web, jeux de données ouverts en saisie, « Mettre à jour les données » après un changement de droits | menu, « En savoir plus » sous « Aucun jeu de données… » |
| Téléversement interrompu (#263, #265, #267) | Lire le bilan, relancer, visite gardée tant que ses observations ne sont pas parties, site qui attend son aire | menu, « Que faire ? » du bilan incomplet |
| Relancer sans créer de doublon (#266, #253) | Réponse perdue, identifiant unique vérifié à la reprise | menu |
| Mettre à jour avec des saisies en attente (#261, #262) | Aires et sites du téléphone gardés, reconnus après envoi, pas écrasés | menu |
| En cas de problème | « Export des logs », « Informations de connexion » | menu |

Le contenu est dans `lib/presentation/view/help/help_content.dart`. Un test (`test/presentation/view/help_page_test.dart`) vérifie que chaque libellé cité entre « » (bouton, menu, message) existe dans l'app : renommer un bouton sans mettre l'aide à jour fait échouer la suite.

## 🔄 Mapping Configuration → Widget

| Configuration JSON | Widget Flutter | Particularités |
|-------------------|----------------|----------------|
| `"type_widget": "text"` | TextField | Validation `required` |
| `"type_widget": "textarea"` | TextField_multiline | 3 lignes |
| `"type_widget": "number"` | NumberField | Décimaux et négatifs, `min`/`max` (valeur ou référence à un champ), `step` |
| `"type_widget": "date"` ou `"type_util": "date"` | DatePicker | Stockage ISO `YYYY-MM-DD`, affichage `jj/MM/aaaa` |
| `"type_widget": "time"` | TimePicker | Format `HH:MM` |
| `"type_widget": "select"` | DropdownButton | `values` chaînes ou `{value, label}` |
| `"type_widget": "datalist"` (+ `values`) | DatalistField | Recherche, simple ou `multiple` ; `api` hors nomenclature/user non chargée (sauf groupes de sites, proposés depuis la base locale) |
| `"type_widget": "multiselect"` (+ `values`) | DatalistField multiple | Cases à cocher, valeur : liste des `value` cochées |
| `"type_widget": "radio"` | RadioButton | Choix unique, valeurs scalaires |
| `"type_widget": "bool_checkbox"` / `"checkbox"` | Checkbox | Valeur booléenne, `false` par défaut |
| `"type_widget": "nomenclature"` (ou `type_util`/`api` nomenclature) | NomenclatureSelector | Simple (dropdown) ou `multiple` / `multi_select` (cases à cocher) ; liste restreinte par `filters` (datalist) ou `cd_nomenclatures` (nomenclature) |
| `"type_widget": "taxonomy"` (ou `type_util: "taxonomy"`) | TaxonSelector | Recherche hors-ligne, résultats au format web (`nom = nom valide - [rang - code]`), sélection simple |
| `"type_widget": "observers"` (ou champ nommé `observers`) | ObserverField | Plusieurs personnes de la liste d'observateurs, utilisateur connecté coché d'office |
| `"type_widget": "datalist"` + `"type_util": "user"` | CurrentUserField / ObserverField | Une personne (ou plusieurs si `multiple`) de la liste d'observateurs ; utilisateur connecté par défaut seulement pour `observers` et `id_inventor` |
| `"type_widget": "dataset"` ou `"type_util": "dataset"` | DatasetSelector | Auto-sélection si un seul jeu de données |
| `"type_widget": "medias"` | ❌ (TextField) | Pas de widget d'upload |
| `"type_widget": "html"` | — | Champ exclu |
| Autre / absent | TextField | Type par défaut |

## 🎯 Logique Conditionnelle

### Visibilité (`hidden`)
- ✅ **Booléens statiques** : `"hidden": true` ou `"hidden": false`. Un champ `hidden: true` n'est pas affiché ; s'il porte une `value`, celle-ci est enregistrée (comme sur le web)
- ✅ **Expressions JavaScript** avec la sémantique du web : opérateurs logiques et parenthèses à tous les niveaux, `==` non strict, ternaires, arithmétique, `includes()`, `.length`, `Object.keys()`, `meta.nomenclatures[…]`, taxon en objet (`value.cd_nom.cd_nom`)… (détail : [JAVASCRIPT_EXPRESSIONS.md](JAVASCRIPT_EXPRESSIONS.md))
- ✅ **Cascades et auto-références** : chaque champ est évalué avec les valeurs courantes du formulaire
- ℹ️ **Expression en erreur** (ex. `value.o.p` avec `o` vide) : champ affiché
- ⚠️ **Enregistrement** : les valeurs des champs masqués par une expression sont conservées **pendant la saisie**, mais un tel champ n'est envoyé que s'il est `required: true` (booléen) ou rempli par une règle `change`. Le web envoie toujours ces valeurs : choix délibéré de l'app, pour ne pas enregistrer une valeur saisie puis masquée

### Validation (`required`)
- ✅ **Booléens statiques** : `"required": true` ou `"required": false`
- ✅ **Expressions conditionnelles** : `"required": "({value}) => value.champ === 'valeur'"` (dans `specific` uniquement)
- ✅ **Format validations** : `"validations": {"required": true}` ou avec expressions JavaScript
- ✅ **Champs cachés** : Les champs cachés ne sont pas validés (validation ignorée automatiquement)
- ✅ **Indicateur visuel** : Affichage dynamique de l'astérisque (*) selon l'état du champ requis
- ⚠️ **Non bloquant** pour les sélections multiples (datalist `multiple`, nomenclatures multiples), les cases à cocher, `observers` et `CurrentUserField` : seuls les champs texte, nombre, date, heure, select, radio, datalist simple, nomenclature simple, taxon et dataset bloquent l'enregistrement

### Règles de changement (`change`)
- ✅ Les règles `change` d'un objet (visite, observation, site…) sont stockées **au format JavaScript d'origine** et appliquées par `ChangeRuleProcessor` : blocs `if`, `patchValue` conditionnels ou non, `const` (y compris arithmétique), ternaires, propriétés abrégées, `meta.nomenclatures`, `objForm.controls.xxx.dirty`
- ✅ Un champ fixé par une règle est conservé à l'enregistrement même s'il est caché (ex. `presence = "Non"` → `cd_nom` = Amphibia)
- ⚠️ Les règles ne sont réévaluées qu'après une modification d'un champ **texte, nombre, select, radio ou taxon** : elles ne sont pas exécutées à l'ouverture du formulaire, ni après un changement de date, heure, case à cocher, datalist, nomenclature ou jeu de données (elles le seront à la prochaine modification d'un champ déclencheur)

> 📘 Détail des règles `change` supportées : voir [JAVASCRIPT_EXPRESSIONS.md](JAVASCRIPT_EXPRESSIONS.md#règles-change--remplissage-automatique).

**Exemple complet de validation et visibilité conditionnelles** (POPReptile) :
```json
{
  "accessibility": {
    "type_widget": "radio",
    "values": ["Oui", "Non"],
    "value": "Oui"
  },
  "Heure_debut": {
    "type_widget": "time",
    "attribut_label": "Heure de début",
    "required": "({value}) => value.accessibility === 'Oui'",
    "hidden": "({value}) => value.accessibility === 'Non'"
  }
}
```

**Comportement dynamique** :
- Quand `accessibility = "Oui"` :
  - ✅ Le champ "Heure de début" est **visible**
  - ✅ Le label affiche "Heure de début **\***" (avec astérisque rouge)
  - ✅ La validation est **active** et évaluée dynamiquement
  - ✅ L'expression `required` est interprétée en temps réel

- Quand `accessibility = "Non"` :
  - ✅ Le champ "Heure de début" est **caché**
  - ✅ La validation est **désactivée** automatiquement (même si `required` est défini)
  - ✅ La valeur saisie est conservée en mémoire tant que le formulaire est ouvert, mais **n'est pas enregistrée** (champ caché non requis)

**Mise à jour en temps réel** : L'astérisque, le label et la validation s'ajustent instantanément lors des changements de valeur des champs dont dépend la condition.

> 📘 Pour la liste complète des expressions JavaScript supportées, voir [JAVASCRIPT_EXPRESSIONS.md](JAVASCRIPT_EXPRESSIONS.md)

## 📄 Affichage en Page de Détail

| Type de valeur | Affichage | Statut |
|----------------|-----------|--------|
| Texte, select, radio, heure | Valeur brute | ✅ |
| Date ISO | `jj/MM/aaaa` | ✅ |
| Nomenclature simple | Libellé (`label_fr`) | ✅ |
| Nomenclatures multiples | Libellés séparés par des virgules | ✅ |
| `cd_nom` | Nom vernaculaire ou latin selon `TAXONOMY_DISPLAY_FIELD_NAME` | ✅ |
| Groupe de sites (`id_sites_group`) | Nom du groupe | ✅ |
| Nombre égal à `0` | « Non renseigné » | ⚠️ (un comptage à 0 apparaît comme vide) |
| Booléen (`bool_checkbox`) | `true` / `false` (seul `type_widget: "checkbox"` est traduit en Oui/Non dans les tableaux) | ⚠️ |
| Observateurs et autres champs « personne » | Noms des personnes | ✅ |
| Autre champ taxonomique que `cd_nom` | `cd_nom` brut | ⚠️ |

## 📊 Statut de Test des Modules

> 📋 **Tableau complet par module** (37 protocoles : analyse des configurations, tests automatisés, retours terrain) : [MODULES_COMPATIBILITY.md](MODULES_COMPATIBILITY.md).

Avant chaque release, les scénarios E2E réels font un aller-retour complet (téléchargement, saisie, envoi, contrôle sur le serveur) sur 12 protocoles : POPAmphibien, POPReptile, Écrevisses à pattes blanches, Blaireautières, STOM, Nidification du Gypaète barbu, ChronoVentaire, Osmodermes, Craves, Apollons, Lichens bio-indicateurs et Ligne de lecture (voir [MODULES_COMPATIBILITY.md](MODULES_COMPATIBILITY.md)).

Modules validés en conditions de terrain :

| Module | Testé | Fonctionne | Notes |
|--------|-------|------------|-------|
| **POPAmphibien** | ✅ | ✅ | Écarts d'expressions avec le web (« Etat du site » demandé à chaque passage, `count_max` requis quand `count_min` est vide) corrigés en septembre 2026, vérifiés sur émulateur ; nouvelle validation terrain recommandée |
| **POPReptile** | ✅ | ✅ | Distance GPS sur transect OK (issue #154), et sur une aire qui ne contient que des transects (issue #259). Mêmes correctifs que POPAmphibien |

**Légende** : ✅ Testé et fonctionne | 🔄 Partiellement testé | ⚠️ Fonctionne partiellement | ❌ Incompatible

> ℹ️ Pour proposer la validation d'un autre module, voir la section [Processus de Test d'un Nouveau Module](#-processus-de-test-dun-nouveau-module) en fin de document, et reporter le résultat dans [MODULES_COMPATIBILITY.md](MODULES_COMPATIBILITY.md).

## ⚠️ Limitations Connues

### Fonctionnalités applicatives non couvertes
- ✅ **Permissions de création (#257)** : voir [Permissions](#-permissions-257). Modification et suppression restent limitées aux objets créés sur le mobile et pas encore envoyés (choix de synchronisation) ; le serveur refuse toujours ce qui n'est pas permis.
- ❌ **Formulaire « Individus »** : le formulaire complémentaire de suivi individuel (marquage/recapture) exposé par certains modules monitoring côté web n'est pas pris en charge — ni UI de saisie, ni sync.
- ⚠️ **Modules mixtes sites + groupes de sites** : depuis `v1.1.0` (#157), la page module affiche deux onglets **Groupes** / **Sites** lorsque le module déclare `site` dans `children_types` ou possède des sites sans groupe parent. Si `children_types` ne contient que `sites_group` et qu'aucun site orphelin n'existe, les sites ne se créent que depuis un groupe. La création de site dépend aussi de `is_editable_on_field`.
- ⚠️ **Compléments d'observation (`observation_detail`)** : saisie et affichage supportés, mais la navigation depuis une erreur de synchronisation vers un détail d'observation n'est pas implémentée (message « non implémentée »), et la couverture de tests reste inférieure à celle des visites/sites.

### Bugs corrigés (audit septembre 2026)
Les 289 expressions `hidden`/`required` (28 modules) de [PnX-SI/protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi) et du fork [Geomaticien-shf/protocoles_suivi](https://github.com/Geomaticien-shf/protocoles_suivi) ont été comparées à JavaScript : avant correction, **15 des 52 expressions distinctes** divergeaient du web et 3 reposaient sur `meta.nomenclatures`, absent de l'app. Référence : module web GeoNature Monitoring 1.3.0.

| Bug | Modules touchés | Correctif | Test de non-régression |
|---|---|---|---|
| **Visite : erreur « `_Map<String, dynamic>` is not a subtype of type `num?` » à l'enregistrement** (nomenclature simple stockée en objet, colonne `id_nomenclature_tech_collect_campanule`) ; les autres nomenclatures simples des visites partaient au serveur en objet | suivi_terriers_blaireau_gmb (remonté du terrain en v1.1.1), suivi_nardaie | Les visites passent par `FormDataProcessor.processFormData` comme les observations et sites (objet → `id_nomenclature`, `{code_nomenclature_type, cd_nomenclature}` résolu) | `test/presentation/viewmodel/site_visits_viewmodel_test.dart`, E2E blaireautière |
| Widget `multiselect` rendu en champ texte | ecrevisses_pattes_blanches, nidif_gypa, stom | Rendu en liste à cases à cocher (valeur : liste des `value` cochées, comme `pnx-multiselect`) | `test/presentation/widgets/multiselect_widget_test.dart`, E2E stom |
| « Groupe de site » obligatoire mais liste vide pour un site créé depuis l'onglet Sites du module (enregistrement impossible) | petite_chouette_montagne | Groupes du module proposés dans la liste ; groupe choisi rattaché au site | `test/presentation/widgets/site_group_field_test.dart`, `site_form_viewmodel_test.dart`, E2E petite_chouette_montagne |
| Champ `hidden: true` + `value` non enregistré (observations/visites sans taxon) | nidif_gypa, apollons, cheveches, craves, popanomaloglossus | Valeur fixe initialisée et envoyée (`DynamicFormBuilder._initializeFixedHiddenValues`) | `test/presentation/widgets/fixed_hidden_values_test.dart`, E2E popanomaloglossus |
| Nomenclatures multiples `id_nomenclature_*` supprimées à l'enregistrement | RHOMEOOdonate, RHOMEOOrthoptere, osmodermes, arbres_interet_ecologique | Listes d'IDs conservées (`FormDataProcessor.processFormData`) | `test/presentation/viewmodel/form_data_processor_test.dart`, E2E bug 1 |
| Règles `change` : `const`/`patchValue` hors `if` perdus au téléchargement | RHOMEOFlore, suivi_phytosocio (nom de site) | Règles conservées au format d'origine | `test/presentation/viewmodel/change_rule_processor_real_configs_test.dart`, E2E RHOMEOFlore |
| Parenthèses internes, `!( … )` non évalués | POPAmphibien, POPReptile, pt_ecoute_avifaune, suivi_Camphi_gmb, suivi_loutre ×2 | Interpréteur JavaScript (`JsExpressionInterpreter`) | Corpus `js_expression_interpreter_test.dart`, E2E POPAmphibien, pt_ecoute_avifaune |
| `'2' == 2` faux | pt_ecoute_avifaune | Égalité non stricte JavaScript | Corpus |
| `null > 0` vrai, opérande non reconnu → comparaison toujours vraie | POPAmphibien, POPReptile | Conversions JavaScript | Corpus, E2E bugs 4a/4b |
| `!a && b` et `&&` avec comparaisons faussés en `hidden` (normalisation) | lichens_bio_indicateurs | Normalisation supprimée | Corpus, E2E bug 3 |
| `includes()`, `-`, `*`, `%`, décimaux, négatifs non gérés | RHOMEOAmphibien | Interpréteur JavaScript | Corpus |
| Taxon comparé en entier (`value.cd_nom.cd_nom` sans effet) | suivi_Camphi_gmb, suivi_loutre ×2 | Taxon exposé en objet `{cd_nom}` aux expressions | E2E suivi_loutre |
| `meta.nomenclatures` absent | suivi_Camphi_gmb, suivi_loutre ×2, suivi_terriers_blaireau_gmb | Nomenclatures du formulaire indexées par ID | E2E suivi_loutre |
| `meta.dataset` = `id_list_taxonomy` | 11 modules (`id_dataset`) | Retiré (non fourni, comme le plus souvent sur le web) | — |
| `value['a'] \|\| value['b']` lu comme un seul accès | aucun (latent) | Interpréteur JavaScript | Corpus, E2E bug 2 |
| Nomenclature multiple avec ID en chaîne : plantage | aucun connu | Conversion tolérante | `multiple_nomenclature_initial_value_test.dart` |

> 🧪 Tests sur émulateur : [`integration_test/scenarios/audit_bugs_e2e_test.dart`](../integration_test/scenarios/audit_bugs_e2e_test.dart) (19 scénarios, dont des extraits de configurations réelles), lancés avec `scripts/run_device_test.sh`.

> ℹ️ **Config à signaler aux auteurs** : `petite_chouette_montagne` compare `value.cd_nom != 3507`, alors que le taxon est un objet dans le formulaire web ; ses champs se comportent donc de la même façon (non conforme à l'intention) sur le web et sur mobile.

**Fork Geomaticien-shf** : `master` est identique à PnX-SI ; les branches `dev/POPAmphibien` et `dev/POPReptile` ne modifient que les exports SQL. Deux nouveaux modules :
- **popanomaloglossus** : compatible depuis la correction des champs masqués à valeur fixe.
- **cmr_cistude** (capture-marquage-recapture) : **non supporté**. Il repose sur les objets `individual` et `marking` et sur le widget `individuals` (rendu en champ texte) ; il utilise aussi `medias` (champ texte), une datalist d'habitats (`habref`, liste vide) et la variable `__MODULE.CD_NOM`, que l'app ne substitue pas.

### Configuration GeoNature partiellement lue
- ⚠️ **Champs `generic`** : `required` y est converti en booléen (une expression devient `false`) et `value`, `min`, `max`, `description`, `code_nomenclature_type`, `filters` n'y sont pas repris dans le schéma du formulaire — seuls les champs `specific` les exploitent (exception : `id_list` et `value` des champs taxonomiques).
- ❌ **Attributs ignorés** : `default` (volontairement, comme sur le web), `definition` (pas d'infobulle), `filters` hors nomenclatures (listes de valeurs fixes, habitats), `keyValue` / `keyLabel` / `data_path` / `application`, `designStyle`, `nullDefault`.
- ℹ️ **Type de site** (`id_nomenclature_type_site` masqué avec `value`, présent dans presque tous les modules) : géré par le champ `types_site` du formulaire de site (premier type du module par défaut), et non par la valeur fixe.
- ⚠️ **`meta` dans les expressions** : `meta.nomenclatures` et `meta.bChainInput` sont fournis ; `meta.parents` est partiel, `meta.dataset` et `meta.id_role` sont absents.
- ⚠️ **`__MODULE.CD_NOM`**, `__MODULE.TYPES_SITE` et `__MODULE.IDS_TYPE_SITE` ne sont pas substitués (les autres variables `__MODULE.*` le sont).

### Types de Widgets Manquants
- ❌ **Champs de fichiers/médias** : `medias` rendu en champ texte, pas d'upload d'images ou documents
- ❌ **Datalist alimentées par API** (hors nomenclatures, personnes et groupes de sites) : liste vide (habitats `habref`, #202)
- ❌ **Sélection multiple de taxons**
- ❌ **Champs avancés** : Couleurs, sliders, ranges
- ❌ **Composants complexes** : Tables dynamiques, formulaires imbriqués

### Validation Avancée
- ⚠️ **Validations cross-champs** : limitées aux bornes `min`/`max` référençant un autre champ et à la date de début non future ; pas de contrôle `date_max ≥ date_min` ni de règle générique entre champs
- ⚠️ **`required` non bloquant** sur les sélections multiples, cases à cocher et champs utilisateur (voir [Validation](#validation-required))
- ⚠️ **Datalist simple** : un texte tapé sans choisir une option passe la validation `required` mais n'est pas enregistré
- ❌ **Validations asynchrones** : Pas de vérification côté serveur en temps réel
- ❌ **Messages d'erreur personnalisés** : Limités aux messages par défaut (« Ce champ est requis », bornes min/max…)

### Performance
- ⚠️ **Rebuild complet** : chaque modification reconstruit tout le formulaire et réévalue toutes les expressions `hidden`/`required`
- ⚠️ **Pas de lazy loading** : tous les champs sont générés d'emblée dans une seule carte (`Column`, pas de `ListView.builder`)
- ⚠️ **Cache limité** : les règles `change` et les nomenclatures sont mises en cache, mais le schéma unifié est régénéré à chaque ouverture de formulaire et plusieurs fois par page de détail

## 🔧 Architecture Technique

### Stack Technologique
- **Framework** : Flutter 3.47.7 (Dart 3.13.5)
- **Architecture** : Clean Architecture (Domain/Data/Presentation)
- **State Management** : Riverpod
- **Base de données locale** : Drift (SQLite, schéma version 33)
- **Carte** : `flutter_map` 8.x + tuiles OpenStreetMap
- **Localisation** : `geolocator` 14.x
- **HTTP** : Dio 5.x
- **Navigation** : GoRouter (routes d'auth) + Navigator.push (reste)
- **Modèles** : Freezed (immutable)

### Pipeline de Traitement des Formulaires

```
Configuration JSON (GeoNature)
    ↓ (téléchargement du module : stockage tel quel, sans conversion)
    ↓
FormConfigParser.generateUnifiedSchema()
    ↓ (fusion generic + specific, substitution __MODULE.*, tous les champs à widget, ordre selon display_properties (#270))
    ↓
DynamicFormBuilder (State Management)
    ↓
    ├─→ _buildEvaluationContext() : {value (taxon en objet), meta (nomenclatures…)}
    │
    ├─→ FormDataProcessor.isFieldRequired() / isFieldHidden()
    │   └─→ HiddenExpressionEvaluator → JsExpressionInterpreter
    │
    └─→ ChangeRuleProcessor.processChangeRules()
        └─→ ChangeExpressionEvaluator (analyse des règles)
            └─→ JsExpressionInterpreter (conditions, const) → patchValue
    ↓
Widgets Flutter dynamiques (mise à jour en temps réel)
    ↓
DynamicFormBuilder.getFormValues() (champs cachés filtrés, valeurs fixes incluses)
    ↓
FormDataProcessor.processFormData() (nomenclatures → id ou liste d'id, cd_nom → int)
    ↓
ViewModels (visite / observation / site) → base locale Drift → synchronisation
```

> ℹ️ **Note technique** : `hidden`, `required` et les conditions/expressions des règles `change` passent toutes par le même interpréteur, `JsExpressionInterpreter`.

### Fichiers Clés

#### Core Layer
- **[`lib/core/helpers/form_config_parser.dart`](../lib/core/helpers/form_config_parser.dart)** :
  - Parsing et fusion des configurations JSON (`generic` + `specific`)
  - Détermination du widget (`determineWidgetType`) et génération du schéma unifié
  - Tri des champs selon l'ordre d'affichage

- **[`lib/core/helpers/js_expression_interpreter.dart`](../lib/core/helpers/js_expression_interpreter.dart)** :
  - Interpréteur d'expressions JavaScript (analyse lexicale et syntaxique, sémantique JS)
  - Accepte aussi les anciennes formes converties au format Dart

- **[`lib/core/helpers/hidden_expression_evaluator.dart`](../lib/core/helpers/hidden_expression_evaluator.dart)** :
  - Point d'entrée des expressions `hidden`, `required` et des conditions `change`

- **[`lib/core/helpers/change_expression_evaluator.dart`](../lib/core/helpers/change_expression_evaluator.dart)** :
  - Parsing des règles `change` JavaScript et évaluation de leurs conditions
  - Résolution des valeurs `patchValue` (y compris nomenclatures)

#### Data Layer
- **[`lib/data/repository/modules_repository_impl.dart`](../lib/data/repository/modules_repository_impl.dart)** :
  - Téléchargement et stockage de la configuration du module (sans conversion des expressions)

#### Presentation Layer
- **[`lib/presentation/viewmodel/form_data_processor.dart`](../lib/presentation/viewmodel/form_data_processor.dart)** :
  - **Méthode `isFieldRequired()`** : Évaluation dynamique des champs requis
  - **Méthode `isFieldHidden()`** : Évaluation dynamique de la visibilité
  - Traitement des données de formulaire avant sauvegarde (`processFormData`) et avant affichage (`processFormDataForDisplay`)
  - Conversion des nomenclatures et taxonomies

- **[`lib/presentation/viewmodel/change_rule_processor.dart`](../lib/presentation/viewmodel/change_rule_processor.dart)** :
  - Application des règles `change` après modification d'un champ

- **[`lib/presentation/widgets/dynamic_form_builder.dart`](../lib/presentation/widgets/dynamic_form_builder.dart)** :
  - Construction dynamique des formulaires
  - Gestion de l'état des champs
  - Mise à jour en temps réel des validations
  - Affichage de l'astérisque (*) pour les champs requis

- **[`lib/presentation/widgets/property_display_widget.dart`](../lib/presentation/widgets/property_display_widget.dart)** et **[`lib/presentation/view/base/detail_page.dart`](../lib/presentation/view/base/detail_page.dart)** :
  - Affichage des propriétés en page de détail (enrichissement nomenclatures / taxons / groupes de sites, formatage des valeurs)

## 🔄 Processus de Test d'un Nouveau Module

1. **Analyse des fichiers de configuration**
   - `module.json`, `site.json`, `visit.json`, `observation.json`
   - Vérification des expressions JavaScript et des règles `change`
   - Repérage des champs non gérés (`medias`, datalist sur `api`, taxons multiples…) avec `scripts/protocoles_audit/analyse_configs.py`

2. **Test des composants**
   - Types de champs utilisés
   - Logique de visibilité conditionnelle
   - Nomenclatures et taxonomie

3. **Test d'intégration**
   - Mode hors-ligne
   - Synchronisation serveur
   - Gestion d'erreurs

4. **Validation fonctionnelle**
   - Workflow complet de saisie
   - Export des données
   - Cohérence avec GeoNature web

## 📞 Support et Contribution

Pour tester un nouveau module ou signaler des problèmes :
1. Créer une issue sur le repository GitHub
2. Fournir les fichiers de configuration du module
3. Décrire les fonctionnalités critiques à valider
4. Documenter les expressions JavaScript complexes utilisées

### Mise à jour du Tableau de Compatibilité

Pour mettre à jour le tableau après avoir testé un module :
1. Modifiez ce fichier `docs/FEATURES_OVERVIEW.md`
2. Ajoutez une ligne avec ✅ (testé et fonctionne), ⚠️ (fonctionne partiellement) ou ❌ (ne fonctionne pas)
3. Précisez dans « Notes » les fonctionnalités ou expressions concernées
4. Documentez les expressions JavaScript problématiques dans [JAVASCRIPT_EXPRESSIONS.md](JAVASCRIPT_EXPRESSIONS.md)

---

**Dernière mise à jour** : décembre 2026 (`v1.4.0+7`)
**Version de l'application** : Flutter 3.47.7 / Dart 3.13.5
**Architecture** : Clean Architecture avec Riverpod

## 📋 Historique des Changements

### Décembre 2026 — `v1.4.0`
- ✅ Droits du web appliqués (#257), plusieurs observateurs et observateurs par défaut (#230), noms des observateurs (#258), téléversements interrompus et reprise sans doublon (#253, #261-#267), tous les champs du protocole (#270), gros protocoles (#243), aide dans l'application, distance des aires (#259, #260) : voir [`v1.4.0`](#v140) en tête de document
- ✅ Base locale : migration 33 (index des sites par groupe et par module)

### Décembre 2026 — `v1.3.0` et `v1.3.1`
- ✅ Recherche de taxons au format web, pastilles « valide » / « synonyme », listes de nomenclatures restreintes comme sur le web, confirmation avant de quitter un formulaire modifié, décimaux et négatifs (voir [`docs/VERSIONS.md`](VERSIONS.md))
- ✅ Code réorganisé en Clean Architecture

### Octobre 2026 — `v1.2.0`
- ✅ Nouvel identifiant `org.reserves_naturelles.monitoring`, compatibilité avec la refonte du module monitoring (GeoNature 2.18), champs propres aux types de site (voir [`docs/VERSIONS.md`](VERSIONS.md))

### Septembre 2026 — post `v1.1.1`
- ✅ Correctifs de l'audit des formulaires : enregistrement des visites avec nomenclature simple (blaireautière), interpréteur JavaScript, champs masqués à valeur fixe, nomenclatures multiples, règles `change` conservées au format d'origine, contexte `meta.nomenclatures` et taxon en objet, clé `multi_select` (voir [Bugs corrigés](#bugs-corrigés-audit-septembre-2026))
- ✅ Widget `multiselect` et choix du groupe de sites à la création d'un site depuis le module
- ✅ Tableau de compatibilité des 37 modules ([MODULES_COMPATIBILITY.md](MODULES_COMPATIBILITY.md))
- ✅ Tests : corpus d'expressions comparé à JavaScript, 19 scénarios E2E de non-régression, scripts `scripts/run_device_test.sh` et `scripts/protocoles_audit/`
- ✅ Version de l'app affichée sur l'accueil et dans le dialogue « Informations sur la version »
- ✅ Page Financeurs alignée sur le thème
- ✅ Audit de ce document contre le code : statuts des widgets, limitations et comptage des tests mis à jour

### Release `v1.1.1` — mai 2026
- ✅ Carte des sites pour les modules sans groupes de sites (+ UX de chargement)
- ✅ Onglet Sites virtualisé via `ListView.builder` (performances)
- ✅ Correctifs carte : crash bounds dégénérés, `autoDispose` du MapViewModel, fuite GPS
- ✅ Titres de groupes cliquables, labels et FAB sur la vue groupes

### Release `v1.1.0` — avril 2026
- ✅ Renommage de l'app en **Monitoring** avec nouveau logo
- ✅ Badges orange sur la liste pour repérer les saisies non synchronisées
- ✅ Désinstallation d'un module depuis le menu détail
- ✅ Refonte des appels d'API de synchronisation (endpoints `/refacto/` du module serveur)
- ✅ Onglets Groupes + Sites pour les modules mixtes (#157)
- ✅ E2E : 35 scénarios mock, 15 scénarios réels (dont 1 désactivé)
- ✅ Une trentaine de correctifs de saisie

### Release `v1.0.0` — avril 2026
- ✅ Picker de géométrie site `LineString`/`Polygon` plein écran avec validation des polygones auto-intersectés
- ✅ Aperçu carte en lecture seule sur la page de détail d'un site (`LocationPreviewHeader`)
- ✅ Calcul de distance GPS → site pour tous les types `Multi*` (issue #154)
- ✅ Marker GPS `Icons.my_location` visible dans le picker et les mini-cartes
- ✅ Normalisation du champ `modules` dans les payloads de groupes de sites (bug terrain)
- ✅ Remapping à la volée de `id_sites_group` lors du push pour éviter les conflits serveur
- ✅ Infrastructure E2E réelle contre un GeoNature local (12 scénarios) + E2E mock (33 scénarios)

### Release `v1.0.0-geonature-2.16` — avril 2026
- ✅ Snapshot de l'état code supportant GeoNature 2.16.x (branche `support/geonature-2.16`)

### Janvier – février 2026
- ✅ Règles `change` (`ChangeExpressionEvaluator`, `ChangeRuleProcessor`)
- ✅ Ternaire et addition supportés dans les expressions `hidden` / `required`

### Octobre 2025 — avant le bump de compat
- ✅ Ajout du support complet des expressions `required` conditionnelles
- ✅ Amélioration de la compatibilité des modules POPAmphibien et POPReptile
- ✅ Ajout de l'évaluation dynamique des validations avec expressions JavaScript
- ✅ Indicateurs visuels en temps réel pour les champs requis
- ✅ Documentation initiale des fonctionnalités supportées
- ✅ Catalogue complet des types de widgets
- ✅ Documentation des expressions JavaScript pour `hidden`
