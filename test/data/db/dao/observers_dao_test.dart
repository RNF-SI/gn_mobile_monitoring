import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/domain/model/observer.dart';

/// Listes d'observateurs gardées sur le téléphone (#230).
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  test('liste rangée par nom, remplacée à chaque synchronisation', () async {
    await db.observersDao.replaceList('users/menu/1', const [
      Observer(idRole: 4, name: 'AGENT test'),
      Observer(idRole: 3, name: 'ADMINISTRATEUR test'),
    ]);
    expect(await db.observersDao.getList('users/menu/1'), const [
      Observer(idRole: 3, name: 'ADMINISTRATEUR test'),
      Observer(idRole: 4, name: 'AGENT test'),
    ]);

    await db.observersDao.replaceList(
        'users/menu/1', const [Observer(idRole: 5, name: 'Nouveau')]);
    expect(await db.observersDao.getList('users/menu/1'),
        const [Observer(idRole: 5, name: 'Nouveau')]);
  });

  test('les listes sont indépendantes', () async {
    await db.observersDao
        .replaceList('users/menu/1', const [Observer(idRole: 3, name: 'A')]);
    await db.observersDao.replaceList('users/menu_from_code/obsocctax',
        const [Observer(idRole: 4, name: 'B')]);
    await db.observersDao.replaceList('users/menu/1', const []);
    expect(await db.observersDao.getList('users/menu_from_code/obsocctax'),
        const [Observer(idRole: 4, name: 'B')]);
  });

  test('noms des personnes choisies, toutes listes confondues', () async {
    await db.observersDao
        .replaceList('users/menu/1', const [Observer(idRole: 3, name: 'A')]);
    await db.observersDao.replaceList(
        'users/menu/2', const [Observer(idRole: 4, name: 'B')]);
    expect(await db.observersDao.getNames([3, 4, 99]), {3: 'A', 4: 'B'});
  });

  test('toutes les personnes, une fois chacune, par nom (observateurs par '
      'défaut)', () async {
    await db.observersDao.replaceList('users/menu/1',
        const [Observer(idRole: 4, name: 'B'), Observer(idRole: 3, name: 'A')]);
    await db.observersDao.replaceList(
        'users/menu/2', const [Observer(idRole: 4, name: 'B')]);
    expect(await db.observersDao.getAll(),
        const [Observer(idRole: 3, name: 'A'), Observer(idRole: 4, name: 'B')]);
  });
}
