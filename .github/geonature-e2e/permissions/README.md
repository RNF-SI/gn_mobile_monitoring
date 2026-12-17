# Permissions : référence « web » pour comparer le mobile (#257)

Le module web Monitoring décide de ce qu'il affiche à partir de l'API :

- `/gn_commons/modules` : portée de chaque action (C, R, U, D) par objet de
  permission du module (`MONITORINGS_GRP_SITES`, `MONITORINGS_SITES`,
  `MONITORINGS_VISITES` qui couvre aussi les observations). Bouton « Ajouter »
  si C > 0 (`permission.service.ts`, `monitoring-geom-component.ts`).
- les listes : chaque objet porte son `cruved` ; « Modifier » et « Supprimer »
  sont actifs si U / D (`monitoring-datatable-g.component.html`).

Portées : 1 = mes données (saisisseur ; aussi inventeur d'un site, observateur
d'une visite), 2 = mon organisme, 3 = tout.

## Mise en place (après `up.sh`)

```bash
docker compose -p gne218 exec -T postgres psql -q -U geonatadmin -d geonature2db \
  -v module=POPAmphibien < permissions/profiles.sql
python3 permissions/web_reference.py --url http://127.0.0.1:5000 --seed --check \
  --out perm_ref.json
```

- `profiles.sql` : 13 comptes de test (dont un qui tient ses droits d'un groupe d'utilisateurs) (mot de passe celui d'`admin`) et leurs
  droits sur le protocole ; le tableau des profils est en tête du fichier.
- `web_reference.py --seed` : chaque compte saisit un groupe, un site, une
  visite et une observation ; `admin` saisit un site dont `perm_moi` est
  l'inventeur et une visite dont il est observateur.
- sortie : pour chaque profil, ce que le web autorise (création par type
  d'objet ; jeux de données proposés à la saisie d'une visite ; modification
  et suppression objet par objet).
- `--check` : modifie réellement chaque objet avec chaque compte et vérifie
  que le serveur accepte ou refuse comme il l'annonce.

Les écritures passent par les mêmes routes que l'app (nouvelle API en
monitoring 1.4.0, routes legacy `/object` en 1.3.x). Résultat identique sur
GeoNature 2.17.6 et 2.18.0.

## Constats

- monitoring 1.4.0 : un PATCH `<module>/sites_groups/<id>` sans
  `id_sites_group` dans le corps crée un nouveau groupe vide au lieu de
  modifier celui de l'URL.
- L'app n'envoyait pas `id_digitiser` à la création d'un groupe de sites (le
  formulaire web le remplit) : un utilisateur « mes données » ne voyait ni ne
  modifiait ensuite sur le web les groupes créés depuis le mobile. Corrigé
  (#257).
- Jeux de données : le formulaire web ne propose que ceux où l'on peut
  saisir des visites du module (`POST /meta/datasets`,
  `create = <module>.MONITORINGS_VISITES`), ce qui suppose aussi la lecture
  des métadonnées (METADATA R). `create = <module>` seul ne renvoie rien
  pour un protocole.

## Comparaison avec l'app

`integration_test/scenarios_real/real_permissions_e2e_test.dart` se connecte
avec chaque profil, recalcule auprès du serveur ce que le web propose et
vérifie que l'app propose la même chose :

- module visible ou non ;
- groupes listés (portée de lecture : « mes données », « mon organisme »,
  « toutes »), et sites listés dans un groupe ;
- boutons de création de groupe, site et visite ;
- jeux de données du formulaire de visite (message « aucun jeu de données »).

Un dernier cas vérifie qu'un changement de compte sans relancer l'app
(admin puis perm_lecteur) ne garde pas les droits du compte précédent.

Comme sur le web, les sites de POPAmphibien ne s'atteignent que par leur
groupe (pas d'onglet « Sites » : `tree.module` ne contient que
`sites_group`). Un inventeur qui ne lit pas le groupe de son site
(perm_inventeur) ne l'atteint donc ni sur le web ni sur le mobile.

Pas encore couvert côté app :

- plusieurs observateurs sur une visite : l'app n'enregistre que
  l'utilisateur connecté (#230). Le banc vérifie seulement côté serveur
  qu'un observateur aux droits « mes données » peut modifier sur le web une
  visite saisie par un autre (« Site perm admin observateur perm_moi »). À
  tester côté app avec #230 : visite créée sur le mobile avec un autre
  observateur, modifiable par lui sur le web ;
- modification et suppression d'objets déjà envoyés : l'app ne le permet
  pas (choix de synchronisation), le serveur refuse ce qui n'est pas
  permis.

```bash
PERM_PROFILES=perm_lecteur,perm_moi,perm_visiteur,perm_sans_jdd,perm_sans_module \
  TARGET=integration_test/scenarios_real/real_permissions_e2e_test.dart ...
# ou --dart-define=TEST_PERMISSION_PROFILES=... (mot de passe : TEST_PASSWORD)
```

Sans `TEST_PERMISSION_PROFILES`, le scénario ne fait rien : il fait partie
de `all_scenarios_test.dart` sans changer la CI.
