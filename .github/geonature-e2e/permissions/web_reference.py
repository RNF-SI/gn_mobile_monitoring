#!/usr/bin/env python3
"""Référence « web » des permissions monitoring, profil par profil (#257).

Le module web décide de ce qu'il affiche à partir de deux sources :
  * `/gn_commons/modules` : pour chaque objet de permission du module
    (MONITORINGS_GRP_SITES, _SITES, _VISITES), la portée de chaque action.
    Le web montre le bouton « Ajouter » d'un type d'objet si C > 0
    (frontend : permission.service.ts, monitoring-geom-component.ts).
  * les listes de l'API : chaque objet porte son `cruved` (U, D) que le web
    utilise pour activer « Modifier » et « Supprimer »
    (monitoring-datatable-g.component.html).

Ce script :
  --seed   crée les données de chaque compte de test (rejouable) ;
  (défaut) écrit pour chaque profil ce que le web autorise (JSON) ;
  --check  vérifie que le serveur applique bien ce qu'il annonce
           (création, modification et suppression réelles, sur des objets
           jetables pour les suppressions).

Usage : web_reference.py --url http://127.0.0.1:5000 [--seed] [--check] [--out f.json]
Les comptes et leurs droits sont posés par profiles.sql.
"""
import argparse
import json
import sys

import requests

MODULE = "POPAmphibien"
PASSWORD = "admin"
PROFILES = ["perm_lecteur", "perm_moi", "perm_moi_seul", "perm_orga",
            "perm_orgb", "perm_visiteur", "perm_sans_jdd", "perm_sans_module",
            "perm_sites", "perm_orga_lect", "perm_inventeur", "perm_jdd_moi",
            "perm_par_groupe"]
# Comptes qui saisissent des données (ont le droit C partout).
CREATORS = ["perm_moi", "perm_moi_seul", "perm_orga", "perm_orgb"]
OBJECTS = {  # type d'objet de l'app → objet de permission
    "sites_group": "MONITORINGS_GRP_SITES",
    "site": "MONITORINGS_SITES",
    "visit": "MONITORINGS_VISITES",
    "observation": "MONITORINGS_VISITES",
}
TAG = "perm:"  # préfixe des données de ce banc (commentaires des visites/obs)


class Api:
    def __init__(self, url, login):
        self.url = url.rstrip("/")
        r = requests.post(f"{self.url}/auth/login",
                          json={"login": login, "password": PASSWORD, "id_application": 1})
        r.raise_for_status()
        body = r.json()
        self.login = login
        self.user = body["user"]
        self.s = requests.Session()
        self.s.headers["Authorization"] = f"Bearer {body['token']}"
        self.prefix = self._prefix()
        # Écritures comme l'app : nouvelle API si elle accepte POST
        # (monitoring 1.4.0), sinon routes legacy /object (1.3.x).
        allow = self.s.options(f"{self.url}{self.prefix}/{MODULE}/sites").headers.get("Allow", "")
        self.legacy_writes = "POST" not in allow

    def _prefix(self):
        # Même sonde que l'app (MonitoringApiModeResolver).
        for p in ("/monitorings/refacto", "/monitorings"):
            if self.s.options(f"{self.url}{p}/{MODULE}/sites").status_code < 400:
                return p
        return "/monitorings/refacto"

    def get(self, path, **params):
        r = self.s.get(f"{self.url}{path}", params=params)
        return r

    def req(self, method, path, body=None):
        return self.s.request(method, f"{self.url}{path}", json=body)


def items(api, kind):
    r = api.get(f"{api.prefix}/{MODULE}/{kind}", limit=1000)
    if r.status_code == 200:
        return r.json().get("items", [])
    if kind != "observations":
        return None
    # monitoring 1.3.x : pas de liste des observations ; le web les lit dans
    # la fiche de leur visite (route legacy), avec leur `cruved`.
    out = []
    for visit in items(api, "visits") or []:
        fiche = api.get(f"/monitorings/object/{MODULE}/visit/{visit['id_base_visit']}", depth=1)
        for child in fiche.json().get("children", {}).get("observation", []):
            obs = api.get(f"/monitorings/object/{MODULE}/observation/{child['id']}", depth=0)
            out.append({**obs.json()["properties"], "cruved": child["cruved"]})
    return out


def module_ids(api):
    admin_mod = [m for m in api.get("/gn_commons/modules").json() if m["module_code"] == MODULE]
    return admin_mod[0]["id_module"] if admin_mod else None


