import 'package:drift/drift.dart';

import '../database.dart';

/// Index pour les gros protocoles (#243) : à l'ouverture d'un module, la
/// position de chaque groupe sans géométrie propre se déduit de ses sites,
/// une requête par groupe. Sans index, chacune parcourait toutes les
/// tables des sites (2 000 groupes et 24 000 sites : 6,7 s sur PC, 1,5 s
/// avec ces index).
Future<void> migration33(Migrator m, AppDatabase db) async {
  print("Executing migration33: index des sites par groupe et par module");
  await db.customStatement('CREATE INDEX IF NOT EXISTS '
      'idx_t_site_complements_id_sites_group '
      'ON t_site_complements (id_sites_group)');
  await db.customStatement('CREATE INDEX IF NOT EXISTS '
      'idx_cor_site_module_site_module '
      'ON cor_site_module_table (id_base_site, id_module)');
}
