import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/course_session.dart';

class CourseSessionModel extends CourseSession {
  const CourseSessionModel({
    required super.id,
    required super.filiereId,
    required super.semestreId,
    required super.groupeId,
    required super.moduleId,
    required super.nomModule,
    required super.enseignantUid,
    required super.nomEnseignant,
    required super.salle,
    required super.typeSeance,
    required super.jourSemaine,
    required super.minuteDebut,
    required super.minuteFin,
    required super.dateDebutValidite,
    required super.dateFinValidite,
    required super.estPublie,
    required super.creeLe,
    required super.modifieLe,
  });

  factory CourseSessionModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return CourseSessionModel(
      id: id,
      filiereId: _requiredString(data, 'filiereId'),
      semestreId: _requiredString(data, 'semestreId'),
      groupeId: _requiredString(data, 'groupeId'),
      moduleId: _requiredString(data, 'moduleId'),
      nomModule: _requiredString(data, 'nomModule'),
      enseignantUid: _requiredString(data, 'enseignantUid'),
      nomEnseignant: _requiredString(data, 'nomEnseignant'),
      salle: _requiredString(data, 'salle'),
      typeSeance: _typeSeance(data),
      jourSemaine: _requiredInt(data, 'jourSemaine'),
      minuteDebut: _requiredInt(data, 'minuteDebut'),
      minuteFin: _requiredInt(data, 'minuteFin'),
      dateDebutValidite: _requiredDateTime(data, 'dateDebutValidite'),
      dateFinValidite: _requiredDateTime(data, 'dateFinValidite'),
      estPublie: _requiredBool(data, 'estPublie'),
      creeLe: _requiredDateTime(data, 'creeLe'),
      modifieLe: _requiredDateTime(data, 'modifieLe'),
    );
  }

  factory CourseSessionModel.fromEntity(CourseSession session) {
    return CourseSessionModel(
      id: session.id,
      filiereId: session.filiereId,
      semestreId: session.semestreId,
      groupeId: session.groupeId,
      moduleId: session.moduleId,
      nomModule: session.nomModule,
      enseignantUid: session.enseignantUid,
      nomEnseignant: session.nomEnseignant,
      salle: session.salle,
      typeSeance: session.typeSeance,
      jourSemaine: session.jourSemaine,
      minuteDebut: session.minuteDebut,
      minuteFin: session.minuteFin,
      dateDebutValidite: session.dateDebutValidite,
      dateFinValidite: session.dateFinValidite,
      estPublie: session.estPublie,
      creeLe: session.creeLe,
      modifieLe: session.modifieLe,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'filiereId': filiereId,
      'semestreId': semestreId,
      'groupeId': groupeId,
      'moduleId': moduleId,
      'nomModule': nomModule,
      'enseignantUid': enseignantUid,
      'nomEnseignant': nomEnseignant,
      'salle': salle,
      'typeSeance': _typeSeanceToFirestore(typeSeance),
      'jourSemaine': jourSemaine,
      'minuteDebut': minuteDebut,
      'minuteFin': minuteFin,
      'dateDebutValidite': dateDebutValidite,
      'dateFinValidite': dateFinValidite,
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

TypeSeance _typeSeance(Map<String, dynamic> data) {
  final value = _requiredString(data, 'typeSeance');
  return switch (value) {
    'COURS' => TypeSeance.cours,
    'TD' => TypeSeance.td,
    'TP' => TypeSeance.tp,
    'EXAMEN' => TypeSeance.examen,
    _ => throw FormatException('Type de séance Firestore inconnu: $value.'),
  };
}

String _typeSeanceToFirestore(TypeSeance typeSeance) {
  return switch (typeSeance) {
    TypeSeance.cours => 'COURS',
    TypeSeance.td => 'TD',
    TypeSeance.tp => 'TP',
    TypeSeance.examen => 'EXAMEN',
  };
}
