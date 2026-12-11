-- Liste taxonomique des protocoles (amphibiens et reptiles de TAXREF).
INSERT INTO taxonomie.bib_listes (code_liste, nom_liste, regne)
SELECT 'E2E_HERPETO', 'Herpéto test', 'Animalia'
WHERE NOT EXISTS (SELECT 1 FROM taxonomie.bib_listes WHERE code_liste = 'E2E_HERPETO');

INSERT INTO taxonomie.cor_nom_liste (id_liste, cd_nom)
SELECT l.id_liste, t.cd_nom
FROM taxonomie.taxref t, taxonomie.bib_listes l
WHERE l.code_liste = 'E2E_HERPETO'
  AND t.cd_nom = t.cd_ref AND t.id_rang = 'ES'
  AND t.classe IN ('Amphibia', 'Reptilia')
ON CONFLICT DO NOTHING;

-- Sous-espèces et synonymes de ces taxons, comme dans les listes réelles :
-- leurs noms vernaculaires sont identiques, la recherche de taxon doit les
-- distinguer (nom valide, rang, code), ex. Ichthyosaura alpestris apuana.
INSERT INTO taxonomie.cor_nom_liste (id_liste, cd_nom)
SELECT l.id_liste, t.cd_nom
FROM taxonomie.taxref t
JOIN taxonomie.taxref v ON v.cd_nom = t.cd_ref
CROSS JOIN taxonomie.bib_listes l
WHERE l.code_liste = 'E2E_HERPETO'
  AND v.cd_nom = v.cd_ref AND v.id_rang IN ('ES', 'SSES')
  AND v.classe IN ('Amphibia', 'Reptilia')
ON CONFLICT DO NOTHING;
REFRESH MATERIALIZED VIEW taxonomie.vm_taxref_list_forautocomplete;

-- Protocoles : liste taxonomique, observateurs (liste UsersHub 1), synthèse.
UPDATE gn_monitoring.t_module_complements mc
SET id_list_taxonomy = (SELECT id_liste FROM taxonomie.bib_listes WHERE code_liste = 'E2E_HERPETO'),
    id_list_observer = 1,
    -- Exigé depuis monitoring 1.4.0 : sans lui, le module est « non configuré »
    -- (gn_module_monitoring#752) et ni le web ni l'app ne permettent d'y saisir.
    taxonomy_display_field_name = COALESCE(NULLIF(mc.taxonomy_display_field_name, ''), 'nom_vern,lb_nom')
FROM gn_commons.t_modules m
WHERE m.id_module = mc.id_module AND m.module_code IN (:codes);

-- Un seul jeu de données ouvert aux protocoles : l'app le présélectionne
-- alors dans les formulaires, comme sur une install type.
INSERT INTO gn_commons.cor_module_dataset (id_module, id_dataset)
SELECT m.id_module, d.id_dataset
FROM gn_commons.t_modules m, gn_meta.t_datasets d
WHERE m.module_code IN (:codes)
  AND d.id_dataset = (SELECT min(id_dataset) FROM gn_meta.t_datasets WHERE active)
ON CONFLICT DO NOTHING;
