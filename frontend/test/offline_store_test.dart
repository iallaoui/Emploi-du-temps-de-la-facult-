import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:emploi_du_temps_frontend/data/offline_store.dart';
import 'package:emploi_du_temps_frontend/data/notification_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late OfflineStore first, second;
  late Directory dir;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'profile_a': '{"role":"student"}'});
    dir = await Directory.systemTemp.createTemp('planning');
    first = OfflineStore(factory: databaseFactoryFfi, path: '${dir.path}/a.db');
    second = OfflineStore(
      factory: databaseFactoryFfi,
      path: '${dir.path}/b.db',
    );
  });
  tearDown(() async {
    await first.close();
    await second.close();
    await dir.delete(recursive: true);
  });
  test('SQLite v1 conserve les listes vides et l’ordre des séances', () async {
    final db = await databaseFactoryFfi.openDatabase(
      first.path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE entries (bucket TEXT, position INTEGER, payload TEXT)',
          );
          await db.execute('''INSERT INTO entries VALUES
        ('planning', -1, 'null'), ('vide', -1, 'null'),
        ('planning', 1, '{"id":2}'), ('planning', 0, '{"id":1}')''');
        },
      ),
    );
    await db.close();
    expect(await first.load('planning'), [
      {'id': 1},
      {'id': 2},
    ]);
    expect(await first.load('vide'), isEmpty);
    await first.save('planning', [3]);
    await first.close();
    expect(await first.load('planning'), [3]);
  });

  test('Migration du profil et remplacement atomique du planning', () async {
    expect((await first.load('profile_a'))!.single['role'], 'student');
    expect(await first.load('profile_b'), isNull);
    await first.save('sessions', [1, 2]);
    await first.close();
    expect(await first.load('sessions'), [1, 2]);
    await first.save('sessions', []);
    expect(await first.load('sessions'), isEmpty);
    await first.remove('profile_a');
    expect(await first.load('profile_a'), isNull);
  });
  test(
    'Lecture hors ligne, redémarrage et synchronisation entre deux appareils',
    () async {
      final remote = <String>{};
      var online = true;
      NotificationRepository client(OfflineStore db) => NotificationRepository(
        'u',
        'student',
        db,
        () async {
          if (!online) throw const SocketException('offline');
          return [
            for (final id in ['a', 'b'])
              {
                'id': id,
                'timetable_notification_reads': [
                  if (remote.contains(id)) {'notification_id': id},
                ],
              },
          ];
        },
        (ids) async {
          remote.addAll(ids);
        },
      );
      await client(first).refresh();
      online = false;
      await client(first).markRead({'a'});
      await first.close();
      expect((await client(first).refresh()).read, {'a'});
      expect(remote, isEmpty);
      online = true;
      await client(first).refresh();
      expect((await client(second).refresh()).read, {'a'});
      await client(second).markRead({'b'});
      await client(second).refresh();
      expect((await client(first).refresh()).read, {'a', 'b'});
    },
  );
}
