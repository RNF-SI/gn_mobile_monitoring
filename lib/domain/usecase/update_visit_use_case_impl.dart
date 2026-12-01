import 'dart:convert';

import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/update_visit_use_case.dart';

class UpdateVisitUseCaseImpl implements UpdateVisitUseCase {
  final VisitRepository _visitRepository;

  const UpdateVisitUseCaseImpl(this._visitRepository);

  @override
  Future<bool> execute(BaseVisit visit) async {
    // Mettre à jour la visite dans la base de données
    final success = await _visitRepository.updateVisit(visit);

    // Si la mise à jour a réussi, mettre à jour les données associées
    if (success) {
      // Si la visite a des données complémentaires, les sauvegarder
      if (visit.data != null && visit.data!.isNotEmpty) {
        await _visitRepository.saveVisitComplementData(
          visit.idBaseVisit,
          jsonEncode(visit.data),
        );
      }

      // Si la visite a des observateurs, remplacer la liste
      if (visit.observers != null) {
        await _visitRepository.clearVisitObservers(visit.idBaseVisit);

        if (visit.observers!.isNotEmpty) {
          await _visitRepository.saveVisitObservers(
              visit.idBaseVisit, visit.observers!);
        }
      }
    }

    return success;
  }
}
