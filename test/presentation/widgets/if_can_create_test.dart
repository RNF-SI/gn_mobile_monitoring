import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_module_permissions_use_case.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/if_can_create.dart';

class _Fixed implements GetModulePermissionsUseCase {
  _Fixed(this.permissions);
  final ModulePermissions permissions;
  @override
  Future<ModulePermissions> execute(int moduleId) async => permissions;
}

/// Boutons de création masqués comme sur le web (#257).
void main() {
  Future<void> pump(WidgetTester tester, ModulePermissions p,
      PermissionObject object) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        getModulePermissionsUseCaseProvider.overrideWithValue(_Fixed(p)),
      ],
      child: MaterialApp(
        home: IfCanCreate(
          moduleId: 12,
          object: object,
          child: const Text('Ajouter'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  const visiteur = ModulePermissions({
    PermissionObject.sitesGroup: PermissionScopes(read: 3),
    PermissionObject.site: PermissionScopes(read: 3),
    PermissionObject.visit: PermissionScopes(create: 3, read: 3, update: 1, delete: 1),
  });

  testWidgets('sans droit C : bouton masqué', (tester) async {
    await pump(tester, visiteur, PermissionObject.site);
    expect(find.text('Ajouter'), findsNothing);
  });

  testWidgets('avec droit C : bouton affiché', (tester) async {
    await pump(tester, visiteur, PermissionObject.visit);
    expect(find.text('Ajouter'), findsOneWidget);
  });

  testWidgets('droits inconnus : bouton affiché (comportement d\'avant)',
      (tester) async {
    await pump(tester, ModulePermissions.unknown, PermissionObject.sitesGroup);
    expect(find.text('Ajouter'), findsOneWidget);
  });
}
