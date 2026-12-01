import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon_search_result.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/taxon_service.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/taxon_selector_widget.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/taxref_alpestris.dart';

// Mocks pour TaxonService
class MockTaxonService extends Mock implements TaxonService {}

class FakeTaxon extends Fake implements Taxon {}

void main() {
  late MockTaxonService mockTaxonService;
  
  // Données de test
  final testTaxon1 = Taxon(
    cdNom: 1,
    nomComplet: "Taxon de test 1",
    lbNom: "Taxon1",
    nomVern: "Nom vernaculaire 1",
  );
  
  final testTaxon2 = Taxon(
    cdNom: 2,
    nomComplet: "Taxon de test 2",
    lbNom: "Taxon2",
    nomVern: "Nom vernaculaire 2",
  );
  
  final testTaxons = [testTaxon1, testTaxon2];

  setUpAll(() {
    registerFallbackValue(FakeTaxon());
  });

  setUp(() {
    mockTaxonService = MockTaxonService();
  });

  Future<void> pumpTaxonSelectorWidget(
    WidgetTester tester, {
    int? value,
    int? idListTaxonomy,
    Map<String, dynamic>? fieldConfig,
    bool isRequired = false,
    ValueChanged<int?>? onChanged,
  }) async {
    if (value != null) {
      when(() => mockTaxonService.getTaxonByCdNom(value))
          .thenAnswer((_) async => testTaxons.firstWhere((t) => t.cdNom == value));
    }

    if (idListTaxonomy != null) {
      when(() => mockTaxonService.getSuggestionTaxons(idListTaxonomy))
          .thenAnswer((_) async => testTaxons);
    }
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taxonServiceProvider.overrideWith((_) => mockTaxonService),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TaxonSelectorWidget(
              moduleId: 123,
              onChanged: onChanged ?? (_) {},
              label: 'Taxon de test',
              value: value,
              isRequired: isRequired,
              idListTaxonomy: idListTaxonomy,
              fieldConfig: fieldConfig,
            ),
          ),
        ),
      ),
    );
    
    // Permettre le chargement asynchrone
    await tester.pumpAndSettle();
  }

  group('TaxonSelectorWidget UI Tests', () {
    testWidgets('should show correct initial state with empty value', 
        (WidgetTester tester) async {
      // Arrange & Act
      await pumpTaxonSelectorWidget(tester);

      // Assert
      expect(find.text('Taxon de test'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('Rechercher un taxon...'), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsNothing);
    });
    
    testWidgets('should display selected taxon initially when value is provided', 
        (WidgetTester tester) async {
      // Arrange & Act
      await pumpTaxonSelectorWidget(tester, value: 1);

      // Assert : nom valide (ici nom complet), comme le champ web
      expect(find.text('Taxon de test 1'), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsOneWidget);
      expect(find.byIcon(Icons.search), findsNothing);
    });
    
    testWidgets('should show suggestions when focused and no text entered',
        (WidgetTester tester) async {
      // Arrange - les suggestions nécessitent un idListTaxonomy
      await pumpTaxonSelectorWidget(tester, idListTaxonomy: 100);

      // Act - Attendre que les suggestions s'affichent
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Suggestions:'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(2));
      expect(find.textContaining('Taxon1 = Taxon de test 1 - [1]', findRichText: true),
          findsOneWidget);
      expect(find.textContaining('Taxon2 = Taxon de test 2 - [2]', findRichText: true),
          findsOneWidget);
    });
    
    testWidgets('should clear selection when clear button is tapped',
        (WidgetTester tester) async {
      // Arrange
      await pumpTaxonSelectorWidget(tester, value: 1);
      
      // Vérifier que la valeur est initialement affichée
      expect(find.text('Taxon de test 1'), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsOneWidget);
      
      // Act
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      
      // Assert
      // Après avoir appuyé sur clear, le champ de texte devrait être vide et l'icône search devrait être visible
      // Vérifier que le champ TextFormField est vide
      final textField = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(textField.controller!.text, '');
      expect(find.byIcon(Icons.search), findsOneWidget);
    });
    
    testWidgets('should use idListTaxonomy from field config when available',
        (WidgetTester tester) async {
      // Arrange
      final fieldConfig = {
        'id_list': 456,
        'type_util': 'taxonomy',
      };

      // Mock pour getSuggestionTaxons avec l'ID spécifique de la configuration
      when(() => mockTaxonService.getSuggestionTaxons(456))
          .thenAnswer((_) async => testTaxons);

      // Act
      await pumpTaxonSelectorWidget(
        tester,
        fieldConfig: fieldConfig,
        idListTaxonomy: 123, // Ce paramètre devrait être ignoré en faveur de fieldConfig['id_list']
      );

      // Assert
      await tester.pumpAndSettle();
      verify(() => mockTaxonService.getSuggestionTaxons(456)).called(1);
      verifyNever(() => mockTaxonService.getSuggestionTaxons(123));
    });
    
    testWidgets('should mark field as required if isRequired is true',
        (WidgetTester tester) async {
      // Arrange
      await pumpTaxonSelectorWidget(tester, isRequired: true);
      
      // Assert
      expect(find.text('Taxon de test *'), findsOneWidget);
    });
    
    testWidgets(
        'taxonomy_display_field_name n\'est plus lu : nom valide après sélection',
        (WidgetTester tester) async {
      // Le web ne s'en sert pas pour l'autocomplétion : le champ affiche le
      // nom valide (avec auteur) du taxon choisi.
      await pumpTaxonSelectorWidget(
        tester,
        fieldConfig: {
          'taxonomy_display_field_name': 'lb_nom',
          'type_util': 'taxonomy',
        },
        value: 1,
      );

      expect(find.text('Taxon de test 1'), findsOneWidget);
      expect(find.text('Taxon1'), findsNothing);
    });
  });

  group('TaxonSelectorWidget Integration Tests', () {
    testWidgets('should search taxons when text is entered',
        (WidgetTester tester) async {
      // Arrange
      await pumpTaxonSelectorWidget(tester);
      
      // Mock pour la recherche de taxons
      when(() => mockTaxonService.searchTaxons('tax', idListe: null))
          .thenAnswer((_) async =>
              testTaxons.expand(TaxonSearchResult.entriesFor).toList());
      
      // Act
      await tester.enterText(find.byType(TextFormField), 'tax');
      await tester.pumpAndSettle();
      
      // Assert
      verify(() => mockTaxonService.searchTaxons('tax', idListe: null)).called(1);
    });
    
    testWidgets('should select taxon when a search result is tapped',
        (WidgetTester tester) async {
      // Arrange
      await pumpTaxonSelectorWidget(tester);
      
      // Mock pour la recherche de taxons
      when(() => mockTaxonService.searchTaxons('tax', idListe: null))
          .thenAnswer((_) async =>
              testTaxons.expand(TaxonSearchResult.entriesFor).toList());
      
      // Act
      await tester.enterText(find.byType(TextFormField), 'tax');
      await tester.pumpAndSettle();
      
      // Trouver et taper sur le premier résultat de recherche
      await tester.tap(
          find.textContaining('Taxon1 = Taxon de test 1 - [1]', findRichText: true));
      await tester.pumpAndSettle();
      
      // Assert
      expect(find.text('Taxon de test 1'), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsOneWidget);
    });
    
    testWidgets(
        'exemple terrain : synonymes discernables, nom valide affiché, '
        'cd_nom du synonyme enregistré', (WidgetTester tester) async {
      int? saved;
      await pumpTaxonSelectorWidget(tester, onChanged: (v) => saved = v);
      // Le nom valide et son synonyme le plus proche (« apuana » / « apuanus »)
      final apuan = taxrefAlpestris
          .where((t) => t.cdNom == 699558 || t.cdNom == 1017213)
          .expand(TaxonSearchResult.entriesFor)
          .toList();
      when(() => mockTaxonService.searchTaxons('apuan', idListe: null))
          .thenAnswer((_) async => apuan);

      await tester.enterText(find.byType(TextFormField), 'apuan');
      await tester.pumpAndSettle();

      // Plus deux lignes « Triton des Alpes apuanes (Le) (…) » semblables :
      // chaque ligne donne le nom valide, le rang et le code.
      const synonym = 'Ichthyosaura alpestris apuanus = '
          'Ichthyosaura alpestris apuana (Bonaparte, 1839) - [SSES - 1017213]';
      expect(find.textContaining(synonym, findRichText: true), findsOneWidget);
      const valid = 'Ichthyosaura alpestris apuana = '
          'Ichthyosaura alpestris apuana (Bonaparte, 1839) - [SSES - 699558]';
      expect(find.textContaining(valid, findRichText: true), findsOneWidget);

      // Pastille de statut : « synonyme » (orange) ou « valide » (verte)
      Finder badgeOf(String line, String status) => find.descendant(
          of: find.ancestor(
              of: find.textContaining(line, findRichText: true),
              matching: find.byType(ListTile)),
          matching: find.byKey(Key('taxon-badge-$status')));
      expect(badgeOf(synonym, 'synonyme'), findsOneWidget);
      expect(badgeOf(synonym, 'valide'), findsNothing);
      expect(badgeOf(valid, 'valide'), findsOneWidget);
      expect(badgeOf(valid, 'synonyme'), findsNothing);

      await tester.tap(find.textContaining(synonym, findRichText: true));
      await tester.pumpAndSettle();

      expect(saved, 1017213);
      expect(find.text('Ichthyosaura alpestris apuana (Bonaparte, 1839)'),
          findsOneWidget);
    });

    // Ce test a été temporairement désactivé car il nécessite un refactoring
    /*
    testWidgets('should validate taxon belongs to list when idListTaxonomy is provided',
        (WidgetTester tester) async {
      // Arrange
      final invalidTaxon = Taxon(
        cdNom: 3,
        nomComplet: "Taxon invalide",
        lbNom: "TaxonInvalide",
      );
      
      // Configurer le mock pour simuler un taxon qui n'appartient pas à la liste
      when(() => mockTaxonService.getTaxonByCdNom(3))
          .thenAnswer((_) async => invalidTaxon);
          
      when(() => mockTaxonService.getTaxonsByListId(456))
          .thenAnswer((_) async => testTaxons); // Ne contient pas invalidTaxon
      
      // Act
      await pumpTaxonSelectorWidget(
        tester, 
        value: 3,
        idListTaxonomy: 456,
      );
      
      // Assert - Le widget devrait effacer la sélection car le taxon n'est pas dans la liste
      await tester.pumpAndSettle();
      expect(find.text('Taxon invalide'), findsNothing);
      expect(find.byIcon(Icons.search), findsOneWidget);
    });
    */
  });
}