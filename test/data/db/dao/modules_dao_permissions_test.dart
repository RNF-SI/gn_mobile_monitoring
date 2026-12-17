import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';

/// Droits de l'utilisateur par module (#257).
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  test('droits jamais reçus : inconnus, la création reste proposée', () async {
    final p = await db.modulesDao.getModulePermissions(12);
    expect(p.isKnown, isFalse);
    expect(p.canCreate(PermissionObject.site), isTrue);
  });

  test('aller-retour des portées par objet', () async {
    await db.modulesDao.replaceModulePermissions({
      12: {
        PermissionObject.sitesGroup: const PermissionScopes(read: 3),
        PermissionObject.site: const PermissionScopes(read: 3),
        PermissionObject.visit:
            const PermissionScopes(create: 3, read: 3, update: 1, delete: 1),
      },
    });
    final p = await db.modulesDao.getModulePermissions(12);
    expect(p.isKnown, isTrue);
    expect(p.canCreate(PermissionObject.sitesGroup), isFalse);
    expect(p.canCreate(PermissionObject.site), isFalse);
    expect(p.canCreate(PermissionObject.visit), isTrue);
    expect(p.scopesFor(PermissionObject.visit),
        const PermissionScopes(create: 3, read: 3, update: 1, delete: 1));
  });

  test('module absent de la réponse du serveur : aucun droit', () async {
    await db.modulesDao.replaceModulePermissions({
      12: {PermissionObject.site: const PermissionScopes(create: 3)},
    });
    final p = await db.modulesDao.getModulePermissions(99);
    expect(p.isKnown, isTrue);
    expect(p.canCreate(PermissionObject.site), isFalse);
  });

  test('une nouvelle synchronisation remplace les anciens droits', () async {
    await db.modulesDao.replaceModulePermissions({
      12: {PermissionObject.site: const PermissionScopes(create: 3)},
    });
    await db.modulesDao.replaceModulePermissions({
      12: {PermissionObject.site: const PermissionScopes(read: 3)},
    });
    final p = await db.modulesDao.getModulePermissions(12);
    expect(p.canCreate(PermissionObject.site), isFalse);
  });
}