# --------------------------------------------------------------------- seed
def seed(url):
    admin = Api(url, "admin")
    id_module = module_ids(admin)
    types = admin.get(f"{admin.prefix}/{MODULE}/sites", limit=1).json()["items"][0]["types_site"]
    # monitoring 1.4.0 : liste d’ids ; 1.3.x : objets (id = id_nomenclature_type_site).
    t = types[0]
    id_type = t if isinstance(t, int) else t.get("id_type_site", t.get("id_nomenclature_type_site"))
    id_dataset = admin.get(f"/monitorings/object/{MODULE}/module",
                           depth=0, field_name="module_code").json()["properties"]["datasets"][0]
    users = {}
    for login in PROFILES:
        users[login] = Api(url, login).user

    def site_names():
        return {s["base_site_name"]: s for s in items(admin, "sites")}

    def create(api, object_type, props, geometry=None):
        body = {"type": "Feature", "module_code": MODULE, "geometry": geometry,
                "properties": props}
        r = api.req("POST", f"/monitorings/object/{MODULE}/{object_type}", body)
        if r.status_code >= 400:
            sys.exit(f"{api.login} : création {object_type} refusée ({r.status_code}) {r.text[:200]}")
        return r.json()["id"]

    def full_chain(api, label, inventor=None, observers=None):
        """Groupe, site, visite et observation saisis par `api`."""
        me = api.user["id_role"]
        id_group = create(api, "sites_group", {
            "sites_group_name": f"Groupe perm {label}", "sites_group_code": "GP",
            "id_digitiser": me, "modules": [id_module]})
        id_site = create(api, "site", {
            "base_site_name": f"Site perm {label}", "base_site_code": "SP",
            "id_inventor": inventor or me, "id_digitiser": me,
            "id_sites_group": id_group, "types_site": [id_type], "modules": [id_module]},
            {"type": "Point", "coordinates": [5.76, 45.16]})
        id_visit = create(api, "visit", {
            "id_base_site": id_site, "id_module": id_module, "id_dataset": id_dataset,
            "visit_date_min": "2026-04-01", "observers": observers or [me], "id_digitiser": me,
            "num_passage": 1, "expertise": "Débutant", "accessibility": "Non",
            "comments": f"{TAG}visite {label}"})
        create(api, "observation", {
            "id_base_visit": id_visit, "id_digitiser": me, "cd_nom": 212, "presence": "Oui", "count_min": 1,
            "comments": f"{TAG}observation {label}"})
        return id_site, id_visit

    existing = site_names()
    for login in CREATORS:
        if f"Site perm {login}" not in existing:
            full_chain(Api(url, login), login)
            print(f"données de {login} créées")
    # Règles « mes données » autres que le saisisseur : inventeur d'un site,
    # observateur d'une visite (saisis par admin, autre organisme).
    moi = users["perm_moi"]["id_role"]
    if "Site perm admin inventeur perm_moi" not in existing:
        full_chain(admin, "admin inventeur perm_moi", inventor=moi)
        print("site admin (inventeur perm_moi) créé")
    if "Site perm admin observateur perm_moi" not in existing:
        full_chain(admin, "admin observateur perm_moi",
                   observers=[admin.user["id_role"], moi])
        print("visite admin (observateur perm_moi) créée")
    # Inventeur d'un site dont il ne peut pas lire le groupe (« mes données »).
    if "Site perm admin inventeur perm_inventeur" not in existing:
        full_chain(admin, "admin inventeur perm_inventeur",
                   inventor=users["perm_inventeur"]["id_role"])
        print("site admin (inventeur perm_inventeur) créé")


# ---------------------------------------------------------------- reference
def is_bench(kind, item):
    if kind == "sites_groups":
        return (item.get("sites_group_name") or "").startswith("Groupe perm ")
    if kind == "sites":
        return (item.get("base_site_name") or "").startswith("Site perm ")
    return (item.get("comments") or "").startswith(TAG)


def label(kind, item):
    if kind == "sites_groups":
        return item["sites_group_name"]
    if kind == "sites":
        return item["base_site_name"]
    return item["comments"][len(TAG):]


