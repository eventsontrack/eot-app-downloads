import 'dart:convert';

import 'package:eot_native/data/eot_account_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeAccountClient extends http.BaseClient {
  _FakeAccountClient(this.handler);

  final Future<http.Response> Function(http.BaseRequest request) handler;
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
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
  test('loads account snapshot and persists a server-rotated session', () async {
    var storedToken = '';
    final client = _FakeAccountClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/account/me');
      expect(request.headers['x-eot-session'], 'old-session-token');
      return http.Response(
        jsonEncode({
          'user': {'id': 12, 'email': 'member@example.com'},
          'profile': {'displayName': 'EOT Member'},
          'achievementSettings': {'themeKey': 'midnight'},
          'savedEventIds': ['event-1'],
          'savedEvents': [
            {'id': 'event-1', 'title': 'EOT Live', 'status': 'published'},
          ],
          'followedArtistIds': ['artist-1'],
          'points': {
            'linked': true,
            'totalPoints': 125,
            'weeklyPoints': 25,
          },
        }),
        200,
        headers: {'x-eot-session-renewed': 'rotated-session-token'},
      );
    });
    final api = EotAccountApi(
      readSessionToken: () async => 'old-session-token',
      onSessionRotated: (value) async => storedToken = value,
      client: client,
    );

    final snapshot = await api.fetchSnapshot();

    expect(snapshot.savedEventIds, {'event-1'});
    expect(snapshot.savedEvents.single['title'], 'EOT Live');
    expect(snapshot.followedArtistIds, {'artist-1'});
    expect(snapshot.points['totalPoints'], 125);
    expect(storedToken, 'rotated-session-token');
    api.dispose();
  });

  test('saves and removes events using only the verified session header', () async {
    final client = _FakeAccountClient((request) async {
      expect(request.headers['x-eot-session'], 'current-session-token');
      expect(request.url.queryParameters, isEmpty);
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    final api = EotAccountApi(
      readSessionToken: () async => 'current-session-token',
      onSessionRotated: (_) async {},
      client: client,
    );

    await api.setEventSaved('event-abc', true);
    await api.setEventSaved('event-abc', false);

    expect(client.requests.map((request) => request.method), ['PUT', 'DELETE']);
    expect(
      client.requests.map((request) => request.url.path),
      [
        '/api/account/saved-events/event-abc',
        '/api/account/saved-events/event-abc',
      ],
    );
    api.dispose();
  });
}
