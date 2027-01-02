import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:eot_native/data/models.dart';
import 'package:eot_native/data/native_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  final stores = <NativeStore>[];

  setUp(() async {
    sqfliteFfiInit();
    tempDirectory = await Directory.systemTemp.createTemp('eot-native-store-');
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    for (final store in stores) {
      await store.close();
    }
    stores.clear();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  NativeStore newStore(String name) {
    final store = NativeStore(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, '$name.sqlite'),
    );
    stores.add(store);
    return store;
  }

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
    'banners': [
      {
        'id': 'banner-1',
        'title': 'EOT spotlight',
        'subtitle': 'Live experiences',
        'image_url': 'https://images.example/eot-banner.jpg',
        'link_type': 'event',
        'event_id': 'eot-event-1',
        'sort_order': 1,
      },
    ],
  });

  EotEvent archived(String id, String title, String date) => EotEvent.fromJson({
    'id': id,
    'title': title,
    'event_date': date,
    'status': 'archived',
    'tags': ['eot_tour_id:history-tour', 'eot_tour_name:History Tour'],
    'artists': ['Artist One', 'Artist Two'],
  });

  test('saved event IDs and snapshots persist, update and remove transactionally', () async {
    final store = newStore('saved');
    final event = sampleCatalogue().events.single;

    await store.save(event);
    expect(await store.savedIds(), contains(event.id));
    expect((await store.savedSnapshots())[event.id]?.title, 'EOT Tour Stop');

    final updated = EotEvent.fromJson({...event.toJson(), 'title': 'Updated Tour Stop'});
    await store.save(updated);
    expect((await store.savedSnapshots())[event.id]?.title, 'Updated Tour Stop');

    await store.remove(event.id);
    expect(await store.savedIds(), isNot(contains(event.id)));
    expect(await store.savedSnapshots(), isEmpty);
  });

  test('concurrent save actions are serialized without losing another event', () async {
    final store = newStore('concurrent');
    final base = sampleCatalogue().events.single;
    final second = EotEvent.fromJson({...base.toJson(), 'id': 'eot-event-2', 'title': 'Second EOT event'});

    await Future.wait([store.save(base), store.save(second)]);

    expect(await store.savedIds(), {'eot-event-1', 'eot-event-2'});
    expect((await store.savedSnapshots()).keys, containsAll(['eot-event-1', 'eot-event-2']));
  });

  test('compressed catalogue cache restores events, artists, tours and linked notices', () async {
    final store = newStore('catalogue');
    await store.saveCatalogue(sampleCatalogue());

    final cached = await store.cachedCatalogue();
    expect(cached, isNotNull);
    expect(cached!.data.events.single.tourId, 'tour-2027');
    expect(cached.data.events.single.artists, ['Artist One', 'Artist Two']);
    expect(cached.data.artists.single.verified, isTrue);
    expect(cached.data.cities, ['Guwahati']);
    expect(cached.data.announcements.single.eventId, 'eot-event-1');
    expect(cached.data.banners.single.id, 'banner-1');
    expect(cached.data.banners.single.eventId, 'eot-event-1');
    expect(cached.cachedAt, isA<DateTime>());
  });

  test('followed artist IDs persist and can be removed', () async {
    final store = newStore('follows');
    await store.setArtistFollowed('artist-1', true);
    await store.setArtistFollowed('artist-2', true);
    expect(await store.followedArtistIds(), {'artist-1', 'artist-2'});

    await store.setArtistFollowed('artist-1', false);
    expect(await store.followedArtistIds(), {'artist-2'});
    await store.setArtistFollowed('  ', true);
    expect(await store.followedArtistIds(), {'artist-2'});
  });

  test('archived history pages merge atomically into one compressed offline snapshot', () async {
    final store = newStore('archive');
    await store.saveArchivedPage(EotArchivedPage(
      events: [archived('past-1', 'Past One', '2026-12-10')],
      total: 2,
      limit: 1,
      offset: 0,
      nextOffset: 1,
      generatedAt: DateTime.utc(2027, 1, 1),
    ));
    await store.saveArchivedPage(EotArchivedPage(
      events: [archived('past-2', 'Past Two', '2026-11-10')],
      total: 2,
      limit: 1,
      offset: 1,
      nextOffset: null,
      generatedAt: DateTime.utc(2027, 1, 1),
    ));

    final cached = await store.cachedArchivedPage();
    expect(cached, isNotNull);
    expect(cached!.events.map((event) => event.id), ['past-1', 'past-2']);
    expect(cached.events.every((event) => event.status == 'archived'), isTrue);
    expect(cached.events.every((event) => event.tourId == 'history-tour'), isTrue);
    expect(cached.isCached, isTrue);
    expect(cached.nextOffset, isNull);
  });

  test('weekly leaderboard is cached and restored for offline viewing', () async {
    final store = newStore('leaderboard');
    final board = EotWeeklyLeaderboard.fromJson({
      'weekStart': '2026-12-28',
      'weekEnd': '2027-01-03',
      'status': 'finalized',
      'leaderboard': [
        {'rank': 1, 'displayName': 'EOT Member One', 'points': 120},
        {'rank': 2, 'displayName': 'EOT Member Two', 'points': 90},
      ],
      'winners': [
        {'rank': 1, 'displayName': 'EOT Member One', 'points': 120},
      ],
      'updatedAt': '2027-01-01T15:00:00Z',
    });

    await store.saveWeeklyLeaderboard(board);
    final cached = await store.cachedWeeklyLeaderboard();
    expect(cached, isNotNull);
    expect(cached!.weekStart, '2026-12-28');
    expect(cached.leaderboard.first.displayName, 'EOT Member One');
    expect(cached.leaderboard.first.points, 120);
    expect(cached.winners.single.rank, 1);
    expect(cached.updatedAt, DateTime.parse('2027-01-01T15:00:00Z'));
  });

  test('legacy SharedPreferences data migrates once and is retained', () async {
    final catalogue = sampleCatalogue();
    final payload = base64Encode(gzip.encode(utf8.encode(jsonEncode(catalogue.toJson()))));
    SharedPreferences.setMockInitialValues({
      'eot.saved.event.ids.v1': ['legacy-event'],
      'eot.followed.artist.ids.v1': ['legacy-artist'],
      'eot.saved.event.snapshots.v1': jsonEncode({
        'legacy-event': {...catalogue.events.single.toJson(), 'id': 'legacy-event'},
      }),
      'eot.catalogue.snapshot.gzip.v1': jsonEncode({
        'schema_version': 1,
        'cached_at': '2027-01-01T12:00:00Z',
        'payload_gzip_base64': payload,
      }),
    });
    final store = newStore('migration');

    expect(await store.savedIds(), {'legacy-event'});
    expect(await store.followedArtistIds(), {'legacy-artist'});
    expect((await store.savedSnapshots())['legacy-event']?.id, 'legacy-event');
    expect((await store.cachedCatalogue())?.data.events.single.id, 'eot-event-1');

    // The migration marker is durable. Later legacy preference edits cannot
    // overwrite the SQLite source during subsequent app launches.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('eot.saved.event.ids.v1', ['must-not-replace']);
    await store.close();
    stores.remove(store);

    final reopened = newStore('migration');
    expect(await reopened.savedIds(), {'legacy-event'});
  });

  test('corrupt compressed catalogue cache is ignored safely', () async {
    final store = newStore('corrupt');
    SharedPreferences.setMockInitialValues({
      'eot.catalogue.snapshot.gzip.v1': '{"schema_version":1,"payload_gzip_base64":"bad-data","cached_at":"2027-01-01T00:00:00Z"}',
    });
    await store.close();
    stores.remove(store);
    final reopened = newStore('corrupt');
    expect(await reopened.cachedCatalogue(), isNull);
  });
}
