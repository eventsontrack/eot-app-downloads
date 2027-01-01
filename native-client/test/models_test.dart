import 'package:flutter_test/flutter_test.dart';
import 'package:eot_native/data/models.dart';

void main() {
  group('EotEvent data mapping', () {
    test('preserves multi-artist arrays and explicit tour tags', () {
      final event = EotEvent.fromJson({
        'id': 'event-1',
        'title': 'EOT Live',
        'event_date': '2027-03-12',
        'artists': ['Artist A', 'Artist B'],
        'tags': ['eot_tour_id:tour-42', 'eot_tour_name:India Tour'],
        'featured': 1,
      });
      expect(event.artists, ['Artist A', 'Artist B']);
      expect(event.tourId, 'tour-42');
      expect(event.tourName, 'India Tour');
      expect(event.featured, isTrue);
    });

    test('falls back to legacy single artist field', () {
      final event = EotEvent.fromJson({
        'id': 'event-legacy',
        'title': 'Legacy record',
        'artist': 'Solo Artist',
        'artists': '[]',
        'tags': '["legacy","live"]',
      });
      expect(event.artists, ['Solo Artist']);
      expect(event.tags, ['legacy', 'live']);
    });

    test('retains event fields and stable event ID in local snapshot JSON', () {
      final event = EotEvent.fromJson({
        'id': 'stable-id',
        'title': 'Multi-day Fest',
        'event_date': '2027-01-10',
        'end_date': '2027-01-12',
        'city': 'Guwahati',
        'venue': 'Test Arena',
        'ticket_url': 'https://tickets.example/event',
        'artists': ['Artist One', 'Artist Two'],
        'tags': ['eot_tour_id:summer-27'],
      });
      final restored = EotEvent.fromJson(event.toJson());
      expect(restored.id, 'stable-id');
      expect(restored.endDate, DateTime(2027, 1, 12));
      expect(restored.city, 'Guwahati');
      expect(restored.ticketUrl, 'https://tickets.example/event');
      expect(restored.artists, ['Artist One', 'Artist Two']);
      expect(restored.tourId, 'summer-27');
    });
  });

  group('Explicit tour grouping', () {
    EotEvent event(String id, String city, String date, List<String> tags) =>
        EotEvent.fromJson({
          'id': id,
          'title': 'Tour stop $city',
          'city': city,
          'event_date': date,
          'artist': 'Same Artist',
          'tags': tags,
        });

    test('groups only by exact stable tour ID and sorts stops by date', () {
      final tours = groupTours([
        event('late', 'Delhi', '2027-04-18', ['eot_tour_id:tour-a', 'eot_tour_name:India 2027']),
        event('unrelated', 'Pune', '2027-04-10', ['festival']),
        event('early', 'Mumbai', '2027-04-02', ['eot_tour_id:tour-a', 'eot_tour_name:India 2027']),
        event('other-tour', 'Kolkata', '2027-04-05', ['eot_tour_id:tour-b', 'eot_tour_name:One-off']),
      ]);

      expect(tours, hasLength(1));
      expect(tours.single.id, 'tour-a');
      expect(tours.single.name, 'India 2027');
      expect(tours.single.stops.map((e) => e.id), ['early', 'late']);
    });

    test('does not infer a tour from the same artist or matching title', () {
      final tours = groupTours([
        event('one', 'Delhi', '2027-04-02', ['live']),
        event('two', 'Mumbai', '2027-04-12', ['live']),
      ]);
      expect(tours, isEmpty);
    });
  });

  test('maps artist details with their linked published events', () {
    final detail = EotArtistDetail.fromJson({
      'artist': {
        'id': 'artist-1',
        'name': 'Artist One',
        'bio': 'Artist biography',
        'genre': 'Indie',
        'photo_url': 'https://images.example/artist.jpg',
        'is_verified': true,
        'verification_label': 'Verified by EOT',
      },
      'events': [
        {
          'id': 'event-1',
          'title': 'Live in Guwahati',
          'city': 'Guwahati',
          'artists': ['Artist One', 'Artist Two'],
        },
      ],
    });

    expect(detail.artist.id, 'artist-1');
    expect(detail.artist.verified, isTrue);
    expect(detail.artist.bio, 'Artist biography');
    expect(detail.events.single.id, 'event-1');
    expect(detail.events.single.artists, ['Artist One', 'Artist Two']);
  });

  test('round-trips a full catalogue snapshot for offline cache', () {
    final original = EotSyncData.fromJson({
      'ok': true,
      'generated_at': '2027-01-01T12:00:00Z',
      'changed_at': '2027-01-01T11:59:00Z',
      'events': [{
        'id': 'cache-event',
        'title': 'Offline Tour Stop',
        'event_date': '2027-02-10',
        'city': 'Guwahati',
        'artists': ['Artist One', 'Artist Two'],
        'tags': ['eot_tour_id:tour-cache', 'eot_tour_name:Cached Tour'],
        'ticket_url': 'https://tickets.example/offline',
      }],
      'artists': [{
        'id': 'cache-artist',
        'name': 'Artist One',
        'is_verified': true,
        'verification_label': 'Verified by EOT',
      }],
      'cities': [{'id': 'city-1', 'name': 'Guwahati'}],
      'announcements': [{
        'id': 'notice-1',
        'title': 'EOT update',
        'message': 'Saved to local cache',
        'event_id': 'cache-event',
        'created_at': '2027-01-01T10:00:00Z',
      }],
      'banners': [{
        'id': 'banner-1',
        'title': 'EOT spotlight',
        'subtitle': 'Live events',
        'image_url': 'https://images.example/banner.jpg',
        'link_type': 'event',
        'event_id': 'cache-event',
        'sort_order': 2,
      }],
    });

    final restored = EotSyncData.fromJson(original.toJson());
    expect(restored.events.single.id, 'cache-event');
    expect(restored.events.single.artists, ['Artist One', 'Artist Two']);
    expect(restored.events.single.tourId, 'tour-cache');
    expect(restored.events.single.ticketUrl, 'https://tickets.example/offline');
    expect(restored.artists.single.verified, isTrue);
    expect(restored.artists.single.verificationLabel, 'Verified by EOT');
    expect(restored.cities, ['Guwahati']);
    expect(restored.announcements.single.message, 'Saved to local cache');
    expect(restored.announcements.single.eventId, 'cache-event');
    expect(restored.banners.single.id, 'banner-1');
    expect(restored.banners.single.eventId, 'cache-event');
    expect(restored.banners.single.imageUrl, 'https://images.example/banner.jpg');
    expect(restored.generatedAt, original.generatedAt);
    expect(restored.changedAt, original.changedAt);
  });

  test('excludes archived and draft records from the active catalogue', () {
    final data = EotSyncData.fromJson({
      'events': [
        {'id': 'active', 'title': 'Upcoming', 'status': 'published'},
        {'id': 'past', 'title': 'Past Event', 'status': 'archived'},
        {'id': 'draft', 'title': 'Unpublished Draft', 'status': 'draft'},
      ],
      'artists': [],
      'cities': [],
      'announcements': [],
    });

    expect(data.events.map((event) => event.id), ['active']);
  });

  test('maps paginated archived event history only', () {
    final page = EotArchivedPage.fromJson({
      'ok': true,
      'total': 61,
      'limit': 40,
      'offset': 40,
      'nextOffset': 60,
      'generated_at': '2027-01-01T18:00:00Z',
      'is_cached': true,
      'events': [
        {
          'id': 'archive-1',
          'title': 'Past Festival',
          'event_date': '2026-12-10',
          'status': 'archived',
          'tags': ['eot_tour_id:past-tour'],
          'artists': ['Artist A', 'Artist B'],
        },
        {
          'id': 'not-archived',
          'title': 'Upcoming Event',
          'event_date': '2027-02-10',
          'status': 'published',
        },
      ],
    });

    expect(page.total, 61);
    expect(page.limit, 40);
    expect(page.offset, 40);
    expect(page.nextOffset, 60);
    expect(page.events, hasLength(1));
    expect(page.events.single.status, 'archived');
    expect(page.events.single.tourId, 'past-tour');
    expect(page.events.single.artists, ['Artist A', 'Artist B']);
    expect(page.generatedAt, isNotNull);
    expect(page.isCached, isTrue);
    final restored = EotArchivedPage.fromJson(page.toJson());
    expect(restored.events.single.id, 'archive-1');
    expect(restored.isCached, isTrue);
  });

  test('maps app sync catalogue and metadata', () {
    final data = EotSyncData.fromJson({
      'ok': true,
      'generated_at': '2027-01-01T12:00:00Z',
      'changed_at': '2027-01-01T11:59:00Z',
      'events': [{'id': 'e1', 'title': 'Concert', 'event_date': '2027-02-01'}],
      'artists': [{'id': 'a1', 'name': 'Artist'}],
      'cities': [{'id': 'c1', 'name': 'Guwahati'}],
      'announcements': [{'id': 'n1', 'title': 'Update', 'message': 'Hello'}],
    });
    expect(data.events, hasLength(1));
    expect(data.artists, hasLength(1));
    expect(data.cities, ['Guwahati']);
    expect(data.announcements, hasLength(1));
    expect(data.generatedAt, isNotNull);
  });
}
