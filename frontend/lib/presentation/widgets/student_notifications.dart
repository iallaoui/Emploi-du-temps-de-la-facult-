import 'package:material_ui/material_ui.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_client.dart';
import '../../data/notification_repository.dart';
export '../../data/notification_repository.dart' show Notice;

final campusNavigator = GlobalKey<NavigatorState>();

class StudentNotifications extends StatefulWidget {
  const StudentNotifications({
    super.key,
    required this.account,
    required this.child,
  });
  final String? account;
  final Widget child;

  @override
  State<StudentNotifications> createState() => _StudentNotificationsState();
}

class _StudentNotificationsState extends State<StudentNotifications> {
  NotificationRepository? repository;
  RealtimeChannel? channel;
  List<Notice> rows = const [];
  Set<String> read = {};
  int revision = 0;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(StudentNotifications oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account != widget.account) _connect();
  }

  void _connect() {
    revision++;
    if (channel != null) supabase.removeChannel(channel!);
    channel = null;
    rows = const [];
    read = {};
    failed = false;
    final account = widget.account;
    repository = null;
    if (account == null) return;
    repository = NotificationRepository.current(account);
    refresh(showCached: true);
    channel = supabase
        .channel('student-notices-$account')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'timetable_notifications',
          callback: (event) {
            if (!mounted || widget.account != account) return;
            refresh();
            final row = event.newRecord;
            if (!['students', 'all'].contains(row['audience'])) return;
            final overlay = campusNavigator.currentState?.overlay;
            if (overlay == null) return;
            showDialog<void>(
              context: overlay.context,
              builder: (ctx) => AlertDialog(
                scrollable: true,
                title: Text(row['title'] ?? 'Nouvelle annonce'),
                content: Text(row['message'] ?? ''),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Fermer'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (mounted && widget.account == account) _open();
                    },
                    child: const Text('Voir les annonces'),
                  ),
                ],
              ),
            );
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'timetable_notification_reads',
          callback: (_) {
            if (mounted && widget.account == account) refresh();
          },
        )
        .subscribe((status, error) {
          if (mounted &&
              widget.account == account &&
              status == RealtimeSubscribeStatus.subscribed) {
            refresh();
          }
        });
  }

  Future<void> refresh({bool showCached = false}) async {
    final repo = repository;
    if (repo == null) return;
    final ticket = ++revision;
    try {
      if (showCached) {
        final saved = await repo.cached();
        if (!mounted || repo != repository) return;
        if (saved != null && rows.isEmpty) {
          setState(() {
            rows = saved.rows;
            read = saved.read;
          });
        }
      }
      final result = await repo.refresh();
      if (!mounted || ticket != revision) return;
      setState(() {
        rows = result.rows;
        read = result.read;
        failed = false;
      });
    } catch (_) {
      if (mounted && ticket == revision) setState(() => failed = true);
    }
  }

  Future<void> markRead() async {
    final repo = repository;
    if (repo == null) return;
    revision++;
    final ids = rows.map((r) => r['id'] as String).toSet();
    try {
      await repo.markRead(ids);
      if (!mounted || repo != repository) return;
      setState(() => read = ids);
      await refresh();
    } catch (_) {
      if (mounted && repo == repository) setState(() => failed = true);
    }
  }

  void _open() {
    final nav = campusNavigator.currentState;
    if (nav == null) return;
    String? path;
    nav.popUntil((route) {
      path = route.settings.name;
      return true;
    });
    if (path == '/announcements') return;
    nav.pushNamed('/announcements');
  }

  @override
  void dispose() {
    if (channel != null) supabase.removeChannel(channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = rows.where((n) => !read.contains(n['id'])).length;
    return NoticeInbox(
      rows: rows,
      unread: unread,
      markRead: markRead,
      refresh: refresh,
      failed: failed,
      child: widget.child,
    );
  }
}

// Les infobulles doivent être sous le Navigator de la page.
class StudentBell extends StatelessWidget {
  const StudentBell({super.key});

  @override
  Widget build(BuildContext context) {
    final inbox = context.dependOnInheritedWidgetOfExactType<NoticeInbox>();
    final unread = inbox?.unread ?? 0;
    final onAnnouncements =
        ModalRoute.of(context)?.settings.name == '/announcements';
    return IconButton(
      color: Colors.white,
      tooltip: onAnnouncements ? 'Actualiser les annonces' : 'Annonces',
      onPressed: onAnnouncements
          ? inbox?.refresh
          : () => Navigator.pushNamed(context, '/announcements'),
      icon: Badge.count(
        count: unread,
        isLabelVisible: unread > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class NoticeInbox extends InheritedWidget {
  const NoticeInbox({
    super.key,
    required super.child,
    required this.rows,
    required this.unread,
    required this.markRead,
    required this.refresh,
    required this.failed,
  });
  final List<Notice> rows;
  final int unread;
  final VoidCallback markRead, refresh;
  final bool failed;
  static NoticeInbox of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NoticeInbox>()!;
  @override
  bool updateShouldNotify(NoticeInbox oldWidget) =>
      rows != oldWidget.rows ||
      unread != oldWidget.unread ||
      failed != oldWidget.failed;
}
