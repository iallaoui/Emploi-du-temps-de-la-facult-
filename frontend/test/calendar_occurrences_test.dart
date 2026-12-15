import 'package:emploi_du_temps_frontend/domain/usecases/academic_calendar.dart';
import 'package:emploi_du_temps_frontend/domain/usecases/calendar_occurrences.dart';
import 'package:emploi_du_temps_frontend/data/supabase_timetable_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Chaque année garde ses deux semestres et ses mois sans cours', () {
    for (var year = 1; year <= 3; year++) {
      for (var month = 1; month <= 12; month++) {
        final date = DateTime(2026, month, 15);
        final semester = AcademicCalendar.semesterForYear(year, date);
        if ([1, 7, 8].contains(month)) {
          expect(semester, isNull);
        } else {
          expect(semester, month >= 9 ? 2 * year - 1 : 2 * year);
          expect(AcademicCalendar.studyYear(semester!), year);
        }
      }
    }
  });
  final repo = SupabaseTimetableRepository();
  final base = <String, dynamic>{
    'id': 'a',
    'program_codes': ['INFO'],
    'semester_number': 1,
    'module_code': 'ALG',
    'kind': 'tutorial',
    'weekday': 2,
    'starts_at': '08:00',
    'ends_at': '10:00',
    'room_code': 'TD-1',
  };
  final change = <String, dynamic>{
    'timetable_session_id': 'a',
    'original_date': '2026-12-15',
    'affected_date': '2026-12-18',
    'room_code': 'TD-3',
  };
  final rows = repo.calendarRows([base], [change]);
  DateTime dec(int day) => DateTime(2026, 12, day);
  test('Seule la semaine du déplacement affiche les deux cartes', () {
    for (final day in [1, 8, 22, 29]) {
      expect(occurrencesOn(rows, dec(day)).single.effectiveDate, isNull);
      expect(occurrencesOn(rows, dec(day + 3)), isEmpty);
    }
    final week = calendarSelection(
      dec(17),
      true,
      (date) => occurrencesOn(rows, date),
    );
    expect(week.length, 2);
    expect(week.first.temporaryOriginal, isTrue);
    expect(week.last.room.code, 'TD-3');
    expect(
      calendarSelection(
        dec(18),
        false,
        (date) => occurrencesOn(rows, date),
      ).single.effectiveDate,
      dec(18),
    );
    expect(occurrencesOn(rows, DateTime(2027, 3, 2)), isEmpty);
  });
  test('Une annulation remplace le déplacement pour une occurrence', () {
    final cancelled = repo.calendarRows(
      [base],
      [
        change,
        {...change, 'cancelled': true},
      ],
    );
    expect(occurrencesOn(cancelled, dec(15)).single.cancelled, isTrue);
    expect(occurrencesOn(cancelled, dec(18)), isEmpty);
    expect(occurrencesOn(cancelled, dec(22)).single.cancelled, isFalse);
  });
  test('Après le début de la séance, viser la semaine suivante', () {
    expect(
      nextOccurrence(rows.first, dec(15), DateTime(2026, 12, 15, 7)),
      dec(15),
    );
    expect(
      nextOccurrence(rows.first, dec(15), DateTime(2026, 12, 15, 9)),
      dec(22),
    );
  });
}
