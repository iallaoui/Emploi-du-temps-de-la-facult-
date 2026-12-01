import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/schedule_change.dart';

class ScheduleChangeModel extends ScheduleChange {
  const ScheduleChangeModel({
    required super.id,
    required super.seanceId,
    required super.enseignantUid,
    required super.filiereId,
    required super.semestreId,
    required super.groupeId,
    required super.dateConcernee,
    required super.typeModification,
    required super.nouvelleSalle,
    required super.nouvelleMinuteDebut,
    required super.nouvelleMinuteFin,
    required super.motif,
    required super.estPublie,
    required super.creeLe,
    required super.modifieLe,
  });

  factory ScheduleChangeModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return ScheduleChangeModel(
      id: id,
      seanceId: _requiredString(data, 'seanceId'),
      enseignantUid: _requiredString(data, 'enseignantUid'),
      filiereId: _requiredString(data, 'filiereId'),
      semestreId: _requiredString(data, 'semestreId'),
      groupeId: _requiredString(data, 'groupeId'),
      dateConcernee: _requiredDateTime(data, 'dateConcernee'),
      typeModification: _typeModification(data),
      nouvelleSalle: _requiredString(data, 'nouvelleSalle'),
      nouvelleMinuteDebut: _requiredInt(data, 'nouvelleMinuteDebut'),
      nouvelleMinuteFin: _requiredInt(data, 'nouvelleMinuteFin'),
      motif: _requiredString(data, 'motif'),
      estPublie: _requiredBool(data, 'estPublie'),
      creeLe: _requiredDateTime(data, 'creeLe'),
      modifieLe: _requiredDateTime(data, 'modifieLe'),
    );
  }

  factory ScheduleChangeModel.fromEntity(ScheduleChange change) {
    return ScheduleChangeModel(
      id: change.id,
      seanceId: change.seanceId,
      enseignantUid: change.enseignantUid,
      filiereId: change.filiereId,
      semestreId: change.semestreId,
      groupeId: change.groupeId,
      dateConcernee: change.dateConcernee,
      typeModification: change.typeModification,
      nouvelleSalle: change.nouvelleSalle,
      nouvelleMinuteDebut: change.nouvelleMinuteDebut,
      nouvelleMinuteFin: change.nouvelleMinuteFin,
      motif: change.motif,
      estPublie: change.estPublie,
      creeLe: change.creeLe,
      modifieLe: change.modifieLe,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'seanceId': seanceId,
      'enseignantUid': enseignantUid,
      'filiereId': filiereId,
      'semestreId': semestreId,
      'groupeId': groupeId,
      'dateConcernee': dateConcernee,
      'typeModification': _typeModificationToFirestore(typeModification),
      'nouvelleSalle': nouvelleSalle,
      'nouvelleMinuteDebut': nouvelleMinuteDebut,
      'nouvelleMinuteFin': nouvelleMinuteFin,
      'motif': motif,
      'estPublie': estPublie,
      'creeLe': creeLe,
      'modifieLe': modifieLe,
    };
  }
}

String _requiredString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}

int _requiredInt(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is int) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}

bool _requiredBool(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is bool) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}

DateTime _requiredDateTime(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  throw FormatException('Champ Firestore "$field" invalide.');
}

TypeModificationSeance _typeModification(Map<String, dynamic> data) {
  final value = _requiredString(data, 'typeModification');
  return switch (value) {
    'SALLE_MODIFIEE' => TypeModificationSeance.changementSalle,
    'ANNULEE' => TypeModificationSeance.annulation,
    'REPORTEE' => TypeModificationSeance.report,
    'SEANCE_SUPPLEMENTAIRE' => TypeModificationSeance.seanceSupplementaire,
    _ => throw FormatException(
      'Type de modification Firestore inconnu: $value.',
    ),
  };
}

String _typeModificationToFirestore(TypeModificationSeance type) {
  return switch (type) {
    TypeModificationSeance.changementSalle => 'SALLE_MODIFIEE',
    TypeModificationSeance.annulation => 'ANNULEE',
    TypeModificationSeance.report => 'REPORTEE',
    TypeModificationSeance.seanceSupplementaire => 'SEANCE_SUPPLEMENTAIRE',
  };
}
