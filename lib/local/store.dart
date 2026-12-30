import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../api/models.dart';

/// What the phone keeps for itself: trail points waiting to be sent, today's
/// shops for no signal, and visits made without signal. Nothing here is a
/// record of its own: the server's is the record, and this is wiped on
/// sign-out.
class LocalStore {
  LocalStore._(this._db);
  final Database _db;

  static LocalStore? _open;

  static Future<LocalStore> open() async {
    final ready = _open;
    if (ready != null) return ready;
    final db = await openDatabase(
      p.join(await getDatabasesPath(), 'iraj_core.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE points (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'at TEXT NOT NULL, lat REAL NOT NULL, lng REAL NOT NULL, accuracy REAL)',
        );
        await db.execute(
          'CREATE TABLE visits (key TEXT PRIMARY KEY, body TEXT NOT NULL, '
          'state TEXT NOT NULL, why TEXT, shop_name TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    return _open = LocalStore._(db);
  }

  // --- The trail -----------------------------------------------------------

  Future<void> addPoint(DateTime at, double lat, double lng, double? accuracy) =>
      _db.insert('points', {
        'at': at.toUtc().toIso8601String(),
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
      });

  /// The oldest points not yet sent, at most [limit] (the API takes 500).
  Future<List<({int id, Json point})>> waitingPoints({int limit = 500}) async {
    final rows = await _db.query('points', orderBy: 'id', limit: limit);
    return [
      for (final r in rows)
        (
          id: r['id'] as int,
          point: {
            'at': r['at'],
            'lat': r['lat'],
            'lng': r['lng'],
            'accuracyM': r['accuracy'],
          },
        ),
    ];
  }

  Future<void> forgetPoints(List<int> ids) async {
    if (ids.isEmpty) return;
    await _db.delete(
      'points',
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
  }

  Future<int> countPoints() async =>
      Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM points')) ?? 0;

  // --- Today's copy for no signal -----------------------------------------

  /// Keeps today's copy, with how far the phone's clock is from the server's.
  Future<void> keepCopy(Json copy, int serverNowMs) async {
    final offset = serverNowMs - DateTime.now().millisecondsSinceEpoch;
    await _db.insert('kv', {'key': 'copy', 'value': jsonEncode(copy)},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await _db.insert('kv', {'key': 'clock_offset', 'value': '$offset'},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Json?> copy() async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: ['copy']);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value'] as String) as Json;
  }

  /// Now by the server's clock, as the phone reckons it.
  Future<int> serverNow() async {
    final rows =
        await _db.query('kv', where: 'key = ?', whereArgs: ['clock_offset']);
    final offset = rows.isEmpty ? 0 : int.parse(rows.first['value'] as String);
    return DateTime.now().millisecondsSinceEpoch + offset;
  }

  // --- Visits made without signal -----------------------------------------

  Future<void> queueVisit(Json visit, String shopName) => _db.insert('visits', {
        'key': visit['key'],
        'body': jsonEncode(visit),
        'state': 'waiting',
        'why': null,
        'shop_name': shopName,
      });

  Future<List<QueuedVisit>> visits() async {
    final rows = await _db.query('visits', orderBy: 'rowid');
    return rows.map(QueuedVisit.fromRow).toList();
  }

  Future<void> markVisit(String key, String state, String? why) => _db.update(
        'visits',
        {'state': state, 'why': why},
        where: 'key = ?',
        whereArgs: [key],
      );

  Future<void> forgetVisit(String key) =>
      _db.delete('visits', where: 'key = ?', whereArgs: [key]);

  /// On sign-out: nothing of this person stays on the phone.
  Future<void> wipe() async {
    await _db.delete('points');
    await _db.delete('visits');
    await _db.delete('kv');
  }
}

class QueuedVisit {
  QueuedVisit.fromRow(Map<String, Object?> r)
      : key = r['key'] as String,
        body = jsonDecode(r['body'] as String) as Json,
        state = r['state'] as String,
        why = r['why'] as String?,
        shopName = r['shop_name'] as String;
  final String key;
  final Json body;

  /// waiting (not sent yet) or refused (the server said why).
  final String state;
  final String? why;
  final String shopName;
}
