import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps_de_la_faculte/data/models/course_session_model.dart';
import 'package:emploi_du_temps_de_la_faculte/data/models/schedule_change_model.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/course_session.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/schedule_change.dart';

void main() {
  final date = DateTime.utc(2026, 11, 29);
  final createdAt = DateTime.utc(2026, 11, 1);
  final modifiedAt = DateTime.utc(2026, 11, 2);

  test(
    'CourseSessionModel reads Firestore timestamps and writes DB enum keys',
    () {
      final model = CourseSessionModel.fromFirestore(
        id: 'session-1',
        data: {
          'filiereId': 'smi',
          'semestreId': 's5',
          'groupeId': 'g1',
          'moduleId': 'dev-mobile',
          'nomModule': 'Développement mobile',
          'enseignantUid': 'teacher-1',
          'nomEnseignant': 'Professeur',
          'salle': 'A12',
          'typeSeance': 'TP',
          'jourSemaine': 1,
          'minuteDebut': 480,
          'minuteFin': 570,
          'dateDebutValidite': Timestamp.fromDate(date),
          'dateFinValidite': Timestamp.fromDate(
            date.add(const Duration(days: 30)),
          ),
          'estPublie': true,
          'creeLe': Timestamp.fromDate(createdAt),
          'modifieLe': Timestamp.fromDate(modifiedAt),
        },
      );

      expect(model.id, 'session-1');
      expect(model.typeSeance, TypeSeance.tp);
      expect(model.dateDebutValidite.isAtSameMomentAs(date), isTrue);
      expect(model.toFirestore()['typeSeance'], 'TP');
    },
  );

  test('ScheduleChangeModel maps modification types to Firestore keys', () {
    final model = ScheduleChangeModel.fromFirestore(
      id: 'change-1',
      data: {
        'seanceId': 'session-1',
        'enseignantUid': 'teacher-1',
        'filiereId': 'smi',
        'semestreId': 's5',
        'groupeId': 'g1',
        'dateConcernee': Timestamp.fromDate(date),
        'typeModification': 'SALLE_MODIFIEE',
        'nouvelleSalle': 'B04',
        'nouvelleMinuteDebut': -1,
        'nouvelleMinuteFin': -1,
        'motif': 'Changement exceptionnel',
        'estPublie': true,
        'creeLe': Timestamp.fromDate(createdAt),
        'modifieLe': Timestamp.fromDate(modifiedAt),
      },
    );

    expect(model.typeModification, TypeModificationSeance.changementSalle);
    expect(model.toFirestore()['typeModification'], 'SALLE_MODIFIEE');
    expect(model.dateConcernee.isAtSameMomentAs(date), isTrue);
  });

  test('Unknown Firestore enum values fail explicitly', () {
    expect(
      () => CourseSessionModel.fromFirestore(
        id: 'session-1',
        data: {
          'filiereId': 'smi',
          'semestreId': 's5',
          'groupeId': 'g1',
          'moduleId': 'dev-mobile',
          'nomModule': 'Développement mobile',
          'enseignantUid': 'teacher-1',
          'nomEnseignant': 'Professeur',
          'salle': 'A12',
          'typeSeance': 'AUTRE',
          'jourSemaine': 1,
          'minuteDebut': 480,
          'minuteFin': 570,
          'dateDebutValidite': date,
          'dateFinValidite': date.add(const Duration(days: 30)),
          'estPublie': true,
          'creeLe': createdAt,
          'modifieLe': modifiedAt,
        },
      ),
      throwsFormatException,
    );
  });
}
