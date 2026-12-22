import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/observers_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/observers_database.dart';
import 'package:gn_mobile_monitoring/data/repository/observers_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements ObserversApi {}

class _Db extends Mock implements ObserversDatabase {}

void main() {
  test('une liste indisponible garde sa version locale (#230)', () async {
    final api = _Api();
    final db = _Db();
    when(() => api.fetchList('t', 'users/menu/1'))
        .thenAnswer((_) async => const [Observer(idRole: 3, name: 'A')]);
    when(() => api.fetchList('t', 'users/menu/9'))
        .thenThrow(Exception('404'));
    when(() => db.replaceList(any(), any())).thenAnswer((_) async {});

    final updated = await ObserversRepositoryImpl(api, db)
        .syncLists('t', {'users/menu/1', 'users/menu/9'});

    expect(updated, 1);
    verify(() => db.replaceList(
        'users/menu/1', const [Observer(idRole: 3, name: 'A')])).called(1);
    verifyNever(() => db.replaceList('users/menu/9', any()));
  });

  test('observateurs par défaut : lus et enregistrés dans la base locale',
      () async {
    final db = _Db();
    when(() => db.getDefaultObservers()).thenAnswer((_) async => [5, 7]);
    when(() => db.setDefaultObservers(any())).thenAnswer((_) async {});
    final repo = ObserversRepositoryImpl(_Api(), db);

    expect(await repo.getDefaultObservers(), [5, 7]);
    await repo.setDefaultObservers([3]);
    verify(() => db.setDefaultObservers([3])).called(1);
  });
}
