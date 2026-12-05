import 'package:emploi_du_temps_de_la_faculte/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/usecases/generate_timetable.dart';

List<ScheduledSession>? generateDemoTimetable({
  Iterable<Weekday> days = const [
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.thursday,
    Weekday.friday,
  ],
}) => generateTimetable(
  assignments: MockScolariteDataSource.assignments,
  groupsByProgram: MockScolariteDataSource.groupsByProgram,
  rooms: MockScolariteDataSource.rooms,
  days: days,
);
