#!/bin/bash
# Charge un gros volume de groupes de sites et de sites dans un protocole du
# banc e2e, pour voir comment l'app tient (téléchargement, listes, carte) :
# issue #243, protocole de 24 000 sites qui ne se télécharge pas.
#
# Usage : big_volume.sh <code_module> <nb_groupes> <sites_par_groupe> [sites_sans_groupe]
#         big_volume.sh --reset <code_module>
# Variable : COMPOSE_PROJECT (gne2e), comme up.sh, qui doit avoir installé le
# protocole (il y crée un groupe et un site, recopiés ici).
#
# Les objets générés ont un code « VOL… », ce qui permet de les retirer avec
# --reset. Les points sont tirés au hasard dans les Alpes (5-7° E, 44-46° N).
set -euo pipefail

PROJECT=${COMPOSE_PROJECT:-gne2e}
psql_q() {
  docker exec -i "$PROJECT-postgres-1" \
    psql -q -v ON_ERROR_STOP=1 -U geonatadmin -d geonature2db -At "$@"
}

if [ "${1:-}" = --reset ]; then
  CODE=$2
  psql_q -v code="$CODE" <<'SQL'
DELETE FROM gn_monitoring.t_base_sites s
USING gn_monitoring.cor_site_module c, gn_commons.t_modules m
WHERE c.id_base_site = s.id_base_site AND m.id_module = c.id_module
  AND m.module_code = :'code' AND s.base_site_code LIKE 'VOL%';
DELETE FROM gn_monitoring.t_sites_groups g
USING gn_monitoring.cor_sites_group_module c, gn_commons.t_modules m
WHERE c.id_sites_group = g.id_sites_group AND m.id_module = c.id_module
  AND m.module_code = :'code' AND g.sites_group_code LIKE 'VOL%';
SQL
  echo "$CODE : groupes et sites VOL retirés"
  exit 0
fi

CODE=${1:?code du module}
NB_GROUPS=${2:?nombre de groupes}
PER_GROUP=${3:?sites par groupe}
ALONE=${4:-0}

# Modèles : le premier groupe et le premier site du module (créés par up.sh).
# Un site se rattache au module par cor_site_module ou, depuis monitoring
# 1.4.0, par ses types de site.
psql_q -v code="$CODE" -v nb_groups="$NB_GROUPS" -v per_group="$PER_GROUP" \
  -v alone="$ALONE" <<'SQL'
\timing on
CREATE TEMP TABLE tpl AS
SELECT m.id_module,
  (SELECT min(g.id_sites_group) FROM gn_monitoring.cor_sites_group_module g
    WHERE g.id_module = m.id_module) AS id_group,
  (SELECT min(s.id_base_site) FROM gn_monitoring.t_base_sites s
    WHERE s.id_base_site IN (
      SELECT id_base_site FROM gn_monitoring.cor_site_module WHERE id_module = m.id_module
      UNION
      SELECT st.id_base_site FROM gn_monitoring.cor_site_type st
      JOIN gn_monitoring.cor_module_type mt USING (id_type_site)
      WHERE mt.id_module = m.id_module)) AS id_site
FROM gn_commons.t_modules m WHERE m.module_code = :'code';

DO $$ BEGIN
  IF (SELECT id_site FROM tpl) IS NULL THEN
    RAISE EXCEPTION 'aucun site modèle : lancer up.sh pour ce protocole';
  END IF;
END $$;

-- Groupes (aucun si le protocole n'en gère pas).
CREATE TEMP TABLE new_groups AS
WITH ins AS (
  INSERT INTO gn_monitoring.t_sites_groups
    (sites_group_name, sites_group_code, sites_group_description, data, id_digitiser)
  SELECT format('Volume groupe %s', lpad(i::text, 5, '0')),
         format('VOLG%s', lpad(i::text, 5, '0')),
         'Généré par big_volume.sh', g.data, g.id_digitiser
  FROM generate_series(1, :nb_groups) i
  JOIN gn_monitoring.t_sites_groups g ON g.id_sites_group = (SELECT id_group FROM tpl)
  RETURNING id_sites_group
)
SELECT id_sites_group, row_number() OVER (ORDER BY id_sites_group) AS n FROM ins;

INSERT INTO gn_monitoring.cor_sites_group_module (id_sites_group, id_module)
SELECT id_sites_group, (SELECT id_module FROM tpl) FROM new_groups;

-- Sites : <per_group> par groupe, puis <alone> sans groupe.
CREATE TEMP TABLE wanted AS
SELECT g.id_sites_group, j AS k FROM new_groups g, generate_series(1, :per_group) j
UNION ALL
SELECT NULL, j FROM generate_series(1, :alone) j;

CREATE TEMP TABLE new_sites AS
WITH numbered AS (
  SELECT w.*, row_number() OVER () AS n FROM wanted w
), ins AS (
  INSERT INTO gn_monitoring.t_base_sites
    (base_site_name, base_site_code, base_site_description, first_use_date,
     geom, id_inventor, id_digitiser)
  SELECT format('Volume site %s', lpad(n::text, 6, '0')),
         format('VOL%s|%s', lpad(n::text, 6, '0'), coalesce(id_sites_group, 0)),
         'Généré par big_volume.sh', s.first_use_date,
         ST_SetSRID(ST_MakePoint(5 + random() * 2, 44 + random() * 2), 4326),
         s.id_inventor, s.id_digitiser
  FROM numbered
  JOIN gn_monitoring.t_base_sites s ON s.id_base_site = (SELECT id_site FROM tpl)
  RETURNING id_base_site, base_site_code
)
SELECT id_base_site,
       nullif(split_part(base_site_code, '|', 2)::int, 0) AS id_sites_group
FROM ins;

-- Le code d'origine sert seulement à passer le groupe : le raccourcir.
UPDATE gn_monitoring.t_base_sites s SET base_site_code = split_part(s.base_site_code, '|', 1)
FROM new_sites n WHERE n.id_base_site = s.id_base_site;

INSERT INTO gn_monitoring.t_site_complements (id_base_site, id_sites_group, data)
SELECT n.id_base_site, n.id_sites_group, c.data
FROM new_sites n
LEFT JOIN gn_monitoring.t_site_complements c ON c.id_base_site = (SELECT id_site FROM tpl);

INSERT INTO gn_monitoring.cor_site_type (id_base_site, id_type_site)
SELECT n.id_base_site, t.id_type_site
FROM new_sites n
JOIN gn_monitoring.cor_site_type t ON t.id_base_site = (SELECT id_site FROM tpl);

INSERT INTO gn_monitoring.cor_site_module (id_base_site, id_module)
SELECT id_base_site, (SELECT id_module FROM tpl) FROM new_sites
ON CONFLICT DO NOTHING;

SELECT format('%s : %s groupes, %s sites ajoutés',
  :'code', (SELECT count(*) FROM new_groups), (SELECT count(*) FROM new_sites));
SQL
