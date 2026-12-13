import 'package:emploi_du_temps_frontend/data/datasources/mock_scolarite_data_source.dart';
import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/data/timetable_schedule_service.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:flutter/material.dart';

import '../widgets/scheduled_session_card.dart';
import '../widgets/ump_logo.dart';

class ProfessorAgendaPage extends StatefulWidget {
  const ProfessorAgendaPage({super.key});

  @override
  State<ProfessorAgendaPage> createState() => _ProfessorAgendaPageState();
}

class _ProfessorAgendaPageState extends State<ProfessorAgendaPage> {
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

  final List<ScheduledSession>? _schedule = generateDemoTimetable();
  final List<String> _teacherIds =
      MockScolariteDataSource.assignments
          .map((assignment) => assignment.teacherId)
          .toSet()
          .toList()
        ..sort();
  String _selectedTeacherId =
      MockScolariteDataSource.assignments.first.teacherId;
  Weekday _selectedDay = Weekday.monday;
  bool _weeklyView = true;

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isProfessor == true &&
        _teacherIds.contains(profile!.accountId)) {
      _selectedTeacherId = profile.accountId;
    }
  }

  String get _selectedTeacherName =>
      MockScolariteDataSource().profileFor(_selectedTeacherId)?.name ??
      _selectedTeacherId;

  List<ScheduledSession> get _sessions => (_schedule ?? []).where((scheduled) {
    return scheduled.session.teacherId == _selectedTeacherId &&
        (_weeklyView || scheduled.day == _selectedDay);
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Mon agenda professeur'),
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
                if (_schedule == null)
                  _buildEmptyState('Impossible de générer les séances.')
                else
                  _buildAgenda(),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Séances qui me sont attribuées',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choisissez un professeur pour consulter ses cours, TD et TP.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _selectedTeacherId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Professeur',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final teacherId in _teacherIds)
                DropdownMenuItem(
                  value: teacherId,
                  child: Text(
                    MockScolariteDataSource().profileFor(teacherId)?.name ??
                        teacherId,
                  ),
                ),
            ],
            onChanged: (teacherId) {
              if (teacherId != null) {
                setState(() => _selectedTeacherId = teacherId);
              }
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'Données de démonstration',
            style: TextStyle(
              color: UmpCampusColors.textMuted,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgenda() {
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
                  Text(
                    _selectedTeacherName,
                    style: const TextStyle(
                      color: UmpCampusColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${sessions.length} séances',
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
                for (final day in _weekdays)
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
          const SizedBox(height: 18),
          if (sessions.isEmpty)
            _buildEmptyState('Aucune séance pour ce professeur.')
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
                    group:
                        session.session.group ??
                        session.session.programs.join(' + '),
                  ),
              ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        message,
        style: const TextStyle(color: UmpCampusColors.textMuted),
      ),
    );
  }
}
