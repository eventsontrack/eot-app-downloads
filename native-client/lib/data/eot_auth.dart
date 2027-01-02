import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// The account identity returned by EOT's existing, server-verified session.
class EotAuthUser {
  const EotAuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.avatarUrl,
  });

  final int id;
  final String email;
  final String displayName;
  final String role;
  final String? avatarUrl;

  factory EotAuthUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (id == null || id <= 0) {
      throw const EotAuthException('EOT returned an invalid account identity.');
    }
    return EotAuthUser(
      id: id,
      email: (json['email'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      avatarUrl: json['avatarUrl']?.toString(),
    );
  }
}

class EotAuthException implements Exception {
  const EotAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Injectable contract keeps authentication tests independent of platform
/// keychains and credential managers.
abstract interface class EotSessionStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureEotSessionStorage implements EotSessionStorage {
  SecureEotSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            (Platform.isMacOS
                ? const FlutterSecureStorage(
                    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
                  )
                : const FlutterSecureStorage());

  static const _sessionKey = 'eot.floot.session.cookie.v1';
  static const _pendingFlowKey = 'eot.floot.oauth.pending-flow.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  Future<String?> readSessionCookie() => read(_sessionKey);
  Future<void> writeSessionCookie(String value) => write(_sessionKey, value);
  Future<void> clearSessionCookie() => delete(_sessionKey);
  Future<String?> readPendingFlow() => read(_pendingFlowKey);
  Future<void> writePendingFlow(String value) => write(_pendingFlowKey, value);
  Future<void> clearPendingFlow() => delete(_pendingFlowKey);
}

/// Uses EOT's pre-existing Google OAuth broker and server-issued session.
/// This class never handles the Floot OAuth client secret or JWT signing key.
class EotAuthService {
  EotAuthService({
    http.Client? client,
    EotSessionStorage? storage,
    Future<bool> Function(Uri uri)? launchExternal,
    Duration pollInterval = const Duration(seconds: 2),
    Duration pollTimeout = const Duration(minutes: 9),
  })  : _client = client ?? http.Client(),
        _storage = storage ?? SecureEotSessionStorage(),
        _launchExternal = launchExternal ?? _launchInBrowser,
        _pollInterval = pollInterval,
        _pollTimeout = pollTimeout;

  static const String authOrigin = 'https://events-on-track.floot.app';
  static const String legalVersion = '2026-12-30';
  static const String _sessionCookieName = 'floot_built_app_session';
  static const String _sessionStorageKey = 'eot.floot.session.cookie.v1';
  static const String _pendingFlowStorageKey = 'eot.floot.oauth.pending-flow.v1';

  final http.Client _client;
  final EotSessionStorage _storage;
  final Future<bool> Function(Uri uri) _launchExternal;
  final Duration _pollInterval;
  final Duration _pollTimeout;

  bool _disposed = false;
  bool _flowInProgress = false;

  static Future<bool> _launchInBrowser(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Uri _endpoint(String path, [Map<String, String>? query]) =>
      Uri.parse('$authOrigin/_api/auth/$path').replace(queryParameters: query);

  /// Starts Google sign-in after the app has obtained explicit legal consent.
  Future<EotAuthUser> signInWithGoogle({required bool acceptedLegal}) async {
    if (!acceptedLegal) {
      throw const EotAuthException(
        'Please accept the EOT Terms and Privacy Policy before signing in.',
      );
    }
    if (_flowInProgress) {
      throw const EotAuthException('An EOT sign-in is already in progress.');
    }

    final flowId = _newUuidV4();
    _flowInProgress = true;
    await _storage.write(_pendingFlowStorageKey, flowId);
    try {
      final authorizationUri = _endpoint('oauth_authorize', {
        'provider': 'floot',
        'flow_id': flowId,
        'legal_version': legalVersion,
      });
      final opened = await _launchExternal(authorizationUri);
      if (!opened) {
        throw const EotAuthException(
          'The sign-in page could not be opened on this device.',
        );
      }
      return await _completeFlow(flowId);
    } finally {
      _flowInProgress = false;
    }
  }

  /// Recovers an interrupted browser sign-in after the app is resumed/reopened.
  Future<EotAuthUser?> resumePendingLogin() async {
    final flowId = await _storage.read(_pendingFlowStorageKey);
    if (flowId == null || flowId.isEmpty || _flowInProgress) return null;
    _flowInProgress = true;
    try {
      return await _completeFlow(flowId);
    } on EotAuthException catch (error) {
      if (error.message.contains('expired') || error.message.contains('timed out')) {
        await _storage.delete(_pendingFlowStorageKey);
      }
      rethrow;
    } finally {
      _flowInProgress = false;
    }
  }

  Future<EotAuthUser> _completeFlow(String flowId) async {
    final deadline = DateTime.now().add(_pollTimeout);
    while (!_disposed && DateTime.now().isBefore(deadline)) {
      final response = await _client
          .get(_endpoint('oauth_result', {'flow_id': flowId}))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final result = _decodeJsonObject(response.body);
        final status = result['status']?.toString();
        if (status == 'expired') {
          await _storage.delete(_pendingFlowStorageKey);
          throw const EotAuthException(
            'The EOT sign-in session expired. Please start again.',
          );
        }
        if (status == 'complete') {
          final tempToken = result['tempToken']?.toString() ?? '';
          if (tempToken.isEmpty) {
            throw const EotAuthException(
              'EOT returned an incomplete sign-in response.',
            );
          }
          try {
            final user = await _establishSession(tempToken);
            await _storage.delete(_pendingFlowStorageKey);
            return user;
          } catch (_) {
            // The temporary token is single-use; don't keep a stale flow that
            // could be replayed after it has already been consumed.
            await _storage.delete(_pendingFlowStorageKey);
            rethrow;
          }
        }
        if (status != 'pending') {
          throw const EotAuthException('EOT returned an unknown sign-in state.');
        }
      } else if (response.statusCode == 400 || response.statusCode == 404) {
        throw const EotAuthException(
          'EOT could not find this sign-in session. Please start again.',
        );
      }
      await Future<void>.delayed(_pollInterval);
    }

    if (_disposed) {
      throw const EotAuthException('EOT sign-in was interrupted.');
    }
    throw const EotAuthException(
      'EOT sign-in timed out. Please try signing in again.',
    );
  }

