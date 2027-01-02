import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_ffi/sqflite_ffi.dart';

import 'models.dart';

class CachedEotCatalogue {
  const CachedEotCatalogue({required this.data, required this.cachedAt});
  final EotSyncData data;
  final DateTime cachedAt;
}

/// Durable, transactional device cache for EOT read models and local choices.
///
/// SQLite is a local cache only. Cloudflare remains the canonical EOT data
/// source. Existing SharedPreferences data is migrated once and left intact
/// until a future cleanup release.
class NativeStore {
  NativeStore({DatabaseFactory? databaseFactory, String? databasePath})
      : _providedFactory = databaseFactory,
        _providedPath = databasePath;

  static const _savedIdsKey = 'eot.saved.event.ids.v1';
  static const _followedArtistIdsKey = 'eot.followed.artist.ids.v1';
  static const _savedSnapshotsKey = 'eot.saved.event.snapshots.v1';
  static const _catalogueKey = 'eot.catalogue.snapshot.gzip.v1';
  static const _archiveKey = 'eot.archive.snapshot.gzip.v1';
  static const _weeklyLeaderboardKey = 'eot.weekly.leaderboard.v1';
  static const _migrationKey = 'eot.shared_preferences_migration.v1';

  final DatabaseFactory? _providedFactory;
  final String? _providedPath;
  Future<Database>? _databaseFuture;
  Future<void>? _migrationFuture;

  Future<Database> _database() => _databaseFuture ??= _openDatabase();

  Future<Database> _openDatabase() async {
    final providedPath = _providedPath;
    final path = providedPath ??
        p.join((await getApplicationSupportDirectory()).path, 'EOT', 'eot-native-cache.sqlite');
    await Directory(p.dirname(path)).create(recursive: true);
    final factory = _providedFactory ?? databaseFactory;
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
          await database.execute('PRAGMA journal_mode = WAL');
        },
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE store_values (
              cache_key TEXT PRIMARY KEY NOT NULL,
              cache_value TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await _ensureMigrated(db);
    return db;
  }

  Future<void> _ensureMigrated(Database db) async {
    final pending = _migrationFuture;
    if (pending != null) {
      await pending;
      return;
    }
    final migration = _migrateSharedPreferences(db);
    _migrationFuture = migration;
    try {
      await migration;
    } catch (_) {
      _migrationFuture = null;
      rethrow;
    }
  }

  Future<void> _migrateSharedPreferences(Database db) async {
    await db.transaction((txn) async {
      final migrated = await _readValue(txn, _migrationKey);
      if (migrated == 'complete-v1') return;

      final prefs = await SharedPreferences.getInstance();
      final legacy = <String, String>{};

      final savedIds = prefs.getStringList(_savedIdsKey);
      if (savedIds != null) legacy[_savedIdsKey] = jsonEncode(savedIds);
      final followedIds = prefs.getStringList(_followedArtistIdsKey);
      if (followedIds != null) legacy[_followedArtistIdsKey] = jsonEncode(followedIds);

      for (final key in [_savedSnapshotsKey, _catalogueKey, _archiveKey, _weeklyLeaderboardKey]) {
        final value = prefs.getString(key);
        if (value != null && value.isNotEmpty) legacy[key] = value;
      }

      for (final entry in legacy.entries) {
        // Never overwrite a value that may already have been written by a
        // previous app version of this SQLite store.
        final existing = await _readValue(txn, entry.key);
        if (existing == null) await _writeValue(txn, entry.key, entry.value);
      }
      await _writeValue(txn, _migrationKey, 'complete-v1');
    });
  }

