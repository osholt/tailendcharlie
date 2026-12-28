import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/data/personal_poi_store.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/place_memory.dart';
import 'package:sqflite/sqflite.dart';

// Exercise sqflite's real SQL generation and transactions on the host without
// adding a native Flutter plugin dependency. Only the platform channel is a
// stand-in, backed by Python's standard-library in-memory SQLite connection.
Future<void> _sqliteHost() async {
  const channel = MethodChannel('com.tekartik.sqflite');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final process = await Process.start('python3', [
    '-u',
    '-c',
    r'''
import json, sqlite3, sys
db = sqlite3.connect(":memory:", isolation_level=None)
for line in sys.stdin:
    method, sql, args = json.loads(line)
    try:
        cur = db.execute(sql, args)
        result = None
        if method == "query":
            result = {"columns": [c[0] for c in cur.description], "rows": cur.fetchall()}
        elif method == "insert":
            result = cur.lastrowid
        elif method == "update":
            result = cur.rowcount
        print(json.dumps([result, None]))
    except Exception as err:
        print(json.dumps([None, str(err)]))
''',
  ]);
  final output = StreamIterator(
    process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
  );
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'openDatabase') return {'id': 1};
    if (call.method == 'closeDatabase') return null;
    final params = call.arguments as Map;
    process.stdin.writeln(
      jsonEncode([call.method, params['sql'], params['arguments'] ?? []]),
    );
    if (!await output.moveNext()) {
      throw StateError(await process.stderr.transform(utf8.decoder).join());
    }
    final result = jsonDecode(output.current) as List;
    if (result.last != null) {
      throw PlatformException(code: 'sqlite_error', message: result.last);
    }
    return result.first;
  });
  addTearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await process.stdin.close();
    await output.cancel();
    expect(await process.exitCode, 0);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.utc(2026, 10, 1, 12, 32, 15, 234, 567);
  late PersonalPoiStore store;
  setUp(() async {
    await _sqliteHost();
    store = await PersonalPoiStore.open(
      factory: databaseFactorySqflitePlugin,
      databasePath: inMemoryDatabasePath,
      clock: () => now,
    );
    addTearDown(store.close);
  });

  PersonalPoi place(
    String id, {
    double latitude = 52,
    double longitude = -3,
    String name = 'Café',
  }) => PersonalPoi(
    id: id,
    name: name,
    latitude: latitude,
    longitude: longitude,
    notes: '100% biker_friendly',
    collection: 'Wales',
    category: PersonalPoiCategory.cafe,
    sourceNamespace: 'local',
    sourceId: 'abc',
    createdAt: now,
    updatedAt: now,
  );

  test('round trips metadata, edits and soft deletes', () async {
    await store.upsert(place('a'));
    final original = (await store.get('a'))!;
    expect(original.createdAt, now);
    expect(original.updatedAt, now);
    expect(original.sourceId, 'abc');
    expect(original.sourceNamespace, 'local');
    expect(original.notes, '100% biker_friendly');
    await store.upsert(place('a', name: 'Updated'));
    expect((await store.query()).single.name, 'Updated');
    expect(await store.delete('a'), isTrue);
    expect(await store.delete('a'), isFalse);
    expect(await store.get('a'), isNull);
    expect(await store.query(), isEmpty);
    expect((await store.get('a', includeDeleted: true))!.deletedAt, now);
    expect((await store.query(includeDeleted: true)).single.id, 'a');
  });

  test(
    'combines literal text, category, collection and inclusive bounds',
    () async {
      await store.upsert(place('a'));
      await store.upsert(place('b', latitude: 53));
      expect(
        (await store.query(
          search: 'CAFÉ 100% Wales',
          category: PersonalPoiCategory.cafe,
          collection: 'Wales',
          west: -3,
          east: 0,
          south: 50,
          north: 52,
        )).single.id,
        'a',
      );
      expect(await store.query(search: '100_'), isEmpty);
      expect(await store.query(collection: "Wales' OR 1=1"), isEmpty);
      expect(await store.query(category: PersonalPoiCategory.fuel), isEmpty);
      expect(await store.query(east: -4), isEmpty);
    },
  );

  test(
    'dateline viewport and nearest non-deleted duplicate in metres',
    () async {
      await store.upsert(place('near', longitude: 179.9999));
      await store.upsert(place('far', longitude: 179));
      await store.upsert(place('west', longitude: -179));
      await store.upsert(place('other'));
      expect(await store.query(west: 178, east: -178), hasLength(3));
      expect(
        (await store.duplicateNear(latitude: 52, longitude: -179.9999))?.id,
        'near',
      );
      expect(
        await store.duplicateNear(
          latitude: 52,
          longitude: -179.9999,
          radiusMeters: 5,
        ),
        isNull,
      );
      expect(
        await store.duplicateNear(
          latitude: 52,
          longitude: 179.9999,
          exceptId: 'near',
        ),
        isNull,
      );
      await store.delete('near');
      expect(
        await store.duplicateNear(latitude: 52, longitude: 179.9999),
        isNull,
      );
    },
  );

  test(
    'imports only saved places and keeps subsequent edits and deletions',
    () async {
      const point = GeoPoint(latitude: 51.123456789, longitude: -2.4567);
      final memory = PlaceMemory.inMemory(
        recents: [RecentPlace(label: 'History', point: point, usedAt: now)],
        saved: [
          for (final kind in SavedPlaceKind.values)
            SavedPlace(
              id: kind.name,
              kind: kind,
              name: kind.name.toUpperCase(),
              point: point,
              description: 'Full address',
            ),
        ],
      );
      final saved = memory.saved.map((place) => place.toJson());
      expect(await store.migrateSavedPlaces(saved), 3);
      for (final place in memory.saved) {
        final poi = (await store.get(place.id))!;
        expect(poi.kind.name, place.kind.name);
        expect(poi.category.name, place.kind.name);
        expect(poi.name, place.name);
        expect(poi.notes, place.description);
        expect(poi.latitude, point.latitude);
        expect(poi.longitude, point.longitude);
      }
      await store.delete('home');
      await store.upsert(place('custom', name: 'Renamed'));
      expect(await store.migrateSavedPlaces(saved), 0);
      expect(await store.get('home'), isNull);
      expect((await store.get('custom'))!.name, 'Renamed');
      expect(await store.query(), hasLength(2));
      expect(memory.recents.single.label, 'History');
      expect(memory.saved, hasLength(3));
    },
  );

  test('invalid data cannot partially migrate or overwrite Home', () async {
    await expectLater(store.upsert(place('home')), throwsArgumentError);
    await expectLater(
      store.upsert(place('bad', latitude: double.nan)),
      throwsArgumentError,
    );
    await expectLater(store.query(south: 10, north: -10), throwsArgumentError);
    final valid = const SavedPlace(
      id: 'work',
      kind: SavedPlaceKind.work,
      name: 'Work',
      point: GeoPoint(latitude: 50, longitude: 0),
    ).toJson();
    await expectLater(
      store.migrateSavedPlaces([
        valid,
        {...valid, 'id': 'bad'},
      ]),
      throwsArgumentError,
    );
    expect(await store.query(), isEmpty);
  });
}
