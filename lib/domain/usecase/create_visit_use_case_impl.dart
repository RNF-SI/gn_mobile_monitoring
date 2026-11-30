import 'dart:convert';

import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/repository/visit_repository.dart';
import 'package:gn_mobile_monitoring/domain/usecase/create_visit_use_case.dart';
import 'package:uuid/uuid.dart';

class CreateVisitUseCaseImpl implements CreateVisitUseCase {
  final VisitRepository _visitRepository;

  const CreateVisitUseCaseImpl(this._visitRepository);

  @override
  Future<int> execute(BaseVisit visit) async {
    // Une visite créée sur l'appareil n'existe pas encore sur le serveur :
    // l'ID serveur éventuellement recopié d'une autre visite est écarté.
    // Générer un UUID si aucun n'est fourni.
    final visitToCreate = visit.copyWith(
      uuidBaseVisit: visit.uuidBaseVisit ?? const Uuid().v4(),
      serverVisitId: null,
    );

    // Créer la visite dans la base de données
    final visitId = await _visitRepository.createVisit(visitToCreate);

    // Si la visite a des données complémentaires, les sauvegarder
    if (visit.data != null && visit.data!.isNotEmpty) {
      await _visitRepository.saveVisitComplementData(
        visitId,
        jsonEncode(visit.data),
      );
    }

    // Si la visite a des observateurs, les sauvegarder
    if (visit.observers != null && visit.observers!.isNotEmpty) {
      await _visitRepository.saveVisitObservers(visitId, visit.observers!);
    }

    return visitId;
  }
}
