import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/data/touring_trip_store.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/touring_trip.dart';

ImportedRoute _sampleRoute(String id, List<GeoPoint> points) => ImportedRoute(
  id: id,
  name: 'Route $id',
  importedAt: DateTime.utc(2026, 6, 1, 8, 0),
  sourceFileName: '$id.gpx',
  paths: [RoutePath(kind: RoutePathKind.route, points: points)],
  waypoints: [
    RouteWaypoint(point: points.first, name: 'Start'),
    RouteWaypoint(point: points.last, name: 'Finish'),
  ],
);

TouringTrip _walesTrip({
  String id = 'trip-wales',
  DateTime? updatedAt,
  bool includeEmbedded = false,
}) {
  final day1Points = const [
    GeoPoint(latitude: 51.4545, longitude: -2.5879),
    GeoPoint(latitude: 51.9480, longitude: -3.3900),
  ];
  final day2Points = const [
    GeoPoint(latitude: 51.9480, longitude: -3.3900),
    GeoPoint(latitude: 52.4153, longitude: -4.0829),
  ];
  final day3Points = const [
    GeoPoint(latitude: 52.4153, longitude: -4.0829),
    GeoPoint(latitude: 53.1155, longitude: -3.8016),
  ];

  return TouringTrip(
    id: id,
    name: '3-Day Wales Tour',
    startDate: DateTime.utc(2026, 7, 10),
    notes: 'Pack waterproofs for Snowdonia.',
    createdAt: DateTime.utc(2026, 6, 1, 10, 0),
    updatedAt: updatedAt ?? DateTime.utc(2026, 6, 2, 12, 0),
    days: [
      TouringTripDay(
        dayNumber: 2,
        title: 'Elan Valley & Mid Wales',
        routeId: 'wales-d2',
        embeddedRoute: includeEmbedded
            ? _sampleRoute('wales-d2', day2Points)
            : null,
        startName: 'Brecon',
        endName: 'Aberystwyth',
        distanceMeters: 185_000,
        estimatedDuration: const Duration(hours: 3, minutes: 45),
        overnightStopName: 'Marine Hotel Aberystwyth',
        overnightPoint: const GeoPoint(latitude: 52.4170, longitude: -4.0850),
      ),
      TouringTripDay(
        dayNumber: 1,
        title: 'Bristol to Brecon Beacons',
        routeId: 'wales-d1',
        embeddedRoute: includeEmbedded
            ? _sampleRoute('wales-d1', day1Points)
            : null,
        startName: 'Bristol',
        endName: 'Brecon',
        distanceMeters: 140_000,
        estimatedDuration: const Duration(hours: 2, minutes: 30),
        overnightStopName: 'Castle of Brecon Hotel',
        overnightPoint: const GeoPoint(latitude: 51.9485, longitude: -3.3910),
      ),
      TouringTripDay(
        dayNumber: 3,
        title: 'Snowdonia Passes',
        routeId: 'wales-d3',
        embeddedRoute: includeEmbedded
            ? _sampleRoute('wales-d3', day3Points)
            : null,
        startName: 'Aberystwyth',
        endName: 'Betws-y-Coed',
        distanceMeters: 165_000,
        estimatedDuration: const Duration(hours: 3, minutes: 15),
        overnightStopName: 'Royal Oak Hotel',
        overnightPoint: const GeoPoint(latitude: 53.0930, longitude: -3.8020),
      ),
    ],
  );
}

