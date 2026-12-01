import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_visit_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_visit_use_case_impl.dart';

// Mock des dépendances
class MockVisitRepository extends Mock implements VisitRepository {}

void main() {
  late UpdateVisitUseCase useCase;
  late MockVisitRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(const BaseVisit(
      idBaseVisit: 1,
      idDataset: 1,
      idModule: 1,
      visitDateMin: '2023-01-01',
    ));
  });

  setUp(() {
    mockRepository = MockVisitRepository();
    useCase = UpdateVisitUseCaseImpl(mockRepository);
  });

  group('UpdateVisitUseCase', () {
    const testVisit = BaseVisit(
      idBaseVisit: 123, // ID existant
      idBaseSite: 1,
      idDataset: 1,
      idModule: 2,
      visitDateMin: '2023-01-01',
      observers: [1, 2],
      data: {'field1': 'value1', 'field2': 42},
    );

    void stubWrites({bool updated = true}) {
      when(() => mockRepository.updateVisit(any()))
          .thenAnswer((_) async => updated);
      when(() => mockRepository.saveVisitComplementData(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockRepository.clearVisitObservers(any()))
          .thenAnswer((_) async {});
      when(() => mockRepository.saveVisitObservers(any(), any()))
          .thenAnswer((_) async {});
    }

    test('should update visit with repository', () async {
      // Arrange
      stubWrites();

      // Act
      final result = await useCase.execute(testVisit);

      // Assert
      expect(result, equals(true));
      verify(() => mockRepository.updateVisit(testVisit)).called(1);
      verify(() => mockRepository.saveVisitComplementData(
            testVisit.idBaseVisit,
            '{"field1":"value1","field2":42}',
          )).called(1);
      // Observateurs remplacés : vidés puis réécrits
      verifyInOrder([
        () => mockRepository.clearVisitObservers(testVisit.idBaseVisit),
        () => mockRepository.saveVisitObservers(testVisit.idBaseVisit, [1, 2]),
      ]);
    });

    test('should return false if repository update fails', () async {
      // Arrange
      stubWrites(updated: false);

      // Act
      final result = await useCase.execute(testVisit);

      // Assert
      expect(result, equals(false));
      verifyNever(() => mockRepository.saveVisitComplementData(any(), any()));
      verifyNever(() => mockRepository.clearVisitObservers(any()));
      verifyNever(() => mockRepository.saveVisitObservers(any(), any()));
    });

    test('should not save complement data if visit data is empty', () async {
      // Arrange
      stubWrites();

      // Act
      final result =
          await useCase.execute(testVisit.copyWith(data: const {}));

      // Assert
      expect(result, equals(true));
      verifyNever(() => mockRepository.saveVisitComplementData(any(), any()));
      verify(() => mockRepository.clearVisitObservers(testVisit.idBaseVisit))
          .called(1);
      verify(() =>
              mockRepository.saveVisitObservers(testVisit.idBaseVisit, [1, 2]))
          .called(1);
    });

    test('should only clear observers when the new list is empty', () async {
      // Arrange
      stubWrites();

      // Act
      await useCase.execute(testVisit.copyWith(observers: const []));

      // Assert
      verify(() => mockRepository.clearVisitObservers(testVisit.idBaseVisit))
          .called(1);
      verifyNever(() => mockRepository.saveVisitObservers(any(), any()));
    });

    test('should not update observers if observers list is null', () async {
      // Arrange
      stubWrites();

      // Act
      final result = await useCase.execute(testVisit.copyWith(observers: null));

      // Assert
      expect(result, equals(true));
      verify(() => mockRepository.saveVisitComplementData(
          testVisit.idBaseVisit, any())).called(1);
      verifyNever(() => mockRepository.clearVisitObservers(any()));
      verifyNever(() => mockRepository.saveVisitObservers(any(), any()));
    });

    test('should propagate exceptions from repository', () async {
      // Arrange
      when(() => mockRepository.updateVisit(any()))
          .thenThrow(Exception('Database error'));

      // Act & Assert
      await expectLater(
        () => useCase.execute(testVisit),
        throwsA(isA<Exception>()),
      );
    });
  });
}
