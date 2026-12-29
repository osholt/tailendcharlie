import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/circular_ride_planner.dart';
import 'package:ride_relay/services/spontaneous_loop_presets.dart';

GeoPoint _offsetMeters(
  GeoPoint origin, {
  required double bearingDegrees,
  required double distanceMeters,
}) {
  const earthRadius = 6371008.8;
  final angular = distanceMeters / earthRadius;
  final bearing = bearingDegrees * math.pi / 180;
  final lat1 = origin.latitude * math.pi / 180;
  final lon1 = origin.longitude * math.pi / 180;
  final lat2 = math.asin(
    math.sin(lat1) * math.cos(angular) +
        math.cos(lat1) * math.sin(angular) * math.cos(bearing),
  );
  final lon2 =
      lon1 +
      math.atan2(
        math.sin(bearing) * math.sin(angular) * math.cos(lat1),
        math.cos(angular) - math.sin(lat1) * math.sin(lat2),
      );
  return GeoPoint(
    latitude: lat2 * 180 / math.pi,
    longitude: ((lon2 * 180 / math.pi + 540) % 360) - 180,
  );
}

void main() {
  const builder = SpontaneousLoopPresetBuilder();
  const start = GeoPoint(latitude: 51.4545, longitude: -2.5879);

  group('SpontaneousLoopPresetBuilder time/distance presets', () {
    test(
      'quickTwisty1h and halfDay2h produce twisty motorway-free requests',
      () {
        final quick = builder.build(
          preset: SpontaneousLoopPreset.quickTwisty1h,
          start: start,
          preferredDirection: CircularRideDirection.west,
        );
        expect(quick.request.distanceMeters, 55_000);
        expect(quick.request.direction, CircularRideDirection.west);
        expect(quick.request.preferences.style, RouteStyle.twisty);
        expect(quick.request.preferences.avoidMotorways, isTrue);

        final halfDay = builder.build(
          preset: SpontaneousLoopPreset.halfDay2h,
          start: start,
          preferredDirection: CircularRideDirection.southWest,
        );
        expect(halfDay.request.distanceMeters, 115_000);
        expect(halfDay.request.direction, CircularRideDirection.southWest);
        expect(halfDay.request.preferences.style, RouteStyle.twisty);
      },
    );
  });

  group('SpontaneousLoopPreset.viaBikerCafe', () {
    test('selects nearest well-rated café within 20–70 km as midpoint', () {
      final catalogue = BikerPlaceCatalogue(
        places: [
          // Too close (10 km) -> ignored.
          BikerPlace(
            id: 'too-close',
            name: 'Corner Espresso',
            address: 'Near home',
            point: _offsetMeters(
              start,
              bearingDegrees: 0,
              distanceMeters: 10_000,
            ),
            source: 'test',
          ),
          // Within range (28 km) but poorly rated (3.2) -> ignored.
          BikerPlace(
            id: 'low-rated',
            name: 'Soggy Toast Cafe',
            address: 'A38',
            point: _offsetMeters(
              start,
              bearingDegrees: 45,
              distanceMeters: 28_000,
            ),
            source: 'test',
          ),
          // Within range (30 km) but not a café -> ignored.
          BikerPlace(
            id: 'not-cafe',
            name: 'Layby Meetup',
            address: 'B3135',
            point: _offsetMeters(
              start,
              bearingDegrees: 90,
              distanceMeters: 30_000,
            ),
            source: 'test',
            category: 'meetup',
          ),
          // Qualifying nearest well-rated café (36 km due East).
          BikerPlace(
            id: 'winner',
            name: 'Cheddar Gorge Biker Cafe',
            address: 'Cheddar',
            point: _offsetMeters(
              start,
              bearingDegrees: 92,
              distanceMeters: 36_000,
            ),
            source: 'test',
          ),
          // Further qualifying café (55 km South).
          BikerPlace(
            id: 'further',
            name: 'Devon Biker Barn',
            address: 'Devon',
            point: _offsetMeters(
              start,
              bearingDegrees: 180,
              distanceMeters: 55_000,
            ),
            source: 'test',
          ),
          // Too far (85 km) -> ignored.
          BikerPlace(
            id: 'too-far',
            name: 'Distant Diner',
            address: 'Far away',
            point: _offsetMeters(
              start,
              bearingDegrees: 270,
              distanceMeters: 85_000,
            ),
            source: 'test',
          ),
        ],
      );

      final spec = builder.build(
        preset: SpontaneousLoopPreset.viaBikerCafe,
        start: start,
        bikerPlaceCatalogue: catalogue,
        bikerPlaceRatings: const {
          'too-close': 4.9,
          'low-rated': 3.2,
          'winner': 4.7,
          'further': 4.9,
        },
      );

      expect(spec.selectedCafe?.id, 'winner');
      expect(spec.chosenDirection, CircularRideDirection.east);
      expect(spec.request.direction, CircularRideDirection.east);
      expect(spec.request.plannedStops, hasLength(1));
      expect(spec.request.plannedStops.single.fraction, 0.5);
      expect(
        spec.request.plannedStops.single.waypoint.name,
        'Cheddar Gorge Biker Cafe',
      );
      expect(spec.request.distanceMeters, closeTo(36_000 * 2.4, 500));
    });

    test('falls back cleanly when no café lies within 20–70 km', () {
      final spec = builder.build(
        preset: SpontaneousLoopPreset.viaBikerCafe,
        start: start,
        preferredDirection: CircularRideDirection.northEast,
        bikerPlaceCatalogue: BikerPlaceCatalogue.empty,
      );

      expect(spec.selectedCafe, isNull);
      expect(spec.chosenDirection, CircularRideDirection.northEast);
      expect(spec.request.plannedStops, isEmpty);
    });
  });

  group('SpontaneousLoopPreset.exploreUnridden', () {
    test(
      'scores all 8 compass headings and selects the least-ridden direction',
      () {
        const distanceMeters = 80_000.0;
        final preferences =
            SpontaneousLoopPreset.exploreUnridden.defaultPreferences;

        // Mark 7 of the 8 compass headings as heavily ridden, leaving only NW fresh!
        final riddenPoints = <GeoPoint>[];
        for (final direction in CircularRideDirection.values) {
          if (direction == CircularRideDirection.northWest) continue;
          final controls = circularRideShapingPoints(
            CircularRideRequest(
              start: start,
              distanceMeters: distanceMeters,
              direction: direction,
              preferences: preferences,
            ),
          );
          final vertices = [start, ...controls, start];
          for (var i = 0; i < vertices.length - 1; i += 1) {
            final a = vertices[i];
            final b = vertices[i + 1];
            for (var step = 0; step <= 40; step += 1) {
              final t = step / 40;
              riddenPoints.add(
                GeoPoint(
                  latitude: a.latitude + (b.latitude - a.latitude) * t,
                  longitude: a.longitude + (b.longitude - a.longitude) * t,
                ),
              );
            }
          }
        }

        final riddenCellKeys = SpontaneousLoopPresetBuilder.cellKeysFromPoints(
          riddenPoints,
        );
        final spec = builder.build(
          preset: SpontaneousLoopPreset.exploreUnridden,
          start: start,
          riddenCellKeys: riddenCellKeys,
          customDistanceMeters: distanceMeters,
        );

        expect(
          spec.directionOverlapScores.keys,
          containsAll(CircularRideDirection.values),
        );
        expect(spec.chosenDirection, CircularRideDirection.northWest);
        expect(spec.request.direction, CircularRideDirection.northWest);

        final nwScore =
            spec.directionOverlapScores[CircularRideDirection.northWest]!;
        for (final direction in CircularRideDirection.values) {
          if (direction == CircularRideDirection.northWest) continue;
          expect(
            nwScore,
            lessThan(spec.directionOverlapScores[direction]!),
            reason: 'NW should have lower overlap than ${direction.label}',
          );
        }
      },
    );
  });
}
