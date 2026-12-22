# Compatibilité des modules de suivi

Ce tableau indique, pour chaque protocole GeoNature Monitoring connu, si l'application mobile sait le saisir, ce qui a été testé automatiquement, et les retours du terrain.

> Sources analysées : [PnX-SI/protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi) (`master`, `3ef22ad`) et les branches `dev/cmr_cistude` et `dev/popanomaloglossus` du fork [Geomaticien-shf/protocoles_suivi](https://github.com/Geomaticien-shf/protocoles_suivi). Application : branche `develop` d'octobre 2026 (après la v1.2.0) ; tests réels 🌐 de décembre 2026 (v1.4.0). Analyse : `scripts/protocoles_audit/analyse_configs.py`.

## Légende

| Colonne | Signification |
|---|---|
| **Configuration** | Analyse automatique des fichiers du protocole (`site.json`, `visit.json`…) : types de champs, objets, expressions. ✅ tout est géré, hors [limites communes](#limites-communes) · ⚠️ un ou plusieurs champs mal pris en charge · ❌ saisie impossible |
| **Tests automatisés** | 🌐 aller-retour complet sur téléphone contre un vrai GeoNature (téléchargement, saisie, envoi, contrôle sur le serveur), avant chaque release : GeoNature 2.18, et 2.17 pour les six premiers testés (voir [E2E_REAL_API_TESTS.md](E2E_REAL_API_TESTS.md#campagne-avant-une-release)) · 🧪 scénario sur émulateur rejouant un extrait réel de la configuration (`integration_test/scenarios/audit_bugs_e2e_test.dart`) · 🔬 test unitaire ou de widget avec la configuration réelle · Toutes les expressions `hidden`/`required` des protocoles sont en outre comparées à JavaScript (`test/fixtures/js_expressions_corpus.json`) |
| **Retour terrain** | Essai réel par un utilisateur : ✅ utilisable · ⚠️ utilisable avec réserves · ❌ bloquant · — pas encore de retour. Indiquer la version de l'app et la date |

## Tableau

| Module | Libellé | Configuration | Tests automatisés | Retour terrain | Limites connues |
|---|---|---|---|---|---|
| POPAmphibien | POPAmphibien | ✅ | 🌐 🧪 🔬 | ✅ avant 09/2026 (à revalider après les correctifs d'expressions) | — |
| POPReptile | POPReptile | ✅ | 🌐 🔬 | ✅ avant 09/2026 (à revalider) | — |
| RHOMEOAmphibien | RHOMEOAmphibien | ✅ | — | — | — |
| RHOMEOFlore | RHOMEOFlore | ✅ | 🧪 🔬 | — | — |
| RHOMEOOdonate | RHOMEOOdonate | ✅ | — | — | — |
| RHOMEOOrthoptere | RHOMEOOrthoptère | ✅ | — | — | — |
| apollons | Apollons | ✅ | 🌐 | — | — |
| arbres_interet_ecologique | Arbres d'intérêt écologique | ✅ | — | — | — |
| cheveches | Chevêches | ✅ | — | — | — |
| chiro | Chiroptères | ✅ | — | — | — |
| chronocapture | ChronoCapture | ✅ | — | — | — |
| chronoventaire | ChronoVentaire | ⚠️ | 🌐 | — | Codes habitat du site (4 champs) : liste d'habitats vide (champs facultatifs) |
| craves | Craves | ✅ | 🌐 | — | — |
| ecrevisses_pattes_blanches | Écrevisses à pattes blanches | ✅ | 🌐 🔬 | — | — |
| flore_biotope | Suivis botaniques de site | ✅ | — | — | — |
| lichens_bio_indicateurs | Lichens bio-indicateurs | ⚠️ | 🌐 | — | Habitat principal / associé (visite) : liste d'habitats vide (facultatifs) |
| ligne_lecture | Ligne de lecture | ✅ | 🌐 | — | — |
| micromam_analyse_pelotes_rejection_gmb | Pelotes de réjection | ✅ | — | — | Déterminateurs (visite) : choix multiple dans la liste d'observateurs depuis #230 (liste vide auparavant, visite impossible à enregistrer) ; à confirmer sur téléphone |
| nidif_gypa | Nidification du Gypaète barbu | ✅ | 🌐 🔬 | — | — |
| oedic | Œdicnèmes | ✅ | — | — | — |
| osmodermes | Osmodermes | ✅ | 🌐 | — | — |
| petite_chouette_montagne | Petite chouette de montagne | ✅ | 🧪 🔬 | — | Expressions qui comparent le taxon à un entier : même comportement que sur le web, à corriger dans la configuration |
| piegeages_passifs | Pièges à interception passifs | ✅ | — | — | — |
| prairies_fleuries | Prairies fleuries | ✅ | — | — | — |
| pt_ecoute_avifaune | Point d'écoute avifaune | ✅ | 🧪 | — | — |
| pyrales | Pyrales du buis | ⚠️ | — | — | Habitat du groupe de sites : liste d'habitats vide (facultatif) |
| sterf | STERF | ✅ | — | — | — |
| stom | STOM | ✅ | 🌐 🧪 🔬 | — | — |
| suivi_Camphi_gmb | Campagnol amphibie régional | ✅ | — | — | — |
| suivi_colo_chiro_gmb | Chiroptères au gîte | ✅ | — | — | — |
| suivi_loutre_SACs_gmb | Loutre local | ✅ | 🧪 🔬 | — | — |
| suivi_loutre_UICN_gmb | Loutre régional | ✅ | — | — | — |
| suivi_nardaie | Suivi nardaie | ✅ | 🔬 | — | — |
| suivi_phytosocio | Suivi phytosociologique | ✅ | — | — | — |
| suivi_terriers_blaireau_gmb | Blaireautières | ✅ | 🌐 🧪 🔬 | ❌ en v1.1.1 : erreur à l'enregistrement d'une visite (corrigée en 09/2026, vérifiée en e2e réel en 12/2026 ; retour terrain à refaire) | — |

**Bilan** : sur les 35 protocoles de [PnX-SI/protocoles_suivi](https://github.com/PnX-SI/protocoles_suivi), hors limites communes (photos), 32 se saisissent entièrement (91 %, dont Pelotes de réjection à confirmer sur téléphone) et 3 avec réserves (listes d'habitats vides). Les déterminateurs et observateurs se choisissent dans la liste d'observateurs depuis #230. 12 protocoles font un aller-retour complet contre un vrai GeoNature avant chaque release (🌐). Seuls POPAmphibien et POPReptile ont un retour terrain positif.

### Hors dépôt PnX-SI : fork Geomaticien-shf

Ces deux protocoles ne sont pas comptés dans le bilan ci-dessus.

| Module | Libellé | Configuration | Tests automatisés | Retour terrain | Limites connues |
|---|---|---|---|---|---|
| popanomaloglossus | POPAnomaloglossus | ✅ | 🧪 🔬 | — | — |
| cmr_cistude | CMR Cistude | ❌ | — | — | Formulaires « Individus » et « Marquage », widget `individuals` ; habitat du site ; opérateur du marquage |

## Limites communes

Elles touchent tous les protocoles, ou presque, et ne sont pas reprises dans le tableau :

- **Photos** (`medias`) : le formulaire web propose un champ Médias sur chaque objet ; 33 protocoles sur 35 l'affichent (pas Pyrales du buis ni Suivi nardaie). L'app ne permet pas d'ajouter de photo ou de document (#232).
- **Fond de carte** : la saisie fonctionne hors ligne, mais le fond de carte OpenStreetMap nécessite une connexion.
- **Listes chargées depuis une API** autres que nomenclatures, taxons, jeux de données et groupes de sites (habitats `habref`) : liste vide (#202).

Le détail des limites et le fonctionnement des champs sont décrits dans [FEATURES_OVERVIEW.md](FEATURES_OVERVIEW.md).

## Mettre à jour ce tableau

- **Retour terrain** : remplir la colonne avec le verdict, la version de l'app (écran d'accueil) et la date, et décrire le problème éventuel dans une issue GitHub.
- **Nouveau protocole ou nouvelle version** :
  1. relancer la comparaison des expressions : `scripts/protocoles_audit/generate_corpus.sh <dossier_protocoles>` puis `flutter test test/core/helpers/js_expression_interpreter_test.dart` ;
  2. relancer l'analyse des champs : `python3 scripts/protocoles_audit/analyse_configs.py <dossier_generic_monitoring> <dossier_protocoles>…` ;
  3. ajouter une ligne au tableau.

---

Dernière mise à jour : décembre 2026
