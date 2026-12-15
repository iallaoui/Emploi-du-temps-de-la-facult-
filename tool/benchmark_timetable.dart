import 'dart:io';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/domain/usecases/generate_periods.dart';

void main() {
  final groups = {
    for (var i = 0; i < 20; i++) 'P$i': ['G1', 'G2'],
  };
  final assignments = <TeachingAssignment>[
    for (final p in groups.keys)
      for (var s = 1; s <= 6; s++)
        for (var m = 0; m < 4; m++)
          (
            program: p,
            semester: s,
            moduleCode: '$p-$s-$m',
            moduleTitle: null,
            teacherId: '$p-${(s + 1) ~/ 2}-$m',
            sessions: [
              SessionKind.lecture,
              m.isEven ? SessionKind.tutorial : SessionKind.practical,
            ],
          ),
  ];
  final rooms = [
    for (final kind in [
      RoomKind.amphitheater,
      RoomKind.tutorialRoom,
      RoomKind.lab,
    ])
      for (var i = 0; i < 24; i++) (code: '$kind-$i', kind: kind),
  ];
  for (var run = 1; run <= 3; run++) {
    final watch = Stopwatch()..start();
    final result = generatePeriods((
      assignments: assignments,
      groups: groups,
      rooms: rooms,
    ));
    watch.stop();
    if (result == null) throw StateError('Planning incomplet');
    for (final period in [result.odd, result.even]) {
      final used = <(Weekday, HourBlock, String)>{};
      if (period.length != 720) throw StateError('Effectif inattendu');
      for (final row in period) {
        final session = row.session;
        if (row.day.index >= 5 ||
            !roomSupportsSession(row.room.kind, session.kind) ||
            session.semester.isOdd != identical(period, result.odd)) {
          throw StateError('Séance incorrecte');
        }
        for (final resource in [
          row.room.code,
          'prof-${session.teacherId}',
          for (final p in session.programs)
            for (final g
                in session.group == null ? groups[p]! : [session.group])
              '$p-${session.semester}-$g',
        ]) {
          if (!used.add((row.day, row.hours, resource))) {
            throw StateError('Conflit $resource');
          }
        }
      }
    }
    stdout.writeln('Essai $run, 1440 séances, ${watch.elapsedMilliseconds} ms');
  }
}
