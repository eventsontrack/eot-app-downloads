import 'dart:convert';

import 'package:http/http.dart' as http;

class EotAccountApiException implements Exception {
  const EotAccountApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class EotAccountSnapshot {
  const EotAccountSnapshot({
    required this.savedEventIds,
    required this.savedEvents,
    required this.followedArtistIds,
    required this.profile,
    required this.achievementSettings,
    required this.points,
  });

  final Set<String> savedEventIds;
  final List<Map<String, dynamic>> savedEvents;
  final Set<String> followedArtistIds;
  final Map<String, dynamic> profile;
  final Map<String, dynamic> achievementSettings;
  final Map<String, dynamic> points;

  factory EotAccountSnapshot.fromJson(Map<String, dynamic> json) {
    List<String> ids(dynamic value) => value is List
        ? value.map((item) => item.toString()).where((item) => item.isNotEmpty).toSet().toList()
        : const <String>[];

    Map<String, dynamic> map(dynamic value) => value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};

    return EotAccountSnapshot(
      savedEventIds: ids(json['savedEventIds']).toSet(),
      savedEvents: json['savedEvents'] is List
          ? (json['savedEvents'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false)
          : const <Map<String, dynamic>>[],
      followedArtistIds: ids(json['followedArtistIds']).toSet(),
      profile: map(json['profile']),
      achievementSettings: map(json['achievementSettings']),
      points: map(json['points']),
    );
  }
}

/// Authenticated account-data API. Account identity is never accepted from
/// the client: the Cloudflare Worker validates the EOT session with Floot and
/// derives the account ID from the server-verified session response.
class EotAccountApi {
  EotAccountApi({
    required Future<String?> Function() readSessionToken,
    required Future<void> Function(String token) onSessionRotated,
    http.Client? client,
  })  : _readSessionToken = readSessionToken,
        _onSessionRotated = onSessionRotated,
        _client = client ?? http.Client();

  static const String baseUrl =
      'https://eot-native-account-api.eventsontrack-team.workers.dev';

  final Future<String?> Function() _readSessionToken;
  final Future<void> Function(String token) _onSessionRotated;
  final http.Client _client;

  bool _disposed = false;
  Map<String, dynamic>? _memberProfile;

