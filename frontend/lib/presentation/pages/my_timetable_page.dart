import '../../data/supabase_client.dart';
import '../widgets/student_notifications.dart';
import '../widgets/campus_card.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/demo_auth_repository.dart';
import '../../data/supabase_timetable_repository.dart';
import '../../domain/usecases/academic_calendar.dart';
import '../widgets/planning_panel.dart';
import '../widgets/ump_logo.dart';

class MyTimetablePage extends StatefulWidget {
  const MyTimetablePage({super.key});

  @override
  State<MyTimetablePage> createState() => _MyTimetablePageState();
}

class _MyTimetablePageState extends State<MyTimetablePage> {
  final _timetableRepository = SupabaseTimetableRepository();
  String _selectedProgram = '';
  String _selectedGroup = '';
  int _studyYear = 1;
  DateTime _focusedDay = DateTime.now();

  bool _weeklyView = true;

  bool _isLoading = true;
  List<ScheduledSession> _schedule = const [];
  String? _errorMessage;

  late final VoidCallback _stopWatching;

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isStudent == true && profile?.group != null) {
      _selectedGroup = profile!.group!;
      _selectedProgram = profile.group!.split('-').first;
      _studyYear =
          profile.studyYear ??
          AcademicCalendar.studyYear(profile.semester ?? 1);
    }
    _loadTimetable();
    _stopWatching = _timetableRepository.watch(
      'student-timetable-live',
      _loadTimetable,
    );
  }

  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }

  Future<void> _loadTimetable() async {
    if (_selectedGroup.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Votre groupe n’est pas renseigné.';
      });
      return;
    }
    try {
      final schedule = await _timetableRepository.sessions(
        onCached: _isLoading ? _showSchedule : null,
      );
      _showSchedule(schedule);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = serviceError(error);
      });
    }
  }

  void _showSchedule(List<ScheduledSession> schedule) {
    if (!mounted) return;
    setState(() {
      _schedule = schedule;
      _errorMessage = null;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Mon planning'),
        actions: const [StudentBell()],
      ),
      body: CampusBody(
        children: [
          _buildHeader(),
          if (_timetableRepository.fromCache && _errorMessage == null)
            const CampusNotice(
              'Dernier planning enregistré sur cet appareil.',
              error: false,
            ),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null)
            CampusNotice(
              _errorMessage!,
              onRetry: _selectedGroup.isEmpty
                  ? null
                  : () {
                      setState(() => _isLoading = true);
                      _loadTimetable();
                    },
            )
          else
            _buildSchedule(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final semester = AcademicCalendar.semesterForYear(_studyYear, _focusedDay);
    return CampusCard(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 14,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Votre emploi du temps',
                style: TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                semester == null
                    ? 'Filière $_selectedProgram · Hors période de cours'
                    : 'Filière $_selectedProgram · Semestre S$semester',
                style: const TextStyle(color: UmpCampusColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSchedule() => PlanningPanel(
    title: _weeklyView ? "Séances de la semaine" : "Séances du jour",
    group: _selectedGroup,
    day: _focusedDay,
    weekly: _weeklyView,
    sessions: _calendarSessions,
    onChanged: (day, weekly) => setState(() {
      _focusedDay = day;
      _weeklyView = weekly;
    }),
  );

  List<ScheduledSession> _calendarSessions(DateTime day) =>
      occurrencesOn(_schedule, day).where((scheduled) {
        final session = scheduled.session;
        return session.programs.contains(_selectedProgram) &&
            AcademicCalendar.studyYear(session.semester) == _studyYear &&
            (session.group == null || session.group == _selectedGroup);
      }).toList();
}
