# GeoNature des e2e réels

Serveur GeoNature + module monitoring en Docker pour les scénarios réels
(`integration_test/scenarios_real/`). Utilisé par le workflow
`.github/workflows/e2e_real_tests.yml`, et utilisable en local.

```bash
.github/geonature-e2e/up.sh                  # GeoNature sur http://127.0.0.1:5000, admin/admin
.github/geonature-e2e/run_scenarios.sh POPAmphibien,POPReptile POPReptile
docker compose -p gne2e -f .github/geonature-e2e/docker-compose.yml down -v   # tout effacer
```

`up.sh` :
- démarre PostGIS et le backend (`ghcr.io/pnx-si/geonature-backend-extra:2.18.0`,
  à changer avec `GEONATURE_IMAGE`, ex. `…:2.17.6`). Au premier lancement, la base s'installe
  avec TAXREF, les utilisateurs et les données exemples, sans couches SIG ni
  mailles (environ 5 min) ;
- clone PnX-SI/protocoles_suivi au commit `PROTOCOLES_REF` et installe les
  protocoles demandés (défaut : POPAmphibien et POPReptile) ;
- donne tous les droits au groupe `Grp_admin`, ouvre le jeu de données
  exemple aux protocoles, leur associe une liste « Herpéto test » (amphibiens
  et reptiles de TAXREF, avec sous-espèces et synonymes comme dans une liste
  réelle) et leurs types de site, et crée un groupe et un site
  par protocole ;
- à partir de monitoring 1.4.0 (GeoNature 2.18), installe aussi `oedic`
  (`NOT_CONFIGURED_MODULE`) sans jeu de données ni liste : un module « non
  configuré », que l'app doit refuser de télécharger.

Il se relance sans risque : les protocoles déjà installés sont gardés.

Le port doit être l'un de ceux pour lesquels l'app n'ajoute pas `/api`
(`lib/config/config.dart`) : 5000 par défaut, ou 4000 (`GEONATURE_PORT`).

Sur un téléphone branché en USB, préférer `run_on_phone.sh <dossier_journaux>
<modules>...` : il construit l'APK avec un JDK 17 (gradlew) au lieu du JDK par
défaut du poste. Procédure complète avant une release (12 protocoles, 2.17 et
2.18, droits, gros volume) : [docs/E2E_REAL_API_TESTS.md](../../docs/E2E_REAL_API_TESTS.md#campagne-avant-une-release).

`run_scenarios.sh` lance `all_scenarios_test.dart` (tous les scénarios réels)
une fois par liste de modules : le premier module de la liste est celui testé,
et le scénario multi-modules ne tourne que si la liste en contient plusieurs.
