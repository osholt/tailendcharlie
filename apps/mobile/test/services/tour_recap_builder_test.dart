import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/completed_ride.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/ride_role.dart';
import 'package:ride_relay/domain/tour_journal.dart';
import 'package:ride_relay/services/tour_recap_builder.dart';

GeoPoint _stepMeters(
  GeoPoint origin, {
  required double northMeters,
  required double eastMeters,
  double? elevationMeters,
  DateTime? recordedAt,
}) {
  const metersPerDegLat = 111_320.0;
  final metersPerDegLon =
      metersPerDegLat * math.cos(origin.latitude * math.pi / 180);
  return GeoPoint(
    latitude: origin.latitude + northMeters / metersPerDegLat,
    longitude: origin.longitude + eastMeters / metersPerDegLon,
    elevationMeters: elevationMeters,
    recordedAt: recordedAt,
  );
}

/// Builds a mountain-pass track with [hairpinCount] tight 180° switchbacks
/// separated by 250 m ramps.
List<GeoPoint> _buildSwitchbackTrack({
  required GeoPoint origin,
  required int hairpinCount,
  required DateTime startUtc,
}) {
  final points = <GeoPoint>[];
  var east = 0.0;
  var north = 0.0;
  var elevation = 1800.0;
  var time = startUtc;
  var directionEast = 1.0;

  void addPoint() {
    points.add(
      _stepMeters(
        origin,
        northMeters: north,
        eastMeters: east,
        elevationMeters: elevation,
        recordedAt: time,
      ),
    );
  }

  addPoint();
  for (var h = 0; h < hairpinCount; h += 1) {
    // 250 m straight climb ramp (10 steps of 25 m, 2 s each => 12.5 m/s).
    for (var s = 0; s < 10; s += 1) {
      east += directionEast * 25.0;
      north += 2.0;
      elevation += 10.0;
      time = time.add(const Duration(seconds: 2));
      addPoint();
    }
    // Tight 180° semicircle switchback of radius 20 m (arc length ~63 m).
    const radius = 20.0;
    const turnSteps = 4;
    final centerNorth = north + radius;
    final centerEast = east;
    for (var s = 1; s <= turnSteps; s += 1) {
      final angle = -math.pi / 2 + (math.pi * s / turnSteps);
      east = centerEast + directionEast * radius * math.cos(angle);
      north = centerNorth + radius * math.sin(angle);
      elevation += 4.0;
      time = time.add(const Duration(seconds: 2));
      addPoint();
    }
    directionEast = -directionEast;
  }

  // Final straight exit ramp.
  for (var s = 0; s < 10; s += 1) {
    east += directionEast * 25.0;
    north += 2.0;
    elevation += 8.0;
    time = time.add(const Duration(seconds: 2));
    addPoint();
  }
  return points;
}

