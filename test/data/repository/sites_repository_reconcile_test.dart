import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/api/sites_api.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/modules_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/sites_database.dart';
import 'package:gn_mobile_monitoring/data/datasource/interface/database/visites_database.dart';
import 'package:gn_mobile_monitoring/data/repository/sites_repository_impl.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/module.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_module.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements SitesApi {}

class _Sites extends Mock implements SitesDatabase {}

class _Modules extends Mock implements ModulesDatabase {}

class _Visits extends Mock implements VisitesDatabase {}

/// Téléchargement des sites : un site créé sur le téléphone n'est rapproché
/// d'un site du serveur que par l'identifiant que le serveur lui a donné
/// (#261, #262). Petite base simulée : les sites, et le module de chacun.
void main() {
  late _Api api;
  late _Sites db;
  late _Visits visits;
  late SitesRepositoryImpl repo;
  late Map<int, BaseSite> sites;
  late Set<int> inModule;
  final moves = <List<int>>[];

  const module = Module(id: 1, moduleCode: 'M', moduleLabel: 'M');

  BaseSite site(int id, String name, {bool local = false, int? serverId}) =>
      BaseSite(
          idBaseSite: id,
          baseSiteName: name,
          isLocal: local,
          serverSiteId: serverId);

  Map<String, dynamic> remote(int id, String name) =>
      {'id_base_site': id, 'base_site_name': name};

  setUpAll(() {
    registerFallbackValue(site(0, ''));
    registerFallbackValue(const SiteModule(idSite: 0, idModule: 0));
    registerFallbackValue(<BaseSite>[]);
    registerFallbackValue(<SiteComplement>[]);
  });

  setUp(() {
    api = _Api();
    db = _Sites();
    visits = _Visits();
    final modules = _Modules();
    repo = SitesRepositoryImpl(api, db, modules, visits);
    sites = {};
    inModule = {};
    moves.clear();

    when(() => modules.getDownloadedModules()).thenAnswer((_) async => [module]);
    when(() => db.getLocallyCreatedSiteGroups()).thenAnswer((_) async => []);
    when(() => db.getLocallyCreatedSites()).thenAnswer((_) async =>
        sites.values.where((s) => s.isLocal == true).toList());
    when(() => db.maxSiteId()).thenAnswer((_) async =>
        sites.keys.fold<int>(0, (a, b) => a > b ? a : b));
    when(() => db.getSiteModulesByModuleId(1)).thenAnswer((_) async => [
          for (final id in inModule) SiteModule(idSite: id, idModule: 1)
        ]);
    when(() => db.getSiteById(any()))
        .thenAnswer((i) async => sites[i.positionalArguments[0] as int]);
    when(() => db.moveSiteId(any(), any())).thenAnswer((i) async {
      final from = i.positionalArguments[0] as int;
      final to = i.positionalArguments[1] as int;
      moves.add([from, to]);
      final s = sites.remove(from)!;
      sites.putIfAbsent(to, () => s.copyWith(idBaseSite: to));
      if (inModule.remove(from)) inModule.add(to);
    });
    when(() => db.updateSite(any())).thenAnswer((i) async {
      final s = i.positionalArguments[0] as BaseSite;
      sites[s.idBaseSite] = s;
    });
    when(() => db.insertSites(any())).thenAnswer((i) async {
      for (final s in i.positionalArguments[0] as List<BaseSite>) {
        sites[s.idBaseSite] = s;
      }
    });
    when(() => db.insertSiteModule(any())).thenAnswer((i) async =>
        inModule.add((i.positionalArguments[0] as SiteModule).idSite));
    when(() => db.getAllSites()).thenAnswer((_) async => sites.values.toList());
    when(() => db.updateSites(any())).thenAnswer((i) async {
      for (final s in i.positionalArguments[0] as List<BaseSite>) {
        sites[s.idBaseSite] = s;
      }
    });
    when(() => db.insertSiteModules(any())).thenAnswer((i) async {
      for (final l in i.positionalArguments[0] as List<SiteModule>) {
        inModule.add(l.idSite);
      }
    });
    when(() => db.getSiteComplementsByModuleId(1)).thenAnswer((_) async => []);
    when(() => db.insertSiteComplements(any())).thenAnswer((_) async {});
    when(() => visits.getVisitsBySite(any())).thenAnswer((_) async => []);
  });

  void serverSites(List<Map<String, dynamic>> list) =>
      when(() => api.fetchEnrichedSitesForModule('M', 't'))
          .thenAnswer((_) async => {
                'enriched_sites': list,
                'site_complements': <SiteComplement>[],
              });

  test('#261 : site envoyé puis téléchargé, une seule fois et sans conflit',
      () async {
    sites[11] = site(11, 'Mare', local: true, serverId: 12);
    inModule.add(11);
    serverSites([remote(12, 'Mare')]);

    final result = await repo.incrementalSyncSitesWithConflictHandling('t');

    expect(moves, [
      [11, 12]
    ]);
    expect(inModule, {12});
    expect(sites.keys, [12]);
    expect(sites[12]!.isLocal, isNot(true),
        reason: 'devenu le site du serveur');
    expect(result.conflicts ?? [], isEmpty);
  });

  test('#262 : numéro local pris par le site d\'un collègue, le site du '
      'téléphone change de numéro au lieu d\'être écrasé', () async {
    sites[10] = site(10, 'Serveur 10');
    sites[11] = site(11, 'Mon site', local: true);
    inModule.addAll([10, 11]);
    serverSites([remote(10, 'Serveur 10'), remote(11, 'Site du collègue')]);

    await repo.incrementalSyncSitesWithConflictHandling('t');

    expect(moves, [
      [11, 12]
    ]);
    expect(sites[12]!.baseSiteName, 'Mon site');
    expect(sites[12]!.isLocal, isTrue);
    expect(sites[11]!.baseSiteName, 'Site du collègue');
    expect(inModule, {10, 11, 12});
  });

  test('#262 : site envoyé (12) dont le numéro local (11) est celui du '
      'site d\'un collègue : il prend 12, le collègue garde 11', () async {
    sites[11] = site(11, 'Mon site', local: true, serverId: 12);
    inModule.add(11);
    serverSites([remote(11, 'Site du collègue'), remote(12, 'Mon site')]);

    final result = await repo.incrementalSyncSitesWithConflictHandling('t');

    expect(moves, [
      [11, 13],
      [13, 12]
    ]);
    expect(sites[11]!.baseSiteName, 'Site du collègue');
    expect(sites[12]!.baseSiteName, 'Mon site');
    expect(inModule, {11, 12});
    expect(result.conflicts ?? [], isEmpty);
  });

  test('site pas encore envoyé, sans collision : rien ne bouge', () async {
    sites[50] = site(50, 'Pas envoyé', local: true);
    inModule.add(50);
    serverSites([remote(10, 'Serveur 10')]);

    await repo.incrementalSyncSitesWithConflictHandling('t');

    expect(moves, isEmpty);
    expect(sites[50]!.baseSiteName, 'Pas envoyé');
  });
}
