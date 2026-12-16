-- Profils de droits pour comparer le mobile au module web (#257).
-- Usage : psql -v module=POPAmphibien -f profiles.sql   (rejouable)
-- Mot de passe de tous les comptes : celui d'admin (« admin » sur le banc).
--
-- Portée : 1 = mes données, 2 = mon organisme, NULL = toutes (3).
-- Colonnes : groupes de sites / sites / visites (+ observations), lettre = action.
--
--   compte            organisme  groupes  sites    visites  rôle du profil
--   perm_lecteur      A          R        R        R        lecture seule
--   perm_moi          A          CRU1D1   CRU1D1   CRU1D1   observateur « classique »
--   perm_moi_seul     A          CR1U1D1  CR1U1D1  CR1U1D1  ne voit que ses données
--   perm_orga         A          CRU2D2   CRU2D2   CRU2D2   droits de son organisme
--   perm_orgb         B          CRUD     CRUD     CRUD     tout, autre organisme
--   perm_visiteur     A          R        R        CRU1D1   visites seulement
--   perm_sans_jdd     A          CRU1D1   CRU1D1   CRU1D1   pas de lecture des métadonnées
--   perm_sans_module  A          -        -        -        aucun droit sur le module
--   perm_sites        A          R        CRU1D1   CRU1D1   crée des sites, pas de groupes
--   perm_orga_lect    A          R2       R2       CR2U2D2  ne lit que son organisme
--   perm_inventeur    A          R1       R1       CR1U1D1  ne lit que ses données ; inventeur
--                                                           d'un site d'admin (groupe d'admin)
--   perm_jdd_moi      A          CRU1D1   CRU1D1   CRU1D1   ne lit que ses jeux de données
--   perm_par_groupe   A          (droits hérités du groupe perm_groupe_saisie : CRU1D1)
--
-- Jeux de données : lecture des métadonnées (METADATA R) toutes, sauf
-- perm_sans_jdd (aucune) et perm_jdd_moi (mes données) ; le formulaire de
-- visite ne propose que les jeux où l'on peut saisir (meta/datasets,
-- create = <module>.MONITORINGS_VISITES).
-- perm_groupe_saisie est un groupe (t_roles.groupe), pas un compte.
\set ON_ERROR_STOP on
BEGIN;

INSERT INTO utilisateurs.bib_organismes (nom_organisme)
SELECT 'Organisme B (tests permissions)'
WHERE NOT EXISTS (SELECT 1 FROM utilisateurs.bib_organismes
                  WHERE nom_organisme = 'Organisme B (tests permissions)');

CREATE TEMP TABLE perm_profiles (identifiant text, orga text, grp text, site text, visite text,
                                 meta text DEFAULT 'R:3')
  ON COMMIT DROP;
INSERT INTO perm_profiles VALUES
  ('perm_lecteur',     'A', 'R:3',                 'R:3',                 'R:3'),
  ('perm_moi',         'A', 'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1'),
  ('perm_moi_seul',    'A', 'C:3 R:1 U:1 D:1',     'C:3 R:1 U:1 D:1',     'C:3 R:1 U:1 D:1'),
  ('perm_orga',        'A', 'C:3 R:3 U:2 D:2',     'C:3 R:3 U:2 D:2',     'C:3 R:3 U:2 D:2'),
  ('perm_orgb',        'B', 'C:3 R:3 U:3 D:3',     'C:3 R:3 U:3 D:3',     'C:3 R:3 U:3 D:3'),
  ('perm_visiteur',    'A', 'R:3',                 'R:3',                 'C:3 R:3 U:1 D:1'),
  ('perm_sans_module', 'A', '',                    '',                    ''),
  ('perm_sites',       'A', 'R:3',                 'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1'),
  ('perm_orga_lect',   'A', 'R:2',                 'R:2',                 'C:3 R:2 U:2 D:2'),
  ('perm_inventeur',   'A', 'R:1',                 'R:1',                 'C:3 R:1 U:1 D:1'),
  ('perm_groupe_saisie', 'A', 'C:3 R:3 U:1 D:1',   'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1'),
  ('perm_par_groupe',  'A', '',                    '',                    '');
INSERT INTO perm_profiles VALUES
  ('perm_sans_jdd',    'A', 'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1', ''),
  ('perm_jdd_moi',     'A', 'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1',     'C:3 R:3 U:1 D:1', 'R:1');
UPDATE perm_profiles SET meta = '' WHERE identifiant IN ('perm_sans_module', 'perm_par_groupe');

-- Comptes (organisme A = « ma structure test », celui du banc).
INSERT INTO utilisateurs.t_roles (identifiant, nom_role, prenom_role, groupe, id_organisme,
                                  pass_plus, active)
SELECT p.identifiant, p.identifiant, 'Test', p.identifiant = 'perm_groupe_saisie',
       (SELECT id_organisme FROM utilisateurs.bib_organismes
        WHERE nom_organisme = CASE p.orga WHEN 'A' THEN 'ma structure test'
                                          ELSE 'Organisme B (tests permissions)' END),
       (SELECT pass_plus FROM utilisateurs.t_roles WHERE identifiant = 'admin'), true
FROM perm_profiles p
WHERE NOT EXISTS (SELECT 1 FROM utilisateurs.t_roles r WHERE r.identifiant = p.identifiant);

-- Accès à l'application GeoNature (l'app envoie id_application = 1).
INSERT INTO utilisateurs.cor_role_app_profil (id_role, id_application, id_profil)
SELECT r.id_role, 1, 1 FROM utilisateurs.t_roles r JOIN perm_profiles p USING (identifiant)
ON CONFLICT DO NOTHING;

