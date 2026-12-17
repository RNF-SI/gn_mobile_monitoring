/// Droits de l'utilisateur connecté sur un module monitoring, tels que le
/// serveur les annonce au module web (`/gn_commons/modules`, objets de
/// permission du module).
///
/// Une portée vaut 0 (aucun droit), 1 (mes données), 2 (mon organisme) ou
/// 3 (toutes). Le web affiche le bouton « Ajouter » d'un type d'objet dès que
/// sa portée C est > 0 (gn_module_monitoring, `permission.service.ts` et
/// `monitoring-geom-component.ts`) ; l'app fait de même.
library;

/// Objets de permission du module monitoring (`PERMISSION_OBJECT_CODES`
/// côté serveur). Les observations et leurs compléments relèvent des visites.
enum PermissionObject {
  sitesGroup('MONITORINGS_GRP_SITES'),
  site('MONITORINGS_SITES'),
  visit('MONITORINGS_VISITES');

  const PermissionObject(this.code);

  /// Code de l'objet de permission GeoNature (`gn_permissions.t_objects`).
  final String code;

  static PermissionObject? fromCode(String code) {
    for (final o in values) {
      if (o.code == code) return o;
    }
    return null;
  }
}

/// Portées C, R, U, D d'un objet de permission.
class PermissionScopes {
  final int create;
  final int read;
  final int update;
  final int delete;

  const PermissionScopes({
    this.create = 0,
    this.read = 0,
    this.update = 0,
    this.delete = 0,
  });

  @override
  bool operator ==(Object other) =>
      other is PermissionScopes &&
      other.create == create &&
      other.read == read &&
      other.update == update &&
      other.delete == delete;

  @override
  int get hashCode => Object.hash(create, read, update, delete);

  @override
  String toString() => 'C$create R$read U$update D$delete';
}

/// Droits sur un module.
///
/// [ModulePermissions.unknown] : droits jamais reçus (base antérieure à leur
/// prise en charge, ou serveur injoignable depuis). L'app garde alors son
/// comportement d'avant et laisse le serveur trancher à l'envoi, pour ne pas
/// bloquer une saisie hors ligne après une mise à jour de l'app.
class ModulePermissions {
  final Map<PermissionObject, PermissionScopes>? _scopes;

  const ModulePermissions(Map<PermissionObject, PermissionScopes> scopes)
      : _scopes = scopes;

  const ModulePermissions._unknown() : _scopes = null;

  static const unknown = ModulePermissions._unknown();

  bool get isKnown => _scopes != null;

  PermissionScopes scopesFor(PermissionObject object) =>
      _scopes?[object] ?? const PermissionScopes();

  /// Le web propose-t-il de créer cet objet ?
  bool canCreate(PermissionObject object) =>
      !isKnown || scopesFor(object).create > 0;

  @override
  String toString() => isKnown ? 'ModulePermissions($_scopes)' : 'ModulePermissions.unknown';
}
