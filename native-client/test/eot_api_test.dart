import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:eot_native/data/eot_api.dart';

class _MappedHttpClient extends http.BaseClient {
  _MappedHttpClient(this.responses);
  final Map<String, http.Response> responses;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = responses[request.url.path] ?? http.Response('', 404);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
    );
  }
}

void main() {
  test('core catalogue loads when optional enriched endpoints fail', () async {
    final client = _MappedHttpClient({
      '/api/app-sync': http.Response(jsonEncode({
        'ok': true,
        'events': [
          {'id': 'event-1', 'title': 'Upcoming EOT Event', 'status': 'published'},
        ],
        'artists': [
          {'id': 'artist-1', 'name': 'EOT Artist'},
        ],
        'cities': [
          {'id': 'city-1', 'name': 'Guwahati'},
        ],
        'announcements': [],
      }), 200, headers: {'content-type': 'application/json'}),
      '/api/events': http.Response('temporarily unavailable', 503),
      '/api/artists': http.Response('temporarily unavailable', 503),
      '/api/banners': http.Response(jsonEncode({
        'banners': [
          {
            'id': 'banner-1',
            'title': 'EOT spotlight',
            'image_url': 'https://images.example/banner.jpg',
            'link_type': 'event',
            'event_id': 'event-1',
            'sort_order': 1,
          },
        ],
      }), 200, headers: {'content-type': 'application/json'}),
    });
    final api = EotApi(client: client);

    final data = await api.fetchSync();

    expect(data.events.single.id, 'event-1');
    expect(data.artists.single.id, 'artist-1');
    expect(data.cities, ['Guwahati']);
    expect(data.banners.single.id, 'banner-1');
    expect(data.banners.single.eventId, 'event-1');
    api.dispose();
  });

  test('core catalogue failure is reported as an API error', () async {
    final client = _MappedHttpClient({
      '/api/app-sync': http.Response('temporarily unavailable', 503),
      '/api/events': http.Response('temporarily unavailable', 503),
      '/api/artists': http.Response('temporarily unavailable', 503),
    });
    final api = EotApi(client: client);

    await expectLater(api.fetchSync(), throwsA(isA<EotApiException>()));
    api.dispose();
  });
}
