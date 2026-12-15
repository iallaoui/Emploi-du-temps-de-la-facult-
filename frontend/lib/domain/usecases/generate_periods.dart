import '../entities/weekly_timetable.dart';
import 'generate_timetable.dart';

({List<ScheduledSession> odd, List<ScheduledSession> even})? generatePeriods(
  ({
    List<TeachingAssignment> assignments,
    Map<String, List<String>> groups,
    List<CampusRoom> rooms,
  })
  input,
) {
  List<ScheduledSession>? generate(bool odd) => generateTimetable(
    assignments: input.assignments
        .where((a) => a.semester.isOdd == odd)
        .toList(),
    groupsByProgram: input.groups,
    rooms: input.rooms,
  );
  final odd = generate(true);
  if (odd == null || odd.isEmpty) return null;
  final even = generate(false);
  if (even == null || even.isEmpty) return null;
  return (odd: odd, even: even);
}
