import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_visit_use_case_impl.dart';

// Mock des dépendances
class MockVisitRepository extends Mock implements VisitRepository {}

void main() {
  late CreateVisitUseCase useCase;
  late MockVisitRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(const BaseVisit(
      idBaseVisit: 0,
      idDataset: 1,
      idModule: 1,
      visitDateMin: '2023-01-01',
    ));
  });

  setUp(() {
    mockRepository = MockVisitRepository();
    useCase = CreateVisitUseCaseImpl(mockRepository);
  });

  group('CreateVisitUseCase', () {
    const testVisit = BaseVisit(
      idBaseVisit: 0, // ID temporaire qui sera remplacé
      idBaseSite: 1,
      idDataset: 1,
      idModule: 2,
      visitDateMin: '2023-01-01',
      observers: [1, 2],
      data: {'field1': 'value1', 'field2': 42},
    );

    const createdVisitId = 123;

    void stubWrites() {
      when(() => mockRepository.createVisit(any()))
          .thenAnswer((_) async => createdVisitId);
      when(() => mockRepository.saveVisitComplementData(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockRepository.saveVisitObservers(any(), any()))
          .thenAnswer((_) async {});
    }

    test('should create visit with repository', () async {
      // Arrange
      stubWrites();

      // Act
      final result = await useCase.execute(testVisit);

      // Assert
      expect(result, equals(createdVisitId));
      verify(() => mockRepository.createVisit(any())).called(1);
      verify(() => mockRepository.saveVisitComplementData(
            createdVisitId,
            '{"field1":"value1","field2":42}',
          )).called(1);
      verify(() => mockRepository.saveVisitObservers(createdVisitId, [1, 2]))
          .called(1);
    });

    test('should generate a UUID when none is provided', () async {
      // Arrange
      stubWrites();

      // Act
      await useCase.execute(testVisit);

      // Assert
      final created = verify(() => mockRepository.createVisit(captureAny()))
          .captured
          .single as BaseVisit;
      expect(created.uuidBaseVisit, isNotNull);
      expect(created.uuidBaseVisit, isNotEmpty);
    });

    test('should keep an existing UUID', () async {
      // Arrange
      stubWrites();

      // Act
      await useCase.execute(testVisit.copyWith(uuidBaseVisit: 'uuid-1'));

      // Assert
      final created = verify(() => mockRepository.createVisit(captureAny()))
          .captured
          .single as BaseVisit;
      expect(created.uuidBaseVisit, 'uuid-1');
    });

    test('should drop a server ID copied from another visit', () async {
      // Une visite créée sur l'appareil n'est pas encore sur le serveur : un
      // ID serveur recopié ferait modifier (PATCH) une autre visite au
      // téléversement.
      stubWrites();

      await useCase.execute(testVisit.copyWith(serverVisitId: 999));

      final created = verify(() => mockRepository.createVisit(captureAny()))
          .captured
          .single as BaseVisit;
      expect(created.serverVisitId, isNull);
    });

    test('should not save complement data if visit data is empty', () async {
      // Arrange
      stubWrites();

      // Act
      final result =
          await useCase.execute(testVisit.copyWith(data: const {}));

      // Assert
      expect(result, equals(createdVisitId));
      verifyNever(() => mockRepository.saveVisitComplementData(any(), any()));
      verify(() => mockRepository.saveVisitObservers(createdVisitId, [1, 2]))
          .called(1);
    });

    test('should not save observers if observers list is empty', () async {
      // Arrange
      stubWrites();

      // Act
      final result =
          await useCase.execute(testVisit.copyWith(observers: const []));

      // Assert
      expect(result, equals(createdVisitId));
      verify(() => mockRepository.saveVisitComplementData(createdVisitId, any()))
          .called(1);
      verifyNever(() => mockRepository.saveVisitObservers(any(), any()));
    });

    test('should propagate exceptions from repository', () async {
      // Arrange
      when(() => mockRepository.createVisit(any()))
          .thenThrow(Exception('Database error'));

      // Act & Assert
      await expectLater(
        () => useCase.execute(testVisit),
        throwsA(isA<Exception>()),
      );
    });
  });
}
