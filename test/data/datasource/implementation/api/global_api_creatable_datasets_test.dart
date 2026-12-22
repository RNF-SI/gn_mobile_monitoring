import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/implementation/api/global_api_impl.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observation_details_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observations_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/visits_api.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}
class _MockConnectivity extends Mock implements Connectivity {}
class _MockVisitsApi extends Mock implements VisitsApi {}
class _MockObservationsApi extends Mock implements ObservationsApi {}
class _MockObservationDetailsApi extends Mock implements ObservationDetailsApi {}

/// Jeux de données proposés à la saisie : ceux que le formulaire web propose
/// (`create = <module>.MONITORINGS_VISITES`), pas tous ceux du module (#257).
void main() {
  late _MockDio dio;
  late GlobalApiImpl api;

  Response<T> ok<T>(T data) =>
      Response(data: data, statusCode: 200, requestOptions: RequestOptions());

  Map<String, dynamic> dataset(int id) => {
        'id_dataset': id,
        'unique_dataset_id': 'UUID-$id',
        'id_acquisition_framework': 1,
        'dataset_name': 'Jeu $id',
        'dataset_shortname': 'J$id',
        'dataset_desc': '',
        'id_nomenclature_data_type': 1,
        'marine_domain': false,
        'terrestrial_domain': true,
        'id_nomenclature_collecting_method': 1,
        'id_nomenclature_data_origin': 1,
        'id_nomenclature_source_status': 1,
        'id_nomenclature_resource_type': 1,
        'active': true,
      };

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    dio = _MockDio();
    api = GlobalApiImpl(
      dio: dio,
      connectivity: _MockConnectivity(),
      visitsApi: _MockVisitsApi(),
      observationsApi: _MockObservationsApi(),
      observationDetailsApi: _MockObservationDetailsApi(),
    );
    // Module rattaché aux jeux 1 et 2.
    when(() => dio.get('/monitorings/module/12',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options')))
        .thenAnswer((_) async => ok<dynamic>({
              'id_module': 12,
              'module_code': 'POPAmphibien',
              'datasets': [1, 2],
            }));
    for (final id in [1, 2]) {
      when(() => dio.get('/monitorings/util/dataset/$id',
              options: any(named: 'options')))
          .thenAnswer((_) async => ok<dynamic>(dataset(id)));
    }
    // Pas de configuration : on ne teste que les jeux de données.
    when(() => dio.get(any(that: contains('config')),
            options: any(named: 'options')))
        .thenAnswer((_) async => Response(
            statusCode: 404, requestOptions: RequestOptions()));
  });

  test('seuls les jeux ouverts à la saisie de visites sont gardés', () async {
    when(() => dio.post('/meta/datasets',
            data: {'create': 'POPAmphibien.MONITORINGS_VISITES'},
            options: any(named: 'options')))
        .thenAnswer((_) async => ok<dynamic>([
              {'id_dataset': 2, 'dataset_name': 'Jeu 2'},
            ]));

    final result = await api.getNomenclaturesAndDatasets(12, token: 't');

    expect(result.datasets.map((d) => d.idDataset), [2]);
    verifyNever(() => dio.get('/monitorings/util/dataset/1',
        options: any(named: 'options')));
  });

  test('aucun jeu ouvert : aucun jeu proposé', () async {
    when(() => dio.post('/meta/datasets',
            data: any(named: 'data'), options: any(named: 'options')))
        .thenAnswer((_) async => ok<dynamic>(<dynamic>[]));

    final result = await api.getNomenclaturesAndDatasets(12, token: 't');

    expect(result.datasets, isEmpty);
  });

  test('refus du serveur (403) : aucun jeu, comme sur le web', () async {
    when(() => dio.post('/meta/datasets',
            data: any(named: 'data'), options: any(named: 'options')))
        .thenAnswer((_) async => Response(
            statusCode: 403, requestOptions: RequestOptions()));

    final result = await api.getNomenclaturesAndDatasets(12, token: 't');

    expect(result.datasets, isEmpty);
  });

  test('requête indisponible : tous les jeux du module, comme avant', () async {
    when(() => dio.post('/meta/datasets',
            data: any(named: 'data'), options: any(named: 'options')))
        .thenThrow(DioException(requestOptions: RequestOptions()));

    final result = await api.getNomenclaturesAndDatasets(12, token: 't');

    expect(result.datasets.map((d) => d.idDataset).toSet(), {1, 2});
  });
}
