import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/domain/usecases/generate_timetable.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const groups = {
    'INFO': ['INFO-G1', 'INFO-G2'],
    'SMA': ['SMA-G1'],
  };
  final assignments = <TeachingAssignment>[
    for (final program in groups.keys)
      (
        program: program,
        semester: 1,
        moduleCode: 'ALG',
        moduleTitle: 'Algèbre',
        teacherId: 'P1',
        sessions: [SessionKind.lecture, SessionKind.tutorial],
      ),
  ];
  const td = (code: 'TD-1', kind: RoomKind.tutorialRoom);
  test('Un cours partagé et un TD par groupe, sans conflit de professeur', () {
    final result = generateTimetable(
      assignments: assignments,
      groupsByProgram: groups,
      rooms: [td, (code: 'A1', kind: RoomKind.amphitheater)],
    )!;
    expect(result.length, 4);
    final lecture = result.singleWhere(
      (s) => s.session.kind == SessionKind.lecture,
    );
    expect(lecture.session.programs, unorderedEquals(groups.keys));
    expect(lecture.session.group, isNull);
    expect(lecture.room.code, 'A1');
    expect(
      result.where((s) => s.room == td).map((s) => s.session.group),
      unorderedEquals(groups.values.expand((g) => g)),
    );
    expect(result.map((s) => (s.day, s.hours)).toSet().length, result.length);
  });
  test('Une salle de TD ne remplace pas un amphithéâtre manquant', () {
    expect(
      generateTimetable(
        assignments: assignments,
        groupsByProgram: groups,
        rooms: [td],
      ),
      isNull,
    );
  });
}
