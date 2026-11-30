import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/data_module.dart';
import 'package:gn_mobile_monitoring/presentation/view/home_page/module_item_card_widget.dart';
import 'package:mocktail/mocktail.dart';

import '../../../mocks/mocks.dart';

/// [unsyncedModuleIdsProvider] décide quels modules ont des saisies à
/// téléverser (badge des cartes, menu de téléversement, alerte de
/// désinstallation). Il doit retenir les visites non envoyées ET les sites ou
/// groupes créés localement sans visite (issue #204).
///
/// La règle elle-même est testée dans
/// `test/domain/usecase/get_unsynced_module_ids_use_case_test.dart` ; ici on
/// vérifie que le provider passe bien par le use case et les repositories.
void main() {
  late MockVisitRepository visits;
  late MockSitesRepository sites;

  setUp(() {
    visits = MockVisitRepository();
    sites = MockSitesRepository();
  });

  Future<Set<int>> read() {
    final container = ProviderContainer(overrides: [
      visitRepositoryProvider.overrideWithValue(visits),
      sitesRepositoryProvider.overrideWithValue(sites),
    ]);
    addTearDown(container.dispose);
    return container.read(unsyncedModuleIdsProvider.future);
  }

  test('union des modules avec visites et avec sites/groupes en attente',
      () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => {1, 2});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => {2, 3});

    expect(await read(), {1, 2, 3});
  });

  test('rien en attente → ensemble vide', () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => <int>{});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => <int>{});

    expect(await read(), isEmpty);
  });
}
