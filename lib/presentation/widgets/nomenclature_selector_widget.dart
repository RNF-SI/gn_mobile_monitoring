import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/domain/model/nomenclature.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/nomenclature_service.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/sync_service.dart';

// Provider pour récupérer les nomenclatures par type de code
final nomenclaturesByTypeProvider =
    FutureProvider.autoDispose.family<List<Nomenclature>, String>(
  (ref, typeCode) async {
    // Observer la version du cache pour forcer le rafraîchissement après sync
    ref.watch(cacheVersionProvider);
    
    final nomenclatureService = ref.read(nomenclatureServiceProvider.notifier);
    return await nomenclatureService.getNomenclaturesByTypeCode(typeCode);
  },
);

class NomenclatureSelectorWidget extends ConsumerWidget {
  final String label;
  final Map<String, dynamic> fieldConfig;
  final ValueChanged<Map<String, dynamic>?> onChanged;
  final Map<String, dynamic>? value;
  final bool isRequired;

  const NomenclatureSelectorWidget({
    super.key,
    required this.label,
    required this.fieldConfig,
    required this.onChanged,
    this.value,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeCode = FormConfigParser.getNomenclatureTypeCode(fieldConfig);
    if (typeCode == null) {
      return const Text('Type de nomenclature non spécifié');
    }
    
    
    // Gestion des différents formats de valeur de nomenclature
    String? cdNomenclature;
    int? nomenclatureId;
    
    if (value != null) {
      // Si c'est une Map, extraire cd_nomenclature ou id
      if (value!.containsKey('cd_nomenclature')) {
        cdNomenclature = value!['cd_nomenclature'] as String?;
      }
      if (value!.containsKey('id')) {
        nomenclatureId = value!['id'] as int?;
      }
    }
    
    // Si aucune valeur n'est trouvée, utiliser la valeur par défaut de la configuration
    if (cdNomenclature == null && nomenclatureId == null) {
      cdNomenclature = FormConfigParser.getSelectedNomenclatureCode(fieldConfig);
    }
    
    
    final nomenclaturesAsync = ref.watch(nomenclaturesByTypeProvider(typeCode));

    return nomenclaturesAsync.when(
      data: (nomenclatures) {
        // Construction des éléments de la liste déroulante
        final items = <DropdownMenuItem<String>>[];

        if (!isRequired) {
          // Ajouter un élément vide si le champ n'est pas requis
          items.add(const DropdownMenuItem<String>(
            value: null,
            child: Text('-- Sélectionner --'),
          ));
        }

        // Ajouter les éléments de nomenclature
        // Créer un mapping entre cd_nomenclature et nomenclature complète
        final nomenclatureMap = {
          for (var n in nomenclatures) n.cdNomenclature: n
        };
        
        // Si nous avons uniquement un ID et pas de cd_nomenclature, essayer de le trouver
        if (nomenclatureId != null && cdNomenclature == null) {
          final matchingNomenclature = nomenclatures.where((n) => n.id == nomenclatureId).firstOrNull;
          if (matchingNomenclature != null) {
            cdNomenclature = matchingNomenclature.cdNomenclature;
          }
        }

        // Si la valeur par défaut est résolue mais que le parent n'a pas l'id,
        // notifier le parent pour qu'il stocke la valeur complète avec l'id
        if (cdNomenclature != null && nomenclatureId == null) {
          final resolvedNomenclature = nomenclatureMap[cdNomenclature];
          if (resolvedNomenclature != null) {
            SchedulerBinding.instance.addPostFrameCallback((_) {
              onChanged({
                'id': resolvedNomenclature.id,
                'code_nomenclature_type': typeCode,
                'cd_nomenclature': cdNomenclature,
                'label': resolvedNomenclature.labelFr ??
                    resolvedNomenclature.labelDefault ??
                    resolvedNomenclature.cdNomenclature,
              });
            });
          }
        }

        // Liste restreinte par la config du champ (`filters`,
        // `cd_nomenclatures`), en gardant la valeur déjà saisie.
        final selectedCd = cdNomenclature;
        final proposed = FormConfigParser.restrictNomenclatures(
          fieldConfig,
          nomenclatures,
          keep: (n) =>
              n.cdNomenclature == selectedCd || n.id == nomenclatureId,
        );

        for (final nomenclature in proposed) {
          final label = FormConfigParser.nomenclatureLabel(nomenclature);

          items.add(DropdownMenuItem<String>(
            value: nomenclature.cdNomenclature,
            // Une ligne par choix : un libellé long passerait sinon sur
            // deux lignes dans un champ prévu pour une seule.
            child: Text(label, overflow: TextOverflow.ellipsis),
          ));
        }

        return DropdownButtonFormField<String>(
          key: ValueKey('nomenclature_${typeCode}_$cdNomenclature'),
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          isExpanded: true,
          // Un code absent des nomenclatures téléchargées (valeur par défaut
          // de la config, donnée ancienne) ferait échouer le DropdownButton :
          // on laisse alors le champ vide.
          initialValue: proposed.any((n) => n.cdNomenclature == cdNomenclature)
              ? cdNomenclature
              : null,
          items: items,
          onChanged: (value) {
            if (value == null) {
              onChanged(null);
            } else {
              // Récupérer la nomenclature complète pour obtenir son ID
              final selectedNomenclature = nomenclatureMap[value];

              if (selectedNomenclature != null) {
                onChanged({
                  'id': selectedNomenclature.id,
                  'code_nomenclature_type': typeCode,
                  'cd_nomenclature': value,
                  'label': selectedNomenclature.labelFr ?? 
                           selectedNomenclature.labelDefault ?? 
                           selectedNomenclature.cdNomenclature,
                });
              } else {
                onChanged({
                  'code_nomenclature_type': typeCode,
                  'cd_nomenclature': value,
                });
              }
            }
          },
          validator: isRequired
              ? (value) => value == null ? 'Ce champ est obligatoire' : null
              : null,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Text('Erreur: $error'),
    );
  }
}
