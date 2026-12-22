import 'package:flutter/material.dart';
import 'package:gn_mobile_monitoring/presentation/view/help/help_content.dart';

/// Aide de l'application (menu ☰ → « Aide »). [initialSection] ouvre une
/// rubrique et la fait défiler à l'écran, pour y renvoyer depuis un écran
/// de l'app (bilan d'un téléversement incomplet, jeux de données…).
class HelpPage extends StatefulWidget {
  final String? initialSection;
  final List<HelpSection> sections;

  const HelpPage({
    super.key,
    this.initialSection,
    this.sections = helpSections,
  });

  /// Ouvre l'aide, éventuellement sur la rubrique [section].
  static Future<void> open(BuildContext context, {String? section}) =>
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HelpPage(initialSection: section),
      ));

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final _initialKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.initialSection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _initialKey.currentContext;
        if (target != null && mounted) {
          Scrollable.ensureVisible(target,
              duration: const Duration(milliseconds: 300));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aide')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                children: [
                  for (final section in widget.sections)
                    _HelpSectionTile(
                      key: section.id == widget.initialSection
                          ? _initialKey
                          : null,
                      section: section,
                      initiallyExpanded: section.id == widget.initialSection,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpSectionTile extends StatelessWidget {
  final HelpSection section;
  final bool initiallyExpanded;

  const _HelpSectionTile({
    super.key,
    required this.section,
    required this.initiallyExpanded,
  });

  static final _step = RegExp(r'^(\d+)\.\s+');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      key: PageStorageKey('help-section-${section.id}'),
      initiallyExpanded: initiallyExpanded,
      leading: Icon(section.icon, color: theme.colorScheme.primary),
      title: Text(section.title,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in section.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _paragraph(paragraph, theme),
          ),
      ],
    );
  }

  Widget _paragraph(String text, ThemeData theme) {
    final style = theme.textTheme.bodyMedium;
    String? marker;
    var body = text;
    if (text.startsWith('• ')) {
      marker = '•';
      body = text.substring(2);
    } else {
      final step = _step.firstMatch(text);
      if (step != null) {
        marker = '${step.group(1)}.';
        body = text.substring(step.end);
      }
    }
    if (marker == null) return Text(body, style: style);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 22, child: Text(marker, style: style)),
        Expanded(child: Text(body, style: style)),
      ],
    );
  }
}
