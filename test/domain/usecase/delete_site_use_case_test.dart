import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

void main() {
  late DeleteSiteUseCaseImpl useCase;
  late MockSitesRepository mockSitesRepository;

  setUp(() {
    mockSitesRepository = MockSitesRepository();
    useCase = DeleteSiteUseCaseImpl(mockSitesRepository);
  });

  group('DeleteSiteUseCaseImpl', () {
    test('should return true when deletion succeeds', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSite(any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(42);

      // Assert
      expect(result, true);
      verify(() => mockSitesRepository.deleteSite(42)).called(1);
    });

    test('should return false when deletion throws an exception', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSite(any()))
          .thenThrow(Exception('Repository error'));

      // Act
      final result = await useCase.execute(42);

      // Assert
      expect(result, false);
    });

    test('should pass the correct site ID to the repository', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSite(any()))
          .thenAnswer((_) async {});

      // Act
      await useCase.execute(999);

      // Assert
      verify(() => mockSitesRepository.deleteSite(999)).called(1);
      verifyNever(() => mockSitesRepository.deleteSite(any(that: isNot(999))));
    });
  });
}
