import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/visites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/sites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/modules_database.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/repository/visit_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/model/visit_complement.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([MockSpec<VisitesDatabase>(), MockSpec<SitesDatabase>(), MockSpec<ModulesDatabase>()])
import 'visites_repository_test.mocks.dart';

void main() {
  late MockVisitesDatabase mockVisitesDatabase;
  late MockSitesDatabase mockSitesDatabase;
  late MockModulesDatabase mockModulesDatabase;
  late VisitRepositoryImpl repository;

  setUp(() {
    mockVisitesDatabase = MockVisitesDatabase();
    mockSitesDatabase = MockSitesDatabase();
    mockModulesDatabase = MockModulesDatabase();
    repository = VisitRepositoryImpl(mockVisitesDatabase, mockSitesDatabase, mockModulesDatabase);
  });

  group('VisitRepository Tests', () {
    final testVisit = TBaseVisit(
      idBaseVisit: 1,
      idBaseSite: 1,
      idDataset: 1,
      idModule: 1,
      idDigitiser: 1,
      visitDateMin: '2024-03-20',
      visitDateMax: '2024-03-21',
      idNomenclatureTechCollectCampanule: 1,
      idNomenclatureGrpTyp: 1,
      comments: 'Test visit',
      uuidBaseVisit: 'test-uuid',
      serverVisitId: 321,
      metaCreateDate: '2024-03-20',
      metaUpdateDate: '2024-03-20',
    );

    const testDomainVisit = BaseVisit(
      idBaseVisit: 1,
      idBaseSite: 1,
      idDataset: 1,
      idModule: 1,
      idDigitiser: 1,
      visitDateMin: '2024-03-20',
      visitDateMax: '2024-03-21',
      idNomenclatureTechCollectCampanule: 1,
      idNomenclatureGrpTyp: 1,
      comments: 'Test visit',
      uuidBaseVisit: 'test-uuid',
      metaCreateDate: '2024-03-20',
      metaUpdateDate: '2024-03-20',
    );

    test('getAllVisits should return domain visits', () async {
      when(mockVisitesDatabase.getAllVisits())
          .thenAnswer((_) async => [testVisit]);

      final result = await repository.getAllVisits();

      expect(result.length, 1);
      expect(result.first, isA<BaseVisit>());
      expect(result.first.idBaseVisit, 1);
      verify(mockVisitesDatabase.getAllVisits()).called(1);
    });

    test('getVisitById should return a visit with its server ID', () async {
      when(mockVisitesDatabase.getVisitById(1))
          .thenAnswer((_) async => testVisit);

      final result = await repository.getVisitById(1);

      expect(result.idBaseVisit, 1);
      // L'ID serveur est lu en base : le téléversement en dépend
      expect(result.serverVisitId, 321);
      verify(mockVisitesDatabase.getVisitById(1)).called(1);
    });

    test('createVisit should return visit id', () async {
      when(mockVisitesDatabase.insertVisit(any)).thenAnswer((_) async => 1);

      final result = await repository.createVisit(testDomainVisit);

      expect(result, 1);
      verify(mockVisitesDatabase.insertVisit(any)).called(1);
    });

    test('createVisit never writes a server ID', () async {
      when(mockVisitesDatabase.insertVisit(any)).thenAnswer((_) async => 9);

      await repository
          .createVisit(testDomainVisit.copyWith(idBaseVisit: 0, serverVisitId: 55));

      final companion = verify(mockVisitesDatabase.insertVisit(captureAny))
          .captured
          .single as TBaseVisitsCompanion;
      expect(companion.serverVisitId, const Value<int?>.absent());
      // Nouvelle visite : l'ID local est généré par SQLite
      expect(companion.idBaseVisit, const Value<int>.absent());
    });

    test('updateVisit should return success', () async {
      when(mockVisitesDatabase.updateVisit(any)).thenAnswer((_) async => true);

      final result = await repository.updateVisit(testDomainVisit);

      expect(result, true);
      verify(mockVisitesDatabase.updateVisit(any)).called(1);
    });

    test('updateVisit leaves the server ID untouched', () async {
      when(mockVisitesDatabase.updateVisit(any)).thenAnswer((_) async => true);

      await repository.updateVisit(testDomainVisit.copyWith(serverVisitId: 55));

      final companion = verify(mockVisitesDatabase.updateVisit(captureAny))
          .captured
          .single as TBaseVisitsCompanion;
      expect(companion.serverVisitId, const Value<int?>.absent());
      expect(companion.metaCreateDate, const Value<String?>.absent());
    });

    test('deleteVisit should return success', () async {
      when(mockVisitesDatabase.deleteVisitWithComplement(1))
          .thenAnswer((_) async {});

      final result = await repository.deleteVisit(1);

      expect(result, true);
      verify(mockVisitesDatabase.deleteVisitWithComplement(1)).called(1);
    });

    test('deleteVisit should handle errors', () async {
      when(mockVisitesDatabase.deleteVisitWithComplement(1))
          .thenThrow(Exception('Error'));

      final result = await repository.deleteVisit(1);

      expect(result, false);
      verify(mockVisitesDatabase.deleteVisitWithComplement(1)).called(1);
    });

    group('Visit Complement Tests', () {
      final testComplement = TVisitComplement(
        idBaseVisit: 1,
        data: 'Test data',
      );

      test('getVisitComplementData should return data', () async {
        when(mockVisitesDatabase.getVisitComplementById(1))
            .thenAnswer((_) async => testComplement);

        final result = await repository.getVisitComplementData(1);

        expect(result, 'Test data');
        verify(mockVisitesDatabase.getVisitComplementById(1)).called(1);
      });

      test('getVisitComplement should return the domain complement', () async {
        when(mockVisitesDatabase.getVisitComplementById(1))
            .thenAnswer((_) async => testComplement);

        final result = await repository.getVisitComplement(1);

        expect(result, const VisitComplement(idBaseVisit: 1, data: 'Test data'));
      });

      test('getVisitComplement should return null without complement',
          () async {
        when(mockVisitesDatabase.getVisitComplementById(1))
            .thenAnswer((_) async => null);

        expect(await repository.getVisitComplement(1), isNull);
      });

      test('saveVisitComplementData should insert new complement', () async {
        when(mockVisitesDatabase.insertVisitComplement(any))
            .thenAnswer((_) async => 1);

        await repository.saveVisitComplementData(1, '{"key":"Test data"}');

        verify(mockVisitesDatabase.insertVisitComplement(any)).called(1);
      });

      test(
          'saveVisitComplementData should update existing complement on conflict',
          () async {
        when(mockVisitesDatabase.insertVisitComplement(any))
            .thenThrow(Exception('Unique constraint'));
        when(mockVisitesDatabase.updateVisitComplement(any))
            .thenAnswer((_) async => true);

        await repository.saveVisitComplementData(1, '{"key":"Test data"}');

        verify(mockVisitesDatabase.insertVisitComplement(any)).called(1);
        verify(mockVisitesDatabase.updateVisitComplement(any)).called(1);
      });

      test('saveVisitComplement writes the domain complement', () async {
        when(mockVisitesDatabase.insertVisitComplement(any))
            .thenAnswer((_) async => 1);

        await repository.saveVisitComplement(
            const VisitComplement(idBaseVisit: 4, data: '{"a":1}'));

        final companion =
            verify(mockVisitesDatabase.insertVisitComplement(captureAny))
                .captured
                .single as TVisitComplementsCompanion;
        expect(companion.idBaseVisit, const Value(4));
        expect(companion.data, const Value<String?>('{"a":1}'));
      });

      test('deleteVisitComplementData should delete complement', () async {
        when(mockVisitesDatabase.deleteVisitComplement(1))
            .thenAnswer((_) async => 1);

        await repository.deleteVisitComplementData(1);

        verify(mockVisitesDatabase.deleteVisitComplement(1)).called(1);
      });
    });

    group('indicateurs de saisies non téléversées', () {
      test('délèguent à la base locale', () async {
        final stats = {
          10: SiteVisitStats(lastVisit: DateTime(2026, 3, 20), nbVisits: 3),
        };
        when(mockVisitesDatabase.getModuleIdsWithUnsyncedVisits())
            .thenAnswer((_) async => {1, 2});
        when(mockVisitesDatabase.getSiteIdsWithUnsyncedVisitsForModule(1))
            .thenAnswer((_) async => {10});
        when(mockVisitesDatabase.getSiteGroupIdsWithUnsyncedVisitsForModule(1))
            .thenAnswer((_) async => {4});
        when(mockVisitesDatabase.getVisitStatsForModule(1))
            .thenAnswer((_) async => stats);
        when(mockVisitesDatabase.getObservationCountByVisitForModule(1))
            .thenAnswer((_) async => {7: 12});

        expect(await repository.getModuleIdsWithUnsyncedVisits(), {1, 2});
        expect(await repository.getSiteIdsWithUnsyncedVisitsForModule(1), {10});
        expect(
            await repository.getSiteGroupIdsWithUnsyncedVisitsForModule(1), {4});
        expect(await repository.getVisitStatsForModule(1), same(stats));
        expect(await repository.getObservationCountByVisitForModule(1), {7: 12});
      });
    });
  });
}
