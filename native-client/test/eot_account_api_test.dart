import 'dart:async';
import 'dart:convert';

import 'package:eot_native/data/eot_account_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _AccountHttpClient extends http.BaseClient {
  _AccountHttpClient(this.handler);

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
  test('fetches the account snapshot using the verified session token', () async {
    final client = _AccountHttpClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/account/me');
      expect(request.headers['X-EOT-Session'], 'verified-session-token');
      return http.Response(
        jsonEncode({
          'user': {
            'id': 42,
            'email': 'member@example.com',
            'displayName': 'EOT Member',
          },
          'profile': {'displayName': 'EOT Member'},
          'achievementSettings': {'themeKey': 'midnight'},
          'savedEventIds': ['event-1'],
          'savedEvents': [
            {'id': 'event-1', 'title': 'EOT Live', 'status': 'published'},
          ],
          'followedArtistIds': ['artist-1'],
          'points': {
            'linked': true,
            'totalPoints': 120,
            'weeklyPoints': 25,
            'weekStart': '2026-12-28',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    var token = 'verified-session-token';
    final api = EotAccountApi(
      readSessionToken: () async => token,
      onSessionRotated: (value) async => token = value,
      client: client,
    );

    final snapshot = await api.fetchSnapshot();

    expect(snapshot.savedEventIds, {'event-1'});
    expect(snapshot.savedEvents.single['id'], 'event-1');
    expect(snapshot.followedArtistIds, {'artist-1'});
    expect(snapshot.points['totalPoints'], 120);
    api.dispose();
  });

  test('stores a rotated session token returned by the account Worker', () async {
    final client = _AccountHttpClient((request) async {
      return http.Response(
        jsonEncode({'points': {'linked': false, 'totalPoints': 0}}),
        200,
        headers: {
          'content-type': 'application/json',
          'x-eot-session-renewed': 'rotated-session-token',
        },
      );
    });
    var token = 'old-session-token';
    final api = EotAccountApi(
      readSessionToken: () async => token,
      onSessionRotated: (value) async => token = value,
      client: client,
    );

    final points = await api.getPoints();

    expect(points['linked'], isFalse);
    expect(token, 'rotated-session-token');
    api.dispose();
  });

  test('sends cloud saved/followed changes using ID-scoped routes', () async {
    final seen = <String>[];
    final client = _AccountHttpClient((request) async {
      seen.add('${request.method} ${request.url.path}');
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final api = EotAccountApi(
      readSessionToken: () async => 'verified-session-token',
      onSessionRotated: (_) async {},
      client: client,
    );

    await api.setEventSaved('event 1', true);
    await api.setEventSaved('event 1', false);
    await api.setArtistFollowed('artist-1', true);
    await api.setArtistFollowed('artist-1', false);

    expect(seen, [
      'PUT /api/account/saved-events/event%201',
      'DELETE /api/account/saved-events/event%201',
      'PUT /api/account/followed-artists/artist-1',
      'DELETE /api/account/followed-artists/artist-1',
    ]);
    api.dispose();
  });

  test('surfaces an expired EOT session without accepting caller account IDs', () async {
    final client = _AccountHttpClient((request) async {
      expect(request.headers.containsKey('X-EOT-Session'), isTrue);
      return http.Response(
        jsonEncode({'error': 'Your EOT session expired.'}),
        401,
      );
    });
    final api = EotAccountApi(
      readSessionToken: () async => 'expired-session-token',
      onSessionRotated: (_) async {},
      client: client,
    );

    await expectLater(
      api.fetchSnapshot(),
      throwsA(
        isA<EotAccountApiException>()
            .having((error) => error.statusCode, 'statusCode', 401),
      ),
    );
    api.dispose();
  });

  test('updates profile and achievement preferences through verified account routes', () async {
    final seen = <String>[];
    final client = _AccountHttpClient((request) async {
      expect(request.headers['X-EOT-Session'], 'verified-session-token');
      expect(request, isA<http.Request>());
      final typed = request as http.Request;
      seen.add(typed.method + ' ' + typed.url.path);
      final body = jsonDecode(typed.body) as Map<String, dynamic>;
      if (typed.url.path == '/api/account/profile') {
        expect(body['displayName'], 'EOT Member');
        return http.Response(
          jsonEncode({'ok': true, 'profile': {'displayName': 'EOT Member', 'profileVisibility': 'private'}}),
          200,
        );
      }
      expect(typed.url.path, '/api/account/achievement-settings');
      expect(body['themeKey'], 'neon_purple');
      expect(body['showEarnedBadges'], isTrue);
      return http.Response(
        jsonEncode({'ok': true, 'settings': {'themeKey': 'neon_purple', 'showEarnedBadges': true}}),
        200,
      );
    });
    final api = EotAccountApi(
      readSessionToken: () async => 'verified-session-token',
      onSessionRotated: (_) async {},
      client: client,
    );

    final profile = await api.updateProfile({'displayName': 'EOT Member'});
    final settings = await api.updateAchievementSettings({
      'themeKey': 'neon_purple',
      'showEarnedBadges': true,
    });

    expect(profile['profileVisibility'], 'private');
    expect(settings['themeKey'], 'neon_purple');
    expect(seen, [
      'PUT /api/account/profile',
      'PUT /api/account/achievement-settings',
    ]);
    api.dispose();
  });

}
