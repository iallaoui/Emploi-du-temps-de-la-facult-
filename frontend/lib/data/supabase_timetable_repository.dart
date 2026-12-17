import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/usecases/calendar_occurrences.dart';
import 'supabase_client.dart';
import '../domain/entities/weekly_timetable.dart';

import 'offline_store.dart';

class SupabaseTimetableRepository {
  /// Un seul rechargement pour les lignes publiées ensemble.
  void Function() watch(
    String name,
    void Function() reload, {
    bool requestsOnly = false,
    void Function()? onReconnect,
  }) {
    final channel = supabase.channel(name);
    Timer? timer;
    var closed = false;
    void refresh() {
      if (closed) return;
      timer?.cancel();
      timer = Timer(const Duration(milliseconds: 150), reload);
    }

    for (final table in [
      'timetable_session_changes',
      if (!requestsOnly) 'timetable_sessions',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => refresh(),
      );
    }
    channel.subscribe((status, _) {
      if (!closed && status == RealtimeSubscribeStatus.subscribed) {
        refresh();
        onReconnect?.call();
      }
    });
    return () {
      closed = true;
      timer?.cancel();
      supabase.removeChannel(channel);
    };
  }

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
      final sessions = [
        ...List.filled(module['lectures_per_week'] as int, SessionKind.lecture),
        ...List.filled(
          module['tutorials_per_week'] as int,
          SessionKind.tutorial,
        ),
        ...List.filled(
          module['practicals_per_week'] as int,
          SessionKind.practical,
        ),
      ];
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

  List<Map<String, dynamic>> _sessionPayload(List<ScheduledSession> sessions) =>
      [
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

  bool calendarSaved = false;
  bool fromCache = false;

  Future<List<ScheduledSession>> sessions({
    void Function(List<ScheduledSession>)? onCached,
  }) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Session expirée');
    return loadCalendar(
      OfflineStore.instance,
      uid,
      () async {
        final results = await Future.wait<List<Map<String, dynamic>>>([
          supabase
              .from('timetable_sessions')
              .select(
                'id, program_codes, semester_number, group_code, module_code, module_title, professor_code, room_code, kind, weekday, starts_at, ends_at, rooms(code, kind), demo_professors(name)',
              )
              .not('semester_number', 'is', null)
              .eq('status', 'scheduled'),
          supabase
              .from('timetable_session_changes')
              .select(
                'timetable_session_id, original_date, affected_date, room_code, starts_at, ends_at, cancelled',
              )
              .eq('scope', 'weekly')
              .eq('status', 'approved')
              .order('created_at')
              .order('id'),
        ], eagerError: true).timeout(const Duration(seconds: 12));
        if (supabase.auth.currentUser?.id != uid) {
          throw const AuthException('Session terminée');
        }
        return (results.first, results.last);
      },
      onCached: onCached == null
          ? null
          : (sessions) {
              if (supabase.auth.currentUser?.id == uid) onCached(sessions);
            },
    );
  }

  Future<List<ScheduledSession>> loadCalendar(
    OfflineStore store,
    String uid,
    Future<(List<Map<String, dynamic>>, List<Map<String, dynamic>>)> Function()
    fetch, {
    void Function(List<ScheduledSession>)? onCached,
  }) async {
    calendarSaved = false;
    fromCache = false;
    final key = 'calendar_v2_$uid';
    final cached = await store.tryLoad(key);
    List<ScheduledSession>? previous;
    if (cached != null) {
      try {
        // Les anciennes préférences séparaient les séances et les changements.
        final entries = cached
            .expand((row) => row is List ? row : [row])
            .cast<Map<String, dynamic>>();
        previous = calendarRows(
          entries.where((r) => r.containsKey('id')).toList(),
          entries.where((r) => r.containsKey('timetable_session_id')).toList(),
        );
      } catch (_) {
        // Un ancien cache illisible sera remplacé après la prochaine réponse.
      }
    }
    if (previous != null && onCached != null) {
      fromCache = true;
      onCached(previous);
    }
    late final (List<Map<String, dynamic>>, List<Map<String, dynamic>>) result;
    try {
      result = await fetch();
    } catch (error) {
      if (!isConnectionError(error) || previous == null) rethrow;
      fromCache = true;
      return previous;
    }
    final (rows, changes) = result;
    final sessions = calendarRows(rows, changes);
    calendarSaved = await store.trySave(key, [...rows, ...changes]);
    fromCache = false;
    return sessions;
  }

