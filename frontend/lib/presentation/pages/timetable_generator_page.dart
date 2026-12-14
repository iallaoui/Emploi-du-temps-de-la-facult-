import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../data/academic_calendar.dart';

import '../../data/auth/demo_auth_repository.dart';
import '../../data/timetable_schedule_service.dart';
import '../../domain/usecases/generate_timetable.dart';
import '../../data/supabase_timetable_repository.dart';
import '../widgets/ump_logo.dart';
import '../widgets/scheduled_session_card.dart';

enum _SessionFilter { all, lecture, tutorial, practical }

class TimetableGeneratorPage extends StatefulWidget {
  const TimetableGeneratorPage({super.key});

  @override
  State<TimetableGeneratorPage> createState() => _TimetableGeneratorPageState();
}

class _TimetableGeneratorPageState extends State<TimetableGeneratorPage> {
  static const _weekdayLabels = {
    Weekday.monday: 'Lundi',
    Weekday.tuesday: 'Mardi',
    Weekday.wednesday: 'Mercredi',
    Weekday.thursday: 'Jeudi',
    Weekday.friday: 'Vendredi',
    Weekday.saturday: 'Samedi',
  };

  final Set<Weekday> _selectedDays = {
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.thursday,
    Weekday.friday,
  };
  String _selectedProgram = MockScolariteDataSource.programs.first.code;
  String _selectedGroup = MockScolariteDataSource.programs.first.groups.first;
  Weekday _selectedDay = Weekday.monday;
  bool _weeklyView = true;
  _SessionFilter _sessionFilter = _SessionFilter.all;
  String _filterProgram = 'ALL';
  int? _filterSemester;
  List<ScheduledSession>? _schedule;
  String? _errorMessage;
  String? _preferencesError;
  bool _loadingSelection = true;
  bool _isGenerating = false;
  final _timetableRepository = SupabaseTimetableRepository();
  List<TeachingAssignment> _assignments = const [];
  Map<String, List<String>> _groupsByProgram = const {};
  List<CampusRoom> _rooms = const [];
  List<Map<String, dynamic>> _pendingChanges = const [];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDate;

  List<Weekday> get _orderedSelectedDays =>
      Weekday.values.where(_selectedDays.contains).toList();

  @override
  void initState() {
    super.initState();
    _loadGeneratorData();
    _loadExistingSchedule();
    _loadPendingChanges();
  }

  Future<void> _loadExistingSchedule() async {
    try {
      final sessions = await _timetableRepository.sessions();
      if (!mounted || sessions.isEmpty) return;
      setState(() {
        _schedule = sessions;
        _errorMessage = null;
      });
    } catch (_) {
      // The generator can still create a new planning if no previous one
      // exists or if the database has not received the migrations yet.
    }
  }

  Future<void> _loadPendingChanges() async {
    try {
      final changes = await _timetableRepository.pendingChanges();
      if (mounted) setState(() => _pendingChanges = changes);
    } catch (_) {}
  }

  Future<void> _loadGeneratorData() async {
    try {
      final data = await _timetableRepository.generatorData();
      if (!mounted) return;
      setState(() {
        _assignments = data.assignments;
        _groupsByProgram = data.groupsByProgram;
        _rooms = data.rooms;
        _loadingSelection = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingSelection = false;
        _errorMessage = 'Impossible de charger les données depuis Supabase.';
      });
    }
  }

  void _showPreferencesLoadError() {
    if (!mounted) return;
    setState(() {
      _loadingSelection = false;
      _preferencesError =
          'Impossible de charger le groupe enregistré. Vous pouvez '
          'continuer avec les choix par défaut.';
    });
  }

  List<ScheduledSession> get _visibleSessions {
    final selectedGroupSchedule = (_schedule ?? []).where((scheduled) {
      final session = scheduled.session;
      return (_filterProgram == 'ALL' ||
              session.programs.contains(_filterProgram)) &&
          AcademicCalendar.semesterIsActive(session.semester, _focusedDay) &&
          (_filterSemester == null || session.semester == _filterSemester);
    });

    return selectedGroupSchedule
        .where(
          (scheduled) =>
              (_weeklyView || scheduled.day == _selectedDay) &&
              _matchesSessionFilter(scheduled),
        )
        .toList();
  }

  bool _matchesSessionFilter(
    ScheduledSession scheduled,
  ) => switch (_sessionFilter) {
    _SessionFilter.all => true,
    _SessionFilter.lecture => scheduled.session.kind == SessionKind.lecture,
    _SessionFilter.tutorial => scheduled.session.kind == SessionKind.tutorial,
    _SessionFilter.practical => scheduled.session.kind == SessionKind.practical,
  };

