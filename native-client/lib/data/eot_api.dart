import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import 'models.dart';

class EotApi {
  EotApi({http.Client? client}) : _client = client ?? http.Client();
  static const String baseUrl = 'https://eot-audience-app.eventsontrack-team.workers.dev';
  final http.Client _client;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _retryTimer, _pingTimer;
  int _retrySeconds = 1;
  bool _disposed = false, _connecting = false, _reconnectScheduled = false;
  int? _shard;
  void Function()? _onInvalidated;
  void Function(bool connected)? _onConnectionChanged;

  Future<Map<String, dynamic>?> _getMap(String path) async {
    try {
      final response = await _client.get(
        Uri.parse('$baseUrl$path'),
        headers: const {'Accept': 'application/json', 'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 18));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Optional/enriched endpoints must not prevent the core catalogue from loading.
    }
    return null;
  }

  Future<EotSyncData> fetchSync() async {
    final results = await Future.wait([
      _getMap('/api/app-sync'),
      _getMap('/api/events'),
      _getMap('/api/artists'),
      _getMap('/api/banners'),
    ]);
    final base = results[0];
    if (base == null || base['ok'] != true) {
      throw const EotApiException('EOT could not load the shared event catalogue.');
    }
    final enrichedEvents = results[1]?['events'];
    final enrichedArtists = results[2]?['artists'];
    final banners = results[3]?['banners'];
    final merged = <String, dynamic>{
      ...base,
      if (enrichedEvents is List) 'events': enrichedEvents,
      if (enrichedArtists is List) 'artists': enrichedArtists,
      if (banners is List) 'banners': banners,
    };
    return EotSyncData.fromJson(merged);
  }

  Future<EotArchivedPage> fetchArchivedEvents({int limit = 40, int offset = 0}) async {
    final safeLimit = limit.clamp(1, 100);
    final safeOffset = offset < 0 ? 0 : offset;
    final result = await _getMap('/api/events/archive?limit=$safeLimit&offset=$safeOffset');
    if (result == null || result['ok'] != true) {
      throw const EotApiException('Archived EOT events could not be loaded.');
    }
    return EotArchivedPage.fromJson(result);
  }

  Future<EotArtistDetail?> fetchArtistDetail(EotArtist artist) async {
    final key = artist.id.isNotEmpty ? artist.id : artist.slug;
    if (key.isEmpty) return null;
    try {
      final result = await _getMap('/api/artists/${Uri.encodeComponent(key)}');
      if (result == null || result['artist'] is! Map) return null;
      return EotArtistDetail.fromJson(result);
    } catch (_) {
      return null;
    }
  }

  Future<EotWeeklyLeaderboard?> fetchWeeklyLeaderboard() async {
    try {
      final result = await _getMap('/api/achievements/weekly');
      if (result == null) return null;
      return EotWeeklyLeaderboard.fromJson(result);
    } catch (_) {
      return null;
    }
  }

  void watchRealtime(
    void Function() onInvalidated, {
    void Function(bool connected)? onConnectionChanged,
  }) {
    _onInvalidated = onInvalidated;
    _onConnectionChanged = onConnectionChanged;
    _disposed = false;
    _connect();
  }

  void _connect() {
    if (_disposed || _connecting || _channel != null) return;
    _connecting = true;
    _shard ??= Random.secure().nextInt(16);
    final uri = Uri.parse('$baseUrl/api/realtime?shard=$_shard').replace(scheme: 'wss');
    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      _connecting = false;
      channel.ready.then((_) {
        if (!_disposed && identical(_channel, channel)) {
          _retrySeconds = 1;
          _reconnectScheduled = false;
          _onConnectionChanged?.call(true);
        }
      }).catchError((_) => _scheduleReconnect());
      _socketSubscription = channel.stream.listen((message) {
        if (message is! String) return;
        try {
          final decoded = jsonDecode(message);
          final type = decoded is Map ? decoded['type']?.toString() ?? '' : '';
          if (const {'events_changed','artists_changed','announcements_changed','cities_changed','banners_changed'}.contains(type)) {
            _onInvalidated?.call();
          }
        } catch (_) {}
      }, onError: (_) => _scheduleReconnect(), onDone: _scheduleReconnect, cancelOnError: true);
      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try { _channel?.sink.add('ping'); } catch (_) { _scheduleReconnect(); }
      });
    } catch (_) {
      _connecting = false;
      _onConnectionChanged?.call(false);
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || _reconnectScheduled) return;
    _reconnectScheduled = true;
    _onConnectionChanged?.call(false);
    _pingTimer?.cancel();
    _pingTimer = null;
    final old = _channel;
    _channel = null;
    _connecting = false;
    _socketSubscription?.cancel();
    _socketSubscription = null;
    old?.sink.close();
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: _retrySeconds), () {
      _reconnectScheduled = false;
      _connect();
    });
    _retrySeconds = min(_retrySeconds * 2, 30);
  }

  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _reconnectScheduled = false;
    _pingTimer?.cancel();
    _socketSubscription?.cancel();
    _channel?.sink.close();
    _onConnectionChanged?.call(false);
    _client.close();
    _channel = null;
  }
}

class EotApiException implements Exception {
  const EotApiException(this.message);
  final String message;
  @override
  String toString() => message;
}
