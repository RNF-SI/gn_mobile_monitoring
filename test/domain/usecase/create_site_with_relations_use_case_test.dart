import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_with_relations_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_site_with_relations_use_case_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks/mocks.dart';

class MockCreateSiteUseCase extends Mock implements CreateSiteUseCase {}

void main() {
  late CreateSiteWithRelationsUseCase useCase;
  late MockCreateSiteUseCase mockCreateSiteUseCase;
  late MockSitesRepository mockSitesRepository;

  setUpAll(() {
    registerFallbackValue(const BaseSite(idBaseSite: 0));
    registerFallbackValue(const SiteComplement(idBaseSite: 0));
  });

  setUp(() {
    mockCreateSiteUseCase = MockCreateSiteUseCase();
    mockSitesRepository = MockSitesRepository();
    useCase = CreateSiteWithRelationsUseCaseImpl(
      mockCreateSiteUseCase,
      mockSitesRepository,
    );
  });

  group('CreateSiteWithRelationsUseCase', () {
    const testSite = BaseSite(
      idBaseSite: 0,
      baseSiteName: 'Test Site',
      baseSiteCode: 'TS001',
      baseSiteDescription: 'Test Description',
      isLocal: true,
    );

    const testModuleId = 5;
    const createdSiteId = 123;

    test('should create site and site-module relation without complement',
        () async {
      // Arrange
      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenAnswer((_) async => createdSiteId);
      when(() => mockSitesRepository.linkSiteToModule(any(), any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(
        site: testSite,
        moduleId: testModuleId,
      );

      // Assert
      expect(result, createdSiteId);
      verify(() => mockCreateSiteUseCase.execute(testSite)).called(1);
      verify(() =>
              mockSitesRepository.linkSiteToModule(createdSiteId, testModuleId))
          .called(1);
      verifyNever(() => mockSitesRepository.saveSiteComplement(any()));
    });

    test('should create site with complement bound to the new site ID',
        () async {
      // Arrange
      const testComplement = SiteComplement(
        idBaseSite: 0,
        idSitesGroup: 10,
        data: '{"field": "value"}',
      );

      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenAnswer((_) async => createdSiteId);
      when(() => mockSitesRepository.linkSiteToModule(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockSitesRepository.saveSiteComplement(any()))
          .thenAnswer((_) async {});

      // Act
      final result = await useCase.execute(
        site: testSite,
        moduleId: testModuleId,
        complement: testComplement,
      );

      // Assert
      expect(result, createdSiteId);
      final saved = verify(
              () => mockSitesRepository.saveSiteComplement(captureAny()))
          .captured
          .single as SiteComplement;
      expect(saved.idBaseSite, createdSiteId);
      expect(saved.idSitesGroup, 10);
      expect(saved.data, '{"field": "value"}');
    });

    test('should link the module before saving the complement', () async {
      // Arrange
      const testComplement = SiteComplement(idBaseSite: 0, data: '{}');
      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenAnswer((_) async => createdSiteId);
      when(() => mockSitesRepository.linkSiteToModule(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockSitesRepository.saveSiteComplement(any()))
          .thenAnswer((_) async {});

      // Act
      await useCase.execute(
        site: testSite,
        moduleId: testModuleId,
        complement: testComplement,
      );

      // Assert
      verifyInOrder([
        () => mockCreateSiteUseCase.execute(testSite),
        () => mockSitesRepository.linkSiteToModule(createdSiteId, testModuleId),
        () => mockSitesRepository.saveSiteComplement(any()),
      ]);
    });

    test('should propagate exception from create site use case', () async {
      // Arrange
      final testException = Exception('Create site failed');
      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenThrow(testException);

      // Act & Assert
      await expectLater(
        () => useCase.execute(site: testSite, moduleId: testModuleId),
        throwsA(testException),
      );
      verifyNever(() => mockSitesRepository.linkSiteToModule(any(), any()));
    });

    test('should propagate exception from linking the module', () async {
      // Arrange
      final testException = Exception('Insert site module failed');
      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenAnswer((_) async => createdSiteId);
      when(() => mockSitesRepository.linkSiteToModule(any(), any()))
          .thenThrow(testException);

      // Act & Assert
      await expectLater(
        () => useCase.execute(site: testSite, moduleId: testModuleId),
        throwsA(testException),
      );
    });

    test('should propagate exception from saving the complement', () async {
      // Arrange
      const testComplement = SiteComplement(
        idBaseSite: 0,
        idSitesGroup: 10,
        data: '{"field": "value"}',
      );
      final testException = Exception('Insert complement failed');

      when(() => mockCreateSiteUseCase.execute(testSite))
          .thenAnswer((_) async => createdSiteId);
      when(() => mockSitesRepository.linkSiteToModule(any(), any()))
          .thenAnswer((_) async {});
      when(() => mockSitesRepository.saveSiteComplement(any()))
          .thenThrow(testException);

      // Act & Assert
      await expectLater(
        () => useCase.execute(
          site: testSite,
          moduleId: testModuleId,
          complement: testComplement,
        ),
        throwsA(testException),
      );
    });
  });
}