def reference(url, profile):
    api = Api(url, profile)
    mods = {m["module_code"]: m for m in api.get("/gn_commons/modules").json()}
    out = {"profil": profile, "organisme": api.user.get("id_organisme")}
    mod = mods.get(MODULE)
    if not mod:
        out["module_visible"] = False
        return out
    scopes = {o["code_object"]: o["cruved"] for o in mod.get("objects", [])}
    out["module_visible"] = scopes.get("MONITORINGS_MODULES", mod["cruved"]).get("R", 0) > 0
    out["peut_creer"] = {t: scopes.get(code, mod["cruved"]).get("C", 0) > 0
                         for t, code in OBJECTS.items()}
    out["portees"] = {code: {a: scopes.get(code, {}).get(a, 0) for a in "CRUD"}
                      for code in sorted(set(OBJECTS.values()))}
    # Jeux proposés par le champ « Jeu de données » du formulaire de visite
    # (config générique : creatable_in_module = <module>.MONITORINGS_VISITES).
    r = api.req("POST", "/meta/datasets", {"create": f"{MODULE}.MONITORINGS_VISITES"})
    out["jeux_saisie"] = sorted(d["id_dataset"] for d in r.json()) if r.status_code == 200 else "refusé"
    out["objets"] = {}
    for kind in ("sites_groups", "sites", "visits", "observations"):
        lst = items(api, kind)
        if lst is None:
            out["objets"][kind] = "refusé"
            continue
        out["objets"][kind] = {
            label(kind, it): {"U": bool(it["cruved"]["U"]), "D": bool(it["cruved"]["D"])}
            for it in lst if is_bench(kind, it)}
    out["_api"] = api
    return out


# -------------------------------------------------------------------- check
ID_KEYS = {"sites_groups": "id_sites_group", "sites": "id_base_site",
           "visits": "id_base_visit", "observations": "id_observation"}
PATCH_PROPS = {"sites_groups": {"comments": "perm"}, "sites": {"base_site_description": "perm"},
               "visits": {"comments": None}, "observations": {"comments": None}}


def check(url, refs):
    """Le serveur applique-t-il ce qu'il annonce ? Écarts listés."""
    admin = Api(url, "admin")
    gaps = []
    nb_groups = len(items(admin, "sites_groups"))
    for ref in refs:
        api = ref.get("_api")
        if not api or not ref.get("module_visible"):
            continue
        for kind, objs in ref["objets"].items():
            if not isinstance(objs, dict):
                continue
            by_label = {label(kind, it): it for it in items(admin, kind) if is_bench(kind, it)}
            for lbl, flags in objs.items():
                it = by_label[lbl]
                props = dict(PATCH_PROPS[kind])
                if "comments" in props and props["comments"] is None:
                    props["comments"] = it["comments"]  # inchangé
                # Sans son identifiant dans le corps, monitoring 1.4.0 crée un
                # nouveau groupe au lieu de modifier celui de l'URL.
                props[ID_KEYS[kind]] = it[ID_KEYS[kind]]
                if api.legacy_writes:
                    legacy = {"sites_groups": "sites_group", "sites": "site",
                              "visits": "visit", "observations": "observation"}[kind]
                    path = f"/monitorings/object/{MODULE}/{legacy}/{it[ID_KEYS[kind]]}"
                    body = {"type": "Feature", "module_code": MODULE, "properties": props}
                else:
                    path = f"{api.prefix}/{MODULE}/{kind}/{it[ID_KEYS[kind]]}"
                    body = {"properties": props}
                r = api.req("PATCH", path, body)
                # Le contrôle des droits passe avant la validation des
                # données : 422 = autorisé mais charge incomplète.
                ok = r.status_code not in (401, 403)
                if ok != flags["U"]:
                    gaps.append(f"{ref['profil']} U {kind} « {lbl} » : annoncé {flags['U']}, "
                                f"serveur {r.status_code}")
    if len(items(admin, "sites_groups")) != nb_groups:
        gaps.append("une modification de groupe a créé un groupe")
    return gaps


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", default="http://127.0.0.1:5000")
    ap.add_argument("--seed", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--out")
    a = ap.parse_args()
    if a.seed:
        seed(a.url)
    refs = [reference(a.url, p) for p in PROFILES]
    clean = [{k: v for k, v in r.items() if k != "_api"} for r in refs]
    text = json.dumps(clean, ensure_ascii=False, indent=1)
    if a.out:
        open(a.out, "w").write(text + "\n")
    else:
        print(text)
    if a.check:
        gaps = check(a.url, refs)
        print("\n".join(gaps) or "serveur conforme à ce qu'il annonce", file=sys.stderr)
        sys.exit(1 if gaps else 0)


if __name__ == "__main__":
    main()
