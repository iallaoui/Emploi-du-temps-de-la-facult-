import 'package:emploi_du_temps_frontend/domain/entities/announcement.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../data/student_group_preferences.dart';
import '../widgets/ump_logo.dart';
import '../../data/supabase_timetable_repository.dart';
import '../../data/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum _AnnouncementType { roomChange, information }

enum _AnnouncementFilter { all, roomChanges, information }

class _AnnouncementFixture {
  const _AnnouncementFixture({required this.announcement, required this.type});

  final Announcement announcement;
  final _AnnouncementType type;
}

final _demoAnnouncements = _createDemoAnnouncements();

List<_AnnouncementFixture> _createDemoAnnouncements() {
  final now = DateTime.now();
  final expiration = DateTime(now.year + 1, now.month, now.day);

  return [
    _AnnouncementFixture(
      type: _AnnouncementType.roomChange,
      announcement: Announcement(
        id: 'demo-room-change',
        enseignantUid: 'demo-prof-1',
        titre: 'Changement de salle - TP Développement mobile',
        message:
            'Le TP de Développement mobile prévu ce jeudi se déroulera dans '
            'la salle TP-3, au lieu de TP-1.',
        filiereId: 'INFO',
        semestreId: 'S1',
        groupesCibles: const ['INFO-G1'],
        estPublie: true,
        publieLe: now.subtract(const Duration(hours: 3)),
        expireLe: expiration,
        creeLe: now.subtract(const Duration(hours: 3)),
        modifieLe: now.subtract(const Duration(hours: 3)),
      ),
    ),
    _AnnouncementFixture(
      type: _AnnouncementType.information,
      announcement: Announcement(
        id: 'demo-test-reminder',
        enseignantUid: 'demo-prof-2',
        titre: 'Rappel du contrôle continu',
        message:
            'Le contrôle continu de Bases de données aura lieu vendredi à '
            '10 h en salle SALLE-2. Merci d’arriver quelques minutes en avance.',
        filiereId: 'INFO',
        semestreId: 'S1',
        groupesCibles: const ['INFO-G1', 'INFO-G2'],
        estPublie: true,
        publieLe: now.subtract(const Duration(days: 1)),
        expireLe: expiration,
        creeLe: now.subtract(const Duration(days: 1)),
        modifieLe: now.subtract(const Duration(days: 1)),
      ),
    ),
    _AnnouncementFixture(
      type: _AnnouncementType.information,
      announcement: Announcement(
        id: 'demo-library-notice',
        enseignantUid: 'demo-prof-3',
        titre: 'Fermeture exceptionnelle de la bibliothèque',
        message:
            'La bibliothèque de la faculté sera fermée samedi pour '
            'maintenance. Les salles de cours ne sont pas concernées.',
        filiereId: 'FAC',
        semestreId: 'S1',
        groupesCibles: const ['INFO-G1', 'INFO-G2', 'SMA-G1', 'SMA-G2'],
        estPublie: true,
        publieLe: now.subtract(const Duration(days: 2)),
        expireLe: expiration,
        creeLe: now.subtract(const Duration(days: 2)),
        modifieLe: now.subtract(const Duration(days: 2)),
      ),
    ),
  ];
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  _AnnouncementFilter _filter = _AnnouncementFilter.all;
  String _query = '';
  String? _studentGroup;
  String? _preferencesError;
  bool _onlyStudentGroup = true;
  List<Map<String, dynamic>> _liveNotifications = const [];
  final _timetableRepository = SupabaseTimetableRepository();
  RealtimeChannel? _notificationChannel;
  final _studentPreferences = StudentGroupPreferences();

  @override
  void initState() {
    super.initState();
    _loadStudentGroup();
    _loadNotifications();
    _notificationChannel = supabase
        .channel('timetable-notifications-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'timetable_notifications',
          callback: (_) => _loadNotifications(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    if (_notificationChannel != null) supabase.removeChannel(_notificationChannel!);
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    try {
      final notifications = await _timetableRepository.notifications();
      if (mounted) setState(() => _liveNotifications = notifications);
    } catch (_) {}
  }

  Future<void> _loadStudentGroup() async {
    try {
      final selection = await _studentPreferences.load();
      if (!mounted) return;
      setState(() => _studentGroup = selection.groupCode);
    } on PlatformException {
      _showPreferencesError();
    } on MissingPluginException {
      _showPreferencesError();
    }
  }

  void _showPreferencesError() {
    if (!mounted) return;
    setState(() {
      _preferencesError =
          'Impossible de charger votre groupe. Toutes les annonces restent '
          'affichées.';
      _onlyStudentGroup = false;
    });
  }

  List<_AnnouncementFixture> get _filteredAnnouncements {
    final query = _query.trim().toLowerCase();
    return _demoAnnouncements.where((fixture) {
      final announcement = fixture.announcement;
      if (!announcement.estPublie ||
          !announcement.expireLe.isAfter(DateTime.now())) {
        return false;
      }

      final matchesFilter = switch (_filter) {
        _AnnouncementFilter.all => true,
        _AnnouncementFilter.roomChanges =>
          fixture.type == _AnnouncementType.roomChange,
        _AnnouncementFilter.information =>
          fixture.type == _AnnouncementType.information,
      };
      final matchesAudience =
          !_onlyStudentGroup ||
          _studentGroup == null ||
          announcement.groupesCibles.contains(_studentGroup);
      final searchableText = [
        announcement.titre,
        announcement.message,
        ...announcement.groupesCibles,
      ].join(' ').toLowerCase();

      return matchesFilter &&
          matchesAudience &&
          (query.isEmpty || searchableText.contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final announcements = _filteredAnnouncements;

    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Annonces'),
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
                _buildFilters(),
                const SizedBox(height: 18),
                for (final notification in _liveNotifications)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active_outlined),
                      title: Text(notification['title'] as String? ?? 'Notification'),
                      subtitle: Text(notification['message'] as String? ?? ''),
                    ),
                  ),
                if (announcements.isEmpty)
                  _buildEmptyState()
                else
                  for (final fixture in announcements)
                    _AnnouncementCard(fixture: fixture),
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
        runSpacing: 12,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Annonces et changements',
                style: TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Retrouvez les informations importantes de la faculté.',
                style: TextStyle(color: UmpCampusColors.textMuted),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: UmpCampusColors.iconBadgeBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 15,
                  color: UmpCampusColors.accentOrange,
                ),
                SizedBox(width: 6),
                Text(
                  'Données de démonstration',
                  style: TextStyle(
                    color: UmpCampusColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: Text(
                  _studentGroup == null
                      ? 'Mon groupe'
                      : 'Mon groupe · $_studentGroup',
                ),
                selected: _onlyStudentGroup,
                onSelected: (selected) =>
                    setState(() => _onlyStudentGroup = selected),
              ),
              FilterChip(
                label: const Text('Toutes les annonces'),
                selected: !_onlyStudentGroup,
                onSelected: (selected) =>
                    setState(() => _onlyStudentGroup = !selected),
              ),
              _buildFilterChip('Tout', _AnnouncementFilter.all),
              _buildFilterChip('Salles', _AnnouncementFilter.roomChanges),
              _buildFilterChip('Informations', _AnnouncementFilter.information),
            ],
          ),
          if (_preferencesError != null) ...[
            const SizedBox(height: 10),
            Text(
              _preferencesError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: 'Rechercher une annonce ou un groupe',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      onPressed: () => setState(() => _query = ''),
                      icon: const Icon(Icons.close),
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, _AnnouncementFilter filter) {
    return FilterChip(
      label: Text(label),
      selected: _filter == filter,
      onSelected: (_) => setState(() => _filter = filter),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 38,
            color: UmpCampusColors.textMuted,
          ),
          SizedBox(height: 10),
          Text(
            'Aucune annonce ne correspond à votre recherche.',
            textAlign: TextAlign.center,
            style: TextStyle(color: UmpCampusColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.fixture});

  final _AnnouncementFixture fixture;

  @override
  Widget build(BuildContext context) {
    final announcement = fixture.announcement;
    final isRoomChange = fixture.type == _AnnouncementType.roomChange;
    final icon = isRoomChange
        ? Icons.meeting_room_outlined
        : Icons.campaign_outlined;
    final category = isRoomChange ? 'Changement de salle' : 'Information';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: UmpCampusColors.iconBadgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: UmpCampusColors.accentOrange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      announcement.titre,
                      style: const TextStyle(
                        color: UmpCampusColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: UmpCampusColors.iconBadgeBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(
                          color: UmpCampusColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  announcement.message,
                  style: const TextStyle(
                    color: UmpCampusColors.textMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MetadataLabel(
                      icon: Icons.schedule_outlined,
                      text: 'Publié le ${_formatDate(announcement.publieLe)}',
                    ),
                    _MetadataLabel(
                      icon: Icons.groups_outlined,
                      text: _audienceLabel(announcement.groupesCibles),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _audienceLabel(List<String> groups) =>
      groups.length > 2 ? 'Tous les groupes' : groups.join(', ');

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} à $hour:$minute';
  }
}

class _MetadataLabel extends StatelessWidget {
  const _MetadataLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: UmpCampusColors.textMuted),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: UmpCampusColors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
