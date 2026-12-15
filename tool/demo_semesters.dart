import 'dart:convert';
import 'dart:io';

import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/domain/usecases/generate_timetable.dart';

const _modulesPerProfessor = 2;
const _days = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'];

typedef _Module = ({
  String cohort,
  int semester,
  String key,
  String title,
  List<SessionKind> sessions,
});

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage : dart tool/demo_semesters.dart catalogue.json planning.md',
    );
    exitCode = 64;
    return;
  }

  final catalog =
      jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final programs = <String, String>{
    for (final row in catalog['programs'] as List) row['code']: row['name'],
  };
  final professors = <String, String>{
    for (final row in catalog['professors'] as List) row['code']: row['name'],
  };
  final professorIds = professors.keys.toList();
  final modules = <_Module>[
    for (final row in catalog['modules'] as List)
      (
        cohort: '${row['program_code']}-S${row['semester_number']}',
        semester: row['semester_number'],
        key: 'S${row['semester_number']}:${row['module_code']}',
        title: row['title'],
        sessions: [
          ...List.filled(row['lectures_per_week'], SessionKind.lecture),
          ...List.filled(row['tutorials_per_week'], SessionKind.tutorial),
          ...List.filled(row['practicals_per_week'], SessionKind.practical),
        ],
      ),
  ];
  final rooms = <CampusRoom>[
    for (final row in catalog['rooms'] as List)
      (code: row['code'], kind: RoomKind.values.byName(row['kind'])),
  ];
  final titles = {for (final module in modules) module.key: module.title};
  final document = StringBuffer('# Emplois du temps des six semestres\n\n')
    ..writeln(
      'Démonstration avec ${professorIds.length} professeurs fictifs. '
      'Les intervenants des TD et TP restent à affecter.\n',
    );
  final sessionCounts = <String>[];

  for (final (label, semesters) in const [
    ('Automne', [1, 3, 5]),
    ('Printemps', [2, 4, 6]),
  ]) {
    final current = modules.where((m) => semesters.contains(m.semester));
    final lectureKeys = current
        .where((module) => module.sessions.contains(SessionKind.lecture))
        .map((module) => module.key)
        .toSet()
        .toList();

    if (lectureKeys.length > professorIds.length * _modulesPerProfessor) {
      stderr.writeln(
        '$label : ${lectureKeys.length} modules avec cours pour ${professorIds.length} professeurs.',
      );
      exitCode = 1;
      return;
    }

    final teachers = {
      for (final (index, key) in lectureKeys.indexed)
        key: professorIds[index % professorIds.length],
    };
    final cohorts = {
      for (final semester in semesters)
        for (final program in programs.keys)
          '$program-S$semester': [
            '$program-S$semester-G1',
            '$program-S$semester-G2',
          ],
    };
    final schedule = generateTimetable(
      assignments: [
        for (final module in current)
          (
            program: module.cohort,
            semester: module.semester,
            moduleTitle: module.title,
            moduleCode: module.key,
            teacherId: teachers[module.key] ?? '',
            sessions: module.sessions,
          ),
      ],
      groupsByProgram: cohorts,
      rooms: rooms,
      assignModuleTeacherToGroupSessions: false,
    );
    if (schedule == null) {
      stderr.writeln('$label : impossible de placer toutes les séances.');
      exitCode = 1;
      return;
    }

    sessionCounts.add('$label : ${schedule.length} séances');
    document.writeln('## $label\n');
    for (final semester in semesters) {
      for (final MapEntry(key: program, value: name) in programs.entries) {
        final cohort = '$program-S$semester';
        document
          ..writeln('### $name · S$semester\n')
          ..writeln(
            '| Jour | Horaire | Type | Public | Module | Salle | Professeur |',
          )
          ..writeln('| --- | --- | --- | --- | --- | --- | --- |');

        for (final entry in schedule.where(
          (entry) => entry.session.programs.contains(cohort),
        )) {
          final session = entry.session;
          final kind = switch (session.kind) {
            SessionKind.lecture => 'Cours',
            SessionKind.tutorial => 'TD',
            SessionKind.practical => 'TP',
          };
          final audience = session.group ?? session.programs.join(' + ');
          document.writeln(
            '| ${_days[entry.day.index]} | ${entry.hours.startHour}h–${entry.hours.endHour}h '
            '| $kind | $audience | ${titles[session.moduleCode]} | ${entry.room.code} '
            '| ${professors[session.teacherId] ?? ''} |',
          );
        }
        document.writeln();
      }
    }
    document
      ..writeln('### Répartition des cours · $label\n')
      ..writeln('| Professeur | Modules |')
      ..writeln('| --- | --- |');
    for (final MapEntry(key: id, value: name) in professors.entries) {
      final courses = teachers.entries
          .where((entry) => entry.value == id)
          .map(
            (entry) => '${titles[entry.key]} (${entry.key.split(':').first})',
          );
      document.writeln('| $name | ${courses.join(' · ')} |');
    }
    document.writeln();
  }

  File(args[1]).writeAsStringSync('${document.toString().trimRight()}\n');
  stdout.writeln('${sessionCounts.join(' · ')}. Planning exporté dans ${args[1]}.');
}
