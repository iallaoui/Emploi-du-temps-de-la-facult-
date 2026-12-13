import 'supabase_client.dart';
import '../domain/entities/weekly_timetable.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SupabaseTimetableRepository {
  Future<
    ({
      List<TeachingAssignment> assignments,
      Map<String, List<String>> groupsByProgram,
      List<CampusRoom> rooms,
    })
  >
  generatorData() async {
    final assignmentRows = await supabase
        .from('module_teaching_assignments')
        .select(
          'program_code, semester_number, module_code, professor_code, semester_modules!inner(title, lectures_per_week, tutorials_per_week, practicals_per_week)',
        );
    final studentRows = await supabase
        .from('demo_students')
        .select('program_code, group_code');
    final roomRows = await supabase.from('rooms').select('code, kind');

    final groups = <String, Set<String>>{};
    for (final row in studentRows) {
      (groups[row['program_code'] as String] ??= <String>{}).add(
        row['group_code'] as String,
      );
    }
    final assignments = <TeachingAssignment>[];
    for (final row in assignmentRows) {
      final module = row['semester_modules'] as Map<String, dynamic>;
      final sessions = <SessionKind>[];
      for (var i = 0; i < (module['lectures_per_week'] as num).toInt(); i++) {
        sessions.add(SessionKind.lecture);
      }
      for (var i = 0; i < (module['tutorials_per_week'] as num).toInt(); i++) {
        sessions.add(SessionKind.tutorial);
      }
      for (var i = 0; i < (module['practicals_per_week'] as num).toInt(); i++) {
        sessions.add(SessionKind.practical);
      }
      assignments.add((
        program: row['program_code'] as String,
        semester: (row['semester_number'] as num).toInt(),
        moduleCode: row['module_code'] as String,
        moduleTitle: module['title'] as String,
        teacherId: row['professor_code'] as String,
        sessions: sessions,
      ));
    }
    return (
      assignments: assignments,
      groupsByProgram: {
        for (final entry in groups.entries) entry.key: entry.value.toList(),
      },
      rooms: [
        for (final row in roomRows)
          (code: row['code'] as String, kind: _roomKind(row['kind'] as String)),
      ],
    );
  }

  Future<String> createTimetable(
    String name,
    List<ScheduledSession> sessions,
  ) async {
    final payload = _sessionPayload(sessions);
    final id = await supabase.rpc(
      'create_timetable',
      params: {'p_name': name, 'p_sessions': payload},
    );
    return id as String;
  }

  Future<void> replaceGeneratedPlannings({
    required String oddName,
    required List<ScheduledSession> oddSessions,
    required String evenName,
    required List<ScheduledSession> evenSessions,
  }) async {
    await supabase.rpc(
      'replace_generated_plannings',
      params: {
        'p_odd_name': oddName,
        'p_odd_sessions': _sessionPayload(oddSessions),
        'p_even_name': evenName,
        'p_even_sessions': _sessionPayload(evenSessions),
      },
    );
  }

  List<Map<String, dynamic>> _sessionPayload(
    List<ScheduledSession> sessions,
  ) => [
    for (final scheduled in sessions)
      {
        'program_codes': scheduled.session.programs,
        'semester_number': scheduled.session.semester,
        'group_code': scheduled.session.group,
        'module_code': scheduled.session.moduleCode,
        'module_title': scheduled.session.moduleTitle,
        'professor_code': scheduled.session.teacherId,
        'room_code': scheduled.room.code,
        'kind': _kindValue(scheduled.session.kind),
        'weekday': scheduled.day.index + 1,
        'starts_at': _timeValue(scheduled.hours.startHour),
        'ends_at': _timeValue(scheduled.hours.endHour),
      },
  ];

  Future<List<ScheduledSession>> sessions() async {
    try {
      final rows = await supabase
          .from('timetable_sessions')
          .select(
            'id, program_codes, semester_number, group_code, module_code, module_title, professor_code, room_code, kind, weekday, starts_at, ends_at, rooms(code, kind)',
          )
          .not('semester_number', 'is', null);
      final result = [for (final row in rows) _mapSession(row)];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_timetable_sessions', jsonEncode(rows));
      return result;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_timetable_sessions');
      if (cached == null) rethrow;
      final rows = (jsonDecode(cached) as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      return [for (final row in rows) _mapSession(row)];
    }
  }

  Future<void> requestSessionChange({
    required ScheduledSession session,
    required String scope,
    required Weekday day,
    required HourBlock hours,
    required String roomCode,
    String reason = '',
  }) async {
    final id = session.id;
    if (id == null) throw StateError('La séance ne possède pas d’identifiant.');
    await supabase.from('timetable_session_changes').insert({
      'timetable_session_id': id,
      'scope': scope,
      'weekday': day.index + 1,
      'affected_date': scope == 'weekly'
          ? _nextDateForWeekday(day).toIso8601String().substring(0, 10)
          : null,
      'room_code': roomCode,
      'starts_at': _timeValue(hours.startHour),
      'ends_at': _timeValue(hours.endHour),
      'reason': reason,
    });
  }

  Future<List<Map<String, dynamic>>> pendingChanges() async {
    final rows = await supabase
        .from('timetable_session_changes')
        .select('id, timetable_session_id, scope, room_code, starts_at, ends_at, reason, created_at, status, timetable_sessions(module_code, module_title, professor_code, group_code, program_codes, semester_number, weekday)')
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<void> reviewChange(String changeId, bool approve) async {
    await supabase.rpc('review_timetable_change', params: {
      'p_change_id': changeId,
      'p_approve': approve,
    });
  }

  Future<List<Map<String, dynamic>>> notifications() async {
    try {
      final rows = await supabase.from('timetable_notifications').select(
        'id, scope, title, message, created_at',
      ).order('created_at', ascending: false);
      final result = [for (final row in rows) Map<String, dynamic>.from(row)];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_timetable_notifications', jsonEncode(result));
      return result;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('cached_timetable_notifications');
      if (raw == null) rethrow;
      return [for (final row in (jsonDecode(raw) as List)) Map<String, dynamic>.from(row)];
    }
  }

  DateTime _nextDateForWeekday(Weekday weekday) {
    final now = DateTime.now();
    final delta = (weekday.index + 1 - now.weekday) % 7;
    return DateTime(now.year, now.month, now.day + delta);
  }

  ScheduledSession _mapSession(Map<String, dynamic> row) {
    final room = (row['rooms'] as Map<String, dynamic>?) ?? const {};
    final start = _hour(row['starts_at'] as String);
    final end = _hour(row['ends_at'] as String);
    return (
      id: row['id'] as String?,
      session: (
        programs: [
          for (final code in (row['program_codes'] as List)) code as String,
        ],
        semester: row['semester_number'] as int,
        group: row['group_code'] as String?,
        moduleCode: row['module_code'] as String,
        moduleTitle: row['module_title'] as String?,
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