  Future<void> _generateSchedule() async {
    if (_selectedDays.isEmpty) {
      setState(() {
        _schedule = null;
        _errorMessage =
            'Sélectionnez au moins un jour pour générer le planning.';
      });
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    // Les semestres impairs et pairs ne se déroulent pas pendant la même
    // période universitaire. Les générer ensemble rend le problème beaucoup
    // trop contraint (salles/professeurs/groupes en conflit). On résout donc
    // deux plannings indépendants, puis on les affiche ensemble.
    final oddAssignments = _assignments
        .where((assignment) => assignment.semester.isOdd)
        .toList();
    final evenAssignments = _assignments
        .where((assignment) => !assignment.semester.isOdd)
        .toList();

    final oddSchedule = generateTimetable(
      assignments: oddAssignments,
      groupsByProgram: _groupsByProgram,
      rooms: _rooms,
      days: _orderedSelectedDays,
    );
    final evenSchedule = generateTimetable(
      assignments: evenAssignments,
      groupsByProgram: _groupsByProgram,
      rooms: _rooms,
      days: _orderedSelectedDays,
    );

    if (oddSchedule == null || oddSchedule.isEmpty ||
        evenSchedule == null || evenSchedule.isEmpty) {
      setState(() {
        _isGenerating = false;
        _schedule = null;
        _errorMessage =
            'Impossible de générer un planning complet pour les semestres pairs et impairs.';
      });
      return;
    }

    try {
      await _timetableRepository.replaceGeneratedPlannings(
        oddName: 'Planning semestres impairs ${DateTime.now().year}',
        oddSessions: oddSchedule,
        evenName: 'Planning semestres pairs ${DateTime.now().year}',
        evenSessions: evenSchedule,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _schedule = null;
        _errorMessage =
            'Le planning a été généré mais impossible de le sauvegarder dans Supabase.';
      });
      return;
    }

    setState(() {
      _isGenerating = false;
      _schedule = [...oddSchedule, ...evenSchedule];
      _errorMessage = null;
      if (!_selectedDays.contains(_selectedDay)) {
        _selectedDay = _orderedSelectedDays.first;
      }
    });
  }

  void _setProgram(String? code) {
    if (code == null) return;
    final program = MockScolariteDataSource.programs.firstWhere(
      (candidate) => candidate.code == code,
    );
    setState(() {
      _selectedProgram = code;
      _selectedGroup = program.groups.first;
      _schedule = null;
      _errorMessage = null;
    });
  }

  void _setGroup(String? group) {
    if (group == null) return;
    setState(() {
      _selectedGroup = group;
      _schedule = null;
      _errorMessage = null;
    });
  }

