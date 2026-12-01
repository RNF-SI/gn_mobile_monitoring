import 'package:gn_mobile_monitoring/domain/model/taxon.dart';

/// Noms TAXREF (v18) d'Ichthyosaura alpestris et de ses sous-espèces, avec
/// leurs synonymes : l'exemple remonté par le terrain (décembre 2026), où
/// tous les synonymes portent le même nom vernaculaire.
Taxon _t(int cdNom, int cdRef, String rang, String lbNom, String nomComplet,
        String nomValide, String nomVern) =>
    Taxon(
      cdNom: cdNom,
      cdRef: cdRef,
      idRang: rang,
      lbNom: lbNom,
      nomComplet: nomComplet,
      nomValide: nomValide,
      nomVern: nomVern,
    );

const _alpestris = 'Ichthyosaura alpestris (Laurenti, 1768)';
const _alpestrisAlpestris = 'Ichthyosaura alpestris alpestris (Laurenti, 1768)';
const _apuana = 'Ichthyosaura alpestris apuana (Bonaparte, 1839)';
const _tritonAlpestre = 'Triton alpestre (Le)';
const _tritonApuanes = 'Triton des Alpes apuanes (Le)';

final taxrefAlpestris = <Taxon>[
  _t(121, 444430, 'ES', 'Triturus alpestris', 'Triturus alpestris (Laurenti, 1768)', _alpestris, _tritonAlpestre),
  _t(123, 444430, 'ES', 'Triton alpestris', 'Triton alpestris Laurenti, 1768', _alpestris, _tritonAlpestre),
  _t(124, 444430, 'ES', 'Triton wurfbainii', 'Triton wurfbainii Laurenti, 1768', _alpestris, _tritonAlpestre),
  _t(125, 444430, 'ES', 'Salamandra rubriventris', 'Salamandra rubriventris Daudin, 1803', _alpestris, _tritonAlpestre),
  _t(444430, 444430, 'ES', 'Ichthyosaura alpestris', _alpestris, _alpestris, _tritonAlpestre),
  _t(459631, 444430, 'ES', 'Mesotriton alpestris', 'Mesotriton alpestris (Laurenti, 1768)', _alpestris, _tritonAlpestre),
  _t(126, 699553, 'SSES', 'Mesotriton alpestris alpestris', 'Mesotriton alpestris alpestris (Laurenti, 1768)', _alpestrisAlpestris, _tritonAlpestre),
  _t(699553, 699553, 'SSES', 'Ichthyosaura alpestris alpestris', _alpestrisAlpestris, _alpestrisAlpestris, _tritonAlpestre),
  _t(129, 699558, 'SSES', 'Triturus alpestris apuanus', 'Triturus alpestris apuanus Bonaparte, 1839', _apuana, _tritonApuanes),
  _t(699556, 699558, 'SSES', 'Mesotriton alpestris apuanus', 'Mesotriton alpestris apuanus (Bonaparte, 1839)', _apuana, _tritonApuanes),
  _t(699558, 699558, 'SSES', 'Ichthyosaura alpestris apuana', _apuana, _apuana, _tritonApuanes),
  _t(852322, 699558, 'ES', 'Triturus apuanus', 'Triturus apuanus Bonaparte, 1839', _apuana, _tritonApuanes),
  _t(1017213, 699558, 'SSES', 'Ichthyosaura alpestris apuanus', 'Ichthyosaura alpestris apuanus (Bonaparte, 1839)', _apuana, _tritonApuanes),
];
