import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:gn_mobile_monitoring/presentation/view/module/module_detail_page.dart';
import 'package:mocktail/mocktail.dart';

class MockGetCompleteModuleUseCase extends Mock
    implements GetCompleteModuleUseCase {}

/// Module sans groupes de sites, comme STERF (module → site → visite) :
/// la page du module affiche directement la liste des sites (#245).
Module _sterfLikeModule({required int nbSites}) => Module(
      id: 1,
      moduleCode: 'sterf',
      moduleLabel: 'Suivi Temporel des Rhopalocères de France',
      moduleDesc: 'Module de saisie du protocole STERF',
      sites: List.generate(
        nbSites,
        (i) => BaseSite(
          idBaseSite: i,
          baseSiteName: 'Transect $i',
          baseSiteCode: 'T$i',
          baseSiteDescription: 'Description du transect $i',
        ),
      ),
      complement: ModuleComplement(
        idModule: 1,
        configuration: ModuleConfiguration(
          module: ModuleConfig(childrenTypes: ['site']),
          site: ObjectConfig(label: 'Site', labelList: 'Sites'),
        ),
      ),
    );

Future<void> _pumpModulePage(
  WidgetTester tester, {
  required Size size,
  required double textScale,
  required int nbSites,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final module = _sterfLikeModule(nbSites: nbSites);
  final useCase = MockGetCompleteModuleUseCase();
  when(() => useCase.execute(any())).thenAnswer((_) async => module);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        getCompleteModuleUseCaseProvider.overrideWithValue(useCase),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: ModuleDetailPage(
          moduleInfo: ModuleInfo(
            downloadStatus: ModuleDownloadStatus.moduleDownloaded,
            module: module,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

const _appBarHeight = 56.0;

/// Hauteur de la liste réellement visible à l'écran, sous la barre de titre.
double _visibleListHeight(WidgetTester tester, Size screen) {
  final rect = tester.getRect(find.byType(ListView));
  final top = rect.top < _appBarHeight ? _appBarHeight : rect.top;
  final bottom = rect.bottom > screen.height ? screen.height : rect.bottom;
  return bottom - top;
}

Future<void> _scrollToEnd(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  const smallScreen = Size(360, 640);

  // Retour terrain STERF (#245) : « on ne peut pas descendre en bas de la
  // liste des sites, il y a trop de choses en haut ».
  group('Liste des sites d\'un module sans groupes, petit écran (#245)', () {
    testWidgets('l\'en-tête défile avec la liste et lui laisse la place',
        (tester) async {
      await _pumpModulePage(tester,
          size: smallScreen, textScale: 1.0, nbSites: 30);
      expect(find.text('Navigation').hitTestable(), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();

      // Fil d'Ariane et onglet sortis de l'écran : la liste occupe au moins
      // 70 % de la hauteur (53 % avant correction).
      expect(find.text('Navigation').hitTestable(), findsNothing);
      expect(_visibleListHeight(tester, smallScreen),
          greaterThanOrEqualTo(smallScreen.height * 0.7));
      // La recherche reste accessible pendant le défilement.
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
    });

    testWidgets('remonter un peu fait revenir le fil d\'Ariane',
        (tester) async {
      await _pumpModulePage(tester,
          size: smallScreen, textScale: 1.0, nbSites: 30);
      await _scrollToEnd(tester);
      expect(find.text('Navigation').hitTestable(), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(find.text('Navigation').hitTestable(), findsOneWidget);
    });

    for (final scale in [1.0, 1.5]) {
      testWidgets(
          'le dernier site n\'est pas caché par le bouton carte '
          '(texte ×$scale)', (tester) async {
        await _pumpModulePage(tester,
            size: smallScreen, textScale: scale, nbSites: 30);
        await _scrollToEnd(tester);

        final lastCard = tester.getRect(find
            .ancestor(
                of: find.text('Transect 29'),
                matching: find.byKey(const Key('module-site-card')))
            .first);
        final fab = tester.getRect(find.byType(FloatingActionButton));
        expect(lastCard.bottom, lessThanOrEqualTo(smallScreen.height));
        expect(lastCard.overlaps(fab), isFalse);
      });
    }

    testWidgets('une liste courte reste entièrement visible', (tester) async {
      await _pumpModulePage(tester,
          size: smallScreen, textScale: 1.0, nbSites: 2);

      expect(find.text('Transect 0').hitTestable(), findsOneWidget);
      expect(find.text('Transect 1').hitTestable(), findsOneWidget);
      expect(find.text('Navigation').hitTestable(), findsOneWidget);
    });
  });
}
