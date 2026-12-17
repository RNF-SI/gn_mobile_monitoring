import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/observer_picker.dart';

/// Menu « Observateurs par défaut » : personnes cochées d'office, avec
/// l'utilisateur connecté, dans les observateurs de chaque nouvelle saisie.
/// Réglage de l'appareil, effacé à la déconnexion.
class DefaultObserversDialog {
  static Future<void> show(BuildContext context, WidgetRef ref) async {
    final userId =
        await ref.read(getUserIdFromLocalStorageUseCaseProvider).execute();
    final known = await ref.read(getKnownObserversUseCaseProvider).execute();
    final current =
        await ref.read(getDefaultObserversUseCaseProvider).execute();
    if (!context.mounted) return;

    // L'utilisateur connecté est déjà coché d'office : pas proposé ici.
    final choices = [for (final o in known) if (o.idRole != userId) o];
    if (choices.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Observateurs par défaut'),
          content: const Text(
              'Aucune liste d\'observateurs sur l\'appareil : téléchargez un '
              'module ou mettez à jour les données, puis revenez ici.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final offered = {for (final o in choices) o.idRole};
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => ObserverDialog(
        key: const Key('default-observers-dialog'),
        title: 'Observateurs par défaut',
        message: 'Cochées d\'office avec vous dans les observateurs de chaque '
            'nouvelle saisie (si la liste du protocole les propose). '
            'On peut les retirer au cas par cas.',
        choices: choices,
        selected: [for (final id in current) if (offered.contains(id)) id],
        multiple: true,
      ),
    );
    if (result == null) return;
    await ref.read(setDefaultObserversUseCaseProvider).execute(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result.isEmpty
          ? 'Plus d\'observateur par défaut : vous seul serez coché.'
          : 'Observateurs par défaut enregistrés (${result.length}).'),
    ));
  }
}