-- Droits : on repart de zéro pour ces comptes.
DELETE FROM gn_permissions.t_permissions
WHERE id_role IN (SELECT r.id_role FROM utilisateurs.t_roles r JOIN perm_profiles p USING (identifiant));

-- Lecture du module parent MONITORINGS (liste des modules) pour tous.
INSERT INTO gn_permissions.t_permissions (id_role, id_action, id_module, id_object, scope_value)
SELECT r.id_role, a.id_action, m.id_module, o.id_object, NULL
FROM utilisateurs.t_roles r JOIN perm_profiles p USING (identifiant)
CROSS JOIN gn_permissions.bib_actions a
CROSS JOIN gn_commons.t_modules m
CROSS JOIN gn_permissions.t_objects o
WHERE a.code_action = 'R' AND m.module_code = 'MONITORINGS' AND o.code_object = 'ALL';

-- Lecture des métadonnées (jeux de données), selon la colonne meta.
INSERT INTO gn_permissions.t_permissions (id_role, id_action, id_module, id_object, scope_value)
SELECT r.id_role, a.id_action, m.id_module, o.id_object,
       NULLIF(split_part(p.meta, ':', 2)::int, 3)
FROM utilisateurs.t_roles r JOIN perm_profiles p USING (identifiant)
CROSS JOIN gn_permissions.bib_actions a
CROSS JOIN gn_commons.t_modules m
CROSS JOIN gn_permissions.t_objects o
WHERE a.code_action = 'R' AND m.module_code = 'METADATA' AND o.code_object = 'ALL'
  AND p.meta <> '';

-- Droits sur le protocole, objet par objet.
INSERT INTO gn_permissions.t_permissions (id_role, id_action, id_module, id_object, scope_value)
SELECT r.id_role, a.id_action, m.id_module, o.id_object,
       NULLIF(split_part(tok, ':', 2)::int, 3)
FROM perm_profiles p
JOIN utilisateurs.t_roles r USING (identifiant)
CROSS JOIN LATERAL (VALUES ('MONITORINGS_GRP_SITES', p.grp),
                           ('MONITORINGS_SITES', p.site),
                           ('MONITORINGS_VISITES', p.visite)) AS v(code_object, spec)
CROSS JOIN LATERAL regexp_split_to_table(NULLIF(v.spec, ''), ' ') AS tok
JOIN gn_permissions.bib_actions a ON a.code_action = split_part(tok, ':', 1)
JOIN gn_permissions.t_objects o ON o.code_object = v.code_object
JOIN gn_commons.t_modules m ON m.module_code = :'module';

-- Lecture du module (MONITORINGS_MODULES R) pour tous ceux qui ont un droit dessus.
INSERT INTO gn_permissions.t_permissions (id_role, id_action, id_module, id_object, scope_value)
SELECT r.id_role, a.id_action, m.id_module, o.id_object, NULL
FROM perm_profiles p
JOIN utilisateurs.t_roles r USING (identifiant)
JOIN gn_permissions.bib_actions a ON a.code_action = 'R'
JOIN gn_permissions.t_objects o ON o.code_object = 'MONITORINGS_MODULES'
JOIN gn_commons.t_modules m ON m.module_code = :'module'
WHERE p.grp <> '';

-- Comptes dans la liste d'observateurs du protocole (obsocctax sur le banc),
-- pour les choisir comme observateurs (#230).
INSERT INTO utilisateurs.cor_role_liste (id_role, id_liste)
SELECT r.id_role, l.id_liste
FROM utilisateurs.t_roles r JOIN perm_profiles p USING (identifiant)
CROSS JOIN utilisateurs.t_listes l
WHERE l.code_liste = 'obsocctax' AND NOT r.groupe
ON CONFLICT DO NOTHING;

-- perm_par_groupe n'a aucun droit en propre : il hérite de son groupe.
INSERT INTO utilisateurs.cor_roles (id_role_groupe, id_role_utilisateur)
SELECT g.id_role, u.id_role
FROM utilisateurs.t_roles g, utilisateurs.t_roles u
WHERE g.identifiant = 'perm_groupe_saisie' AND u.identifiant = 'perm_par_groupe'
ON CONFLICT DO NOTHING;

COMMIT;
