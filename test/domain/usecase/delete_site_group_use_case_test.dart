import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/usecase/delete_site_group_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

void main() {
  late DeleteSiteGroupUseCaseImpl useCase;
  late MockSitesRepository mockSitesRepository;

  setUp(() {
    mockSitesRepository = MockSitesRepository();
    useCase = DeleteSiteGroupUseCaseImpl(mockSitesRepository);
  });

  group('DeleteSiteGroupUseCaseImpl', () {
    test('should return true when deletion succeeds', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSiteGroup(any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(42);

      // Assert
      expect(result, true);
      verify(() => mockSitesRepository.deleteSiteGroup(42)).called(1);
    });

    test('should return false when deletion throws an exception', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSiteGroup(any()))
          .thenThrow(Exception('Repository error'));

      // Act
      final result = await useCase.execute(42);

      // Assert
      expect(result, false);
    });

    test('should pass the correct site group ID to the repository', () async {
      // Arrange
      when(() => mockSitesRepository.deleteSiteGroup(any()))
          .thenAnswer((_) async {});

      // Act
      await useCase.execute(777);

      // Assert
      verify(() => mockSitesRepository.deleteSiteGroup(777)).called(1);
      verifyNever(
          () => mockSitesRepository.deleteSiteGroup(any(that: isNot(777))));
    });
  });
}
