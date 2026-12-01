import 'dart:io';

import '../lib/data/datasources/mock_scolarite_data_source.dart';
import '../lib/domain/entities/weekly_timetable.dart'
    show ScheduledSession, Weekday;
import '../lib/domain/usecases/generate_timetable.dart';

const _days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];

void main(List<String> args) {
  if (args.isNotEmpty && (args.length != 2 || args.first != '--output')) {
    stderr.writeln(
      'Usage : dart tool/demo_timetable.dart [--output fichier.md]',
    );
    exitCode = 64;
    return;
  }

  final schedule = generateTimetable(
    assignments: MockScolariteDataSource.assignments,
    groupsByProgram: MockScolariteDataSource.groupsByProgram,
    rooms: MockScolariteDataSource.rooms,
  );
  if (schedule == null) {
    stderr.writeln('Impossible de placer toutes les séances.');
    exitCode = 1;
    return;
  }

  if (args.isNotEmpty) {
    final output = File(args.last);
    try {
      output.writeAsStringSync(_formatByProgram(schedule));
      print('${schedule.length} séances exportées dans ${output.path}');
    } on FileSystemException catch (error) {
      stderr.writeln(
        'Échec de l’export dans ${output.path} : ${error.message}',
      );
      exitCode = 1;
    }
    return;
  }

  print('${schedule.length} séances planifiées');
  Weekday? previousDay;
  for (final entry in schedule) {
    if (entry.day != previousDay) {
      print('\n${_days[entry.day.index]}');
      previousDay = entry.day;
    }

    final session = entry.session;
    print(
      '  ${_hours(entry)} | ${session.group ?? session.programs.join(' + ')} | '
      '${_kind(session.kind)} ${_title(session.moduleCode)} | '
      '${session.teacherId} | ${entry.room.code}',
    );
  }
}

String _formatByProgram(List<ScheduledSession> schedule) {
  final output = StringBuffer('# Emplois du temps de démonstration\n\n');
  final scolarite = MockScolariteDataSource();

  for (final program in MockScolariteDataSource.programs) {
    final sessions = schedule.where(
      (entry) => entry.session.programs.contains(program.code),
    );
    output
      ..writeln('## ${program.name} (${program.code})')
      ..writeln()
      ..writeln('${sessions.length} séances affichées, tous groupes confondus.')
      ..writeln()
      ..writeln(
        '| Jour | Horaire | Public | Type | Module | Professeur | Salle |',
      )
      ..writeln('| --- | --- | --- | --- | --- | --- | --- |');

    for (final entry in sessions) {
      final session = entry.session;
      final teacher = session.teacherId == null
          ? ''
          : scolarite.profileFor(session.teacherId!)!.name;
      final audience = session.group ?? session.programs.join(' + ');
      output.writeln(
        '| ${_days[entry.day.index]} | ${_hours(entry)} | $audience | ${_kind(session.kind)} | '
        '${_title(session.moduleCode)} | $teacher | ${entry.room.code} |',
      );
    }
    output.writeln();
  }

  return '${output.toString().trimRight()}\n';
}

String _hours(ScheduledSession entry) =>
    '${entry.hours.startHour}h–${entry.hours.endHour}h';

String _title(String code) => MockScolariteDataSource.catalog[code]!.title;

String _kind(SessionKind kind) => switch (kind) {
  SessionKind.lecture => 'Cours',
  SessionKind.tutorial => 'TD',
  SessionKind.practical => 'TP',
};
