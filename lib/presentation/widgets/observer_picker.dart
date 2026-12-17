import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Choix d'une ou plusieurs personnes dans la liste d'observateurs du champ
/// (#230), comme le champ « observateurs » du formulaire web.
///
/// Les personnes choisies s'affichent par leur nom ; l'utilisateur connecté
/// figure dans les choix même s'il n'est pas dans la liste.
class ObserverPicker extends ConsumerStatefulWidget {
  final String label;
  final bool required;
  final String? description;

  /// Chemin de la liste (`users/menu/<id>`…), `null` si le champ n'en
  /// déclare pas : seul l'utilisateur connecté est alors proposé.
  final String? listPath;
  final bool multiple;
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  const ObserverPicker({
    super.key,
    required this.label,
    required this.required,
    required this.listPath,
    required this.multiple,
    required this.selected,
    required this.onChanged,
    this.description,
  });

  @override
  ConsumerState<ObserverPicker> createState() => _ObserverPickerState();
}

class _ObserverPickerState extends ConsumerState<ObserverPicker> {
  List<Observer> _choices = const [];
  Map<int, String> _names = const {};
  bool _listMissing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ObserverPicker old) {
    super.didUpdateWidget(old);
    if (old.listPath != widget.listPath ||
        !_sameIds(old.selected, widget.selected)) {
      _load();
    }
  }

  static bool _sameIds(List<int> a, List<int> b) =>
      a.length == b.length && a.toSet().containsAll(b);

  Future<void> _load() async {
    final path = widget.listPath;
    final list = path == null
        ? <Observer>[]
        : await ref.read(getObserverListUseCaseProvider).execute(path);
    final userId =
        await ref.read(getUserIdFromLocalStorageUseCaseProvider).execute();
    final userName =
        await ref.read(getUserNameFromLocalStorageUseCaseProvider).execute();
    final names = {
      for (final o in list) o.idRole: o.name,
      ...await ref
          .read(getObserverNamesUseCaseProvider)
          .execute(widget.selected.where((id) => !list.any((o) => o.idRole == id))),
    };
    final choices = [...list];
    if (userId > 0 && !choices.any((o) => o.idRole == userId)) {
      final name = names[userId] ?? userName ?? 'Moi';
      names[userId] = name;
      choices.insert(0, Observer(idRole: userId, name: name));
    }
    if (!mounted) return;
    setState(() {
      _choices = choices;
      _names = names;
      _listMissing = path != null && list.isEmpty;
    });
  }

  String _nameOf(int id) => _names[id] ?? 'Observateur #$id';

  Future<void> _openDialog() async {
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => ObserverDialog(
        title: widget.label,
        choices: _choices,
        selected: widget.selected,
        multiple: widget.multiple,
      ),
    );
    if (result != null) widget.onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 13.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.required ? '${widget.label} *' : widget.label,
              style: const TextStyle(fontWeight: FontWeight.w500)),
          if (widget.description != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(widget.description!,
                  style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey)),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final id in widget.selected)
                InputChip(
                  key: Key('observer-chip-$id'),
                  label: Text(_nameOf(id)),
                  onDeleted: () => widget.onChanged(
                      [...widget.selected]..remove(id)),
                ),
              ActionChip(
                key: const Key('observer-picker-button'),
                avatar: Icon(widget.multiple ? Icons.group_add : Icons.person,
                    size: 18),
                label: Text(widget.selected.isEmpty
                    ? 'Choisir'
                    : (widget.multiple ? 'Ajouter / retirer' : 'Changer')),
                onPressed: _openDialog,
              ),
            ],
          ),
          if (_listMissing)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Liste des observateurs pas encore téléchargée : '
                'synchronisez pour choisir d\'autres personnes.',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

/// Choix d'une ou plusieurs personnes dans une liste, avec recherche
/// au-delà de 8 personnes. Renvoie les identifiants choisis, ou `null`.
class ObserverDialog extends StatefulWidget {
  final String title;
  final List<Observer> choices;
  final List<int> selected;
  final bool multiple;

  /// Explication affichée au-dessus de la liste.
  final String? message;

  const ObserverDialog({
    super.key,
    required this.title,
    required this.choices,
    required this.selected,
    required this.multiple,
    this.message,
  });

  @override
  State<ObserverDialog> createState() => ObserverDialogState();
}

class ObserverDialogState extends State<ObserverDialog> {
  late final List<int> _selected = [...widget.selected];
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final query = _filter.toLowerCase();
    final shown = widget.choices
        .where((o) => query.isEmpty || o.name.toLowerCase().contains(query))
        .toList();
    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Text(widget.message!),
              ),
            if (widget.choices.length > 8)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextField(
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search), hintText: 'Rechercher'),
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final o in shown)
                    widget.multiple
                        ? CheckboxListTile(
                            key: Key('observer-option-${o.idRole}'),
                            title: Text(o.name),
                            value: _selected.contains(o.idRole),
                            onChanged: (checked) => setState(() => checked!
                                ? _selected.add(o.idRole)
                                : _selected.remove(o.idRole)),
                          )
                        : RadioListTile<int>(
                            key: Key('observer-option-${o.idRole}'),
                            title: Text(o.name),
                            value: o.idRole,
                            groupValue:
                                _selected.isEmpty ? null : _selected.first,
                            onChanged: (id) =>
                                Navigator.of(context).pop(<int>[id!]),
                          ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        if (widget.multiple)
          FilledButton(
            key: const Key('observer-dialog-ok'),
            onPressed: () => Navigator.of(context).pop(_selected),
            child: const Text('Valider'),
          ),
      ],
    );
  }
}
