import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/course_session_model.dart';
import '../models/schedule_change_model.dart';

class TimetableFirestoreDataSource {
  TimetableFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('seances');

  CollectionReference<Map<String, dynamic>> get _changes =>
      _firestore.collection('modificationsSeances');

  Stream<List<CourseSessionModel>> watchWeeklyTimetable({
    required String filiereId,
    required String semestreId,
    required String groupeId,
  }) {
    return _sessions
        .where('filiereId', isEqualTo: filiereId)
        .where('semestreId', isEqualTo: semestreId)
        .where('groupeId', isEqualTo: groupeId)
        .where('estPublie', isEqualTo: true)
        .orderBy('jourSemaine')
        .orderBy('minuteDebut')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => CourseSessionModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }

  Stream<List<ScheduleChangeModel>> watchScheduleChanges({
    required String groupeId,
    required DateTime du,
    required DateTime au,
  }) {
    return _changes
        .where('groupeId', isEqualTo: groupeId)
        .where('estPublie', isEqualTo: true)
        .where('dateConcernee', isGreaterThanOrEqualTo: du)
        .where('dateConcernee', isLessThanOrEqualTo: au)
        .orderBy('dateConcernee')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => ScheduleChangeModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }

  Stream<List<CourseSessionModel>> watchTeacherSessions(String enseignantUid) {
    return _sessions
        .where('enseignantUid', isEqualTo: enseignantUid)
        .orderBy('jourSemaine')
        .orderBy('minuteDebut')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => CourseSessionModel.fromFirestore(
                  id: document.id,
                  data: document.data(),
                ),
              )
              .toList(growable: false),
        );
  }

  Future<String> createSession(CourseSessionModel session) async {
    final document = session.id.isEmpty
        ? _sessions.doc()
        : _sessions.doc(session.id);
    final data = session.toFirestore()
      ..['creeLe'] = FieldValue.serverTimestamp()
      ..['modifieLe'] = FieldValue.serverTimestamp();
    await document.set(data);
    return document.id;
  }

  Future<void> updateSession(CourseSessionModel session) {
    final data = session.toFirestore()
      ..['modifieLe'] = FieldValue.serverTimestamp();
    return _sessions.doc(session.id).update(data);
  }

  Future<void> deleteSession(String sessionId) {
    return _sessions.doc(sessionId).delete();
  }

  Future<String> createScheduleChange(ScheduleChangeModel change) async {
    final document = change.id.isEmpty
        ? _changes.doc()
        : _changes.doc(change.id);
    final data = change.toFirestore()
      ..['creeLe'] = FieldValue.serverTimestamp()
      ..['modifieLe'] = FieldValue.serverTimestamp();
    await document.set(data);
    return document.id;
  }

  Future<void> updateScheduleChange(ScheduleChangeModel change) {
    final data = change.toFirestore()
      ..['modifieLe'] = FieldValue.serverTimestamp();
    return _changes.doc(change.id).update(data);
  }

  Future<void> deleteScheduleChange(String changeId) {
    return _changes.doc(changeId).delete();
  }
}
