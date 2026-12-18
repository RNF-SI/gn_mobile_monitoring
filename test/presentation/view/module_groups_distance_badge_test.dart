import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/model/module_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_complete_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_groups_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_sites_by_site_group_and_module_usecase.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/state/module_download_status.dart';
import 'package:gn_mobile_monitoring/presentation/view/module/module_detail_page.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCompleteModule extends Mock implements GetCompleteModuleUseCase {}

class _MockGetSiteGroups extends Mock implements GetSiteGroupsUseCase {}

class _MockGetSitesOfGroup extends Mock
    implements GetSitesBySiteGroupAndModuleUseCase {}

/// Position fixe, ou aucune (GPS indisponible) si [position] est null.
class _FakeLocation implements GetUserLocationUseCase {
  final LatLng? position;
  _FakeLocation(this.position);

  @override
  Future<UserLocationResult?> execute(
          {LocationPrecision precision = LocationPrecision.best}) async =>
      position == null
          ? null
          : UserLocationResult(position: position!, accuracy: 5);

  @override
  Future<bool> isLocationAvailable() async => position != null;

  @override
  Stream<UserLocationResult> watchPosition() => const Stream.empty();
}

/// Badge de distance de la liste des aires (#259, #260).
void main() {
  const user = LatLng(45.60, 2.80);
  const located = SiteGroup(idSitesGroup: 1, sitesGroupName: 'Aire située');
  const empty = SiteGroup(idSitesGroup: 2, sitesGroupName: 'Aire vide');
  const transects =
      SiteGroup(idSitesGroup: 3, sitesGroupName: 'Aire à transects');

  late _MockGetCompleteModule getModule;
  late _MockGetSiteGroups getGroups;
  late _MockGetSitesOfGroup getSitesOfGroup;
  late Module module;

  setUp(() {
    module = Module(
      id: 7,
      moduleCode: 'POPReptile',
      moduleLabel: 'POPReptile',
      sitesGroup: [located, empty, transects],
      complement: ModuleComplement(
        idModule: 7,
        configuration: ModuleConfiguration(
          module: ModuleConfig(childrenTypes: ['sites_group']),
          sitesGroup: ObjectConfig(
            label: 'Aire',
            labelList: 'Aires',
            displayList: ['sites_group_name'],
          ),
        ),
      ),
    );
    getModule = _MockGetCompleteModule();
    getGroups = _MockGetSiteGroups();
    getSitesOfGroup = _MockGetSitesOfGroup();
    when(() => getModule.execute(any())).thenAnswer((_) async => module);
    when(() => getGroups.execute())
        .thenAnswer((_) async => [located, empty, transects]);
    when(() => getSitesOfGroup.execute(1, 7)).thenAnswer((_) async => [
          const BaseSite(
              idBaseSite: 10,
              geom: '{"type":"Point","coordinates":[2.8,45.55]}'),
        ]);
    when(() => getSitesOfGroup.execute(2, 7)).thenAnswer((_) async => []);
    when(() => getSitesOfGroup.execute(3, 7)).thenAnswer((_) async => [
          const BaseSite(
              idBaseSite: 11,
              geom: '{"type":"LineString","coordinates":'
                  '[[2.795,45.553],[2.800,45.555],[2.805,45.556]]}'),
        ]);
  });

  Future<void> pumpPage(WidgetTester tester, {LatLng? position}) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        getCompleteModuleUseCaseProvider.overrideWithValue(getModule),
        getSiteGroupsUseCaseProvider.overrideWithValue(getGroups),
        getSitesBySiteGroupAndModuleUseCaseProvider
            .overrideWithValue(getSitesOfGroup),
        getUserLocationUseCaseProvider
            .overrideWithValue(_FakeLocation(position)),
      ],
      child: MaterialApp(
        home: ModuleDetailPage(
          moduleInfo: ModuleInfo(
            downloadStatus: ModuleDownloadStatus.moduleDownloaded,
            module: module,
          ),
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Finder badgeIn(String groupName, Finder badge) => find.descendant(
        of: find.ancestor(
            of: find.text(groupName), matching: find.byType(Card)),
        matching: badge,
      );

  final distanceText = find.textContaining(RegExp(r'^\d+(\.\d+)? k?m$'));

  testWidgets('aire située : distance ; aire sans site : « Position inconnue »',
      (tester) async {
    await pumpPage(tester, position: user);

    expect(badgeIn('Aire située', distanceText), findsOneWidget);
    expect(badgeIn('Aire vide', find.text('Position inconnue')),
        findsOneWidget);
    expect(badgeIn('Aire vide', distanceText), findsNothing);
  });

  testWidgets('aire dont les sites sont des transects : distance (#259)',
      (tester) async {
    await pumpPage(tester, position: user);

    expect(badgeIn('Aire à transects', distanceText), findsOneWidget);
    expect(badgeIn('Aire à transects', find.text('Position inconnue')),
        findsNothing);
  });

  testWidgets(
      'GPS en attente : « Calcul… » pour une aire située, '
      '« Position inconnue » pour une aire vide', (tester) async {
    await pumpPage(tester, position: null);

    expect(badgeIn('Aire située', find.text('Calcul…')), findsOneWidget);
    expect(badgeIn('Aire vide', find.text('Position inconnue')),
        findsOneWidget);
  });

  testWidgets('tri par distance : la plus proche en tête, les non situées '
      'à la fin', (tester) async {
    await pumpPage(tester, position: user);

    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Aire à transects'), lessThan(top('Aire située')));
    expect(top('Aire située'), lessThan(top('Aire vide')));
  });
}