void main() {
  group('TouringTrip & TouringTripBundle', () {
    test('orders days, computes totals, and advances via nextDayAfter', () {
      final trip = _walesTrip(includeEmbedded: true);

      expect(trip.days.map((d) => d.dayNumber).toList(), [1, 2, 3]);
      expect(trip.totalDistanceMeters, 490_000);
      expect(
        trip.totalEstimatedDuration,
        const Duration(hours: 9, minutes: 30),
      );
      expect(trip.nextDayAfter(1)?.dayNumber, 2);
      expect(trip.nextDayAfter(2)?.dayNumber, 3);
      expect(trip.nextDayAfter(3), isNull);
      expect(trip.nextDayAfter(0)?.dayNumber, 1);
    });

    test(
      'batchOfflineCorridorPoints collects all day legs and overnight pins',
      () {
        final trip = _walesTrip(includeEmbedded: false);
        final lookup = {
          'wales-d1': _sampleRoute('wales-d1', const [
            GeoPoint(latitude: 51.4545, longitude: -2.5879),
            GeoPoint(latitude: 51.9480, longitude: -3.3900),
          ]),
          'wales-d2': _sampleRoute('wales-d2', const [
            GeoPoint(latitude: 51.9480, longitude: -3.3900),
            GeoPoint(latitude: 52.4153, longitude: -4.0829),
          ]),
        };

        final legs = trip.batchOfflineCorridorPoints(routeLookup: lookup);

        expect(legs, hasLength(3));
        expect(
          legs[0],
          hasLength(3),
        ); // 2 route points + distinct overnight pin
        expect(legs[1], hasLength(3));
        // Day 3 has no route in lookup, so overnight point still yields a leg.
        expect(legs[2], hasLength(1));
        expect(legs[2].single.latitude, closeTo(53.0930, 1e-6));
      },
    );

    test(
      'bundle encode/decode hydrates embedded routes and validates schema',
      () {
        final trip = _walesTrip(includeEmbedded: false);
        final d1Route = _sampleRoute('wales-d1', const [
          GeoPoint(latitude: 51.4545, longitude: -2.5879),
          GeoPoint(latitude: 51.9480, longitude: -3.3900),
        ]);

        final encoded = TouringTripBundle.encode(
          trip,
          routesById: {'wales-d1': d1Route},
          exportedAt: DateTime.utc(2026, 6, 5, 9, 0),
          exportedBy: 'Alice (Leader)',
        );
        final decoded = TouringTripBundle.decode(encoded);

        expect(decoded.schemaVersion, TouringTripBundle.currentSchemaVersion);
        expect(decoded.exportedBy, 'Alice (Leader)');
        expect(decoded.trip.id, trip.id);
        expect(decoded.trip.days, hasLength(3));
        expect(decoded.trip.dayByNumber(1)?.embeddedRoute?.id, 'wales-d1');
        expect(decoded.trip.dayByNumber(1)?.embeddedRoute?.pathPointCount, 2);
        expect(decoded.trip.dayByNumber(2)?.embeddedRoute, isNull);

        final badVersion = jsonEncode({
          'bundleType': TouringTripBundle.bundleType,
          'schemaVersion': 99,
          'exportedAt': DateTime.utc(2026, 6, 5).toIso8601String(),
          'trip': trip.toJson(),
        });
        expect(
          () => TouringTripBundle.decode(badVersion),
          throwsFormatException,
        );
        expect(
          () => TouringTripBundle.decode('{not-json'),
          throwsFormatException,
        );
      },
    );

    test(
      'bundle decode always resets offlineMapReady to false on imported days',
      () {
        final trip = _walesTrip(includeEmbedded: true);
        final readyTrip = trip.copyWith(
          days: [
            for (final day in trip.days) day.copyWith(offlineMapReady: true),
          ],
        );
        expect(readyTrip.allDaysOfflineReady, isTrue);

        final encoded = TouringTripBundle.encode(readyTrip);
        final decoded = TouringTripBundle.decode(encoded);

        expect(decoded.trip.allDaysOfflineReady, isFalse);
        expect(decoded.trip.offlineReadyDayCount, 0);
        for (final day in decoded.trip.days) {
          expect(day.offlineMapReady, isFalse);
        }
      },
    );
  });

  group('TouringTripStore', () {
    late Directory tempDir;
    late File storeFile;
    late DateTime currentTime;
    late TouringTripStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('touring_trip_store_');
      storeFile = File('${tempDir.path}/trips.json');
      currentTime = DateTime.utc(2026, 6, 10, 8, 0);
      store = TouringTripStore(storeFile, clock: () => currentTime);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'supports upsert, get, list ordering, markDayOfflineReady, and delete',
      () async {
        final older = _walesTrip(
          id: 'trip-older',
          updatedAt: DateTime.utc(2026, 6, 1, 8, 0),
        );
        final newer = _walesTrip(
          id: 'trip-newer',
          updatedAt: DateTime.utc(2026, 6, 8, 8, 0),
        );

        await store.upsert(older);
        await store.upsert(newer);

        final listed = await store.list();
        expect(listed.map((t) => t.id).toList(), ['trip-newer', 'trip-older']);

        final fetched = await store.get('trip-older');
        expect(fetched?.name, '3-Day Wales Tour');
        expect(fetched?.allDaysOfflineReady, isFalse);

        currentTime = DateTime.utc(2026, 6, 11, 14, 30);
        final updated = await store.markDayOfflineReady('trip-older', 1, true);
        expect(updated, isNotNull);
        expect(updated!.dayByNumber(1)!.offlineMapReady, isTrue);
        expect(updated.dayByNumber(2)!.offlineMapReady, isFalse);
        expect(updated.offlineReadyDayCount, 1);
        expect(updated.updatedAt, currentTime);

        // Re-reading from disk confirms atomic persistence with no leftover temp files.
        final reloaded = await TouringTripStore(storeFile).get('trip-older');
        expect(reloaded?.dayByNumber(1)?.offlineMapReady, isTrue);
        expect(await File('${storeFile.path}.tmp').exists(), isFalse);
        expect(await File('${storeFile.path}.bak').exists(), isFalse);

        expect(await store.markDayOfflineReady('trip-older', 99, true), isNull);
        expect(await store.delete('trip-newer'), isTrue);
        expect(await store.delete('missing'), isFalse);
        expect((await store.list()).map((t) => t.id).toList(), ['trip-older']);
      },
    );

    test(
      'recovers gracefully from corrupted primary JSON and damaged entries',
      () async {
        await storeFile.writeAsString('{corrupted json!!!');
        expect(await store.list(), isEmpty);

        // Backup recovery when primary is corrupted.
        final validTrip = _walesTrip(id: 'trip-backup');
        await File('${storeFile.path}.bak').writeAsString(
          jsonEncode({
            'schemaVersion': 1,
            'trips': [validTrip.toJson()],
          }),
        );
        final recovered = await store.list();
        expect(recovered.map((t) => t.id).toList(), ['trip-backup']);

        // Partial corruption: one bad entry skipped, valid entry preserved.
        await storeFile.writeAsString(
          jsonEncode({
            'schemaVersion': 1,
            'trips': [
              {'id': 'broken', 'name': 123, 'days': 'not-a-list'},
              validTrip.toJson(),
            ],
          }),
        );
        final partial = await store.list();
        expect(partial.map((t) => t.id).toList(), ['trip-backup']);
      },
    );
  });
}
