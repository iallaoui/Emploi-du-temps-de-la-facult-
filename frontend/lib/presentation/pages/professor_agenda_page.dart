import '../../data/supabase_client.dart';
import '../widgets/campus_card.dart';
import '../widgets/session_change_dialog.dart';
import '../../domain/usecases/calendar_occurrences.dart';
import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/data/supabase_timetable_repository.dart';
import 'package:emploi_du_temps_frontend/domain/usecases/academic_calendar.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/planning_panel.dart';
import '../widgets/ump_logo.dart';

class ProfessorAgendaPage extends StatefulWidget {
  const ProfessorAgendaPage({super.key});

  @override
  State<ProfessorAgendaPage> createState() => _ProfessorAgendaPageState();
}

class _ProfessorAgendaPageState extends State<ProfessorAgendaPage> {
  final _timetableRepository = SupabaseTimetableRepository();
  List<ScheduledSession>? _schedule;
  bool _loading = true;
  String? _errorMessage;
  String _selectedTeacherId = '';
  bool _weeklyView = true;
  late final VoidCallback _stopWatching;
  DateTime _focusedDay = DateTime.now();

  String _filterProgram = 'ALL';
  int? _filterSemester;
  List<Map<String, dynamic>> _myChangeRequests = const [];

  @override
  void initState() {
    super.initState();
    final profile = DemoAuthRepository.instance.currentProfile;
    if (profile?.isProfessor == true) {
      _selectedTeacherId = profile!.accountId;
    }
    _loadSchedule();
    _loadMyChangeRequests();
    _stopWatching = _timetableRepository.watch('professor-timetable-live', () {
      _loadSchedule();
      _loadMyChangeRequests();
    });
  }

  Future<void> _loadMyChangeRequests() async {
    try {
      final requests = await _timetableRepository.myChangeRequests();
      if (mounted) setState(() => _myChangeRequests = requests);
    } catch (_) {}
  }

  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final schedule = await _timetableRepository.sessions(
        onCached: _loading ? _showSchedule : null,
      );
      _showSchedule(schedule);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = serviceError(error);
        _loading = false;
      });
    }
  }

  void _showSchedule(List<ScheduledSession> schedule) {
    if (!mounted) return;
    setState(() {
      _schedule = schedule;
      _errorMessage = null;
      _loading = false;
    });
  }

  String get _selectedTeacherName =>
      DemoAuthRepository.instance.currentProfile?.name ?? _selectedTeacherId;

  Future<void> _requestChange(ScheduledSession scheduled) =>
      showSessionChangeDialog(
        context,
        scheduled,
        _focusedDay,
        _timetableRepository,
        () async {
          await _loadSchedule();
          if (mounted) await _loadMyChangeRequests();
        },
      );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Mon agenda professeur'),
      ),
      body: CampusBody(
        children: [
          _buildHeader(),
          if (_timetableRepository.fromCache && _errorMessage == null)
            const CampusNotice(
              'Dernier planning enregistré sur cet appareil.',
              error: false,
            ),
          if (_myChangeRequests.isNotEmpty) _buildChangeRequests(),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null)
            CampusNotice(
              _errorMessage!,
              onRetry: () {
                setState(() => _loading = true);
                _loadSchedule();
                _loadMyChangeRequests();
              },
            )
          else
            _buildAgenda(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return CampusCard(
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
            'Voici uniquement vos cours, TD et TP attribués.',
            style: TextStyle(color: UmpCampusColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 18),
          PlanningFilters(
            program: _filterProgram,
            semester: _filterSemester,
            onProgram: (value) => setState(() => _filterProgram = value),
            onSemester: (value) => setState(() => _filterSemester = value),
            programs: {
              for (final item in _schedule ?? const <ScheduledSession>[])
                ...item.session.programs,
            }.toList()..sort(),
            semesters: {
              for (final item in _schedule ?? const <ScheduledSession>[])
                item.session.semester,
            }.toList()..sort(),
          ),
          const SizedBox(height: 8),
          const Text(
            'Filtrez vos séances par filière et semestre.',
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

  Widget _buildChangeRequests() {
    String statusLabel(String? status) => switch (status) {
      'approved' => 'Acceptée',
      'rejected' => 'Refusée',
      _ => 'En attente',
    };
    return CampusCard(
      padding: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mes demandes de changement',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 270,
            child: ListView.builder(
              itemCount: _myChangeRequests.length,
              itemBuilder: (context, index) {
                final request = _myChangeRequests[index];
                final status = request['status'] as String?;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${request['scope'] == 'permanent' ? 'Définitive' : 'Temporaire'} · ${request['room_code'] ?? 'Salle non précisée'}',
                  ),
                  trailing: Text(
                    statusLabel(status),
                    style: TextStyle(
                      color: status == 'approved'
                          ? Colors.green
                          : status == 'rejected'
                          ? Colors.red
                          : UmpCampusColors.accentOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgenda() => PlanningPanel(
    title: _selectedTeacherName,
    onEdit: _requestChange,
    day: _focusedDay,
    weekly: _weeklyView,
    sessions: _sessionsForDate,
    onChanged: (day, weekly) => setState(() {
      _focusedDay = day;
      _weeklyView = weekly;
      if (_filterSemester != null &&
          !AcademicCalendar.semesterIsActive(_filterSemester!, day)) {
        _filterSemester = null;
      }
    }),
  );

  List<ScheduledSession> _sessionsForDate(DateTime day) =>
      occurrencesOn(_schedule ?? const [], day).where((scheduled) {
        return scheduled.session.teacherId == _selectedTeacherId &&
            (_filterProgram == 'ALL' ||
                scheduled.session.programs.contains(_filterProgram)) &&
            (_filterSemester == null ||
                scheduled.session.semester == _filterSemester);
      }).toList();
}
