import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/presentation/widgets/scheduled_session_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const title = 'Algèbre 1 : arithmétique';
  const card = ScheduledSessionCard(
    scheduled: (
      id: '1',
      teacherName: 'Professeur démo 1',
      session: (
        programs: ['INFO'],
        semester: 1,
        group: 'INFO-G2',
        moduleCode: 'ALG1',
        moduleTitle: title,
        teacherId: '1',
        kind: SessionKind.tutorial,
      ),
      room: (code: 'TD-2', kind: RoomKind.tutorialRoom),
      day: Weekday.friday,
      hours: (startHour: 16, endHour: 18),
      effectiveDate: null,
      cancelled: false,
      temporaryOriginal: false,
    ),
  );
  testWidgets('La séance reste lisible après redimensionnement', (
    tester,
  ) async {
    for (final width in [700.0, 226.0, 320.0, 700.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: card),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('TD-2'), findsOneWidget);
      final time = tester.getRect(find.text('16:00–18:00'));
      final module = tester.getRect(find.text(title));
      if (width < 400) {
        expect(module.top, greaterThan(time.bottom));
        expect(module.height, lessThan(50));
        expect(find.text('Professeur démo 1'), findsOneWidget);
      } else {
        expect(module.right, lessThan(time.left));
      }
    }
  });
}
