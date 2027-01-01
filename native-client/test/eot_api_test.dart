import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:eot_native/data/eot_api.dart';
import 'package:eot_native/data/models.dart';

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

  test('archive API returns only archived records with pagination metadata', () async {
    final client = _MappedHttpClient({
      '/api/events/archive': http.Response(jsonEncode({
        'ok': true,
        'total': 25,
        'limit': 10,
        'offset': 10,
        'nextOffset': 20,
        'generated_at': '2027-01-02T10:00:00Z',
        'events': [
          {
            'id': 'past-1',
            'title': 'Past Event',
            'status': 'archived',
            'event_date': '2026-12-10',
            'artists': ['Artist One', 'Artist Two'],
            'tags': ['eot_tour_id:past-tour'],
          },
          {
            'id': 'draft-1',
            'title': 'Draft Event',
            'status': 'draft',
          },
        ],
      }), 200, headers: {'content-type': 'application/json'}),
    });
    final api = EotApi(client: client);

    final page = await api.fetchArchivedEvents(limit: 10, offset: 10);

    expect(page.total, 25);
    expect(page.offset, 10);
    expect(page.nextOffset, 20);
    expect(page.events, hasLength(1));
    expect(page.events.single.id, 'past-1');
    expect(page.events.single.tourId, 'past-tour');
    expect(page.events.single.artists, ['Artist One', 'Artist Two']);
    api.dispose();
  });

  test('artist detail endpoint returns its linked published event stops', () async {
    final client = _MappedHttpClient({
      '/api/artists/artist-1': http.Response(jsonEncode({
        'artist': {
          'id': 'artist-1',
          'name': 'Artist One',
          'slug': 'artist-one',
          'is_verified': true,
          'verification_label': 'Verified by EOT',
        },
        'events': [
          {
            'id': 'event-1',
            'title': 'Artist One Live',
            'status': 'published',
            'city': 'Guwahati',
            'artists': ['Artist One', 'Artist Two'],
          },
        ],
      }), 200, headers: {'content-type': 'application/json'}),
    });
    final api = EotApi(client: client);
    const artist = EotArtist(
      id: 'artist-1', name: 'Artist One', slug: 'artist-one', bio: '',
      genre: '', photoUrl: '', websiteUrl: '', instagramUrl: '',
      featured: false, verified: false, verificationLabel: '',
    );

    final detail = await api.fetchArtistDetail(artist);

    expect(detail, isNotNull);
    expect(detail!.artist.verified, isTrue);
    expect(detail.events.single.id, 'event-1');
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
