#!/usr/bin/env python3
"""Régénère test/fixtures/taxon_search_corpus.json : recherche de taxons du
module web (autocomplétion TaxHub `allnamebylist`) sur le GeoNature de test,
pour comparer l'affichage et l'ordre des résultats du mobile.

Pour chaque terme de taxon_search_terms.txt :
- `web` : lignes affichées par le web (API, 20 au plus, `search_name` sans
  balises) ;
- `all` : toutes les lignes trouvées, avec la pertinence `similarity()`
  calculée par PostgreSQL (ordre du web).
Et `taxons` : la liste telle que l'app la télécharge (/taxhub/api/taxref/).

Usage : generate_taxon_search_corpus.py
Variables : GEONATURE_API (http://127.0.0.1:5000), TAXON_LIST (E2E_HERPETO),
            COMPOSE_PROJECT (gne2e) : stack de .github/geonature-e2e/up.sh.
"""
import json
import os
import re
import subprocess
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
API = os.environ.get('GEONATURE_API', 'http://127.0.0.1:5000')
CODE_LISTE = os.environ.get('TAXON_LIST', 'E2E_HERPETO')
COMPOSE = ['docker', 'compose', '-p', os.environ.get('COMPOSE_PROJECT', 'gne2e'),
           '-f', os.path.join(ROOT, '.github/geonature-e2e/docker-compose.yml')]
TAGS = re.compile(r'<[^>]*>')


def get(path, token, **params):
    url = API + path + ('?' + urllib.parse.urlencode(params) if params else '')
    req = urllib.request.Request(url, headers={'Authorization': f'Bearer {token}'})
    with urllib.request.urlopen(req) as res:
        return json.load(res)


def login():
    req = urllib.request.Request(
        API + '/auth/login', method='POST',
        data=json.dumps({'login': 'admin', 'password': 'admin'}).encode(),
        headers={'Content-Type': 'application/json'})
    with urllib.request.urlopen(req) as res:
        return json.load(res)['token']


def psql(sql, **variables):
    args = COMPOSE + ['exec', '-T', 'postgres', 'psql', '-U', 'geonatadmin',
                      '-d', 'geonature2db', '-At', '-v', 'ON_ERROR_STOP=1']
    for k, v in variables.items():
        args += ['-v', f'{k}={v}']
    return subprocess.run(args, input=sql, capture_output=True, text=True,
                          check=True).stdout.strip()


# Même filtre que la route TaxHub allnamebylist (liste + ILIKE unaccent).
MATCHES = """
SELECT coalesce(json_agg(json_build_object(
  'search_name', v.search_name, 'cd_nom', v.cd_nom, 'cd_ref', v.cd_ref,
  'similarity', similarity(v.unaccent_search_name, :'term'))), '[]')
FROM taxonomie.vm_taxref_list_forautocomplete v
WHERE v.cd_nom IN (SELECT cd_nom FROM taxonomie.cor_nom_liste WHERE id_liste = :id)
  AND v.unaccent_search_name ILIKE unaccent('%' || replace(:'term', ' ', '%') || '%');
"""


def main():
    token = login()
    id_liste = next(l['id_liste'] for l in get('/taxhub/api/biblistes/', token)['data']
                    if l['code_liste'] == CODE_LISTE)
    # Téléchargement de l'app (TaxonApiImpl.fetchTaxonPage)
    taxons = get('/taxhub/api/taxref/', token, limit=5000, page=1, id_liste=id_liste,
                 orderby='cd_nom', fields='listes')['items']
    keep = ['cd_nom', 'cd_ref', 'id_rang', 'regne', 'lb_nom', 'nom_complet',
            'nom_valide', 'nom_vern', 'group2_inpn', 'group3_inpn']
    taxons = [{k: t.get(k) for k in keep} for t in taxons]

    with open(os.path.join(HERE, 'taxon_search_terms.txt'), encoding='utf-8') as f:
        terms = [l.strip() for l in f if l.strip() and not l.startswith('#')]

    cases = []
    for term in terms:
        web = get(f'/taxhub/api/taxref/allnamebylist/{id_liste}', token,
                  search_name=term, limit=20)
        matches = json.loads(psql(MATCHES, term=term, id=id_liste))
        cases.append({
            'term': term,
            'web': [{'line': TAGS.sub('', w['search_name']), 'cd_nom': w['cd_nom']}
                    for w in web],
            'all': [{'line': TAGS.sub('', m['search_name']), 'cd_nom': m['cd_nom'],
                     'valid': m['cd_nom'] == m['cd_ref'],
                     'similarity': m['similarity']} for m in matches],
        })

    version = get('/gn_commons/config', token).get('GEONATURE_VERSION', '?')
    out = os.path.join(ROOT, 'test/fixtures/taxon_search_corpus.json')
    with open(out, 'w', encoding='utf-8') as f:
        json.dump({'geonature': version, 'taxons': taxons, 'cases': cases}, f,
                  ensure_ascii=False, indent=1)
        f.write('\n')
    print(f'{len(cases)} recherches, {len(taxons)} taxons, GeoNature {version}')


if __name__ == '__main__':
    main()