  Future<void> requestSessionChange({
    required ScheduledSession session,
    required String scope,
    required DateTime originalDate,
    required Weekday day,
    required HourBlock hours,
    required String roomCode,
    bool cancelled = false,
    String reason = '',
  }) async {
    final id = session.id;
    if (id == null) throw StateError('La séance ne possède pas d’identifiant.');
    await supabase.from('timetable_session_changes').insert({
      'timetable_session_id': id,
      'scope': scope,
      'weekday': day.index + 1,
      'original_date': scope == 'weekly'
          ? originalDate.toIso8601String().substring(0, 10)
          : null,
      'affected_date': scope == 'weekly'
          ? dateInWeek(originalDate, day).toIso8601String().substring(0, 10)
          : null,
      'room_code': roomCode,
      'cancelled': cancelled,
      'starts_at': _timeValue(hours.startHour),
      'ends_at': _timeValue(hours.endHour),
      'reason': reason,
    });
  }

  Future<Map<HourBlock, Set<String>>> changeAvailability({
    required String sessionId,
    required Weekday day,
    required DateTime? originalDate,
  }) async {
    final rows = await supabase.rpc(
      'available_change_slots',
      params: {
        'p_session': sessionId,
        'p_weekday': day.index + 1,
        'p_original': originalDate?.toIso8601String().substring(0, 10),
      },
    );
    final slots = <HourBlock, Set<String>>{};
    for (final row in rows) {
      final hours = (
        startHour: _hour(row['starts_at']),
        endHour: _hour(row['ends_at']),
      );
      (slots[hours] ??= {}).add(row['room_code'] as String);
    }
    return {
      for (final hours in campusHourBlocks)
        if (slots.containsKey(hours)) hours: slots[hours]!,
    };
  }

  Future<List<Map<String, dynamic>>> pendingChanges() async {
    final rows = await supabase
        .from('timetable_session_changes')
        .select(
          'id, timetable_session_id, scope, weekday, room_code, starts_at, ends_at, reason, created_at, status, timetable_sessions(module_code, module_title, professor_code, group_code, program_codes, semester_number, weekday)',
        )
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<List<Map<String, dynamic>>> myChangeRequests() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return const [];
    final rows = await supabase
        .from('timetable_session_changes')
        .select('id, scope, room_code, status, created_at')
        .eq('created_by', userId)
        .order('created_at', ascending: false);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<void> reviewChange(String changeId, bool approve) async {
    await supabase.rpc(
      'review_timetable_change',
      params: {'p_change_id': changeId, 'p_approve': approve},
    );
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
      effectiveDate: null,
      cancelled: false,
      teacherName: (row['demo_professors'] as Map?)?['name'] as String?,
      temporaryOriginal: false,
    );
  }

  // Permanent approvals already update timetable_sessions in place.
  List<ScheduledSession> calendarRows(
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> changes,
  ) {
    final sessions = [for (final row in rows) _mapSession(row)];
    final byId = {for (final s in sessions) s.id: s};
    final latest = {
      for (final row in changes)
        (row['timetable_session_id'], row['original_date']): row,
    };
    for (final change in latest.values) {
      final base = byId[change['timetable_session_id']];
      if (base == null) continue;
      final original = DateTime.parse(change['original_date'] as String);
      final cancelled = change['cancelled'] == true;
      sessions.add((
        id: base.id,
        teacherName: base.teacherName,
        session: base.session,
        room: base.room,
        day: Weekday.values[original.weekday - 1],
        hours: base.hours,
        effectiveDate: original,
        cancelled: cancelled,
        temporaryOriginal: !cancelled,
      ));
      if (cancelled) continue;
      final target = DateTime.parse(change['affected_date'] as String);
      sessions.add((
        id: base.id,
        teacherName: base.teacherName,
        session: base.session,
        room: (
          code: change['room_code'] as String? ?? base.room.code,
          kind: base.room.kind,
        ),
        day: Weekday.values[target.weekday - 1],
        hours: (
          startHour: change['starts_at'] == null
              ? base.hours.startHour
              : _hour(change['starts_at']),
          endHour: change['ends_at'] == null
              ? base.hours.endHour
              : _hour(change['ends_at']),
        ),
        effectiveDate: target,
        cancelled: false,
        temporaryOriginal: false,
      ));
    }
    return sessions;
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
