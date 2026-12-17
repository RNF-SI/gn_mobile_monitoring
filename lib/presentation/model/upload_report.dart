/// Une ligne du bilan de téléversement : un type d'enregistrement.
class UploadReportLine {
  final String label;

  /// Enregistrements confirmés par le serveur pendant ce téléversement.
  final int sent;

  /// Enregistrements encore sur le téléphone, à envoyer.
  final int remaining;

  const UploadReportLine(this.label, {this.sent = 0, this.remaining = 0});
}

/// Bilan d'un téléversement, dit du point de vue de la personne qui saisit :
/// ce qui est dans GeoNature et ce qui reste sur le téléphone.
///
/// Les chiffres viennent de l'envoi lui-même et d'un décompte de la base
/// locale, jamais d'une estimation.
class UploadReport {
  static const String header = 'Résumé du téléversement:';
  static final RegExp _line =
      RegExp(r'^• (.+): (\d+) envoyés, (\d+) restants$');

  final List<UploadReportLine> lines;

  const UploadReport(this.lines);

  /// Construit le bilan à partir des données renvoyées par les trois étapes
  /// de l'envoi (groupes de sites, sites, visites).
  factory UploadReport.fromData({
    Map<String, dynamic>? siteGroups,
    Map<String, dynamic>? sites,
    Map<String, dynamic>? visits,
  }) {
    int n(Map<String, dynamic>? data, String key) => data?[key] as int? ?? 0;
    return UploadReport([
      UploadReportLine('Groupes de sites',
          sent: n(siteGroups, 'site_groups_sent'),
          remaining: n(siteGroups, 'site_groups_remaining')),
      UploadReportLine('Sites',
          sent: n(sites, 'sites_sent'),
          remaining: n(sites, 'sites_remaining')),
      UploadReportLine('Visites',
          sent: n(visits, 'visits_sent'),
          remaining: n(visits, 'visits_remaining')),
      UploadReportLine('Observations',
          sent: n(visits, 'observations_sent'),
          remaining: n(visits, 'observations_remaining')),
      UploadReportLine("Détails d'observations",
          sent: n(visits, 'details_sent'),
          remaining: n(visits, 'details_remaining')),
    ]);
  }

  int get sent => lines.fold(0, (total, line) => total + line.sent);

  int get remaining => lines.fold(0, (total, line) => total + line.remaining);

  /// Lignes à afficher : celles où il s'est passé ou reste quelque chose.
  List<UploadReportLine> get visibleLines =>
      lines.where((line) => line.sent > 0 || line.remaining > 0).toList();

  /// Titre de l'écran de résultat.
  String get title {
    if (remaining == 0) {
      return sent == 0 ? 'Rien à téléverser' : 'Téléversement réussi';
    }
    return sent == 0 ? 'Téléversement non effectué' : 'Téléversement incomplet';
  }

  /// Phrase qui dit où sont les données.
  String get message {
    if (remaining == 0) {
      return sent == 0
          ? 'Aucune saisie à envoyer.'
          : 'Tout est enregistré dans GeoNature. Les visites et '
              'observations envoyées ont quitté ce téléphone.';
    }
    if (sent == 0) {
      return 'Rien n\'a été envoyé. ${_records(remaining)} '
          '${remaining > 1 ? 'sont' : 'est'} toujours sur ce téléphone, rien '
          'n\'est perdu. Relancez le téléversement quand le serveur répond.';
    }
    return '${_records(sent)} ${sent > 1 ? 'sont enregistrés' : 'est enregistré'} '
        'dans GeoNature. ${_records(remaining)} '
        '${remaining > 1 ? 'restent' : 'reste'} sur ce téléphone, rien n\'est '
        'perdu. Relancez le téléversement pour ${remaining > 1 ? 'les' : 'l\''}'
        '${remaining > 1 ? ' ' : ''}envoyer.';
  }

  static String _records(int count) =>
      count > 1 ? '$count enregistrements' : '1 enregistrement';

  /// Texte transporté dans `SyncStatus.additionalInfo`.
  String encode() => [
        header,
        for (final line in lines)
          '• ${line.label}: ${line.sent} envoyés, ${line.remaining} restants',
      ].join('\n');

  /// Relit un texte produit par [encode] ; `null` si ce n'en est pas un.
  static UploadReport? tryParse(String? text) {
    if (text == null) return null;
    final rows = text.split('\n');
    if (rows.isEmpty || rows.first.trim() != header) return null;
    final lines = <UploadReportLine>[];
    for (final row in rows.skip(1)) {
      final match = _line.firstMatch(row.trim());
      if (match == null) continue;
      lines.add(UploadReportLine(match.group(1)!,
          sent: int.parse(match.group(2)!),
          remaining: int.parse(match.group(3)!)));
    }
    return UploadReport(lines);
  }
}
