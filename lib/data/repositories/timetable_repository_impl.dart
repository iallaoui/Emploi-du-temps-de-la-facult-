import '../../domain/entities/course_session.dart';
import '../../domain/entities/schedule_change.dart';
import '../../domain/repositories/timetable_repository.dart';
import '../datasources/timetable_firestore_data_source.dart';
import '../models/course_session_model.dart';
import '../models/schedule_change_model.dart';

class TimetableRepositoryImpl implements TimetableRepository {
  const TimetableRepositoryImpl(this._dataSource);

  final TimetableFirestoreDataSource _dataSource;

  @override
  Stream<List<CourseSession>> watchWeeklyTimetable({
    required String filiereId,
    required String semestreId,
    required String groupeId,
  }) {
    return _dataSource
        .watchWeeklyTimetable(
          filiereId: filiereId,
          semestreId: semestreId,
          groupeId: groupeId,
        )
        .map((sessions) => sessions.cast<CourseSession>());
  }

  @override
  Stream<List<ScheduleChange>> watchScheduleChanges({
    required String groupeId,
    required DateTime du,
    required DateTime au,
  }) {
    return _dataSource
        .watchScheduleChanges(groupeId: groupeId, du: du, au: au)
        .map((changes) => changes.cast<ScheduleChange>());
  }

  @override
  Stream<List<CourseSession>> watchTeacherSessions(String enseignantUid) {
    return _dataSource
        .watchTeacherSessions(enseignantUid)
        .map((sessions) => sessions.cast<CourseSession>());
  }

  @override
  Future<String> createSession(CourseSession session) {
    return _dataSource.createSession(CourseSessionModel.fromEntity(session));
  }

  @override
  Future<void> updateSession(CourseSession session) {
    return _dataSource.updateSession(CourseSessionModel.fromEntity(session));
  }

  @override
  Future<void> deleteSession(String sessionId) {
    return _dataSource.deleteSession(sessionId);
  }

  @override
  Future<String> createScheduleChange(ScheduleChange change) {
    return _dataSource.createScheduleChange(
      ScheduleChangeModel.fromEntity(change),
    );
  }

  @override
  Future<void> updateScheduleChange(ScheduleChange change) {
    return _dataSource.updateScheduleChange(
      ScheduleChangeModel.fromEntity(change),
    );
  }

  @override
  Future<void> deleteScheduleChange(String changeId) {
    return _dataSource.deleteScheduleChange(changeId);
  }
}
