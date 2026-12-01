# Audit des expressions des protocoles

Outils qui comparent l'évaluation des expressions `hidden` / `required` de l'app (`JsExpressionInterpreter`) à celle du module web, qui les exécute en JavaScript.

| Fichier | Rôle |
|---|---|
| `extract_expressions.py` | Extrait les expressions des protocoles (`<module>/site.json`, `visit.json`…) et génère des contextes `{value, meta}` au format du formulaire web |
| `synthetic_cases.json` | Cas ciblés (opérateurs, égalités JS, champs vides, méthodes, `meta`…) |
| `eval_js.js` | Évalue chaque cas avec Node.js (référence) |
| `generate_corpus.sh` | Enchaîne les étapes et écrit `test/fixtures/js_expressions_corpus.json` |
| `extract_nomenclature_filters.py` | Relève les champs de nomenclature dont le protocole restreint la liste (`filters` sur un datalist, `cd_nomenclatures` sur un widget nomenclature) |
| `web_nomenclature_lists.js` | Calcule la liste affichée par le web pour chacun de ces champs : exécute `getFilteredValues()` / `displayLabel()` du composant datalist de GeoNature (lus dans ses sources) sur les nomenclatures d'un vrai serveur, ou rejoue la requête du widget nomenclature |
| `generate_nomenclature_filters_corpus.sh` | Enchaîne les deux et écrit `test/fixtures/nomenclature_filters_corpus.json` |
| `generate_taxon_search_corpus.py` + `taxon_search_terms.txt` | Recherche de taxons du web (autocomplétion TaxHub) sur le GeoNature de test : lignes affichées, pertinence `similarity()` lue dans PostgreSQL et liste telle que l'app la télécharge ; écrit `test/fixtures/taxon_search_corpus.json` |
| `analyse_configs.py` | Classe chaque protocole selon les champs que l'app ne gère pas encore (photos, observateurs multiples, habitats, listes d'utilisateurs, individus) ; sert à tenir à jour [`docs/MODULES_COMPATIBILITY.md`](../../docs/MODULES_COMPATIBILITY.md) |

## Utilisation

```bash
# Protocoles à jour (clone de https://github.com/PnX-SI/protocoles_suivi, et forks éventuels)
scripts/protocoles_audit/generate_corpus.sh ~/protocoles_suivi [autre_dossier…]
flutter test test/core/helpers/js_expression_interpreter_test.dart

# Listes de nomenclatures restreintes : parité des valeurs affichées web / mobile
.github/geonature-e2e/up.sh       # GeoNature de test sur http://127.0.0.1:5000
scripts/protocoles_audit/generate_nomenclature_filters_corpus.sh ~/protocoles_suivi
flutter test test/core/helpers/nomenclature_filters_parity_test.dart

# Recherche de taxons : mêmes lignes, même pertinence et même ordre que le web
# (liste « Herpéto test » du seed, synonymes et sous-espèces compris)
scripts/protocoles_audit/generate_taxon_search_corpus.py
flutter test test/domain/usecase/search_taxons_parity_test.dart

# Champs non gérés par l'app, protocole par protocole
scripts/protocoles_audit/analyse_configs.py \
  ~/GeoNature/contrib/gn_module_monitoring/backend/gn_module_monitoring/config/generic ~/protocoles_suivi
```

Pour le corpus des nomenclatures, `GEONATURE_API`, `GEONATURE_SRC` (clone de GeoNature) et `GEONATURE_REF` (tag, `2.17.5` par défaut) choisissent le serveur et la version du composant web. Un test en échec indique une liste dont les libellés affichés diffèrent du web.

Un test en échec du corpus des expressions indique une expression dont le résultat diffère du web : corriger l'interpréteur, ou signaler la configuration si elle est fautive côté web.

Prérequis : `python3`, `node`.

Corpus actuel (septembre 2026) : PnX-SI/protocoles_suivi `origin/master` (`3ef22ad`) et les branches `dev/cmr_cistude` et `dev/popanomaloglossus` du fork Geomaticien-shf/protocoles_suivi.
