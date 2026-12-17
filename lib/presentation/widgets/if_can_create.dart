import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/module_permissions_provider.dart';

/// Affiche [child] (un bouton de création) seulement si l'utilisateur a le
/// droit de créer [object] dans le module, comme le module web (#257).
class IfCanCreate extends ConsumerWidget {
  final int? moduleId;
  final PermissionObject object;
  final Widget child;

  const IfCanCreate({
    super.key,
    required this.moduleId,
    required this.object,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return canCreateIn(ref, moduleId, object) ? child : const SizedBox.shrink();
  }
}