  void _toggleDay(Weekday day, bool selected) {
    setState(() {
      if (selected) {
        _selectedDays.add(day);
      } else {
        _selectedDays.remove(day);
      }
      if (!_selectedDays.contains(_selectedDay) && _selectedDays.isNotEmpty) {
        _selectedDay = _orderedSelectedDays.first;
      }
      _schedule = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (DemoAuthRepository.instance.currentProfile?.isGenerator != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Accès refusé')),
        body: const Center(
          child: Text(
            'La génération des emplois est réservée au gestionnaire.',
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text('Génération du planning'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).pushNamed('/admin/changes'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Demandes'),
          ),
          TextButton.icon(
            onPressed: () async {
              await DemoAuthRepository.instance.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/login',
                (route) => false,
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.logout),
            label: const Text('Déconnexion'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildIntroduction(),
                const SizedBox(height: 20),
                _buildPendingChanges(),
                const SizedBox(height: 20),
                const SizedBox(height: 24),
                _buildResults(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPendingChanges() {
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
          Row(
            children: [
              const Expanded(
                child: Text('Demandes de changement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (_pendingChanges.isNotEmpty)
                CircleAvatar(radius: 14, child: Text('${_pendingChanges.length}')),
            ],
          ),
          const SizedBox(height: 8),
          if (_pendingChanges.isEmpty)
            const Text('Aucune demande en attente.', style: TextStyle(color: UmpCampusColors.textMuted))
          else
            for (final change in _pendingChanges) _buildPendingChange(change),
        ],
      ),
    );
  }

  Widget _buildPendingChange(Map<String, dynamic> change) {
    final session = change['timetable_sessions'] as Map<String, dynamic>? ?? const {};
    final title = session['module_title'] ?? session['module_code'] ?? 'Séance';
    final scope = change['scope'] == 'permanent' ? 'Définitif' : 'Temporaire';
    return Card(
      child: ListTile(
        title: Text('$title · $scope'),
        subtitle: Text('Salle proposée: ${change['room_code'] ?? '-'}'),
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(tooltip: 'Refuser', icon: const Icon(Icons.close, color: Colors.red), onPressed: () => _reviewChange(change, false)),
            IconButton(tooltip: 'Confirmer', icon: const Icon(Icons.check, color: Colors.green), onPressed: () => _reviewChange(change, true)),
          ],
        ),
      ),
    );
  }

  Future<void> _reviewChange(Map<String, dynamic> change, bool approve) async {
    await _timetableRepository.reviewChange(change['id'] as String, approve);
    await _loadPendingChanges();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(approve ? 'Changement confirmé.' : 'Changement refusé.')));
  }

  Widget _buildIntroduction() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Créer un emploi du temps',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Le planning global de toutes les filières et semestres est généré. '
            'L’algorithme répartit automatiquement les cours, les salles et '
            'les enseignants sans chevauchement.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.5),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _loadingSelection || _isGenerating ? null : _generateSchedule,
            icon: Icon(
              _loadingSelection ? Icons.hourglass_top : Icons.auto_awesome,
            ),
            label: Text(
              _isGenerating
                  ? 'Génération en cours...'
                  : _loadingSelection
                  ? 'Chargement des données...'
                  : 'Générer le planning',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Paramètres',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          /*
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              final programField = DropdownButtonFormField<String>(
                initialValue: _selectedProgram,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Filière',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final program in MockScolariteDataSource.programs)
                    DropdownMenuItem(
                      value: program.code,
                      child: Text(program.name),
                    ),
                ],
                onChanged: _loadingSelection ? null : _setProgram,
              );
              final groupField = DropdownButtonFormField<String>(
                key: ValueKey(_selectedProgram),
                initialValue: _selectedGroup,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Groupe',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final group in selectedProgram.groups)
                    DropdownMenuItem(value: group, child: Text(group)),
                ],
                onChanged: _loadingSelection ? null : _setGroup,
              );

              if (compact) {
                return Column(
                  children: [
                    programField,
                    const SizedBox(height: 14),
                    groupField,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: programField),
                  const SizedBox(width: 14),
                  Expanded(child: groupField),
                ],
              );
            },
          ), */
          const SizedBox(height: 20),
          const Text(
            'Jours disponibles',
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
              for (final day in Weekday.values)
                FilterChip(
                  label: Text(_weekdayLabels[day]!),
                  selected: _selectedDays.contains(day),
                  onSelected: (selected) => _toggleDay(day, selected),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (_preferencesError != null) ...[
            Text(
              _preferencesError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _loadingSelection ? null : _generateSchedule,
              style: FilledButton.styleFrom(
                backgroundColor: UmpCampusColors.darkBrown,
                foregroundColor: Colors.white,
              ),
              icon: Icon(
                _loadingSelection ? Icons.hourglass_top : Icons.auto_awesome,
              ),
              label: Text(
                _loadingSelection
                    ? 'Chargement des données...'
                    : 'Générer le planning',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_errorMessage case final message?) {
      return _ResultMessage(
        icon: Icons.info_outline,
        message: message,
        isError: true,
      );
    }

    if (_schedule == null) {
      return const _ResultMessage(
        icon: Icons.calendar_month_outlined,
        message: 'Configurez les paramètres puis lancez la génération.',
      );
    }

    final sessions = _visibleSessions;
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
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 600;
              final fields = [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _filterProgram,
                  decoration: const InputDecoration(labelText: 'Filière'),
                  items: [
                    const DropdownMenuItem(
                      value: 'ALL',
                      child: Text('Toutes les filières'),
                    ),
                    for (final program
                        in _assignments.map((a) => a.program).toSet())
                      DropdownMenuItem(value: program, child: Text(program)),
                  ],
                  onChanged: (value) =>
                      setState(() => _filterProgram = value ?? 'ALL'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _filterSemester,
                  decoration: const InputDecoration(labelText: 'Semestre'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tous les semestres'),
                    ),
                    for (var semester = 1; semester <= 6; semester++)
                      DropdownMenuItem(
                        value: semester,
                        child: Text('S$semester'),
                      ),
                  ],
                  onChanged: (value) => setState(() => _filterSemester = value),
                ),
              ),
              ];
              return compact
                  ? Column(children: [fields[0], const SizedBox(height: 12), fields[1]])
                  : Row(children: fields);
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Planning généré',
                    style: TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${sessions.length} séances · toutes les filières et semestres',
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
                onSelectionChanged: (selection) =>
                    setState(() => _weeklyView = selection.first),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isGenerating)
            const LinearProgressIndicator(minHeight: 4),
          TableCalendar<ScheduledSession>(
            locale: 'fr_FR',
            firstDay: AcademicCalendar.schoolYearStart(DateTime.now()),
            lastDay: AcademicCalendar.schoolYearEnd(DateTime.now()),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => _selectedDate != null && isSameDay(_selectedDate, day),
            eventLoader: (day) => _visibleSessionsForDate(day),
            onDaySelected: (day, focused) {
              setState(() {
                _selectedDate = day;
                _focusedDay = focused;
                if (_filterSemester == null ||
                    !AcademicCalendar.semesterIsActive(_filterSemester!, day)) {
                  _filterSemester = _defaultSemesterFor(day);
                }
                _weeklyView = false;
                if (day.weekday <= DateTime.friday) _selectedDay = Weekday.values[day.weekday - 1];
              });
            },
            onPageChanged: (day) {
              setState(() {
                _focusedDay = day;
                _selectedDate = null;
                if (_filterSemester == null ||
                    !AcademicCalendar.semesterIsActive(_filterSemester!, day)) {
                  _filterSemester = _defaultSemesterFor(day);
                }
              });
            },
            calendarFormat: _weeklyView ? CalendarFormat.week : CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            rowHeight: 42,
            daysOfWeekHeight: 24,
            sixWeekMonthsEnforced: false,
            headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
            calendarStyle: const CalendarStyle(
              defaultTextStyle: TextStyle(color: UmpCampusColors.textPrimary),
              weekendTextStyle: TextStyle(color: UmpCampusColors.textMuted),
              markerDecoration: BoxDecoration(color: UmpCampusColors.accentOrange, shape: BoxShape.circle),
            ),
            ),
          if (!_weeklyView) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<Weekday>(
              initialValue: _selectedDay,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Jour à afficher',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final day in _orderedSelectedDays)
                  DropdownMenuItem(
                    value: day,
                    child: Text(_weekdayLabels[day]!),
                  ),
              ],
              onChanged: (day) {
                if (day != null) setState(() => _selectedDay = day);
              },
            ),
          ],
          const SizedBox(height: 16),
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
              _buildSessionFilterChip('Tout', _SessionFilter.all),
              _buildSessionFilterChip('Cours', _SessionFilter.lecture),
              _buildSessionFilterChip('TD', _SessionFilter.tutorial),
              _buildSessionFilterChip('TP', _SessionFilter.practical),
            ],
          ),
          const SizedBox(height: 18),
          if (sessions.isEmpty)
            const Text(
              'Aucune séance pour cette sélection.',
              style: TextStyle(color: UmpCampusColors.textMuted),
            )
          else
            for (final day in _orderedSelectedDays)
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

  List<ScheduledSession> _visibleSessionsForDate(DateTime day) {
    if (day.weekday > DateTime.friday) return const [];
    final weekday = Weekday.values[day.weekday - 1];
    return _visibleSessions.where((session) => session.day == weekday).toList();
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
          final sessions = _visibleSessionsForDate(date);
          final selected = _selectedDate != null && isSameDay(_selectedDate, date);
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _selectedDate = date;
              _focusedDay = date;
              _weeklyView = false;
              if (date.weekday <= DateTime.saturday) {
                _selectedDay = Weekday.values[date.weekday - 1];
              }
              _filterSemester = _defaultSemesterFor(date);
            }),
            child: Container(
              width: 66,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: selected ? UmpCampusColors.darkBrown : UmpCampusColors.iconBadgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_weekdayShort[date.weekday - 1], style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textMuted, fontSize: 11)),
                  Text('${date.day}', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.textPrimary, fontWeight: FontWeight.w800)),
                  Text('${sessions.length} séances', style: TextStyle(color: selected ? Colors.white : UmpCampusColors.accentOrange, fontSize: 9)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static const _weekdayShort = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

  int? _defaultSemesterFor(DateTime date) => switch (AcademicCalendar.periodFor(date)) {
    AcademicPeriod.autumn => 1,
    AcademicPeriod.spring => 2,
    AcademicPeriod.exams || AcademicPeriod.summerExams => null,
  };

  Widget _buildSessionFilterChip(String label, _SessionFilter filter) {
    return FilterChip(
      label: Text(label),
      selected: _sessionFilter == filter,
      onSelected: (_) => setState(() => _sessionFilter = filter),
    );
  }
}

class _ResultMessage extends StatelessWidget {
  const _ResultMessage({
    required this.icon,
    required this.message,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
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
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
