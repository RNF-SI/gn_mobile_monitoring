import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/data/db/database.dart';
import 'package:gn_mobile_monitoring/data/db/migrations/033_site_group_indexes.dart';

/// Migration 33 : index des sites par groupe et par module (#243).
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<List<String>> plan() async => [
        for (final row in await db.customSelect('''
          EXPLAIN QUERY PLAN
          SELECT b.* FROM t_base_sites b
          JOIN t_site_complements c ON c.id_base_site = b.id_base_site
            AND c.id_sites_group = 7
          JOIN cor_site_module_table m ON m.id_base_site = b.id_base_site
            AND m.id_module = 1''').get())
          row.read<String>('detail'),
      ];

  test('les sites d\'un groupe se lisent par les index', () async {
    final details = await plan();
    expect(details, contains(contains('idx_t_site_complements_id_sites_group')),
        reason: details.join('\n'));
    expect(details, contains(contains('idx_cor_site_module_site_module')),
        reason: details.join('\n'));
  });

  test('montée de version depuis la 32', () async {
    await db.customStatement(
        'DROP INDEX idx_t_site_complements_id_sites_group');
    await db.customStatement('DROP INDEX idx_cor_site_module_site_module');
    expect((await plan()).join(), isNot(contains('idx_')));

    await migration33(db.createMigrator(), db);

    expect((await plan()).join(), contains('idx_t_site_complements'));
  });
}
