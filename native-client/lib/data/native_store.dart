import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class CachedEotCatalogue {
  const CachedEotCatalogue({required this.data, required this.cachedAt});
  final EotSyncData data;
  final DateTime cachedAt;
}

class NativeStore {
  static const _savedIdsKey = 'eot.saved.event.ids.v1';
  static const _followedArtistIdsKey = 'eot.followed.artist.ids.v1';
  static const _savedSnapshotsKey = 'eot.saved.event.snapshots.v1';
  static const _catalogueKey = 'eot.catalogue.snapshot.gzip.v1';
  static const _archiveKey = 'eot.archive.snapshot.gzip.v1';
  static const _weeklyLeaderboardKey = 'eot.weekly.leaderboard.v1';

  Future<Set<String>> savedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_savedIdsKey) ?? const <String>[]).toSet();
  }

  Future<Set<String>> followedArtistIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_followedArtistIdsKey) ?? const <String>[]).toSet();
  }

  Future<void> setArtistFollowed(String artistId, bool followed) async {
    final id = artistId.trim();
    if (id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_followedArtistIdsKey) ?? <String>[]).toSet();
    if (followed) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await prefs.setStringList(_followedArtistIdsKey, ids.toList()..sort());
  }

  Future<Map<String, EotEvent>> savedSnapshots() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedSnapshotsKey);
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

  Future<void> save(EotEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet()..add(event.id);
    final snapshots = await savedSnapshots()..[event.id] = event;
    await prefs.setStringList(_savedIdsKey, ids.toList()..sort());
    await prefs.setString(
      _savedSnapshotsKey,
      jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  Future<void> remove(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet()..remove(eventId);
    final snapshots = await savedSnapshots()..remove(eventId);
    await prefs.setStringList(_savedIdsKey, ids.toList()..sort());
    await prefs.setString(
      _savedSnapshotsKey,
      jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  Future<void> refreshSnapshots(List<EotEvent> currentEvents) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet();
    if (ids.isEmpty) return;
    final snapshots = await savedSnapshots();
    for (final event in currentEvents) {
      if (ids.contains(event.id)) snapshots[event.id] = event;
    }
    await prefs.setString(
      _savedSnapshotsKey,
      jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  Future<void> saveWeeklyLeaderboard(EotWeeklyLeaderboard data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_weeklyLeaderboardKey, jsonEncode({
      'schema_version': 1,
      'cached_at': DateTime.now().toUtc().toIso8601String(),
      'data': data.toJson(),
    }));
  }

  Future<EotWeeklyLeaderboard?> cachedWeeklyLeaderboard() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_weeklyLeaderboardKey);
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
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(data.toJson());
    final compressed = gzip.encode(utf8.encode(payload));
    final encoded = base64Encode(compressed);
    final envelope = jsonEncode({
      'cached_at': DateTime.now().toUtc().toIso8601String(),
      'payload_gzip_base64': encoded,
      'schema_version': 1,
    });
    await prefs.setString(_catalogueKey, envelope);
  }

  Future<void> saveArchivedPage(EotArchivedPage page) async {
    final prefs = await SharedPreferences.getInstance();
    final previous = page.offset == 0 ? null : await cachedArchivedPage();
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
    await prefs.setString(_archiveKey, jsonEncode({
      'schema_version': 1,
      'cached_at': DateTime.now().toUtc().toIso8601String(),
      'payload_gzip_base64': encoded,
    }));
  }

  Future<EotArchivedPage?> cachedArchivedPage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_archiveKey);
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
      if (page.events.isEmpty) return null;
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

  Future<CachedEotCatalogue?> cachedCatalogue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_catalogueKey);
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
}
