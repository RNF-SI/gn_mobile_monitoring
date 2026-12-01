import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/site_group.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_with_relations_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_group_with_relations_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

class MockCreateSiteGroupUseCase extends Mock
    implements CreateSiteGroupUseCase {}

void main() {
  late CreateSiteGroupWithRelationsUseCase useCase;
  late MockCreateSiteGroupUseCase mockCreateSiteGroupUseCase;
  late MockSitesRepository mockSitesRepository;

  setUp(() {
    mockCreateSiteGroupUseCase = MockCreateSiteGroupUseCase();
    mockSitesRepository = MockSitesRepository();
    useCase = CreateSiteGroupWithRelationsUseCaseImpl(
      mockCreateSiteGroupUseCase,
      mockSitesRepository,
    );
  });

  group('CreateSiteGroupWithRelationsUseCase', () {
    const testSiteGroup = SiteGroup(
      idSitesGroup: 0,
      sitesGroupName: 'Test Group',
      sitesGroupCode: 'TG001',
      sitesGroupDescription: 'Test Description',
    );

    const testModuleId = 5;
    const createdSiteGroupId = 456;

    test('should create site group and site-group-module relation', () async {
      // Arrange
      when(() => mockCreateSiteGroupUseCase.execute(testSiteGroup))
          .thenAnswer((_) async => createdSiteGroupId);
      when(() => mockSitesRepository.linkSiteGroupToModule(any(), any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(
        siteGroup: testSiteGroup,
        moduleId: testModuleId,
      );

      // Assert
      expect(result, createdSiteGroupId);
      verifyInOrder([
        () => mockCreateSiteGroupUseCase.execute(testSiteGroup),
        () => mockSitesRepository.linkSiteGroupToModule(
            createdSiteGroupId, testModuleId),
      ]);
    });

    test('should propagate exception from create site group use case',
        () async {
      // Arrange
      final testException = Exception('Create site group failed');
      when(() => mockCreateSiteGroupUseCase.execute(testSiteGroup))
          .thenThrow(testException);

      // Act & Assert
      await expectLater(
        () =>
            useCase.execute(siteGroup: testSiteGroup, moduleId: testModuleId),
        throwsA(testException),
      );
      verifyNever(
          () => mockSitesRepository.linkSiteGroupToModule(any(), any()));
    });

    test('should propagate exception from linking the module', () async {
      // Arrange
      final testException = Exception('Insert site group module failed');
      when(() => mockCreateSiteGroupUseCase.execute(testSiteGroup))
          .thenAnswer((_) async => createdSiteGroupId);
      when(() => mockSitesRepository.linkSiteGroupToModule(any(), any()))
          .thenThrow(testException);

      // Act & Assert
      await expectLater(
        () =>
            useCase.execute(siteGroup: testSiteGroup, moduleId: testModuleId),
        throwsA(testException),
      );
    });

    test('should handle site group with all fields', () async {
      // Arrange
      final fullSiteGroup = SiteGroup(
        idSitesGroup: 0,
        sitesGroupName: 'Full Site Group',
        sitesGroupCode: 'FSG001',
        sitesGroupDescription: 'Full Description',
        comments: 'Some comments',
        altitudeMin: 100,
        altitudeMax: 500,
        idDigitiser: 42,
        metaCreateDate: DateTime(2024, 1, 1),
        metaUpdateDate: DateTime(2024, 6, 1),
      );

      when(() => mockCreateSiteGroupUseCase.execute(fullSiteGroup))
          .thenAnswer((_) async => createdSiteGroupId);
      when(() => mockSitesRepository.linkSiteGroupToModule(any(), any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(
        siteGroup: fullSiteGroup,
        moduleId: testModuleId,
      );

      // Assert
      expect(result, createdSiteGroupId);
      verify(() => mockCreateSiteGroupUseCase.execute(fullSiteGroup)).called(1);
      verify(() => mockSitesRepository.linkSiteGroupToModule(
          createdSiteGroupId, testModuleId)).called(1);
    });
  });
}