  Future<EotAuthUser> _establishSession(String tempToken) async {
    // The web app uses SuperJSON. This is the equivalent serialized envelope
    // for the plain JSON input expected by establish_session_POST.
    final response = await _client
        .post(
          _endpoint('establish_session'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'json': {'tempToken': tempToken},
            'meta': {'values': {}, 'v': 1},
          }),
        )
        .timeout(const Duration(seconds: 20));

    final result = _decodeSuperJsonObject(response.body);
    if (response.statusCode != 200 || result['success'] != true) {
      throw EotAuthException(
        result['error']?.toString() ??
            'EOT could not establish a secure account session.',
      );
    }

    final cookie = _extractSessionCookie(response.headers);
    if (cookie == null || cookie.isEmpty) {
      throw const EotAuthException(
        'EOT signed you in but did not return a secure session cookie.',
      );
    }
    await _storage.write(_sessionStorageKey, cookie);
    final userData = result['user'];
    if (userData is! Map) {
      await _storage.delete(_sessionStorageKey);
      throw const EotAuthException('EOT returned an invalid account response.');
    }
    return EotAuthUser.fromJson(Map<String, dynamic>.from(userData));
  }

  /// Current server-issued session JWT, used only as a short-lived bearer
  /// equivalent when calling EOT's isolated native-account Worker.
  Future<String?> sessionToken() => _storage.read(_sessionStorageKey);

  /// Store a rotated server-issued session token returned by EOT's account API.
  Future<void> storeRotatedSessionToken(String token) async {
    if (token.isEmpty || token.length > 8192) {
      throw const EotAuthException('EOT returned an invalid session token.');
    }
    await _storage.write(_sessionStorageKey, token);
  }

  /// Validates the saved cookie against EOT's server and refreshes it.
  Future<EotAuthUser?> currentUser() async {
    final cookie = await _storage.read(_sessionStorageKey);
    if (cookie == null || cookie.isEmpty) return null;

    final response = await _client
        .get(
          _endpoint('session'),
          headers: {'Cookie': '$_sessionCookieName=$cookie'},
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 401 || response.statusCode == 403) {
      await _storage.delete(_sessionStorageKey);
      return null;
    }
    if (response.statusCode != 200) {
      throw const EotAuthException(
        'Your EOT session could not be checked. Please try again.',
      );
    }

    final result = _decodeSuperJsonObject(response.body);
    final userData = result['user'];
    if (userData is! Map) {
      await _storage.delete(_sessionStorageKey);
      return null;
    }
    final refreshedCookie = _extractSessionCookie(response.headers);
    if (refreshedCookie != null && refreshedCookie.isNotEmpty) {
      await _storage.write(_sessionStorageKey, refreshedCookie);
    }
    return EotAuthUser.fromJson(Map<String, dynamic>.from(userData));
  }

  /// Returns the existing server-issued session token for authenticated EOT APIs.
  Future<String?> readSessionToken() =>
      _storage.read(_sessionStorageKey);

  /// Persists a token freshly rotated by EOT's authenticated session endpoint.
  Future<void> updateSessionToken(String token) async {
    final value = token.trim();
    if (value.isEmpty || value.length > 8192) {
      throw const EotAuthException('EOT returned an invalid session token.');
    }
    await _storage.write(_sessionStorageKey, value);
  }

  Future<void> logout() async {
    final cookie = await _storage.read(_sessionStorageKey);
    try {
      if (cookie != null && cookie.isNotEmpty) {
        await _client
            .post(
              _endpoint('logout'),
              headers: {'Cookie': '$_sessionCookieName=$cookie'},
            )
            .timeout(const Duration(seconds: 15));
      }
    } finally {
      await _storage.delete(_sessionStorageKey);
      await _storage.delete(_pendingFlowStorageKey);
    }
  }

  void dispose() {
    _disposed = true;
    _client.close();
  }

  static Map<String, dynamic> _decodeJsonObject(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const EotAuthException('EOT returned an unreadable response.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Map<String, dynamic> _decodeSuperJsonObject(String raw) {
    final decoded = _decodeJsonObject(raw);
    final payload = decoded['json'];
    if (payload is Map) return Map<String, dynamic>.from(payload);
    return decoded;
  }

  static String? _extractSessionCookie(Map<String, String> headers) {
    final raw = headers.entries
        .where((entry) => entry.key.toLowerCase() == 'set-cookie')
        .map((entry) => entry.value)
        .join(',');
    if (raw.isEmpty) return null;
    final firstCookie = raw.split(',').first.trim().split(';').first.trim();
    final prefix = '$_sessionCookieName=';
    return firstCookie.startsWith(prefix)
        ? firstCookie.substring(prefix.length)
        : null;
  }

  static String _newUuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
