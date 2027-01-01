import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class NativeStore {
  static const _savedIdsKey = 'eot.saved.event.ids.v1';
  static const _savedSnapshotsKey = 'eot.saved.event.snapshots.v1';

  Future<Set<String>> savedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_savedIdsKey) ?? const <String>[]).toSet();
  }

  Future<Map<String, EotEvent>> savedSnapshots() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedSnapshotsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((key, value) => MapEntry(key.toString(), EotEvent.fromJson(Map<String, dynamic>.from(value as Map))));
    } catch (_) {
      return {};
    }
  }

  Future<void> save(EotEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet()..add(event.id);
    final snapshots = await savedSnapshots()..[event.id] = event;
    await prefs.setStringList(_savedIdsKey, ids.toList()..sort());
    await prefs.setString(_savedSnapshotsKey, jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))));
  }

  Future<void> remove(String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet()..remove(eventId);
    final snapshots = await savedSnapshots()..remove(eventId);
    await prefs.setStringList(_savedIdsKey, ids.toList()..sort());
    await prefs.setString(_savedSnapshotsKey, jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))));
  }

  Future<void> refreshSnapshots(List<EotEvent> currentEvents) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_savedIdsKey) ?? <String>[]).toSet();
    if (ids.isEmpty) return;
    final snapshots = await savedSnapshots();
    for (final event in currentEvents) {
      if (ids.contains(event.id)) snapshots[event.id] = event;
    }
    await prefs.setString(_savedSnapshotsKey, jsonEncode(snapshots.map((key, value) => MapEntry(key, value.toJson()))));
  }
}
