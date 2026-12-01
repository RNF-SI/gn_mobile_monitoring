#!/usr/bin/env node
// Calcule, pour chaque champ relevé par extract_nomenclature_filters.py, la
// liste que le module web affiche, avec le code de GeoNature lui-même :
// - widget datalist : méthodes getFilteredValues() et displayLabel() lues dans
//   datalist.component.ts (source GeoNature passée en argument) et exécutées
//   sur la nomenclature servie par l'API ;
// - widget nomenclature : requête que fait pnx-nomenclature
//   (cd_nomenclature=…&orderby=label_default), libellé label_fr.
//
// Usage : web_nomenclature_lists.js <fields.json> <datalist.component.ts> <url_api> <version>
const fs = require('fs');

const [fieldsPath, datalistPath, api, version] = process.argv.slice(2);
if (!api) {
  console.error('Usage : web_nomenclature_lists.js <fields.json> <datalist.component.ts> <url_api> <version>');
  process.exit(1);
}

// Corps d'une méthode de classe TypeScript (sans annotation de type).
function methodBody(source, name) {
  const start = source.indexOf(`\n  ${name}(`);
  if (start < 0) throw new Error(`${name} introuvable dans ${datalistPath}`);
  const open = source.indexOf('{', start);
  let depth = 0;
  for (let i = open; i < source.length; i++) {
    if (source[i] === '{') depth++;
    if (source[i] === '}' && --depth === 0) return source.slice(open + 1, i);
  }
  throw new Error(`fin de ${name} introuvable`);
}

const datalistSource = fs.readFileSync(datalistPath, 'utf8');
const getFilteredValues = new Function(methodBody(datalistSource, 'getFilteredValues'));
const displayLabel = new Function('value', methodBody(datalistSource, 'displayLabel'));

async function get(path) {
  const res = await fetch(api + path);
  if (!res.ok) throw new Error(`${path} : HTTP ${res.status}`);
  return res.json();
}

(async () => {
  const fields = JSON.parse(fs.readFileSync(fieldsPath, 'utf8'));
  const nomenclatures = {};
  const cases = [];

  const skipped = [];
  for (const f of fields) {
    // Liste complète, telle que l'app et le datalist web la téléchargent.
    if (!(f.type_code in nomenclatures)) {
      try {
        nomenclatures[f.type_code] = (await get(`/nomenclatures/nomenclature/${f.type_code}`)).values;
      } catch (e) {
        // Type apporté par un protocole non installé sur ce serveur.
        nomenclatures[f.type_code] = null;
        console.error(`ignoré : ${f.type_code} (${e.message})`);
      }
    }
    if (nomenclatures[f.type_code] === null) {
      skipped.push(`${f.protocol}/${f.object}/${f.field} (${f.type_code})`);
      continue;
    }
    const all = nomenclatures[f.type_code];
    const c = f.config;
    let shown;

    if (c.type_widget === 'datalist') {
      // `this` du composant web : seuls les @Input utilisés par les méthodes.
      const component = {
        values: JSON.parse(JSON.stringify(all)),
        filters: c.filters,
        keyValue: c.keyValue || 'value',
        keyLabel: c.keyLabel || 'label',
        orderBy: c.orderBy,
        nullDefault: false, // option vide « -- Aucun -- », hors comparaison
        search: null,
      };
      component.displayLabel = displayLabel;
      shown = getFilteredValues.call(component).map((v) => ({
        cd_nomenclature: v.cd_nomenclature,
        label: component.displayLabel(v),
      }));
    } else {
      const query = new URLSearchParams({ regne: '', group2_inpn: '', group3_inpn: '', orderby: 'label_default' });
      c.cd_nomenclatures.forEach((cd) => query.append('cd_nomenclature', cd));
      const res = await get(`/nomenclatures/nomenclature/${f.type_code}?${query}`);
      shown = res.values.map((v) => ({ cd_nomenclature: v.cd_nomenclature, label: v.label_fr }));
    }

    cases.push({ ...f, web: shown });
  }

  for (const k of Object.keys(nomenclatures)) if (nomenclatures[k] === null) delete nomenclatures[k];
  process.stdout.write(JSON.stringify({ geonature: version, skipped, nomenclatures, cases }, null, 1) + '\n');
})().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
