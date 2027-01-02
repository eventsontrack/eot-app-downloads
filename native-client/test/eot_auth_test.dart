import 'dart:convert';

import 'package:eot_native/data/eot_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeStorage implements EotSessionStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.Response> Function(http.BaseRequest request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

void main() {
  test('restores the existing EOT session and saves its rotated cookie', () async {
    final storage = _FakeStorage()
      ..values['eot.floot.session.cookie.v1'] = 'old-cookie';
    final client = _FakeHttpClient((request) async {
      expect(request.url.path, '/_api/auth/session');
      expect(
        request.headers['cookie'],
        'floot_built_app_session=old-cookie',
      );
      return http.Response(
        jsonEncode({
          'json': {
            'user': {
              'id': 42,
              'email': 'member@example.com',
              'displayName': 'EOT Member',
              'avatarUrl': null,
              'role': 'user',
            },
          },
          'meta': {'values': {}, 'v': 1},
        }),
        200,
        headers: {
          'content-type': 'application/json',
          'set-cookie':
              'floot_built_app_session=rotated-cookie; HttpOnly; Secure; SameSite=Lax; Path=/',
        },
      );
    });
    final auth = EotAuthService(client: client, storage: storage);

    final user = await auth.currentUser();

    expect(user?.id, 42);
    expect(user?.displayName, 'EOT Member');
    expect(
      storage.values['eot.floot.session.cookie.v1'],
      'rotated-cookie',
    );
    auth.dispose();
  });

  test('completes the existing OAuth flow and stores only the session cookie', () async {
    final storage = _FakeStorage();
    final client = _FakeHttpClient((request) async {
      if (request.url.path == '/_api/auth/oauth_result') {
        expect(request.url.queryParameters['flow_id'], isNotEmpty);
        return http.Response(
          jsonEncode({'status': 'complete', 'tempToken': 'one-time-token'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (request.url.path == '/_api/auth/establish_session') {
        final payload = jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        expect(
          (payload['json'] as Map<String, dynamic>)['tempToken'],
          'one-time-token',
        );
        expect(payload['meta'], {'values': {}, 'v': 1});
        return http.Response(
          jsonEncode({
            'json': {
              'success': true,
              'user': {
                'id': 7,
                'email': 'eot@example.com',
                'displayName': 'EOT User',
                'avatarUrl': 'https://images.example/avatar.jpg',
                'role': 'user',
              },
            },
            'meta': {'values': {}, 'v': 1},
          }),
          200,
          headers: {
            'content-type': 'application/json',
            'set-cookie':
                'floot_built_app_session=secure-session-cookie; HttpOnly; Secure; SameSite=Lax; Path=/',
          },
        );
      }

      return http.Response('Unexpected request', 404);
    });
    var launchedUri = Uri();
    final auth = EotAuthService(
      client: client,
      storage: storage,
      launchExternal: (uri) async {
        launchedUri = uri;
        return true;
      },
      pollInterval: Duration.zero,
      pollTimeout: const Duration(seconds: 2),
    );

    final user = await auth.signInWithGoogle(acceptedLegal: true);

    expect(launchedUri.host, 'events-on-track.floot.app');
    expect(launchedUri.path, '/_api/auth/oauth_authorize');
    expect(launchedUri.queryParameters['provider'], 'floot');
    expect(launchedUri.queryParameters['legal_version'], '2026-12-30');
    expect(user.id, 7);
    expect(user.email, 'eot@example.com');
    expect(
      storage.values['eot.floot.session.cookie.v1'],
      'secure-session-cookie',
    );
    expect(
      storage.values.containsKey('eot.floot.oauth.pending-flow.v1'),
      isFalse,
    );
    auth.dispose();
  });

  test('does not open OAuth before legal consent is given', () async {
    final storage = _FakeStorage();
    final client = _FakeHttpClient((request) async {
      fail('No HTTP request should be made before consent.');
    });
    var opened = false;
    final auth = EotAuthService(
      client: client,
      storage: storage,
      launchExternal: (uri) async {
        opened = true;
        return true;
      },
    );

    await expectLater(
      auth.signInWithGoogle(acceptedLegal: false),
      throwsA(isA<EotAuthException>()),
    );

    expect(opened, isFalse);
    auth.dispose();
  });
}
