import '../widgets/campus_card.dart';
import 'package:material_ui/material_ui.dart';
import '../../domain/entities/weekly_timetable.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'planning_calendar.dart';
import 'scheduled_session_card.dart';
import 'ump_logo.dart';

class PlanningPanel extends StatelessWidget {
  const PlanningPanel({
    super.key,
    required this.title,
    required this.day,
    required this.weekly,
    required this.sessions,
    required this.onChanged,
    this.group,
    this.onEdit,
    this.filters,
    this.kindFilter,
    this.generating = false,
  });
  final String title;
  final DateTime day;
  final bool weekly;
  final List<ScheduledSession> Function(DateTime) sessions;
  final void Function(DateTime, bool) onChanged;
  final String? group;
  final ValueChanged<ScheduledSession>? onEdit;
  final Widget? filters;
  final Widget? kindFilter;
  final bool generating;

  @override
  Widget build(BuildContext context) {
    final visible = calendarSelection(day, weekly, sessions);
    final byDay = <Weekday, List<ScheduledSession>>{};
    for (final item in visible) {
      (byDay[item.day] ??= []).add(item);
    }
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (filters != null) ...[filters!, const SizedBox(height: 16)],
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${visible.length} séances${group == null ? '' : ' · $group'}',
                    style: const TextStyle(color: UmpCampusColors.textMuted),
                  ),
                ],
              ),
              PlanningViewSwitch(
                weekly: weekly,
                onChanged: (value) => onChanged(day, value),
              ),

              if (group != null)
                OutlinedButton.icon(
                  onPressed: () => onChanged(DateTime.now(), false),
                  icon: const Icon(Icons.today_outlined),
                  label: const Text('Aujourd’hui'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (generating) const LinearProgressIndicator(minHeight: 4),
          PlanningCalendar(
            day: day,
            weekly: weekly,
            sessions: sessions,
            onChanged: onChanged,
          ),
          if (kindFilter != null) ...[const SizedBox(height: 16), kindFilter!],
          const SizedBox(height: 18),
          if (visible.isEmpty)
            const Text(
              'Aucune séance prévue pour cette sélection.',
              style: TextStyle(color: UmpCampusColors.textMuted),
            ),
          for (final entry in byDay.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              child: Text(
                datedDayLabel(weekdayLabels[entry.key]!, day, entry.key),
                style: const TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final item in entry.value) ...[
              ScheduledSessionCard(scheduled: item),
              if (onEdit != null && item.effectiveDate == null)
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () => onEdit!(item),
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: const Text('Modifier la séance'),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class PlanningFilters extends StatelessWidget {
  const PlanningFilters({
    super.key,
    required this.programs,
    required this.program,
    required this.semester,
    required this.onProgram,
    required this.onSemester,
    this.semesters = const [1, 2, 3, 4, 5, 6],
  });
  final Iterable<String> programs;
  final Iterable<int> semesters;
  final String program;
  final int? semester;
  final ValueChanged<String> onProgram;
  final ValueChanged<int?> onSemester;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final List<Widget> fields = [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: program,
          decoration: const InputDecoration(labelText: 'Filière'),
          items: [
            const DropdownMenuItem(
              value: 'ALL',
              child: Text('Toutes les filières'),
            ),
            for (final program in programs)
              DropdownMenuItem(value: program, child: Text(program)),
          ],
          onChanged: (value) => onProgram(value ?? 'ALL'),
        ),
        DropdownButtonFormField<int?>(
          key: ValueKey(semester),
          isExpanded: true,
          initialValue: semester,
          decoration: const InputDecoration(labelText: 'Semestre'),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tous les semestres'),
            ),
            for (final semester in semesters)
              DropdownMenuItem(value: semester, child: Text('S$semester')),
          ],
          onChanged: onSemester,
        ),
      ];
      return constraints.maxWidth < 600
          ? Column(children: [fields[0], const SizedBox(height: 12), fields[1]])
          : Row(
              children: [
                Expanded(child: fields[0]),
                const SizedBox(width: 12),
                Expanded(child: fields[1]),
              ],
            );
    },
  );
}
