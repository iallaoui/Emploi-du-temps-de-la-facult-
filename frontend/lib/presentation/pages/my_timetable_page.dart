import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../data/student_group_preferences.dart';
import '../../data/auth/demo_auth_repository.dart';
import '../../data/academic_calendar.dart';
import '../../data/timetable_schedule_service.dart';
import '../../data/supabase_timetable_repository.dart';
import '../widgets/scheduled_session_card.dart';
import '../widgets/ump_logo.dart';

class MyTimetablePage extends StatefulWidget {
  const MyTimetablePage({super.key});

  @override
  State<MyTimetablePage> createState() => _MyTimetablePageState();
}

class _MyTimetablePageState extends State<MyTimetablePage> {
  static const _weekdayLabels = {
    Weekday.monday: 'Lundi',
    Weekday.tuesday: 'Mardi',
    Weekday.wednesday: 'Mercredi',
    Weekday.thursday: 'Jeudi',
    Weekday.friday: 'Vendredi',
    Weekday.saturday: 'Samedi',
  };
  static const _weekdays = [
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.thursday,
    Weekday.friday,
  ];

  final _studentPreferences = StudentGroupPreferences();
  final _timetableRepository = SupabaseTimetableRepository();
  String _selectedProgram = MockScolariteDataSource.programs.first.code;
  String _selectedGroup = MockScolariteDataSource.programs.first.groups.first;
  int _selectedSemester = 1;
  Weekday _selectedDay = Weekday.monday;
  bool _weeklyView = true;
  bool _showNoSessionsToday = false;
  bool _isLoading = true;
  List<ScheduledSession>? _schedule;
  String? _errorMessage;
  String? _preferencesError;

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isStudent == true && profile?.group != null) {
      _selectedGroup = profile!.group!;
      _selectedProgram = profile.group!.split('-').first;
      _selectedSemester = profile.semester ?? 1;
    }
    _loadTimetable();
  }

  Future<void> _loadTimetable() async {
    var programCode = _selectedProgram;
    var groupCode = _selectedGroup;
    final signedInStudent = DemoAuthRepository.instance.currentProfile;
    String? preferencesError;
    try {
      if (signedInStudent?.isStudent != true) {
        final selection = await _studentPreferences.load();
        programCode = selection.programCode;
        groupCode = selection.groupCode;
      }
    } on PlatformException {
      preferencesError =
          'Impossible de charger votre groupe enregistré. '
          'Le groupe par défaut est affiché.';
    } on MissingPluginException {
      preferencesError =
          'Le stockage local est indisponible. '
          'Le groupe par défaut est affiché.';
    }

    List<ScheduledSession>? schedule;
    try {
      schedule = await _timetableRepository.sessions();
    } catch (error) {
      _errorMessage = 'Impossible de charger le planning depuis Supabase.';
    }
    if (!mounted) return;
    setState(() {
      _selectedProgram = programCode;
      _selectedGroup = groupCode;
      _schedule = schedule;
      _preferencesError = preferencesError;
      _errorMessage = schedule == null
          ? 'Aucun planning disponible pour le moment.'
          : null;
      _isLoading = false;
    });
  }

  List<ScheduledSession> get _sessions {
    if (_showNoSessionsToday) return [];
    return (_schedule ?? []).where((scheduled) {
      final session = scheduled.session;
      final matchesGroup =
          session.programs.contains(_selectedProgram) &&
          session.semester == _selectedSemester &&
          (session.group == null || session.group == _selectedGroup);
      return matchesGroup && (_weeklyView || scheduled.day == _selectedDay);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Mon planning'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                if (_preferencesError != null) ...[
                  _buildNotice(_preferencesError!, isError: true),
                  const SizedBox(height: 18),
                ],
                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(36),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_errorMessage != null)
                  _buildNotice(_errorMessage!, isError: true)
                else
                  _buildSchedule(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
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
                'Filière $_selectedProgram · Groupe $_selectedGroup',
                style: const TextStyle(color: UmpCampusColors.textMuted),
              ),
              const SizedBox(height: 6),
              Text(
                AcademicCalendar.labelFor(DateTime.now()),
                style: const TextStyle(
                  color: UmpCampusColors.accentTeal,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pushNamed('/generator'),
            style: FilledButton.styleFrom(
              backgroundColor: UmpCampusColors.darkBrown,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Générer un planning'),
          ),
        ],
      ),
    );
  }

  Widget _buildSchedule() {
    final sessions = _sessions;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Séances de la semaine',
                    style: TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${sessions.length} séances · $_selectedGroup',
                    style: const TextStyle(color: UmpCampusColors.textMuted),
                  ),
                ],
              ),
              SegmentedButton<bool>(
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
                selected: {_weeklyView},
                onSelectionChanged: (selection) => setState(() {
                  _weeklyView = selection.first;
                  _showNoSessionsToday = false;
                }),
              ),
              OutlinedButton.icon(
                onPressed: _showToday,
                icon: const Icon(Icons.today_outlined),
                label: const Text('Aujourd’hui'),
              ),
            ],
          ),
          if (!_weeklyView && !_showNoSessionsToday) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<Weekday>(
              initialValue: _selectedDay,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Jour à afficher',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final day in _weekdays)
                  DropdownMenuItem(
                    value: day,
                    child: Text(_weekdayLabels[day]!),
                  ),
              ],
              onChanged: _selectDay,
            ),
          ],
          const SizedBox(height: 18),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                _showNoSessionsToday
                    ? 'Aucune séance prévue aujourd’hui.'
                    : 'Aucune séance prévue pour cette sélection.',
                style: const TextStyle(color: UmpCampusColors.textMuted),
              ),
            )
          else
            for (final day in _weekdays)
              if (sessions.any((session) => session.day == day)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Text(
                    _weekdayLabels[day]!,
                    style: const TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final session in sessions.where(
                  (session) => session.day == day,
                ))
                  ScheduledSessionCard(
                    scheduled: session,
                    group: _selectedGroup,
                  ),
              ],
        ],
      ),
    );
  }

  void _showToday() {
    final today = DateTime.now().weekday;
    setState(() {
      _weeklyView = false;
      _showNoSessionsToday = today > DateTime.friday;
      if (!_showNoSessionsToday) {
        _selectedDay = Weekday.values[today - DateTime.monday];
      }
    });
  }

  void _selectDay(Weekday? day) {
    if (day == null) return;
    setState(() {
      _selectedDay = day;
      _showNoSessionsToday = false;
    });
  }

  Widget _buildNotice(String message, {required bool isError}) {
    final color = isError
        ? Theme.of(context).colorScheme.error
        : UmpCampusColors.textMuted;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.info_outline : Icons.calendar_month_outlined,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
