import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eot_native/data/models.dart';
import 'package:eot_native/data/native_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  EotSyncData sampleCatalogue() => EotSyncData.fromJson({
    'ok': true,
    'generated_at': '2027-01-01T12:00:00Z',
    'changed_at': '2027-01-01T11:59:00Z',
    'events': [
      {
        'id': 'eot-event-1',
        'title': 'EOT Tour Stop',
        'city': 'Guwahati',
        'event_date': '2027-03-10',
        'artists': ['Artist One', 'Artist Two'],
        'tags': ['eot_tour_id:tour-2027', 'eot_tour_name:India Tour'],
      },
    ],
    'artists': [
      {'id': 'artist-1', 'name': 'Artist One', 'is_verified': true},
    ],
    'cities': [
      {'id': 'city-1', 'name': 'Guwahati'},
    ],
    'announcements': [
      {
        'id': 'notice-1',
        'title': 'Event update',
        'message': 'New ticket information',
        'event_id': 'eot-event-1',
        'created_at': '2027-01-01T10:00:00Z',
      },
    ],
  });

  test('saved event IDs and snapshots persist, update and remove together', () async {
    final store = NativeStore();
    final event = sampleCatalogue().events.single;

    await store.save(event);
    expect(await store.savedIds(), contains(event.id));
    expect((await store.savedSnapshots())[event.id]?.title, 'EOT Tour Stop');

    final updated = EotEvent.fromJson({
      ...event.toJson(),
      'title': 'Updated Tour Stop',
    });
    await store.save(updated);
    expect((await store.savedSnapshots())[event.id]?.title, 'Updated Tour Stop');

    await store.remove(event.id);
    expect(await store.savedIds(), isNot(contains(event.id)));
    expect(await store.savedSnapshots(), isEmpty);
  });

  test('compressed catalogue cache restores events, artists, tours and linked notices', () async {
    final store = NativeStore();
    await store.saveCatalogue(sampleCatalogue());

    final cached = await store.cachedCatalogue();
    expect(cached, isNotNull);
    expect(cached!.data.events.single.tourId, 'tour-2027');
    expect(cached.data.events.single.artists, ['Artist One', 'Artist Two']);
    expect(cached.data.artists.single.verified, isTrue);
    expect(cached.data.cities, ['Guwahati']);
    expect(cached.data.announcements.single.eventId, 'eot-event-1');
    expect(cached.cachedAt, isA<DateTime>());
  });

  test('corrupt catalogue cache is ignored safely', () async {
    SharedPreferences.setMockInitialValues({
      'eot.catalogue.snapshot.gzip.v1': '{"schema_version":1,"payload_gzip_base64":"bad-data","cached_at":"2027-01-01T00:00:00Z"}',
    });
    final store = NativeStore();
    expect(await store.cachedCatalogue(), isNull);
  });
}