void main() {
  group('TourJournalStore', () {
    late Directory tempDir;
    late File storeFile;
    late TourJournalStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('tour_journal_store_');
      storeFile = File('${tempDir.path}/journal.json');
      store = TourJournalStore(storeFile);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'persists entries, filters by ride/trip, and strips localPhotoPath from shareable JSON',
      () async {
        final entry1 = TourJournalEntry(
          id: 'j-1',
          rideId: 'ride-1',
          tripId: 'trip-alps',
          timestampUtc: DateTime.utc(2026, 8, 1, 10, 0),
          point: const GeoPoint(latitude: 46.5286, longitude: 10.4530),
          note: 'Coffee at the top of Stelvio!',
          localPhotoPath: '/var/mobile/Documents/photos/stelvio_001.jpg',
          elevationMeters: 2757,
          countryCode: 'it',
          tags: const ['pass', 'coffee'],
        );
        final entry2 = TourJournalEntry(
          id: 'j-2',
          rideId: 'ride-2',
          tripId: 'trip-alps',
          timestampUtc: DateTime.utc(2026, 8, 1, 8, 0),
          point: const GeoPoint(latitude: 46.6000, longitude: 10.3500),
          note: 'Crossing from Switzerland',
          elevationMeters: 2501,
          countryCode: 'CH',
        );

        await store.upsert(entry1);
        await store.upsert(entry2);

        // Shareable JSON must NEVER include localPhotoPath.
        expect(entry1.toJson()['localPhotoPath'], isNotNull);
        expect(entry1.toShareableJson().containsKey('localPhotoPath'), isFalse);

        final forTrip = await store.listForTrip('trip-alps');
        // Chronological order: j-2 (08:00) before j-1 (10:00).
        expect(forTrip.map((e) => e.id).toList(), ['j-2', 'j-1']);
        expect(forTrip.last.countryCode, 'IT');

        final forRide = await store.listForRide('ride-1');
        expect(forRide.map((e) => e.id).toList(), ['j-1']);
        expect(forRide.single.localPhotoPath, entry1.localPhotoPath);

        expect(await store.delete('j-1'), isTrue);
        expect(await store.listForRide('ride-1'), isEmpty);
      },
    );
  });

  group('TourRecapBuilder', () {
    test('detects hairpins accurately and ignores straight/gentle roads', () {
      const origin = GeoPoint(latitude: 46.5286, longitude: 10.4530);
      final start = DateTime.utc(2026, 8, 1, 9, 0);

      final switchbacks = _buildSwitchbackTrack(
        origin: origin,
        hairpinCount: 3,
        startUtc: start,
      );
      expect(TourRecapBuilder.countHairpins(switchbacks), 3);

      // Straight road -> 0 hairpins.
      final straight = [
        for (var i = 0; i <= 20; i += 1)
          _stepMeters(origin, northMeters: i * 40.0, eastMeters: 0),
      ];
      expect(TourRecapBuilder.countHairpins(straight), 0);
    });

    test(
      'builds complete TourRecap with km and mi formatting and excludes private photo paths',
      () {
        const origin = GeoPoint(latitude: 46.5286, longitude: 10.4530);
        final t0 = DateTime.utc(2026, 8, 1, 8, 0);
        final passTrack = _buildSwitchbackTrack(
          origin: origin,
          hairpinCount: 2,
          startUtc: t0,
        );
        // Append a 15-minute stationary coffee break (speed = 0 m/s) that should
        // NOT inflate movingDuration.
        final stoppedPoint = GeoPoint(
          latitude: passTrack.last.latitude,
          longitude: passTrack.last.longitude,
          elevationMeters: passTrack.last.elevationMeters,
          recordedAt: passTrack.last.recordedAt!.add(
            const Duration(seconds: 60),
          ),
        );
        final fullTrack = [...passTrack, stoppedPoint];

        final ride = CompletedRide(
          rideId: 'ride-alps-1',
          rideCode: 'ALPS01',
          rideName: 'Alps Day 1',
          localDisplayName: 'Rider',
          localRole: RideRole.lead,
          startedAt: t0,
          endedAt: t0.add(const Duration(hours: 3)),
          archivedAt: t0.add(const Duration(hours: 3)),
          riderCount: 4,
          eventCount: 50,
          totalDistanceMeters: 160_934.4, // exactly 100.0 miles / 160.9 km
          markerSessions: const [],
          plannedRoute: null,
          traveledRoute: ImportedRoute(
            id: 'track-1',
            name: 'Alps Day 1',
            importedAt: t0,
            sourceFileName: 'alps.gpx',
            paths: [RoutePath(kind: RoutePathKind.track, points: fullTrack)],
            waypoints: const [],
          ),
        );

        final entries = [
          TourJournalEntry(
            id: 'note-ch',
            rideId: ride.rideId,
            timestampUtc: t0.add(const Duration(minutes: 30)),
            point: origin,
            note: 'Umbrail Pass',
            localPhotoPath: '/private/phone/secret_photo.jpg',
            elevationMeters: 2501,
            countryCode: 'CH',
          ),
          TourJournalEntry(
            id: 'note-it',
            rideId: ride.rideId,
            timestampUtc: t0.add(const Duration(hours: 1)),
            point: origin,
            note: 'Stelvio Summit',
            elevationMeters: 2757,
            countryCode: 'IT',
          ),
        ];

        final kmRecap = TourRecapBuilder.build(
          title: 'Alpine Passes 2026',
          rides: [ride],
          journalEntries: entries,
          additionalCountries: const ['FR'],
          distanceUnit: DistanceUnit.kilometres,
        );

        expect(kmRecap.totalDistanceMeters, closeTo(160_934.4, 0.1));
        expect(kmRecap.countriesCrossed, ['FR', 'CH', 'IT']);
        expect(kmRecap.highestElevationMeters, 2757);
        expect(kmRecap.hairpinCount, 2);
        expect(kmRecap.journalEntryCount, 2);
        // Moving time excludes the stationary 60s break and uses track moving time.
        expect(kmRecap.movingDuration, const Duration(seconds: 76));
        expect(kmRecap.shareableSummaryText, contains('160.9 km'));
        expect(kmRecap.shareableSummaryText, contains('FR → CH → IT'));
        expect(kmRecap.shareableSummaryText, contains('2757 m'));
        expect(kmRecap.shareableSummaryText, contains('2 hairpins'));
        expect(kmRecap.shareableSummaryText, contains('2 journal notes'));
        expect(
          kmRecap.shareableSummaryText,
          isNot(contains('secret_photo.jpg')),
        );

        final miRecap = TourRecapBuilder.build(
          title: 'Alpine Passes 2026',
          rides: [ride],
          journalEntries: entries,
          distanceUnit: DistanceUnit.miles,
        );
        expect(miRecap.shareableSummaryText, contains('100.0 mi'));
        expect(miRecap.shareableSummaryText, contains('9045 ft'));
      },
    );
  });
}
