#!/usr/bin/env python3
"""Relève les champs de nomenclature dont la liste est restreinte par la config
du protocole : `filters` (widget datalist) ou `cd_nomenclatures` (widget
nomenclature).

Usage : extract_nomenclature_filters.py <dossier_protocoles> [<dossier> ...] > fields.json

Chaque dossier contient un sous-dossier par module (site.json, visit.json…),
comme https://github.com/PnX-SI/protocoles_suivi.
"""
import json
import os
import re
import sys

OBJECTS = ['module', 'sites_group', 'site', 'visit', 'observation',
           'observation_detail']
KEPT_KEYS = ['type_widget', 'type_util', 'api', 'code_nomenclature_type',
             'keyValue', 'keyLabel', 'data_path', 'filters', 'cd_nomenclatures',
             'multiple', 'multi_select', 'orderBy', 'nullDefault', 'required']


def load(path):
    try:
        with open(path, encoding='utf-8') as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def type_code(field):
    if field.get('code_nomenclature_type'):
        return field['code_nomenclature_type']
    m = re.search(r'nomenclatures/nomenclature/([A-Za-z0-9_]+)', field.get('api') or '')
    return m.group(1) if m else None


def restricted(field):
    widget = field.get('type_widget')
    if widget == 'datalist' and isinstance(field.get('filters'), dict):
        return any(v for v in field['filters'].values())
    if widget == 'nomenclature':
        return bool(field.get('cd_nomenclatures'))
    return False


def main(dirs):
    fields = []
    for root in dirs:
        for module in sorted(os.listdir(root)):
            for obj in OBJECTS:
                config = load(os.path.join(root, module, f'{obj}.json'))
                if not isinstance(config, dict):
                    continue
                for section in ('generic', 'specific'):
                    for name, field in (config.get(section) or {}).items():
                        if not isinstance(field, dict) or not restricted(field):
                            continue
                        code = type_code(field)
                        if not code:
                            continue
                        fields.append({
                            'protocol': module,
                            'object': obj,
                            'field': name,
                            'type_code': code,
                            'config': {k: field[k] for k in KEPT_KEYS if k in field},
                        })
    json.dump(fields, sys.stdout, ensure_ascii=False, indent=1)


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
