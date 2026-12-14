import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/student_group_preferences.dart';
import '../../data/auth/demo_auth_repository.dart';
import '../../data/timetable_schedule_service.dart';
import '../../data/supabase_timetable_repository.dart';
import '../../data/supabase_client.dart';
import '../../data/academic_calendar.dart';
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
  int _baseSemester = 1;
  Weekday _selectedDay = Weekday.monday;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDate;
  bool _weeklyView = true;
  bool _showNoSessionsToday = false;
  bool _isLoading = true;
  List<ScheduledSession>? _schedule;
  String? _errorMessage;
  String? _preferencesError;
  RealtimeChannel? _timetableChannel;

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isStudent == true && profile?.group != null) {
      _selectedGroup = profile!.group!;
      _selectedProgram = profile.group!.split('-').first;
      _baseSemester = ((profile.studyYear ?? ((profile.semester ?? 1) + 1) ~/ 2) * 2) - 1;
      _selectedSemester = AcademicCalendar.displaySemester(_baseSemester, _focusedDay);
    }
    _loadTimetable();
    _timetableChannel = supabase
        .channel('student-timetable-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'timetable_sessions',
          callback: (_) => _loadTimetable(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    if (_timetableChannel != null) supabase.removeChannel(_timetableChannel!);
    super.dispose();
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
    if (!AcademicCalendar.semesterIsActive(_selectedSemester, _focusedDay)) {
      return [];
    }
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
                'Filière $_selectedProgram · Semestre S$_selectedSemester',
                style: const TextStyle(color: UmpCampusColors.textMuted),
              ),
            ],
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
          const SizedBox(height: 16),
          TableCalendar<ScheduledSession>(
            locale: 'fr_FR',
            firstDay: AcademicCalendar.schoolYearStart(DateTime.now()),
            lastDay: AcademicCalendar.schoolYearEnd(DateTime.now()),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) =>
                _selectedDate != null && isSameDay(_selectedDate, day),
            eventLoader: (day) => _calendarSessions(day),
            calendarFormat: _weeklyView ? CalendarFormat.week : CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 42,
            daysOfWeekHeight: 24,
            sixWeekMonthsEnforced: false,
            onDaySelected: (selectedDay, focusedDay) {
              final weekday = selectedDay.weekday;
              setState(() {
                _selectedDate = selectedDay;
                _focusedDay = focusedDay;
                _selectedSemester = AcademicCalendar.displaySemester(_baseSemester, selectedDay);
                _weeklyView = false;
                _showNoSessionsToday = weekday > DateTime.friday;
                if (!_showNoSessionsToday) {
                  _selectedDay = Weekday.values[weekday - DateTime.monday];
                }
              });
            },
            onPageChanged: (focusedDay) {
              setState(() {
                _focusedDay = focusedDay;
                _selectedDate = null;
                _selectedSemester = AcademicCalendar.displaySemester(_baseSemester, focusedDay);
              });
            },
            calendarStyle: CalendarStyle(
              defaultTextStyle: const TextStyle(color: UmpCampusColors.textPrimary),
              weekendTextStyle: const TextStyle(color: UmpCampusColors.textMuted),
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

  List<ScheduledSession> _calendarSessions(DateTime day) {
    if (day.weekday > DateTime.friday) return const [];
    final weekday = Weekday.values[day.weekday - DateTime.monday];
    return (_schedule ?? []).where((scheduled) {
      final session = scheduled.session;
      return scheduled.day == weekday &&
          session.programs.contains(_selectedProgram) &&
          session.semester == _selectedSemester &&
          (session.group == null || session.group == _selectedGroup);
    }).toList();
  }

  Widget _buildResponsiveWeekCalendar() {
    final monday = _focusedDay.subtract(Duration(days: _focusedDay.weekday - 1));
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = monday.add(Duration(days: index));
          final sessions = _calendarSessions(date);
          final selected = _selectedDate != null && isSameDay(_selectedDate, date);
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _selectedDate = date;
              _focusedDay = date;
              _weeklyView = false;
              _selectedSemester = AcademicCalendar.displaySemester(_baseSemester, date);
              if (date.weekday <= DateTime.saturday) _selectedDay = Weekday.values[date.weekday - 1];
            }),
            child: Container(
              width: 66,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(color: selected ? UmpCampusColors.darkBrown : UmpCampusColors.iconBadgeBg, borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_weekdayShort[index], style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textMuted, fontSize: 11)),
                Text('${date.day}', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textPrimary, fontWeight: FontWeight.w800)),
                Text('${sessions.length}', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.accentOrange, fontSize: 10)),
              ]),
            ),
          );
        },
      ),
    );
  }

  static const _weekdayShort = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  void _showToday() {
    final today = DateTime.now().weekday;
    setState(() {
      _focusedDay = DateTime.now();
      _selectedDate = DateTime.now();
      _selectedSemester = AcademicCalendar.displaySemester(_baseSemester, _focusedDay);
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
