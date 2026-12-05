import 'package:emploi_du_temps_de_la_faculte/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/entities/weekly_timetable.dart';
import 'package:emploi_du_temps_de_la_faculte/domain/usecases/generate_timetable.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/student_group_preferences.dart';
import '../widgets/ump_logo.dart';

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
  List<ScheduledSession>? _schedule;
  String? _errorMessage;
  String? _preferencesError;
  bool _loadingSelection = true;
  final _studentPreferences = StudentGroupPreferences();

  List<Weekday> get _orderedSelectedDays =>
      Weekday.values.where(_selectedDays.contains).toList();

  @override
  void initState() {
    super.initState();
    _loadSavedSelection();
  }

  Future<void> _loadSavedSelection() async {
    try {
      final selection = await _studentPreferences.load();
      if (!mounted) return;
      setState(() {
        _selectedProgram = selection.programCode;
        _selectedGroup = selection.groupCode;
        _loadingSelection = false;
      });
    } on PlatformException {
      _showPreferencesLoadError();
    } on MissingPluginException {
      _showPreferencesLoadError();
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
      return session.programs.contains(_selectedProgram) &&
          (session.group == null || session.group == _selectedGroup);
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

  void _generateSchedule() {
    if (_selectedDays.isEmpty) {
      setState(() {
        _schedule = null;
        _errorMessage =
            'Sélectionnez au moins un jour pour générer le planning.';
      });
      return;
    }

    final result = generateTimetable(
      assignments: MockScolariteDataSource.assignments,
      groupsByProgram: MockScolariteDataSource.groupsByProgram,
      rooms: MockScolariteDataSource.rooms,
      days: _orderedSelectedDays,
    );

    setState(() {
      _schedule = result;
      _errorMessage = result == null
          ? 'Aucun planning ne respecte ces contraintes. Essayez d’ajouter des jours.'
          : null;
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
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Génération du planning'),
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
                _buildControls(),
                const SizedBox(height: 24),
                _buildResults(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: const Column(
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
            'Choisissez une filière, un groupe et les jours disponibles. '
            'L’algorithme répartit automatiquement les cours, les salles et '
            'les enseignants sans chevauchement.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    final selectedProgram = MockScolariteDataSource.programs.firstWhere(
      (program) => program.code == _selectedProgram,
    );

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
          ),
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
                    ? 'Chargement du groupe...'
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
                onSelectionChanged: (selection) =>
                    setState(() => _weeklyView = selection.first),
              ),
            ],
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
                  _SessionCard(scheduled: session, group: _selectedGroup),
              ],
        ],
      ),
    );
  }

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

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.scheduled, required this.group});

  final ScheduledSession scheduled;
  final String group;

  @override
  Widget build(BuildContext context) {
    final session = scheduled.session;
    final module =
        MockScolariteDataSource.catalog[session.moduleCode]?.title ??
        session.moduleCode;
    final teacher = session.teacherId == null
        ? 'Enseignant non attribué'
        : MockScolariteDataSource().profileFor(session.teacherId!)?.name ??
              session.teacherId!;
    final kind = switch (session.kind) {
      SessionKind.lecture => 'Cours',
      SessionKind.tutorial => 'TD',
      SessionKind.practical => 'TP',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: UmpCampusColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: UmpCampusColors.iconBadgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: UmpCampusColors.accentOrange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module,
                  style: const TextStyle(
                    color: UmpCampusColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$kind · ${session.group ?? group} · $teacher',
                  style: const TextStyle(
                    color: UmpCampusColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${scheduled.hours.startHour}:00–${scheduled.hours.endHour}:00',
                style: const TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                scheduled.room.code,
                style: const TextStyle(
                  color: UmpCampusColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
