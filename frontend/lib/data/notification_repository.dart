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
            .order('created_at', ascending: false)
            .timeout(const Duration(seconds: 12));
        checkUser();
        return rows;
      },
      (ids) async {
        checkUser();
        await supabase
            .rpc(
              'mark_timetable_notifications_read',
              params: {'p_ids': ids.toList()},
            )
            .timeout(const Duration(seconds: 12));
      },
    );
  }
  final String uid, account;
  final OfflineStore store;
  final Future<List<Notice>> Function() fetch;
  final Future<void> Function(Set<String>) acknowledge;
  final _lock = Lock();
  final _refreshLock = Lock();
  String get _notifications => 'notifications_$uid';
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

  Future<InboxSnapshot?> cached() => _lock.synchronized(() async {
    final rows = await store.tryLoad(
      _notifications,
      (data) => data.cast<Notice>(),
    );
    if (rows == null) return null;
    return (rows: rows, read: await _local());
  });

  // Le réseau ne doit pas bloquer la lecture locale des annonces.
  Future<InboxSnapshot> refresh({bool requireOnline = false}) =>
      _refreshLock.synchronized(() async {
        final List<Notice> rows;
        try {
          rows = await fetch();
        } catch (error) {
          if (requireOnline || !isConnectionError(error)) rethrow;
          final previous = await cached();
          if (previous == null) rethrow;
          return previous;
        }
        final remote = <String>{
          for (final row in rows)
            if ((row['timetable_notification_reads'] as List).isNotEmpty)
              row['id'] as String,
        };
        final visible = rows.map((row) => row['id'] as String).toSet();
        final read = await _lock.synchronized(() async {
          final local = await _local()
            ..addAll(remote);
          await store.save(_reads, local.toList());
          await store.save(_notifications, rows);
          return local;
        });
        final pending = read.intersection(visible).difference(remote);
        if (pending.isNotEmpty) await acknowledge(pending);
        return (rows: rows, read: read);
      });
}