  Future<String?> _readValue(DatabaseExecutor executor, String key) async {
    final rows = await executor.query(
      'store_values',
      columns: ['cache_value'],
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['cache_value'] as String?;
  }

  Future<void> _writeValue(DatabaseExecutor executor, String key, String value) async {
    await executor.insert(
      'store_values',
      {
        'cache_key': key,
        'cache_value': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> _get(String key) async {
    final db = await _database();
    return _readValue(db, key);
  }

  Future<void> _set(String key, String value) async {
    final db = await _database();
    await db.transaction((txn) => _writeValue(txn, key, value));
  }

  List<String> _decodeStringList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.map((value) => value.toString()).where((value) => value.isNotEmpty).toSet().toList();
    } catch (_) {
      return [];
    }
  }

  Map<String, EotEvent> _decodeSnapshots(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((key, value) => MapEntry(
            key.toString(),
            EotEvent.fromJson(Map<String, dynamic>.from(value as Map)),
          ));
    } catch (_) {
      return {};
    }
  }

  String _encodeSnapshots(Map<String, EotEvent> snapshots) =>
      jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson())));

  Future<Set<String>> savedIds() async => _decodeStringList(await _get(_savedIdsKey)).toSet();

  Future<Set<String>> followedArtistIds() async =>
      _decodeStringList(await _get(_followedArtistIdsKey)).toSet();

  Future<void> setArtistFollowed(String artistId, bool followed) async {
    final id = artistId.trim();
    if (id.isEmpty) return;
    final db = await _database();
    await db.transaction((txn) async {
      final ids = _decodeStringList(await _readValue(txn, _followedArtistIdsKey)).toSet();
      if (followed) {
        ids.add(id);
      } else {
        ids.remove(id);
      }
      await _writeValue(txn, _followedArtistIdsKey, jsonEncode(ids.toList()..sort()));
    });
  }

  Future<Map<String, EotEvent>> savedSnapshots() async =>
      _decodeSnapshots(await _get(_savedSnapshotsKey));

  Future<void> save(EotEvent event) async {
    if (event.id.trim().isEmpty) return;
    final db = await _database();
    await db.transaction((txn) async {
      final ids = _decodeStringList(await _readValue(txn, _savedIdsKey)).toSet()..add(event.id);
      final snapshots = _decodeSnapshots(await _readValue(txn, _savedSnapshotsKey))
        ..[event.id] = event;
      await _writeValue(txn, _savedIdsKey, jsonEncode(ids.toList()..sort()));
      await _writeValue(txn, _savedSnapshotsKey, _encodeSnapshots(snapshots));
    });
  }

  Future<void> remove(String eventId) async {
    final id = eventId.trim();
    if (id.isEmpty) return;
    final db = await _database();
    await db.transaction((txn) async {
      final ids = _decodeStringList(await _readValue(txn, _savedIdsKey)).toSet()..remove(id);
      final snapshots = _decodeSnapshots(await _readValue(txn, _savedSnapshotsKey))..remove(id);
      await _writeValue(txn, _savedIdsKey, jsonEncode(ids.toList()..sort()));
      await _writeValue(txn, _savedSnapshotsKey, _encodeSnapshots(snapshots));
    });
  }

  Future<void> refreshSnapshots(List<EotEvent> currentEvents) async {
    final db = await _database();
    await db.transaction((txn) async {
      final ids = _decodeStringList(await _readValue(txn, _savedIdsKey)).toSet();
      if (ids.isEmpty) return;
      final snapshots = _decodeSnapshots(await _readValue(txn, _savedSnapshotsKey));
      for (final event in currentEvents) {
        if (ids.contains(event.id)) snapshots[event.id] = event;
      }
      await _writeValue(txn, _savedSnapshotsKey, _encodeSnapshots(snapshots));
    });
  }

  Future<void> saveWeeklyLeaderboard(EotWeeklyLeaderboard data) async {
    await _set(_weeklyLeaderboardKey, jsonEncode({
      'schema_version': 1,
      'cached_at': DateTime.now().toUtc().toIso8601String(),
      'data': data.toJson(),
    }));
  }

  Future<EotWeeklyLeaderboard?> cachedWeeklyLeaderboard() async {
    final raw = await _get(_weeklyLeaderboardKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final envelope = jsonDecode(raw);
      if (envelope is! Map || envelope['schema_version'] != 1 || envelope['data'] is! Map) return null;
      final data = EotWeeklyLeaderboard.fromJson(Map<String, dynamic>.from(envelope['data']));
      if (data.weekStart.isEmpty && data.leaderboard.isEmpty && data.winners.isEmpty) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCatalogue(EotSyncData data) async {
    final payload = jsonEncode(data.toJson());
    final compressed = gzip.encode(utf8.encode(payload));
    final encoded = base64Encode(compressed);
    await _set(_catalogueKey, jsonEncode({
      'cached_at': DateTime.now().toUtc().toIso8601String(),
      'payload_gzip_base64': encoded,
      'schema_version': 1,
    }));
  }

  Future<void> saveArchivedPage(EotArchivedPage page) async {
    final db = await _database();
    await db.transaction((txn) async {
      final previousRaw = page.offset == 0 ? null : await _readValue(txn, _archiveKey);
      final previous = _decodeArchivedEnvelope(previousRaw);
      final byId = <String, EotEvent>{
        if (previous != null) for (final event in previous.events) event.id: event,
      };
      for (final event in page.events) {
        byId[event.id] = event;
      }
      final events = byId.values.toList()
        ..sort((a, b) {
          final aDate = a.endDate ?? a.eventDate ?? DateTime(1900);
          final bDate = b.endDate ?? b.eventDate ?? DateTime(1900);
          final dateCompare = bDate.compareTo(aDate);
          return dateCompare != 0 ? dateCompare : a.id.compareTo(b.id);
        });
      final snapshot = EotArchivedPage(
        events: events,
        total: page.total,
        limit: page.limit,
        offset: 0,
        nextOffset: null,
        generatedAt: page.generatedAt,
        isCached: true,
      );
      final payload = jsonEncode(snapshot.toJson());
      final encoded = base64Encode(gzip.encode(utf8.encode(payload)));
      await _writeValue(txn, _archiveKey, jsonEncode({
        'schema_version': 1,
        'cached_at': DateTime.now().toUtc().toIso8601String(),
        'payload_gzip_base64': encoded,
      }));
    });
  }

  EotArchivedPage? _decodeArchivedEnvelope(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final envelope = jsonDecode(raw);
      if (envelope is! Map || envelope['schema_version'] != 1) return null;
      final encoded = envelope['payload_gzip_base64'];
      if (encoded is! String || encoded.isEmpty) return null;
      final bytes = gzip.decode(base64Decode(encoded));
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) return null;
      final page = EotArchivedPage.fromJson(Map<String, dynamic>.from(decoded));
      return EotArchivedPage(
        events: page.events,
        total: page.total,
        limit: page.limit,
        offset: 0,
        nextOffset: null,
        generatedAt: page.generatedAt ?? DateTime.tryParse(envelope['cached_at']?.toString() ?? ''),
        isCached: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<EotArchivedPage?> cachedArchivedPage() async =>
      _decodeArchivedEnvelope(await _get(_archiveKey));

  Future<CachedEotCatalogue?> cachedCatalogue() async {
    final raw = await _get(_catalogueKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final envelope = jsonDecode(raw);
      if (envelope is! Map || envelope['schema_version'] != 1) return null;
      final encoded = envelope['payload_gzip_base64'];
      if (encoded is! String || encoded.isEmpty) return null;
      final bytes = gzip.decode(base64Decode(encoded));
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) return null;
      final data = EotSyncData.fromJson(Map<String, dynamic>.from(decoded));
      final cachedAt = DateTime.tryParse(envelope['cached_at']?.toString() ?? '');
      if (data.events.isEmpty && data.artists.isEmpty && data.announcements.isEmpty) return null;
      return CachedEotCatalogue(
        data: data,
        cachedAt: cachedAt ?? data.generatedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> close() async {
    final pending = _databaseFuture;
    _databaseFuture = null;
    _migrationFuture = null;
    if (pending == null) return;
    try {
      await (await pending).close();
    } catch (error) {
      debugPrint('EOT local cache close failed: $error');
    }
  }
}
