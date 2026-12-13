enum SessionKind { lecture, tutorial, practical }

enum RoomKind { amphitheater, classroom, lab, tutorialRoom }

enum Weekday { monday, tuesday, wednesday, thursday, friday, saturday }

typedef CampusRoom = ({String code, RoomKind kind});
typedef HourBlock = ({int startHour, int endHour});
typedef TeachingAssignment = ({
  String program,
  int semester,
  String moduleCode,
  String? moduleTitle,
  String teacherId,
  List<SessionKind> sessions,
});

typedef SessionRequest = ({
  List<String> programs,
  int semester,
  String? group,
  String moduleCode,
  String? moduleTitle,
  String? teacherId,
  SessionKind kind,
});

typedef ScheduledSession = ({
  SessionRequest session,
  CampusRoom room,
  Weekday day,
  HourBlock hours,
});

/// A course, TD, or TP always fills one complete two-hour block.
const sessionDurationHours = 2;

const _morningStartHour = 8;
const _afternoonStartHour = 14;
const _secondMorningStartHour = _morningStartHour + sessionDurationHours;
const _secondAfternoonStartHour = _afternoonStartHour + sessionDurationHours;

const List<HourBlock> campusHourBlocks = [
  (startHour: _morningStartHour, endHour: _secondMorningStartHour),
  (
    startHour: _secondMorningStartHour,
    endHour: _secondMorningStartHour + sessionDurationHours,
  ),
  (startHour: _afternoonStartHour, endHour: _secondAfternoonStartHour),
  (
    startHour: _secondAfternoonStartHour,
    endHour: _secondAfternoonStartHour + sessionDurationHours,
  ),
];

bool roomSupportsSession(RoomKind room, SessionKind session) =>
    switch (session) {
      SessionKind.lecture =>
        room == RoomKind.amphitheater || room == RoomKind.classroom,
      SessionKind.tutorial =>
        room == RoomKind.classroom || room == RoomKind.tutorialRoom,
      SessionKind.practical => room == RoomKind.lab,
    };
