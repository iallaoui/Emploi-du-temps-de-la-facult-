import '../widgets/service_tile.dart';
import '../widgets/campus_card.dart';
import '../widgets/generated_planning.dart';
import '../widgets/change_review_card.dart';
import 'package:flutter/foundation.dart';
import 'package:emploi_du_temps_frontend/domain/entities/weekly_timetable.dart';
import 'package:material_ui/material_ui.dart';
import '../../domain/usecases/academic_calendar.dart';

import '../../data/auth/demo_auth_repository.dart';
import '../../domain/usecases/generate_periods.dart';
import '../../data/supabase_timetable_repository.dart';
import '../widgets/ump_logo.dart';

class TimetableGeneratorPage extends StatefulWidget {
  const TimetableGeneratorPage({super.key});

  @override
  State<TimetableGeneratorPage> createState() => _TimetableGeneratorPageState();
}

class _TimetableGeneratorPageState extends State<TimetableGeneratorPage> {
  List<ScheduledSession>? _schedule;
  String? _errorMessage;

  bool _loadingSelection = true;
  bool _isGenerating = false;
  final _timetableRepository = SupabaseTimetableRepository();
  List<TeachingAssignment> _assignments = const [];
  Map<String, List<String>> _groupsByProgram = const {};
  List<CampusRoom> _rooms = const [];
  List<Map<String, dynamic>> _pendingChanges = const [];

  late final VoidCallback _stopWatching;
  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadGeneratorData();
    _refreshPlanning();
    _stopWatching = _timetableRepository.watch(
      'generator-changes',
      _refreshPlanning,
      onReconnect: _loadGeneratorData,
    );
  }

  void _refreshPlanning() {
    _loadPendingChanges();
    _loadExistingSchedule();
  }

  Future<void> _loadExistingSchedule() async {
    try {
      final sessions = await _timetableRepository.sessions();
      if (!mounted || _isGenerating) return;
      setState(() {
        _schedule = sessions.isEmpty ? null : sessions;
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

  Future<void> _generateSchedule() async {
    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      final result = await compute(generatePeriods, (
        assignments: _assignments,
        groups: _groupsByProgram,
        rooms: _rooms,
      ));
      if (!mounted) return;
      if (result == null) {
        setState(
          () => _errorMessage =
              'Impossible de générer les deux périodes avec les ressources disponibles.',
        );
        return;
      }
      final year = AcademicCalendar.schoolYearLabel(DateTime.now());
      await _timetableRepository.replaceGeneratedPlannings(
        oddName: 'Planning semestres impairs $year',
        oddSessions: result.odd,
        evenName: 'Planning semestres pairs $year',
        evenSessions: result.even,
      );
      if (!mounted) return;
      setState(() => _schedule = [...result.odd, ...result.even]);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Planning publié pour les deux périodes.'),
        ),
      );
    } on ArgumentError {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Vérifiez les salles et les groupes des filières.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Publication impossible. Vérifiez la connexion et réessayez.',
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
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
            label: MediaQuery.sizeOf(context).width >= 520
                ? const Text('Demandes')
                : const SizedBox.shrink(),
          ),
          LogoutButton(compact: MediaQuery.sizeOf(context).width < 520),
          const SizedBox(width: 8),
        ],
      ),
      body: CampusBody(
        children: [
          _buildIntroduction(),
          _buildPendingChanges(),
          if (_errorMessage != null) CampusNotice(_errorMessage!),
          if (_schedule != null)
            GeneratedPlanning(
              generating: _isGenerating,
              schedule: _schedule!,
              assignments: _assignments,
            )
          else if (_errorMessage == null &&
              !_loadingSelection &&
              !_isGenerating)
            const CampusNotice(
              'Aucun planning publié. Lancez la génération.',
              error: false,
            ),
        ],
      ),
    );
  }

  Widget _buildPendingChanges() {
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Demandes de changement',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              if (_pendingChanges.isNotEmpty)
                CircleAvatar(
                  radius: 14,
                  child: Text('${_pendingChanges.length}'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_pendingChanges.isEmpty)
            const Text(
              'Aucune demande en attente.',
              style: TextStyle(color: UmpCampusColors.textMuted),
            )
          else
            for (final change in _pendingChanges)
              ChangeReviewCard(
                key: ValueKey(change["id"]),
                change: change,
                onReviewed: _refreshPlanning,
              ),
        ],
      ),
    );
  }

  Widget _buildIntroduction() {
    return CampusCard(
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
            onPressed: _loadingSelection || _isGenerating
                ? null
                : _generateSchedule,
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
}
