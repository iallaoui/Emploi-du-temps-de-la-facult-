// table_calendar 3.3 uses Flutter's original InkWell for its header arrows.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show Material, MaterialType;
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../domain/entities/weekly_timetable.dart';
import '../../domain/usecases/academic_calendar.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'ump_logo.dart';

const weekdayLabels = {
  Weekday.monday: 'Lundi',
  Weekday.tuesday: 'Mardi',
  Weekday.wednesday: 'Mercredi',
  Weekday.thursday: 'Jeudi',
  Weekday.friday: 'Vendredi',
  Weekday.saturday: 'Samedi',
};
const weekdays = [
  Weekday.monday,
  Weekday.tuesday,
  Weekday.wednesday,
  Weekday.thursday,
  Weekday.friday,
];

class PlanningViewSwitch extends StatelessWidget {
  const PlanningViewSwitch({
    super.key,
    required this.weekly,
    required this.onChanged,
  });
  final bool weekly;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => SegmentedButton<bool>(
    segments: const [
      ButtonSegment(
        value: true,
        label: Text('Semaine'),
        icon: Icon(Icons.view_week_outlined),
      ),
      ButtonSegment(
        value: false,
        label: Text('Jour'),
        icon: Icon(Icons.today_outlined),
      ),
    ],
    selected: {weekly},

    onSelectionChanged: (selection) => onChanged(selection.first),
  );
}

class PlanningCalendar extends StatelessWidget {
  const PlanningCalendar({
    super.key,
    required this.day,
    required this.weekly,
    required this.sessions,
    required this.onChanged,
  });
  final DateTime day;
  final bool weekly;
  final List<ScheduledSession> Function(DateTime) sessions;
  final void Function(DateTime day, bool weekly) onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = AcademicCalendar.schoolYearStart(now);
    final end = AcademicCalendar.schoolYearEnd(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        legacy.Material(
          type: legacy.MaterialType.transparency,
          child: TableCalendar<ScheduledSession>(
            locale: 'fr_FR',
            firstDay: start,
            lastDay: end,
            focusedDay: day.isAfter(end) ? end : day,
            selectedDayPredicate: (date) => isSameDay(date, day),
            eventLoader: sessions,
            onDaySelected: (date, _) => onChanged(date, false),
            onPageChanged: (date) => onChanged(date, weekly),
            calendarFormat: weekly ? CalendarFormat.week : CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 42,
            daysOfWeekHeight: 24,
            calendarStyle: CalendarStyle(
              defaultTextStyle: const TextStyle(
                color: UmpCampusColors.textPrimary,
              ),
              weekendTextStyle: const TextStyle(
                color: UmpCampusColors.textMuted,
              ),
              selectedDecoration: const BoxDecoration(
                color: UmpCampusColors.darkBrown,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: UmpCampusColors.accentOrange.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: UmpCampusColors.accentOrange,
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
          ),
        ),

        if (!weekly && day.weekday <= DateTime.friday) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<Weekday>(
            key: ValueKey(day),
            initialValue: Weekday.values[day.weekday - 1],
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Jour à afficher',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final weekday in weekdays)
                DropdownMenuItem(
                  value: weekday,
                  child: Text(weekdayLabels[weekday]!),
                ),
            ],
            onChanged: (value) {
              if (value != null) onChanged(dateInWeek(day, value), false);
            },
          ),
        ],
      ],
    );
  }
}
