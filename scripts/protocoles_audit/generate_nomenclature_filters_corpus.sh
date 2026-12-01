#!/usr/bin/env bash
# Régénère test/fixtures/nomenclature_filters_corpus.json : pour chaque champ de
# nomenclature restreint par un protocole (`filters`, `cd_nomenclatures`), la
# liste affichée par le module web, calculée avec le code de GeoNature sur les
# nomenclatures d'un vrai serveur.
#
# Usage : scripts/protocoles_audit/generate_nomenclature_filters_corpus.sh <dossier_protocoles> [...]
#   ex. : scripts/protocoles_audit/generate_nomenclature_filters_corpus.sh ~/protocoles_suivi
# Variables :
#   GEONATURE_API (http://127.0.0.1:5000) : serveur, ex. celui de .github/geonature-e2e/up.sh ;
#   GEONATURE_SRC (~/GeoNature) et GEONATURE_REF (2.17.5) : source du composant datalist.
# Prérequis : python3, node ≥ 18, git.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
API=${GEONATURE_API:-http://127.0.0.1:5000}
SRC=${GEONATURE_SRC:-$HOME/GeoNature}
REF=${GEONATURE_REF:-2.17.5}
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$SRC" show "$REF:frontend/src/app/GN2CommonModule/form/datalist/datalist.component.ts" \
  > "$TMP/datalist.component.ts"
python3 "$HERE/extract_nomenclature_filters.py" "$@" > "$TMP/fields.json"
OUT="$ROOT/test/fixtures/nomenclature_filters_corpus.json"
SERVER=$(curl -sf "$API/gn_commons/config" | python3 -c "import json, sys; print(json.load(sys.stdin).get('GEONATURE_VERSION', '?'))")
node "$HERE/web_nomenclature_lists.js" "$TMP/fields.json" "$TMP/datalist.component.ts" "$API" \
  "web $REF, serveur $SERVER" > "$OUT"
python3 -c "
import json; c=json.load(open('$OUT'))
print(len(c['cases']), 'champs,', len({x['protocol'] for x in c['cases']}), 'protocoles,', len(c['nomenclatures']), 'types de nomenclature,', len(c['skipped']), 'champs ignorés (type absent du serveur)')"
