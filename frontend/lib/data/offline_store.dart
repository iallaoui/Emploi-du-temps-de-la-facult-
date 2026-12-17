import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class OfflineStore {
  OfflineStore({this.factory, this.path = 'campus.db'});
  static final instance = OfflineStore();
  final DatabaseFactory? factory;
  final String path;
  Future<Database>? _opening;

  static const _schema =
      'CREATE TABLE cache (key TEXT PRIMARY KEY, value TEXT NOT NULL)';

  Future<Database> get _db async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      // Réessayer au prochain accès après une erreur temporaire d’ouverture.
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() => (factory ?? databaseFactory).openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 2,
      onCreate: (db, _) => db.execute(_schema),
      onUpgrade: (db, old, _) async {
        // La version 1 stockait une ligne par élément et un en-tête en position -1.
        await db.execute(_schema);
        await db.execute('''
          INSERT INTO cache
          SELECT bucket, '[' || coalesce(group_concat(item), '') || ']'
          FROM (SELECT bucket, CASE WHEN position >= 0 THEN payload END AS item
                FROM entries ORDER BY bucket, position)
          GROUP BY bucket
        ''');
        await db.execute('DROP TABLE entries');
      },
    ),
  );

  // Une panne du stockage local ne doit pas invalider une réponse du serveur.
  Future<bool> trySave(String key, List rows) async {
    try {
      await save(key, rows);
      return true;
    } catch (error) {
      debugPrint('Écriture du cache indisponible (${error.runtimeType})');
      return false;
    }
  }

  Future<List?> tryLoad(String key) async {
    try {
      return await load(key);
    } catch (error) {
      debugPrint('Lecture du cache indisponible (${error.runtimeType})');
      return null;
    }
  }

  Future<void> save(String key, List rows) async {
    final value = jsonEncode(rows);
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).setString(key, value);
    } else {
      await (await _db).execute('INSERT OR REPLACE INTO cache VALUES (?, ?)', [
        key,
        value,
      ]);
    }
  }

  Future<List?> load(String key, {String? legacyKey}) async {
    if (!kIsWeb) {
      final rows = await (await _db).query(
        'cache',
        where: 'key = ?',
        whereArgs: [key],
      );
      if (rows.isNotEmpty) return jsonDecode(rows.single['value'] as String);
    }
    final prefs = await SharedPreferences.getInstance();
    final source = prefs.containsKey(key) ? key : legacyKey;
    if (source == null) return null;
    final raw = prefs.get(source);
    if (raw == null) return null;
    final data = raw is String ? jsonDecode(raw) : raw;
    final rows = data is List ? data : [data];
    if (!kIsWeb || source != key) {
      await save(key, rows);
      await prefs.remove(source);
    }
    return rows;
  }

  Future<void> remove(String key) async {
    if (!kIsWeb) {
      await (await _db).delete('cache', where: 'key = ?', whereArgs: [key]);
    }
    await (await SharedPreferences.getInstance()).remove(key);
  }

  Future<void> close() async {
    final db = await _opening;
    await db?.close();
    _opening = null;
  }
}
