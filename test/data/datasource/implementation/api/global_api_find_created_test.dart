import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/global_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/monitoring_routes.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observation_details_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observations_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/visits_api.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _Resolver extends MonitoringApiModeResolver {
  const _Resolver();
  @override
  Future<MonitoringApiRoutes> resolve(
          Dio dio, String? token, String moduleCode) async =>
      MonitoringApiRoutes.legacy;
}

/// Retrouver sur le serveur un objet créé dont la réponse s'est perdue
/// (#266).
void main() {
  late _MockDio dio;
  late GlobalApiImpl api;
  const uuid = '1209a1bd-cbfc-4bf7-a885-ba860df9ca77';

  Response<dynamic> resp(dynamic data, [int status = 200]) =>
      Response(data: data, statusCode: status, requestOptions: RequestOptions());

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    dio = _MockDio();
    api = GlobalApiImpl(
      dio: dio,
      connectivity: Connectivity(),
      visitsApi: _V(),
      observationsApi: _O(),
      observationDetailsApi: _D(),
      modeResolver: const _Resolver(),
    );
  });

  void list(String objects, dynamic data, [int status = 200]) =>
      when(() => dio.get('/monitorings/refacto/M/$objects',
              queryParameters: any(named: 'queryParameters'),
              options: any(named: 'options')))
          .thenAnswer((_) async => resp(data, status));

  test('visite trouvée par son UUID dans la liste', () async {
    list('visits', {
      'items': [
        {'id_base_visit': 54, 'uuid_base_visit': uuid}
      ]
    });
    expect(await api.findCreatedId('t', 'M', 'visit', uuid), 54);
  });

  test('pas sur le serveur : null', () async {
    list('visits', {'items': []});
    expect(await api.findCreatedId('t', 'M', 'visit', uuid), isNull);
  });

  test('monitoring 1.3 : observation lue une à une dans sa visite', () async {
    list('observations', 'Not Found', 404);
    when(() => dio.get('/monitorings/object/M/visit/54',
        queryParameters: any(named: 'queryParameters'),
        options: any(named: 'options'))).thenAnswer((_) async => resp({
          'children': {
            'observation': [
              {'id': 42, 'properties': {'id_observation': 42}},
              {'id': 43, 'properties': {'id_observation': 43}},
            ]
          }
        }));
    for (final (id, u) in [(42, 'autre'), (43, uuid)]) {
      when(() => dio.get('/monitorings/object/M/observation/$id',
              options: any(named: 'options')))
          .thenAnswer((_) async => resp({
                'properties': {'uuid_observation': u}
              }));
    }
    expect(
        await api.findCreatedId('t', 'M', 'observation', uuid,
            parentVisitId: 54),
        43);
  });

  test('serveur qui ne répond pas : erreur, pour ne pas recréer', () async {
    when(() => dio.get(any(),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options')))
        .thenThrow(DioException(requestOptions: RequestOptions()));
    expect(() => api.findCreatedId('t', 'M', 'visit', uuid),
        throwsA(isA<DioException>()));
  });
}

class _V extends Mock implements VisitsApi {}

class _O extends Mock implements ObservationsApi {}

class _D extends Mock implements ObservationDetailsApi {}
