import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/domain/service/location_service.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case.dart';
import 'package:gn_mobile_monitoring/domain/usecase/get_user_location_use_case_impl.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';

class MockLocationService extends Mock implements LocationService {}

void main() {
  late MockLocationService service;
  late GetUserLocationUseCaseImpl useCase;

  const fix = UserLocationResult(position: LatLng(45.2, 5.7), accuracy: 8);

  setUpAll(() {
    registerFallbackValue(LocationPrecision.best);
  });

  setUp(() {
    service = MockLocationService();
    useCase = GetUserLocationUseCaseImpl(service);
    when(() => service.isServiceEnabled()).thenAnswer((_) async => true);
    when(() => service.getCurrentPosition(precision: any(named: 'precision')))
        .thenAnswer((_) async => fix);
  });

  group('execute', () {
    test('renvoie la position quand le GPS est actif et autorisé', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.whileInUse);

      expect(await useCase.execute(), same(fix));
      verifyNever(() => service.requestPermission());
    });

    test('précision maximale par défaut, moyenne sur demande', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.always);

      await useCase.execute();
      await useCase.execute(precision: LocationPrecision.medium);

      verifyInOrder([
        () => service.getCurrentPosition(precision: LocationPrecision.best),
        () => service.getCurrentPosition(precision: LocationPrecision.medium),
      ]);
    });

    test('GPS désactivé : null, sans demander d\'autorisation', () async {
      when(() => service.isServiceEnabled()).thenAnswer((_) async => false);

      expect(await useCase.execute(), isNull);
      verifyNever(() => service.checkPermission());
      verifyNever(() => service.requestPermission());
    });

    test('autorisation absente : la demande, puis continue si accordée',
        () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);
      when(() => service.requestPermission())
          .thenAnswer((_) async => LocationPermissionStatus.whileInUse);

      expect(await useCase.execute(), same(fix));
      verify(() => service.requestPermission()).called(1);
    });

    test('autorisation refusée à la demande : null', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);
      when(() => service.requestPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);

      expect(await useCase.execute(), isNull);
      verifyNever(
          () => service.getCurrentPosition(precision: any(named: 'precision')));
    });

    test('refus définitif : null, sans redemander', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.deniedForever);

      expect(await useCase.execute(), isNull);
      verifyNever(() => service.requestPermission());
    });

    test('refus définitif après la demande : null', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);
      when(() => service.requestPermission())
          .thenAnswer((_) async => LocationPermissionStatus.deniedForever);

      expect(await useCase.execute(), isNull);
    });

    test('capteur en échec : null au lieu d\'une exception', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.whileInUse);
      when(() => service.getCurrentPosition(precision: any(named: 'precision')))
          .thenThrow(Exception('timeout'));

      expect(await useCase.execute(), isNull);
    });
  });

  group('isLocationAvailable', () {
    test('vrai seulement si le GPS est actif et l\'autorisation accordée',
        () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.always);
      expect(await useCase.isLocationAvailable(), isTrue);

      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);
      expect(await useCase.isLocationAvailable(), isFalse);

      when(() => service.isServiceEnabled()).thenAnswer((_) async => false);
      expect(await useCase.isLocationAvailable(), isFalse);
    });

    test('ne demande jamais l\'autorisation', () async {
      when(() => service.checkPermission())
          .thenAnswer((_) async => LocationPermissionStatus.denied);

      await useCase.isLocationAvailable();

      verifyNever(() => service.requestPermission());
    });

    test('erreur du service : faux', () async {
      when(() => service.isServiceEnabled()).thenThrow(Exception('plugin'));

      expect(await useCase.isLocationAvailable(), isFalse);
    });
  });

  test('watchPosition relaie le flux du service', () async {
    when(() => service.watchPosition())
        .thenAnswer((_) => Stream.fromIterable([fix]));

    expect(await useCase.watchPosition().toList(), [fix]);
  });
}
