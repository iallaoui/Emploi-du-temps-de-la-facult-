import '../entities/weekly_timetable.dart';

/// Assigns one two-hour slot and a compatible room to every weekly session.
/// Returns null if a complete schedule is impossible with the given inputs.
List<ScheduledSession>? generateTimetable({
  required Iterable<TeachingAssignment> assignments,
  required Map<String, List<String>> groupsByProgram,
  required Iterable<CampusRoom> rooms,
  bool assignModuleTeacherToGroupSessions = true,
  Iterable<Weekday> days = const [
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.thursday,
    Weekday.friday,
  ],
}) {
  final roomList = rooms.toList();
  if (roomList.map((room) => room.code).toSet().length != roomList.length) {
    throw ArgumentError('Each room must have a unique code.');
  }

  final week = days.toSet();
  // Interleave morning and afternoon blocks so the generated planning does
  // not pack professors into mornings only.
  final balancedBlocks = [
    campusHourBlocks[0],
    campusHourBlocks[2],
    campusHourBlocks[1],
    campusHourBlocks[3],
  ];
  final slots = [
    for (final block in balancedBlocks)
      for (final day in week) _Slot(day, block),
  ];
  final roomsByKind = {
    for (final kind in SessionKind.values)
      kind: roomList
          .where((room) => roomSupportsSession(room.kind, kind))
          .toList(),
  };

  final sharedLectures = <(String, int, String, String?, int), Set<String>>{};
  final requests = <SessionRequest>[];
  for (final assignment in assignments) {
    final groups = groupsByProgram[assignment.program];
    if (groups == null || groups.isEmpty) {
      throw ArgumentError('Missing groups for ${assignment.program}.');
    }
    var lectureNumber = 0;
    for (final kind in assignment.sessions) {
      if (kind == SessionKind.lecture) {
        final key = (
          assignment.moduleCode,
          assignment.semester,
          assignment.teacherId,
          assignment.moduleTitle,
          lectureNumber++,
        );
        (sharedLectures[key] ??= {}).add(assignment.program);
      } else {
        for (final group in groups.toSet()) {
          requests.add((
            programs: List.unmodifiable([assignment.program]),
            semester: assignment.semester,
            group: group,
            moduleCode: assignment.moduleCode,
            moduleTitle: assignment.moduleTitle,
            teacherId: assignModuleTeacherToGroupSessions
                ? assignment.teacherId
                : null,
            kind: kind,
          ));
        }
      }
    }
  }
  for (final MapEntry(
        key: (module, semester, teacher, title, _),
        value: programs,
      )
      in sharedLectures.entries) {
    requests.add((
      programs: List.unmodifiable(programs),
      semester: semester,
      group: null,
      moduleCode: module,
      moduleTitle: title,
      teacherId: teacher,
      kind: SessionKind.lecture,
    ));
  }

  Iterable<(String, int, String)> audienceFor(SessionRequest request) sync* {
    for (final program in request.programs) {
      for (final group
          in request.group == null
              ? groupsByProgram[program]!.toSet()
              : [request.group!]) {
        yield (program, request.semester, group);
      }
    }
  }

  final groupLoad = <(String, int, String), int>{};
  final teacherLoad = <String, int>{};
  final kindLoad = <SessionKind, int>{};
  for (final request in requests) {
    for (final group in audienceFor(request)) {
      groupLoad.update(group, (count) => count + 1, ifAbsent: () => 1);
    }
    if (request.teacherId case final teacher?) {
      teacherLoad.update(teacher, (count) => count + 1, ifAbsent: () => 1);
    }
    kindLoad.update(request.kind, (count) => count + 1, ifAbsent: () => 1);
  }
  if (requests.length > slots.length * roomList.length ||
      groupLoad.values.any((load) => load > slots.length) ||
      teacherLoad.values.any((load) => load > slots.length) ||
      kindLoad.entries.any(
        (entry) => entry.value > slots.length * roomsByKind[entry.key]!.length,
      )) {
    return null;
  }

  requests.sort(
    (a, b) =>
        roomsByKind[a.kind]!.length.compareTo(roomsByKind[b.kind]!.length),
  );
  final schedule = <ScheduledSession>[];

  bool placeSession(int index) {
    if (index == requests.length) return true;
    final request = requests[index];
    final audience = audienceFor(request).toList();
    final teacher = request.teacherId;

    for (final slot in slots) {
      if (audience.any(slot.groups.contains) ||
          (teacher != null && slot.teachers.contains(teacher))) {
        continue;
      }

      final triedRoomKinds = <RoomKind>{};
      for (final room in roomsByKind[request.kind]!) {
        // Free rooms of the same kind are interchangeable within this slot.
        if (slot.rooms.contains(room.code) || !triedRoomKinds.add(room.kind)) {
          continue;
        }

        slot.groups.addAll(audience);
        if (teacher != null) slot.teachers.add(teacher);
        slot.rooms.add(room.code);
        schedule.add((
          id: null,
          session: request,
          room: room,
          day: slot.day,
          hours: slot.hours,
        ));

        if (placeSession(index + 1)) return true;

        schedule.removeLast();
        slot.rooms.remove(room.code);
        if (teacher != null) slot.teachers.remove(teacher);
        slot.groups.removeAll(audience);
      }
    }
    return false;
  }

  if (!placeSession(0)) return null;

  schedule.sort((a, b) {
    final dayOrder = a.day.index.compareTo(b.day.index);
    if (dayOrder != 0) return dayOrder;
    final timeOrder = a.hours.startHour.compareTo(b.hours.startHour);
    return timeOrder != 0 ? timeOrder : a.room.code.compareTo(b.room.code);
  });
  return List.unmodifiable(schedule);
}

class _Slot {
  _Slot(this.day, this.hours);

  final Weekday day;
  final HourBlock hours;
  final groups = <(String, int, String)>{};
  final teachers = <String>{};
  final rooms = <String>{};
}
