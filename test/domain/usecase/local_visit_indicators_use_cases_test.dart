// Indicateurs calculés sur l'appareil pour les listes de sites et de
// groupes : badges de saisies non téléversées, dernier passage et nombre de
// passages, nombre d'observations par visite ; et enregistrement du
// complément d'un site.
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_observation_count_by_visit_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_group_ids_with_unsynced_visits_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_site_ids_with_unsynced_visits_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_visit_stats_for_module_use_case_impl.dart';
import 'package:gn_mobile_monitoring/domain/usecase/save_site_complement_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

void main() {
  late MockVisitRepository visits;

  setUpAll(() {
    registerFallbackValue(const SiteComplement(idBaseSite: 0));
  });

  setUp(() {
    visits = MockVisitRepository();
  });

  test('GetSiteIdsWithUnsyncedVisits renvoie les sites du module en attente',
      () async {
    when(() => visits.getSiteIdsWithUnsyncedVisitsForModule(3))
        .thenAnswer((_) async => {10, 11});

    final result =
        await GetSiteIdsWithUnsyncedVisitsUseCaseImpl(visits).execute(3);

    expect(result, {10, 11});
  });

  test('GetSiteGroupIdsWithUnsyncedVisits renvoie les groupes du module en '
      'attente', () async {
    when(() => visits.getSiteGroupIdsWithUnsyncedVisitsForModule(3))
        .thenAnswer((_) async => {5});

    final result =
        await GetSiteGroupIdsWithUnsyncedVisitsUseCaseImpl(visits).execute(3);

    expect(result, {5});
  });

  test('GetVisitStatsForModule renvoie les stats par site', () async {
    final stats = {
      10: SiteVisitStats(lastVisit: DateTime(2026, 3, 20), nbVisits: 3),
      11: const SiteVisitStats(lastVisit: null, nbVisits: 0),
    };
    when(() => visits.getVisitStatsForModule(3)).thenAnswer((_) async => stats);

    final result = await GetVisitStatsForModuleUseCaseImpl(visits).execute(3);

    expect(result, same(stats));
  });

  test('GetObservationCountByVisit renvoie le compte par visite', () async {
    when(() => visits.getObservationCountByVisitForModule(3))
        .thenAnswer((_) async => {100: 4, 101: 0});

    final result =
        await GetObservationCountByVisitUseCaseImpl(visits).execute(3);

    expect(result, {100: 4, 101: 0});
  });

  test('les erreurs du repository remontent (la vue décide de l\'affichage)',
      () async {
    when(() => visits.getVisitStatsForModule(3))
        .thenThrow(StateError('db fermée'));

    await expectLater(
      () => GetVisitStatsForModuleUseCaseImpl(visits).execute(3),
      throwsA(isA<StateError>()),
    );
  });

  test('SaveSiteComplement enregistre le complément via le repository',
      () async {
    final sites = MockSitesRepository();
    const complement =
        SiteComplement(idBaseSite: 8, idSitesGroup: 2, data: '{"x":1}');
    when(() => sites.saveSiteComplement(any())).thenAnswer((_) async {});

    await SaveSiteComplementUseCaseImpl(sites).execute(complement);

    verify(() => sites.saveSiteComplement(complement)).called(1);
  });
}
