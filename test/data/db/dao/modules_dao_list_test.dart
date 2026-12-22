import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';

/// Liste des modules de l'accueil : complément oui, sites et groupes non
/// (#243) ; le module complet se lit par getModuleWithRelationsById.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.into(db.tModules).insert(TModulesCompanion.insert(
          idModule: const Value(1),
          moduleCode: const Value('POPAmphibien'),
          downloaded: const Value(true),
        ));
    await db.into(db.tModules).insert(TModulesCompanion.insert(
          idModule: const Value(2),
          moduleCode: const Value('stom'),
        ));
    await db.into(db.tModuleComplements).insert(
        TModuleComplementsCompanion.insert(
            idModule: const Value(1), configuration: const Value(null)));
    await db.into(db.tBaseSites).insert(TBaseSitesCompanion.insert(
          idBaseSite: const Value(10),
          baseSiteName: const Value('Mare'),
          metaCreateDate: const Value(null),
          metaUpdateDate: const Value(null),
        ));
    await db.into(db.corSiteModuleTable).insert(
        CorSiteModuleTableCompanion.insert(idBaseSite: 10, idModule: 1));
  });

  tearDown(() => db.close());

  test('les modules et leur complément, sans les sites', () async {
    final modules = await db.modulesDao.getAllModules();

    expect(modules.map((m) => m.moduleCode), ['POPAmphibien', 'stom']);
    final pop = modules.first;
    expect(pop.downloaded, isTrue);
    expect(pop.complement?.idModule, 1);
    expect(pop.sites, isNull);
    expect(pop.sitesGroup, isNull);
    expect(modules.last.complement, isNull);
  });

  test('le module complet garde ses sites', () async {
    final module = await db.modulesDao.getModuleWithRelationsById(1);
    expect(module.sites?.map((s) => s.baseSiteName), ['Mare']);
  });
}
