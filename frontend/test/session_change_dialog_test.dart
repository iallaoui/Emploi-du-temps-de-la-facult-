import 'dart:async';
import 'package:emploi_du_temps_frontend/data/supabase_timetable_repository.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/presentation/widgets/session_change_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Repository extends SupabaseTimetableRepository {
  final permanent = Completer<Map<HourBlock, Set<String>>>();
  bool cancelledWeekly = false;

  @override
  Future<Map<HourBlock, Set<String>>> changeAvailability({
    required String sessionId,
    required Weekday day,
    required DateTime? originalDate,
  }) async {
    if (originalDate == null) return permanent.future;
    return {
      campusHourBlocks.first: {'TD-2'},
    };
  }

  @override
  Future<void> requestSessionChange({
    required ScheduledSession session,
    required String scope,
    required DateTime originalDate,
    required Weekday day,
    required HourBlock hours,
    required String roomCode,
    bool cancelled = false,
    String reason = '',
  }) async {
    cancelledWeekly =
        cancelled && scope == 'weekly' && roomCode == session.room.code;
  }
}

void main() {
  testWidgets(
    'Un créneau temporaire ne reste pas disponible en mode définitif',
    (tester) async {
      final repo = _Repository();
      final session = repo.calendarRows([
        {
          'id': 'a',
          'program_codes': ['INFO'],
          'semester_number': 1,
          'module_code': 'ALG',
          'kind': 'tutorial',
          'weekday': 2,
          'starts_at': '08:00',
          'ends_at': '10:00',
          'room_code': 'TD-1',
        },
      ], []).single;
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('Agenda'))),
      );
      final result = showSessionChangeDialog(
        tester.element(find.text('Agenda')),
        session,
        DateTime.now(),
        repo,
        () async {},
      );
      await tester.pumpAndSettle();
      expect(find.text('TD-2'), findsOneWidget);
      await tester.tap(find.text('Définitif'));
      await tester.pump();
      expect(find.text('TD-2'), findsNothing);
      repo.permanent.complete({});
      await tester.pumpAndSettle();
      expect(find.textContaining('Aucun créneau'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.textContaining('Annuler la séance du'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer l’annulation'));
      await tester.pumpAndSettle();
      await result;
      expect(repo.cancelledWeekly, isTrue);
    },
  );
}
