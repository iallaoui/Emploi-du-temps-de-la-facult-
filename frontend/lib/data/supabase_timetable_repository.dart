import 'supabase_client.dart';
import '../domain/entities/weekly_timetable.dart';

class SupabaseTimetableRepository {
  Future<String> createTimetable(
    String name,
    List<ScheduledSession> sessions,
  ) async {
    final payload = [
      for (final scheduled in sessions)
        {
          'program_codes': scheduled.session.programs,
          'semester_number': scheduled.session.semester,
          'group_code': scheduled.session.group,
          'module_code': scheduled.session.moduleCode,
          'professor_code': scheduled.session.teacherId,
          'room_code': scheduled.room.code,
          'kind': _kindValue(scheduled.session.kind),
          'weekday': scheduled.day.index + 1,
          'starts_at': _timeValue(scheduled.hours.startHour),
          'ends_at': _timeValue(scheduled.hours.endHour),
        },
    ];
    final id = await supabase.rpc(
      'create_timetable',
      params: {'p_name': name, 'p_sessions': payload},
    );
    return id as String;
  }

  Future<List<ScheduledSession>> sessions() async {
    final rows = await supabase
        .from('timetable_sessions')
        .select(
          'id, program_codes, group_code, module_code, professor_code, room_code, kind, weekday, starts_at, ends_at, rooms(code, kind)',
        );

    return [for (final row in rows) _mapSession(row)];
  }

  ScheduledSession _mapSession(Map<String, dynamic> row) {
    final room = (row['rooms'] as Map<String, dynamic>?) ?? const {};
    final start = _hour(row['starts_at'] as String);
    final end = _hour(row['ends_at'] as String);
    return (
      session: (
        programs: [
          for (final code in (row['program_codes'] as List)) code as String,
        ],
        semester: row['semester_number'] as int,
        group: row['group_code'] as String?,
        moduleCode: row['module_code'] as String,
        teacherId: row['professor_code'] as String?,
        kind: _kind(row['kind'] as String),
      ),
      room: (
        code: row['room_code'] as String,
        kind: _roomKind(room['kind'] as String? ?? 'classroom'),
      ),
      day: Weekday.values[(row['weekday'] as int) - 1],
      hours: (startHour: start, endHour: end),
    );
  }

  int _hour(String value) => int.parse(value.substring(0, 2));

  String _timeValue(int hour) => '${hour.toString().padLeft(2, '0')}:00:00';

  String _kindValue(SessionKind value) => switch (value) {
    SessionKind.lecture => 'lecture',
    SessionKind.tutorial => 'tutorial',
    SessionKind.practical => 'practical',
  };

  SessionKind _kind(String value) => switch (value) {
    'lecture' => SessionKind.lecture,
    'tutorial' => SessionKind.tutorial,
    'practical' => SessionKind.practical,
    _ => throw FormatException('Type de séance inconnu: $value'),
  };

  RoomKind _roomKind(String value) => switch (value) {
    'amphitheater' => RoomKind.amphitheater,
    'lab' => RoomKind.lab,
    'tutorialRoom' => RoomKind.tutorialRoom,
    _ => RoomKind.classroom,
  };
}
