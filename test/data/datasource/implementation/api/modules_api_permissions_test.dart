import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/modules_api_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';

/// Lecture des droits dans `/gn_commons/modules`, comme le web (#257).
/// Réponse réelle de GeoNature 2.18.0 pour un profil « visites seulement ».
void main() {
  const visiteur = [
    {
      'id_module': 12,
      'module_code': 'POPAmphibien',
      'cruved': {'C': 0, 'R': 0, 'U': 0, 'D': 0, 'E': 0, 'V': 0},
      'objects': [
        {'code_object': 'MONITORINGS_VISITES', 'cruved': {'C': 3, 'D': 1, 'E': 0, 'R': 3, 'U': 1, 'V': 0}},
        {'code_object': 'MONITORINGS_SITES', 'cruved': {'C': 0, 'D': 0, 'E': 0, 'R': 3, 'U': 0, 'V': 0}},
        {'code_object': 'MONITORINGS_MODULES', 'cruved': {'C': 0, 'D': 0, 'E': 0, 'R': 3, 'U': 0, 'V': 0}},
        {'code_object': 'MONITORINGS_GRP_SITES', 'cruved': {'C': 0, 'D': 0, 'E': 0, 'R': 3, 'U': 0, 'V': 0}},
      ],
    },
  ];

  test('portées lues par objet de permission', () {
    final p = ModulePermissions(ModulesApiImpl.parseModulePermissions(visiteur)[12]!);
    expect(p.canCreate(PermissionObject.visit), isTrue);
    expect(p.canCreate(PermissionObject.site), isFalse);
    expect(p.canCreate(PermissionObject.sitesGroup), isFalse);
    expect(p.scopesFor(PermissionObject.visit),
        const PermissionScopes(create: 3, read: 3, update: 1, delete: 1));
  });

  test('objet absent : portées du module, comme PermissionService du web', () {
    final parsed = ModulesApiImpl.parseModulePermissions([
      {
        'id_module': 7,
        'cruved': {'C': 2, 'R': 3, 'U': 1, 'D': 0},
        'objects': [],
      },
    ]);
    expect(parsed[7]![PermissionObject.site],
        const PermissionScopes(create: 2, read: 3, update: 1));
  });

  test('entrées inexploitables ignorées', () {
    final parsed = ModulesApiImpl.parseModulePermissions([
      'texte',
      {'module_code': 'SANS_ID'},
      {'id_module': 3},
    ]);
    expect(parsed.keys, [3]);
    expect(ModulePermissions(parsed[3]!).canCreate(PermissionObject.visit), isFalse);
  });

  test('droits inconnus : rien n\'est masqué', () {
    expect(ModulePermissions.unknown.canCreate(PermissionObject.sitesGroup), isTrue);
  });
}
