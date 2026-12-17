import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/presentation/view/help/help_content.dart';
import 'package:gn_mobile_monitoring/presentation/view/help/help_page.dart';

/// Aide de l'application (menu ☰ → « Aide »).
void main() {
  Future<void> pump(WidgetTester tester, {String? section}) async {
    await tester.pumpWidget(
        MaterialApp(home: HelpPage(initialSection: section)));
    await tester.pumpAndSettle();
  }

  testWidgets('toutes les rubriques, repliées', (tester) async {
    await pump(tester);
    for (final section in helpSections) {
      await tester.scrollUntilVisible(find.text(section.title), 100);
      expect(find.text(section.title), findsOneWidget);
    }
    expect(find.textContaining('Relancez le téléversement'), findsNothing);
  });

  testWidgets('une rubrique s\'ouvre au toucher', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Observateurs'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Observateurs par défaut'), findsOneWidget);
  });

  testWidgets('ouverte sur une rubrique, qui est dépliée et visible',
      (tester) async {
    await pump(tester, section: HelpTopics.problem);
    expect(find.textContaining('Export des logs'), findsOneWidget);
    expect(tester.getTopLeft(find.text('En cas de problème')).dy,
        lessThan(tester.getSize(find.byType(Scaffold)).height));
  });

  testWidgets('étapes et puces : marqueur à part', (tester) async {
    await pump(tester, section: HelpTopics.principle);
    expect(find.text('1.'), findsOneWidget);
    expect(find.textContaining('Avec du réseau, téléchargez le module'),
        findsOneWidget);
  });

  test('rubriques : identifiants uniques, toutes celles de HelpTopics', () {
    final ids = helpSections.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(
        ids,
        containsAll([
          HelpTopics.principle,
          HelpTopics.observers,
          HelpTopics.rights,
          HelpTopics.upload,
          HelpTopics.duplicates,
          HelpTopics.update,
          HelpTopics.problem,
        ]));
  });

  test('les libellés cités entre « » existent dans l\'application', () {
    // Texte de toutes les sources, sauf l'aide elle-même, chaînes
    // découpées sur plusieurs lignes recollées.
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') && !f.path.contains('help_content.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n')
        .replaceAll(RegExp(r"'\s*\n\s*'"), '')
        .replaceAll("\\'", "'");
    final quoted = RegExp(r'« ([^»]+) »');
    final missing = <String>[
      for (final section in helpSections)
        for (final paragraph in section.paragraphs)
          for (final m in quoted.allMatches(paragraph))
            if (!sources.contains(m.group(1)!)) m.group(1)!,
    ];
    expect(missing, isEmpty,
        reason: 'libellés de l\'aide introuvables dans lib/ : à mettre à '
            'jour dans help_content.dart');
  });
}
