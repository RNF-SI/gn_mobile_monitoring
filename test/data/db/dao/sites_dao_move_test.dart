import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';

/// Renumérotation d'un site ou d'un groupe créé sur le téléphone (#261, #262).
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  Future<void> site(int id, {bool local = false, int? serverId}) =>
      db.into(db.tBaseSites).insert(TBaseSitesCompanion.insert(
            idBaseSite: Value(id),
            baseSiteName: Value('site $id'),
            isLocal: Value(local),
            serverSiteId: Value(serverId),
          ));

  Future<int> visit(int siteId) =>
      db.into(db.tBaseVisits).insert(TBaseVisitsCompanion.insert(
            idBaseSite: Value(siteId),
            idDataset: 1,
            idModule: 1,
            visitDateMin: '2026-12-16',
          ));

  Future<void> complement(int siteId, {int? groupId, String? data}) =>
      db.into(db.tSiteComplements).insert(TSiteComplementsCompanion.insert(
            idBaseSite: Value(siteId),
            idSitesGroup: Value(groupId),
            data: Value(data),
          ));

  Future<List<int>> visitSites() async =>
      (await db.select(db.tBaseVisits).get()).map((v) => v.idBaseSite!).toList();

  test('site renuméroté : visites, complément, modules et types suivent',
      () async {
    await site(11, local: true);
    await visit(11);
    await complement(11, groupId: 3, data: '{"a":1}');
    await db.into(db.corSiteModuleTable).insert(
        CorSiteModuleTableCompanion.insert(idBaseSite: 11, idModule: 1));
    await db.into(db.corSiteTypeTable).insert(CorSiteTypeTableCompanion.insert(
        idBaseSite: 11, idNomenclatureTypeSite: 99));

    await db.sitesDao.moveSiteId(11, 40);

    expect(await db.sitesDao.getSitesById(11), isNull);
    final moved = await db.sitesDao.getSitesById(40);
    expect(moved!.baseSiteName, 'site 11');
    expect(moved.isLocal, isTrue);
    expect(await visitSites(), [40]);
    final c = await db.sitesDao.getSiteComplementById(40);
    expect(c!.idSitesGroup, 3);
    expect(
        (await db.select(db.corSiteModuleTable).get()).map((r) => r.idBaseSite),
        [40]);
    expect(
        (await db.select(db.corSiteTypeTable).get()).map((r) => r.idBaseSite),
        [40]);
  });

  test('site fusionné dans sa copie téléchargée : visites rattachées, '
      'copie conservée', () async {
    await site(11, local: true, serverId: 12);
    await site(12);
    await visit(11);
    await complement(11, data: 'local');
    await complement(12, data: 'serveur');
    for (final id in [11, 12]) {
      await db.into(db.corSiteModuleTable).insert(
          CorSiteModuleTableCompanion.insert(idBaseSite: id, idModule: 1));
    }

    await db.sitesDao.moveSiteId(11, 12);

    expect(await db.sitesDao.getSitesById(11), isNull);
    expect((await db.sitesDao.getSitesById(12))!.baseSiteName, 'site 12');
    expect(await visitSites(), [12]);
    expect((await db.sitesDao.getSiteComplementById(12))!.data, 'serveur');
    expect(await db.sitesDao.getSiteComplementById(11), isNull);
    expect(
        (await db.select(db.corSiteModuleTable).get()).map((r) => r.idBaseSite),
        [12]);
  });

  test('groupe renuméroté : ses sites et ses modules suivent', () async {
    await db.into(db.tSitesGroups).insert(TSitesGroupsCompanion.insert(
        idSitesGroup: const Value(7),
        sitesGroupName: const Value('G'),
        metaCreateDate: Value(DateTime(2026, 12, 16)),
        metaUpdateDate: Value(DateTime(2026, 12, 16)),
        isLocal: const Value(true)));
    await site(11, local: true);
    await complement(11, groupId: 7);
    await complement(30, groupId: 8);
    await db.into(db.corSitesGroupModuleTable).insert(
        CorSitesGroupModuleTableCompanion.insert(idSitesGroup: 7, idModule: 1));

    await db.sitesDao.moveSiteGroupId(7, 20);

    expect(await db.sitesDao.getSiteGroupById(7), isNull);
    expect((await db.sitesDao.getSiteGroupById(20))!.sitesGroupName, 'G');
    expect((await db.sitesDao.getSiteComplementById(11))!.idSitesGroup, 20);
    expect((await db.sitesDao.getSiteComplementById(30))!.idSitesGroup, 8);
    expect(
        (await db.select(db.corSitesGroupModuleTable).get())
            .map((r) => r.idSitesGroup),
        [20]);
  });

  test('plus grands identifiants, sites et groupes créés sur le téléphone',
      () async {
    expect(await db.sitesDao.maxSiteId(), 0);
    await site(5);
    await site(9, local: true);
    expect(await db.sitesDao.maxSiteId(), 9);
    expect((await db.sitesDao.getLocallyCreatedSites()).map((s) => s.idBaseSite),
        [9]);
  });
}
