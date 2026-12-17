import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:emploi_du_temps_frontend/data/auth/demo_auth_repository.dart';
import 'package:emploi_du_temps_frontend/data/notification_repository.dart';
import 'package:emploi_du_temps_frontend/data/offline_store.dart';
import 'package:emploi_du_temps_frontend/data/supabase_timetable_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  for (final role in ['student', 'professor']) {
    test('Première connexion puis redémarrage hors ligne ($role)', () async {
      SharedPreferences.setMockInitialValues({});
      final dir = await Directory.systemTemp.createTemp('campus');
      await databaseFactory.setDatabasesPath(dir.path);
      addTearDown(() async {
        await OfflineStore.instance.close();
        await Supabase.instance.dispose();
        await dir.delete(recursive: true);
      });
      var online = true;
      final network = Completer<void>();
      final requests = <String>[];
      Future<http.Response> respond(http.Request request) async {
        final path = request.url.pathSegments.last;
        requests.add(path);
        if (!online) {
          await network.future;
          throw const SocketException('offline');
        }
        final data = switch (path) {
          'token' => {
            'access_token': 'mock',
            'refresh_token': 'mock',
            'token_type': 'bearer',
            'user': {
              'id': 'uid',
              'aud': 'authenticated',
              'created_at': '2026-01-01',
            },
          },
          'resolve_current_identity' => {
            'account_id': 'demo',
            'name': 'Demo',
            'role': role,
            'group_code': 'INFO-G1',
            'semester_number': 1,
          },
          'timetable_sessions' => [
            {
              'id': 's1',
              'module_code': 'ALG',
              'semester_number': 1,
              'professor_code': 'demo',
              'program_codes': ['INFO'],
              'weekday': 2,
              'starts_at': '08:00',
              'ends_at': '10:00',
              'room_code': 'A1',
              'kind': 'lecture',
            },
          ],
          'timetable_session_changes' => [],
          'timetable_notifications' => [
            {
              'id': 'n1',
              'title': 'Changement',
              'timetable_notification_reads': [],
            },
          ],
          'logout' => {},
          _ => throw StateError(path),
        };
        return http.Response(
          jsonEncode(data),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }

      Future<void> start() async {
        await Supabase.initialize(
          url: 'https://example.invalid',
          publishableKey: 'mock',
          httpClient: MockClient(respond),
          authOptions: const FlutterAuthClientOptions(
            detectSessionInUri: false,
          ),
        );
      }

      await start();
      final first = DemoAuthRepository();
      final profile = await first.signIn(identifier: 'demo', password: 'demo');
      expect(profile?.role.name, role);
      expect(first.offlineReady, isTrue);
      expect(requests.contains('timetable_notifications'), role == 'student');
      await OfflineStore.instance.close();
      await Supabase.instance.dispose();
      expect(await File('${dir.path}/campus.db').exists(), isTrue);

      online = false;
      requests.clear();
      await start();
      final restored = DemoAuthRepository();
      expect((await restored.restoreSession())?.role.name, role);
      expect(requests, isEmpty);
      if (role == 'student') {
        final inbox = await NotificationRepository.current('demo').cached();
        expect(inbox?.rows.single['title'], 'Changement');
      }
      final planning = SupabaseTimetableRepository();
      final displayed = Completer<String>();
      final result = planning.sessions(
        onCached: (rows) => displayed.complete(rows.single.room.code),
      );
      expect(await displayed.future.timeout(const Duration(seconds: 2)), 'A1');
      network.complete();
      expect((await result).single.session.moduleCode, 'ALG');
      expect(planning.fromCache, isTrue);
      online = true;
      await restored.signOut();
      expect(await restored.restoreSession(), isNull);
    });
  }
}
