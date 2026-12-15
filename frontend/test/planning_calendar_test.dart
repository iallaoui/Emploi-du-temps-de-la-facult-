import 'package:emploi_du_temps_frontend/domain/usecases/academic_calendar.dart';
import 'package:emploi_du_temps_frontend/presentation/widgets/planning_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  testWidgets('Le calendrier garde la date après passage du mobile au bureau', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 640));
    final year = AcademicCalendar.schoolYearStart(DateTime.now()).year;
    var day = DateTime(year, 10, 14);
    var weekly = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: StatefulBuilder(
              builder: (context, setState) => PlanningPanel(
                title: 'Mon planning',
                group: 'INFO-G1',
                day: day,
                weekly: weekly,
                sessions: (_) => [],
                onChanged: (date, mode) => setState(() {
                  day = date;
                  weekly = mode;
                }),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    expect(day.day, 15);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semaine'));
    await tester.pumpAndSettle();
    expect(weekly, isTrue);
    expect(day.day, 15);
    expect(tester.takeException(), isNull);
  });
}
