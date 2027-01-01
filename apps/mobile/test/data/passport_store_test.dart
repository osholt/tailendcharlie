import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/data/passport_store.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/data/personal_poi_store.dart';
import 'package:ride_relay/features/passports/passport_catalogue.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:ride_relay/domain/ride_passport.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:sqflite/sqflite.dart';

import '../support/sqlite_host.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const origin = GeoPoint(latitude: 51, longitude: -2);
  BikerPlace stop(String id, double lat, {bool archived = false}) => BikerPlace(
    id: id,
    name: id,
    address: '',
    point: GeoPoint(latitude: lat, longitude: -2),
    archived: archived,
    source: archived ? 'Bike + Brew Passport 2026' : 'My places',
  );
  final a = stop('a', 51.12), b = stop('b', 51.2), c = stop('c', 51.04);
  final old = stop('old', 51.01, archived: true);
  final season = RidePassport(
    id: 'event',
    name: 'Spring ride',
    stops: [a, b, a],
    start: '2025-04-01',
    end: '2025-04-30',
  );
  test('calendar limits include both days, repeat visits count once', () {
    final visits = {
      'a': ['2025-05-01', '2025-04-01', '2025-03-31'],
      'b': ['2025-05-01'],
    };
    expect(season.lastVisit(visits, 'a'), '2025-04-01');
    expect(season.progress(visits), '1/2 · 50%');
    visits['b']!.add('2025-04-30');
    expect(season.progress(visits), '2/2 · 100%');
    expect(season.ended('2025-04-30'), isFalse);
    expect(season.ended('2025-05-01'), isTrue);
    expect(
      RidePassport(id: 'empty', name: '', stops: []).progress(visits),
      '0/0 · 0%',
    );
    expect(
      () => RidePassport(
        id: 'x',
        name: '',
        stops: [a],
        start: '2025-04-01',
        end: '2025-03-01',
      ),
      throwsArgumentError,
    );
  });
  test(
    'nearest joined stops exclude skipped, archived, already visited and out of season',
    () {
      final all = [
        season,
        RidePassport(
          id: 'forever',
          name: 'Any time',
          stops: [old, a, c, stop('here', 51.0001), stop('skip', 51.02)],
        ),
        RidePassport(
          id: 'archive',
          name: 'Archive',
          stops: [stop('other', 51.01)],
          archive: true,
        ),
        RidePassport(id: 'other', name: 'Other', stops: [stop('other', 51.01)]),
      ];
      List<String> picks(String today) => nextPassportStops(
        passports: all,
        joined: {'event', 'archive', 'forever'},
        visits: {
          'a': ['2024-02-01'],
        },
        origin: origin,
        today: today,
        excluded: {'skip'},
      ).map((s) => s.place.id).toList();
      expect(picks('2025-04-01'), ['c', 'a', 'b']);
      expect(picks('2025-05-01'), ['c']);
      expect(picks('2025-03-31'), ['c']);
    },
  );
  test(
    'no archive-only, home or work place in the personal challenge',
    () async {
      await sqliteHost();
      databaseFactory = databaseFactorySqflitePlugin;
      final store = await PassportStore.open(
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(store.close);
      final now = DateTime.now();
      PersonalPoi saved(
        String id, {
        PersonalPoiKind kind = PersonalPoiKind.custom,
      }) => PersonalPoi(
        id: id,
        kind: kind,
        name: id,
        sourceNamespace: 'biker_cafe',
        sourceId: id,
        latitude: 51.02,
        longitude: -1.8,
        createdAt: now,
        updatedAt: now,
      );
      final lists = PassportCatalogue(
        store: store,
        everyday: BikerPlaceCatalogue(places: [a]),
        archive: BikerPlaceCatalogue(places: [old, a]),
        discovery: const MotorcycleDiscoveryCatalogue([]),
        personal: [
          saved('a'),
          saved('old'),
          saved('home', kind: PersonalPoiKind.home),
          saved('work', kind: PersonalPoiKind.work),
        ],
      );
      final mine = lists.all.firstWhere((p) => p.id == 'saved');
      expect(mine.stops.map((p) => p.id), ['a']);
      expect(lists.places.keys, ['a']);
      await store.stamp('missing', DateTime(2025, 1, 2), '', null);
      expect(lists.removed, ['missing']);
    },
  );
  test('leaving a custom passport preserves unavailable stops', () async {
    await sqliteHost();
    databaseFactory = databaseFactorySqflitePlugin;
    final store = await PassportStore.open(databasePath: inMemoryDatabasePath);
    addTearDown(store.close);
    final own = RidePassport(
      id: 'own',
      name: 'Day out',
      stops: [a, b],
      custom: true,
    );
    await store.savePassport(own, join: true);
    // A catalogue can be missing while offline or after a pin is removed.
    final empty = store.customPassports({}).single;
    await store.setJoined(empty, join: false);
    await expectLater(store.setJoined(empty, join: true), throwsArgumentError);
    expect(store.joined, isEmpty);
    final partial = store.customPassports({'a': a}).single;
    await store.setJoined(partial, join: true);
    expect(store.joined, {'own'});
    expect(store.customPassports({'a': a, 'b': b}).single.stops, [a, b]);
  });

  test(
    'journal survives reopening, keeps photos out of progress, edits and removes a stamp',
    () async {
      await sqliteHost();
      databaseFactory = databaseFactorySqflitePlugin;
      Future<PassportStore> open() =>
          PassportStore.open(databasePath: inMemoryDatabasePath);
      var store = await open();
      addTearDown(() => store.close());
      expect(store.suggest, isFalse);
      final own = RidePassport(
        id: 'own',
        name: 'Coffee',
        stops: [a, b],
        custom: true,
      );
      await store.savePassport(own, join: true);
      await store.setSuggestions(true);
      await store.exclude('b', true);
      final bytes = Uint8List.fromList([0, 255, 24]);
      await store.stamp('a', DateTime(2025, 4, 29), ' coffee ', bytes);
      await store.stamp('a', DateTime(2025, 4, 1), '', null);
      await expectLater(
        store.stamp('a', DateTime(2025, 4, 29), 'wrong', null),
        throwsArgumentError,
      );
      await expectLater(
        store.stamp('a', DateTime.now().add(const Duration(days: 2)), '', null),
        throwsArgumentError,
      );
      await expectLater(
        store.savePassport(
          RidePassport(
            id: 'archive',
            name: 'Archive',
            stops: [old],
            archive: true,
          ),
          join: true,
        ),
        throwsArgumentError,
      );
      await expectLater(
        store.savePassport(
          RidePassport(
            id: 'custom',
            name: 'Recycled',
            stops: [old],
            custom: true,
          ),
          join: true,
        ),
        throwsArgumentError,
      );
      await store.close();
      store = await open();
      expect(store.joined, {'own'});
      expect(store.customPassports({'a': a}).single.stops, [a]);
      expect(store.suggest, isTrue);
      expect(store.excluded, {'b'});
      expect(store.visits['a'], ['2025-04-29', '2025-04-01']);
      final entry = await store.entry('a', '2025-04-29');
      expect(entry.photo, orderedEquals(bytes));
      expect(entry.note, 'coffee');
      await store.stamp(
        'a',
        DateTime(2025, 4, 28),
        'tea',
        null,
        original: '2025-04-29',
      );
      expect((await store.entry('a', '2025-04-28')).photo, isNull);
      await store.savePassport(own, join: false);
      expect(store.joined, isEmpty);
      await store.removePassport('own');
      expect(store.customPassports({'a': a}), isEmpty);
      expect(own.progress(store.visits), '1/2 · 50%');
      await store.removeVisit('a', '2025-04-28');
      await store.removeVisit('a', '2025-04-01');
      expect(store.visits, isEmpty);
    },
  );
}