  static const String _websiteMemberProfilePath = '/_api/user/member_profile';
  static const String _websiteSessionCookie = 'floot_built_app_session';

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    if (_disposed) {
      throw const EotAccountApiException('The EOT account connection is closed.');
    }
    final token = await _readSessionToken();
    if (token == null || token.trim().isEmpty) {
      throw const EotAccountApiException('Sign in to your EOT account first.');
    }

    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['X-EOT-Session'] = token
      ..headers['Cache-Control'] = 'no-store';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    http.StreamedResponse streamed;
    try {
      streamed = await _client.send(request).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const EotAccountApiException(
        'EOT account sync is temporarily unavailable. Check your connection and try again.',
      );
    }
    final response = await http.Response.fromStream(streamed);
    final rotated = response.headers['x-eot-session-renewed'];
    if (rotated != null && rotated.trim().isNotEmpty) {
      await _onSessionRotated(rotated.trim());
    }

    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException('JSON object required');
      payload = Map<String, dynamic>.from(decoded);
    } catch (_) {
      throw const EotAccountApiException(
        'EOT account service returned an unreadable response.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw EotAccountApiException(
        (payload['error'] ?? 'EOT account request failed.').toString(),
        statusCode: response.statusCode,
      );
    }
    return payload;
  }

  Future<Map<String, dynamic>> _requestWebsiteMemberProfile(
    String method, {
    Map<String, dynamic>? body,
  }) async {
    if (_disposed) {
      throw const EotAccountApiException('The EOT account connection is closed.');
    }
    final token = await _readSessionToken();
    if (token == null || token.trim().isEmpty) {
      throw const EotAccountApiException('Sign in to your EOT account first.');
    }
    if (token.contains('\r') || token.contains('\n') || token.contains(';')) {
      throw const EotAccountApiException('The stored EOT session is invalid. Please sign in again.');
    }

    final request = http.Request(
      method,
      Uri.parse('https://events-on-track.floot.app$_websiteMemberProfilePath'),
    )
      ..headers['Accept'] = 'application/json'
      ..headers['Cookie'] = '$_websiteSessionCookie=$token'
      ..headers['Cache-Control'] = 'no-store';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    http.StreamedResponse streamed;
    try {
      streamed = await _client.send(request).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const EotAccountApiException(
        'Your EOT profile service is temporarily unavailable. Check your connection and try again.',
      );
    }

    final response = await http.Response.fromStream(streamed);
    final setCookie = response.headers.entries
        .where((entry) => entry.key.toLowerCase() == 'set-cookie')
        .map((entry) => entry.value)
        .join(',');
    final sessionMatch = RegExp(
      '(?:^|,\\s*)${_websiteSessionCookie}=([^;,\\s]+)',
    ).firstMatch(setCookie);
    if (sessionMatch != null && sessionMatch.group(1)!.isNotEmpty) {
      await _onSessionRotated(sessionMatch.group(1)!);
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException('JSON object required');
      payload = Map<String, dynamic>.from(decoded);
    } catch (_) {
      throw const EotAccountApiException(
        'EOT profile service returned an unreadable response.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw EotAccountApiException(
        (payload['error'] ?? 'Your EOT profile could not be loaded or saved.').toString(),
        statusCode: response.statusCode,
      );
    }
    return payload;
  }

  Future<Map<String, dynamic>> _loadWebsiteMemberProfile() async {
    final response = await _requestWebsiteMemberProfile('GET');
    final profile = response['profile'];
    if (profile is! Map) {
      throw const EotAccountApiException('EOT did not return your member profile.');
    }
    _memberProfile = Map<String, dynamic>.from(profile);
    return Map<String, dynamic>.from(_memberProfile!);
  }

  Future<Map<String, dynamic>> _saveWebsiteMemberProfile(
    Map<String, dynamic> values,
  ) async {
    final current = _memberProfile ?? await _loadWebsiteMemberProfile();
    final merged = <String, dynamic>{...current, ...values};
    final response = await _requestWebsiteMemberProfile('POST', body: merged);
    if (response['ok'] != true || response['profile'] is! Map) {
      throw EotAccountApiException(
        (response['error'] ?? 'Your EOT profile could not be saved.').toString(),
      );
    }
    _memberProfile = Map<String, dynamic>.from(response['profile'] as Map);
    return Map<String, dynamic>.from(_memberProfile!);
  }

  Future<EotAccountSnapshot> fetchSnapshot() async {
    final response = await _request('GET', '/api/account/me');
    final websiteProfile = await _loadWebsiteMemberProfile();
    return EotAccountSnapshot.fromJson({
      ...response,
      'profile': websiteProfile,
      'achievementSettings': websiteProfile,
    });
  }

  /// Uses the same Floot account endpoint as the EOT website, so settings
  /// remain identical across the web and native clients.
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> values) =>
      _saveWebsiteMemberProfile(values);

  /// Achievement preferences are part of the same member-profile record.
  Future<Map<String, dynamic>> updateAchievementSettings(
    Map<String, dynamic> values,
  ) => _saveWebsiteMemberProfile(values);

  Future<void> setEventSaved(String eventId, bool saved) async {
    final path = '/api/account/saved-events/${Uri.encodeComponent(eventId)}';
    await _request(saved ? 'PUT' : 'DELETE', path);
  }

  Future<void> setArtistFollowed(String artistId, bool followed) async {
    final path = '/api/account/followed-artists/${Uri.encodeComponent(artistId)}';
    await _request(followed ? 'PUT' : 'DELETE', path);
  }

  Future<Map<String, dynamic>> getPoints() async {
    final response = await _request('GET', '/api/account/points');
    return response['points'] is Map
        ? Map<String, dynamic>.from(response['points'])
        : <String, dynamic>{};
  }

  void dispose() {
    _disposed = true;
    _client.close();
  }
}
