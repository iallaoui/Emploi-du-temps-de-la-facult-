import 'package:synchronized/synchronized.dart';
import 'offline_store.dart';
import 'supabase_client.dart';

typedef Notice = Map<String, dynamic>;
typedef InboxSnapshot = ({List<Notice> rows, Set<String> read});

class NotificationRepository {
  NotificationRepository(
    this.uid,
    this.account,
    this.store,
    this.fetch,
    this.acknowledge,
  );
  factory NotificationRepository.current(String account) {
    final uid = supabase.auth.currentUser!.id;
    void checkUser() {
      if (supabase.auth.currentUser?.id != uid) {
        throw StateError('Session terminée');
      }
    }

    return NotificationRepository(
      uid,
      account,
      OfflineStore.instance,
      () async {
        checkUser();
        final rows = await supabase
            .from('timetable_notifications')
            .select(
              'id, scope, title, message, created_at, timetable_notification_reads(notification_id)',
            )
            .inFilter('audience', ['students', 'all'])
            .order('created_at', ascending: false);
        checkUser();
        return rows;
      },
      (ids) async {
        checkUser();
        await supabase.rpc(
          'mark_timetable_notifications_read',
          params: {'p_ids': ids.toList()},
        );
      },
    );
  }
  final String uid, account;
  final OfflineStore store;
  final Future<List<Notice>> Function() fetch;
  final Future<void> Function(Set<String>) acknowledge;
  final _lock = Lock();
  String get _reads => 'reads_$uid';
  Future<Set<String>> _local() async =>
      (await store.load(_reads, legacyKey: 'read_notifications_$account') ?? [])
          .cast<String>()
          .toSet();

  Future<void> markRead(Set<String> ids) => _lock.synchronized(() async {
    final read = await _local()
      ..addAll(ids);
    await store.save(_reads, read.toList());
  });

  // Reads are monotone. The local difference doubles as a durable outbox.
  Future<InboxSnapshot> refresh() => _lock.synchronized(() async {
    final key = 'notifications_$uid';
    final read = await _local();
    final List<Notice> rows;
    try {
      rows = await fetch();
    } catch (_) {
      final cached = await store.load(key);
      if (cached == null) rethrow;
      return (rows: cached.cast<Notice>(), read: read);
    }
    final remote = <String>{
      for (final row in rows)
        if ((row['timetable_notification_reads'] as List).isNotEmpty)
          row['id'] as String,
    };
    final visible = rows.map((row) => row['id'] as String).toSet();
    read.addAll(remote);
    await store.save(_reads, read.toList());
    await store.save(key, rows);
    final pending = read.intersection(visible).difference(remote);
    if (pending.isNotEmpty) await acknowledge(pending);
    return (rows: rows, read: read);
  });
}
