import '../entities/weekly_timetable.dart';
import 'academic_calendar.dart';

DateTime dateInWeek(DateTime focus, Weekday day) => DateTime(
  focus.year,
  focus.month,
  focus.day - focus.weekday + 1 + day.index,
);

DateTime nextOccurrence(
  ScheduledSession session,
  DateTime focus,
  DateTime now,
) {
  var date = dateInWeek(focus, session.day);
  final current = dateInWeek(now, session.day);
  if (date.isBefore(current)) date = current;
  if (!DateTime(
    date.year,
    date.month,
    date.day,
    session.hours.startHour,
  ).isAfter(now)) {
    date = DateTime(date.year, date.month, date.day + 7);
  }
  return date;
}

// Dated rows replace only the original occurrence, never the weekly template.
List<ScheduledSession> occurrencesOn(
  Iterable<ScheduledSession> schedule,
  DateTime date,
) {
  if (date.weekday > 5) return [];
  final normal = <ScheduledSession>[];
  final dated = <ScheduledSession>[];
  final replaced = <String?>{};
  for (final item in schedule) {
    if (item.day.index + 1 != date.weekday ||
        !AcademicCalendar.semesterIsActive(item.session.semester, date)) {
      continue;
    }
    final d = item.effectiveDate;
    if (d == null) {
      normal.add(item);
    } else if (d.year == date.year &&
        d.month == date.month &&
        d.day == date.day) {
      dated.add(item);
      if (item.temporaryOriginal || item.cancelled) replaced.add(item.id);
    }
  }
  return [...normal.where((s) => !replaced.contains(s.id)), ...dated]
    ..sort((a, b) => a.hours.startHour.compareTo(b.hours.startHour));
}

List<ScheduledSession> calendarSelection(
  DateTime focus,
  bool weekly,
  List<ScheduledSession> Function(DateTime) onDate,
) => weekly
    ? [
        for (final day in Weekday.values.take(5))
          ...onDate(dateInWeek(focus, day)),
      ]
    : onDate(focus);

String datedDayLabel(String label, DateTime focus, Weekday day) {
  final date = dateInWeek(focus, day);
  return '$label ${date.day}/${date.month}';
}
