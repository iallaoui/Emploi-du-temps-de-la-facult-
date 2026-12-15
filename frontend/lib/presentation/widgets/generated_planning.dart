import 'ump_logo.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';
import '../../domain/usecases/academic_calendar.dart';
import '../widgets/planning_panel.dart';

class GeneratedPlanning extends StatefulWidget {
  const GeneratedPlanning({
    super.key,
    required this.generating,
    required this.schedule,
    required this.assignments,
  });
  final bool generating;
  final List<ScheduledSession> schedule;
  final List<TeachingAssignment> assignments;
  @override
  State<GeneratedPlanning> createState() => _GeneratedPlanningState();
}

class _GeneratedPlanningState extends State<GeneratedPlanning> {
  bool _weeklyView = true;
  SessionKind? _sessionFilter;
  String _filterProgram = 'ALL';
  int? _filterSemester;
  DateTime _focusedDay = DateTime.now();

  @override
  Widget build(BuildContext context) => PlanningPanel(
    title: 'Planning généré',
    generating: widget.generating,
    day: _focusedDay,
    weekly: _weeklyView,
    sessions: _visibleSessionsForDate,
    filters: PlanningFilters(
      program: _filterProgram,
      semester: _filterSemester,
      onProgram: (value) => setState(() => _filterProgram = value),
      onSemester: (value) => setState(() => _filterSemester = value),
      programs: widget.assignments.map((a) => a.program).toSet(),
    ),
    kindFilter: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Type de séance',
          style: TextStyle(
            color: UmpCampusColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _buildSessionFilterChip('Tout', null),
            _buildSessionFilterChip('Cours', SessionKind.lecture),
            _buildSessionFilterChip('TD', SessionKind.tutorial),
            _buildSessionFilterChip('TP', SessionKind.practical),
          ],
        ),
      ],
    ),
    onChanged: (day, weekly) => setState(() {
      _focusedDay = day;
      _weeklyView = weekly;
      if (_filterSemester != null) {
        _filterSemester =
            AcademicCalendar.semesterForYear(
              AcademicCalendar.studyYear(_filterSemester!),
              day,
            ) ??
            _filterSemester;
      }
    }),
  );

  List<ScheduledSession> _visibleSessionsForDate(DateTime day) =>
      occurrencesOn(widget.schedule, day).where((scheduled) {
        return (_filterProgram == 'ALL' ||
                scheduled.session.programs.contains(_filterProgram)) &&
            (_filterSemester == null ||
                scheduled.session.semester == _filterSemester) &&
            (_sessionFilter == null ||
                scheduled.session.kind == _sessionFilter);
      }).toList();

  Widget _buildSessionFilterChip(String label, SessionKind? filter) {
    return FilterChip(
      label: Text(label),
      selected: _sessionFilter == filter,
      onSelected: (_) => setState(() => _sessionFilter = filter),
    );
  }
}
