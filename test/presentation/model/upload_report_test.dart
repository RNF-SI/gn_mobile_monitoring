import 'package:flutter_test/flutter_test.dart';
import 'package:gn_mobile_monitoring/presentation/model/upload_report.dart';

void main() {
  UploadReport report({int sent = 0, int remaining = 0}) => UploadReport([
        UploadReportLine('Visites', sent: sent, remaining: remaining),
      ]);

  test('le texte encodé se relit à l\'identique', () {
    final original = UploadReport.fromData(
      siteGroups: {'site_groups_sent': 1, 'site_groups_remaining': 0},
      sites: {'sites_sent': 2, 'sites_remaining': 1},
      visits: {
        'visits_sent': 4,
        'observations_sent': 6,
        'details_sent': 6,
        'visits_remaining': 1,
        'observations_remaining': 2,
        'details_remaining': 3,
      },
    );

    final parsed = UploadReport.tryParse(original.encode())!;

    expect(parsed.sent, 19);
    expect(parsed.remaining, 7);
    expect(parsed.lines.map((l) => '${l.label} ${l.sent}/${l.remaining}'), [
      'Groupes de sites 1/0',
      'Sites 2/1',
      'Visites 4/1',
      'Observations 6/2',
      "Détails d'observations 6/3",
    ]);
  });

  test('un autre résumé n\'est pas pris pour un bilan de téléversement', () {
    expect(UploadReport.tryParse(null), isNull);
    expect(
        UploadReport.tryParse('Résumé de la synchronisation:\n• Sites: Échec'),
        isNull);
  });

  test('une étape sans données compte zéro', () {
    final r = UploadReport.fromData(visits: {'visits_remaining': 2});
    expect(r.sent, 0);
    expect(r.remaining, 2);
    expect(r.visibleLines.map((l) => l.label), ['Visites']);
  });

  test('envoi partiel : dit ce qui est passé et que rien n\'est perdu', () {
    final r = report(sent: 4, remaining: 3);
    expect(r.title, 'Téléversement incomplet');
    expect(
        r.message,
        '4 enregistrements sont enregistrés dans GeoNature. 3 enregistrements '
        'restent sur ce téléphone, rien n\'est perdu. Relancez le '
        'téléversement pour les envoyer.');
  });

  test('rien envoyé : les saisies sont toujours sur le téléphone', () {
    final r = report(remaining: 1);
    expect(r.title, 'Téléversement non effectué');
    expect(
        r.message,
        'Rien n\'a été envoyé. 1 enregistrement est toujours sur ce '
        'téléphone, rien n\'est perdu. Relancez le téléversement quand le '
        'serveur répond.');
  });

  test('tout envoyé', () {
    final r = report(sent: 2);
    expect(r.title, 'Téléversement réussi');
    expect(r.message, contains('Tout est enregistré dans GeoNature'));
  });

  test('rien à envoyer', () {
    expect(report().title, 'Rien à téléverser');
    expect(report().message, 'Aucune saisie à envoyer.');
  });

  test('un seul enregistrement de chaque côté', () {
    expect(
        report(sent: 1, remaining: 1).message,
        '1 enregistrement est enregistré dans GeoNature. 1 enregistrement '
        'reste sur ce téléphone, rien n\'est perdu. Relancez le '
        'téléversement pour l\'envoyer.');
  });
}
