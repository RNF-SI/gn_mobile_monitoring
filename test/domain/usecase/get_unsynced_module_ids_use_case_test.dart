import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_unsynced_module_ids_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

/// Modules à téléverser : visites non envoyées ET sites ou groupes créés
/// localement, même sans visite (issue #204).
void main() {
  late MockVisitRepository visits;
  late MockSitesRepository sites;
  late GetUnsyncedModuleIdsUseCaseImpl useCase;

  setUp(() {
    visits = MockVisitRepository();
    sites = MockSitesRepository();
    useCase = GetUnsyncedModuleIdsUseCaseImpl(visits, sites);
  });

  test('union des modules avec visites et avec sites/groupes en attente',
      () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => {1, 2});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => {2, 3});

    expect(await useCase.execute(), {1, 2, 3});
  });

  test('module avec seulement un site ou un groupe local → retenu', () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => <int>{});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => {7});

    expect(await useCase.execute(), {7});
  });

  test('module avec seulement des visites en attente → retenu', () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => {4});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => <int>{});

    expect(await useCase.execute(), {4});
  });

  test('rien en attente → ensemble vide', () async {
    when(() => visits.getModuleIdsWithUnsyncedVisits())
        .thenAnswer((_) async => <int>{});
    when(() => sites.getModuleIdsWithUnsyncedSitesOrGroups())
        .thenAnswer((_) async => <int>{});

    expect(await useCase.execute(), isEmpty);
  });
}
