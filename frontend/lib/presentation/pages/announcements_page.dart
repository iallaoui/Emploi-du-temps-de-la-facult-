import 'package:material_ui/material_ui.dart';
import '../widgets/ump_logo.dart';
import '../widgets/student_notifications.dart';

String noticeType(Notice row) {
  if ((row['title'] as String? ?? '').toLowerCase().contains('annul')) {
    return 'Annulation';
  }
  return row['scope'] == 'permanent' ? 'Définitif' : 'Temporaire';
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});
  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  String filter = 'Tout';
  String query = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inbox = NoticeInbox.of(context);
    // Les annonces peuvent arriver après l'ouverture ou pendant une alerte.
    if (ModalRoute.isCurrentOf(context) != true ||
        inbox.unread == 0 ||
        inbox.failed) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      final current = context.getInheritedWidgetOfExactType<NoticeInbox>();
      if (current == inbox) inbox.markRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final inbox = NoticeInbox.of(context);
    final rows = inbox.rows
        .where(
          (row) =>
              (filter == 'Tout' || filter == noticeType(row)) &&
              "${row['title']} ${row['message']}".toLowerCase().contains(query),
        )
        .toList();
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Annonces'),
        actions: const [StudentBell()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rows.length + 1,
            itemBuilder: (context, index) {
              if (index > 0) {
                return _LiveNotificationCard(notification: rows[index - 1]);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Rechercher une annonce',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) =>
                        setState(() => query = value.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final type in [
                        'Tout',
                        'Temporaire',
                        'Définitif',
                        'Annulation',
                      ])
                        ChoiceChip(
                          label: Text(type),
                          selected: type == filter,
                          onSelected: (_) => setState(() => filter = type),
                        ),
                    ],
                  ),
                  if (inbox.failed)
                    TextButton(
                      onPressed: inbox.refresh,
                      child: const Text('Chargement impossible. Réessayer'),
                    )
                  else if (rows.isEmpty)
                    const Text(
                      'Aucune annonce à afficher.',
                      textAlign: TextAlign.center,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LiveNotificationCard extends StatelessWidget {
  const _LiveNotificationCard({required this.notification});

  final Map<String, dynamic> notification;

  @override
  Widget build(BuildContext context) {
    final title = notification['title'] as String? ?? 'Notification';
    final message = notification['message'] as String? ?? '';
    final type = noticeType(notification);
    final titleLower = title.toLowerCase();
    final icon = titleLower.contains('annul')
        ? Icons.event_busy_outlined
        : titleLower.contains('salle')
        ? Icons.meeting_room_outlined
        : Icons.campaign_outlined;
    final published =
        notification['created_at'] ?? notification['published_at'];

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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: UmpCampusColors.iconBadgeBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: UmpCampusColors.accentOrange),
          ),
          const SizedBox(width: 16),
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
                      title,
                      style: const TextStyle(
                        color: UmpCampusColors.textPrimary,
                        fontSize: 17,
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
                        type,
                        style: const TextStyle(
                          color: UmpCampusColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  message,
                  style: const TextStyle(
                    color: UmpCampusColors.textMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                _MetadataLabel(
                  icon: Icons.schedule_outlined,
                  text: 'Publié le ${_formatDate(published)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDate(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (parsed == null) return 'date inconnue';
    final day = parsed.day.toString().padLeft(2, '0');
    final month = parsed.month.toString().padLeft(2, '0');
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return '$day/$month/${parsed.year} à $hour:$minute';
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
