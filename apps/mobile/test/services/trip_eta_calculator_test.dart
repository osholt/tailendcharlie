import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/route_stop_policy.dart';
import 'package:ride_relay/services/trip_eta_calculator.dart';

void main() {
  group('RouteStopKind & PlannedRouteStop', () {
    test('provides sensible default dwell durations and JSON round-trip', () {
      expect(RouteStopKind.shaping.defaultDwell, Duration.zero);
      expect(RouteStopKind.fuel.defaultDwell, const Duration(minutes: 15));
      expect(RouteStopKind.cafe.defaultDwell, const Duration(minutes: 45));
      expect(RouteStopKind.lunch.defaultDwell, const Duration(minutes: 45));

      final ferryStop = PlannedRouteStop(
        id: 'ferry-1',
        name: 'Portsmouth Ferry Check-In',
        point: const GeoPoint(latitude: 50.8125, longitude: -1.0910),
        kind: RouteStopKind.ferryCheckIn,
        distanceAlongRouteMeters: 180_000,
        hardDeadlineUtc: DateTime.utc(2026, 7, 10, 17, 15),
      );

      final roundTripped = PlannedRouteStop.fromJson(ferryStop.toJson());
      expect(roundTripped.id, ferryStop.id);
      expect(roundTripped.name, ferryStop.name);
      expect(roundTripped.kind, RouteStopKind.ferryCheckIn);
      expect(
        roundTripped.plannedDwell,
        RouteStopKind.ferryCheckIn.defaultDwell,
      );
      expect(roundTripped.hardDeadlineUtc, DateTime.utc(2026, 7, 10, 17, 15));
    });
  });

  group('ShapingPointSkipEvaluator', () {
    const evaluator = ShapingPointSkipEvaluator();

    final shapingNear = PlannedRouteStop(
      id: 'shape-near',
      name: 'B4560 Bend',
      point: const GeoPoint(latitude: 51.5000, longitude: -2.5000),
      kind: RouteStopKind.shaping,
      distanceAlongRouteMeters: 10_000,
    );
    final shapingBypassed = PlannedRouteStop(
      id: 'shape-bypassed',
      name: 'Valley Road Shape',
      point: const GeoPoint(latitude: 51.5200, longitude: -2.5200),
      kind: RouteStopKind.shaping,
      distanceAlongRouteMeters: 12_000,
    );
    final shapingAhead = PlannedRouteStop(
      id: 'shape-ahead',
      name: 'Ridge Road Shape',
      point: const GeoPoint(latitude: 51.6000, longitude: -2.6000),
      kind: RouteStopKind.shaping,
      distanceAlongRouteMeters: 25_000,
    );
    final fuelStop = PlannedRouteStop(
      id: 'fuel-1',
      name: 'Shell Garage',
      point: const GeoPoint(latitude: 51.5001, longitude: -2.5001),
      kind: RouteStopKind.fuel,
      distanceAlongRouteMeters: 10_000,
    );
    final ferryStop = PlannedRouteStop(
      id: 'ferry-1',
      name: 'Portsmouth Ferry Check-In',
      point: const GeoPoint(latitude: 51.5100, longitude: -2.5100),
      kind: RouteStopKind.ferryCheckIn,
      distanceAlongRouteMeters: 11_000,
      hardDeadlineUtc: DateTime.utc(2026, 7, 10, 17, 15),
    );

    test(
      'auto-skips shaping points within 250 m radius or > 300 m past projection',
      () {
        // Rider is 100 m from shapingNear and at 12,400 m (400 m past shapingBypassed).
        final result = evaluator.evaluate(
          riderPosition: const GeoPoint(latitude: 51.5009, longitude: -2.5000),
          currentProgressAlongRouteMeters: 12_400,
          upcomingStops: [shapingNear, shapingBypassed, shapingAhead],
        );

        expect(result.autoSkippedStopIds, {'shape-near', 'shape-bypassed'});
        expect(result.remainingStops.map((s) => s.id).toList(), [
          'shape-ahead',
        ]);
        expect(result.nextActiveStop?.id, 'shape-ahead');
      },
    );

    test(
      'NEVER auto-skips mandatory stops until explicitly reached or dismissed',
      () {
        // Rider is directly on top of fuelStop AND 2,000 m past ferryStop.
        final result = evaluator.evaluate(
          riderPosition: const GeoPoint(latitude: 51.5001, longitude: -2.5001),
          currentProgressAlongRouteMeters: 13_000,
          upcomingStops: [shapingNear, fuelStop, ferryStop],
        );

        expect(result.autoSkippedStopIds, {'shape-near'});
        expect(result.remainingStops.map((s) => s.id).toList(), [
          'fuel-1',
          'ferry-1',
        ]);
        expect(result.bypassedMandatoryStops.map((s) => s.id).toList(), [
          'fuel-1',
          'ferry-1',
        ]);

        // Once explicitly dismissed/reached, mandatory stops clear cleanly.
        final afterDismiss = evaluator.evaluate(
          riderPosition: const GeoPoint(latitude: 51.5001, longitude: -2.5001),
          currentProgressAlongRouteMeters: 13_000,
          upcomingStops: [shapingNear, fuelStop, ferryStop],
          reachedOrDismissedStopIds: const {'fuel-1'},
        );
        expect(afterDismiss.remainingStops.map((s) => s.id).toList(), [
          'ferry-1',
        ]);
      },
    );
  });

  group('TripEtaCalculator', () {
    const calculator = TripEtaCalculator();

    test('accumulates dwell times across stops into per-stop and final ETAs', () {
      final now = DateTime.utc(2026, 7, 10, 12, 0);
      // 180 km total in 3 hours planned riding => 60 km/h (1 km/min).
      final stops = [
        PlannedRouteStop(
          id: 'shape-1',
          name: 'Shaping 1',
          point: const GeoPoint(latitude: 51.1, longitude: -1.1),
          kind: RouteStopKind.shaping,
          distanceAlongRouteMeters: 30_000,
        ),
        PlannedRouteStop(
          id: 'fuel-1',
          name: 'Fuel Stop',
          point: const GeoPoint(latitude: 51.2, longitude: -1.2),
          kind: RouteStopKind.fuel, // 15 min default dwell
          distanceAlongRouteMeters: 60_000,
        ),
        PlannedRouteStop(
          id: 'lunch-1',
          name: 'Pub Lunch',
          point: const GeoPoint(latitude: 51.3, longitude: -1.3),
          kind: RouteStopKind.lunch, // 45 min default dwell
          distanceAlongRouteMeters: 120_000,
        ),
        PlannedRouteStop(
          id: 'ferry-1',
          name: 'Portsmouth Ferry Check-In',
          point: const GeoPoint(latitude: 50.8125, longitude: -1.0910),
          kind: RouteStopKind.ferryCheckIn,
          distanceAlongRouteMeters: 180_000,
          plannedDwell: Duration.zero,
          hardDeadlineUtc: DateTime.utc(2026, 7, 10, 16, 22),
        ),
      ];

      final summary = calculator.calculate(
        nowUtc: now,
        totalRouteDistanceMeters: 180_000,
        currentProgressAlongRouteMeters: 0,
        totalPlannedRidingDuration: const Duration(hours: 3),
        stops: stops,
      );

      // Shaping point excluded by default and contributes zero dwell.
      expect(summary.stopEstimates.map((e) => e.stop.id).toList(), [
        'fuel-1',
        'lunch-1',
        'ferry-1',
      ]);

      // Fuel at 60 km: 1h riding -> 13:00 arrival, 13:15 departure.
      expect(
        summary.stopEstimates[0].estimatedArrivalUtc,
        DateTime.utc(2026, 7, 10, 13, 0),
      );
      expect(
        summary.stopEstimates[0].estimatedDepartureUtc,
        DateTime.utc(2026, 7, 10, 13, 15),
      );

      // Lunch at 120 km: 2h riding + 15m fuel dwell -> 14:15 arrival, 15:00 departure.
      expect(
        summary.stopEstimates[1].estimatedArrivalUtc,
        DateTime.utc(2026, 7, 10, 14, 15),
      );
      expect(
        summary.stopEstimates[1].estimatedDepartureUtc,
        DateTime.utc(2026, 7, 10, 15, 0),
      );

      // Ferry at 180 km: 3h riding + 60m dwell -> 16:00 arrival (+22 min before 16:22).
      final ferryEta = summary.stopEstimates[2];
      expect(ferryEta.estimatedArrivalUtc, DateTime.utc(2026, 7, 10, 16, 0));
      expect(summary.destinationArrivalUtc, DateTime.utc(2026, 7, 10, 16, 0));
      expect(summary.remainingDwellDuration, const Duration(hours: 1));
      expect(summary.totalRemainingDuration, const Duration(hours: 4));

      final deadline = ferryEta.deadlineStatus!;
      expect(deadline.isOnTime, isTrue);
      expect(deadline.isAtRisk, isFalse);
      expect(deadline.isLate, isFalse);
      expect(deadline.marginDuration, const Duration(minutes: 22));
      expect(deadline.badgeText, '+22 min before check-in');
    });

    test('flags at-risk (< 15 min buffer) and late (< 0) ferry deadlines', () {
      final now = DateTime.utc(2026, 7, 10, 15, 0);
      final atRiskStop = PlannedRouteStop(
        id: 'ferry-tight',
        name: 'Portsmouth Ferry',
        point: const GeoPoint(latitude: 50.8125, longitude: -1.0910),
        kind: RouteStopKind.ferryCheckIn,
        distanceAlongRouteMeters: 60_000,
        plannedDwell: Duration.zero,
        hardDeadlineUtc: DateTime.utc(2026, 7, 10, 16, 10),
      );

      // 60 km at 60 km/h -> ETA 16:00, deadline 16:10 => +10 min (at risk!).
      final atRiskSummary = calculator.calculate(
        nowUtc: now,
        totalRouteDistanceMeters: 60_000,
        currentProgressAlongRouteMeters: 0,
        totalPlannedRidingDuration: const Duration(hours: 1),
        stops: [atRiskStop],
      );
      final atRiskStatus = atRiskSummary.mostUrgentDeadline!;
      expect(atRiskStatus.isAtRisk, isTrue);
      expect(atRiskStatus.isLate, isFalse);
      expect(atRiskSummary.hasAtRiskDeadline, isTrue);
      expect(atRiskSummary.hasLateDeadline, isFalse);
      expect(atRiskStatus.badgeText, '+10 min before check-in');

      // Add a 15-min fuel stop + 3 min delay -> ETA 16:18 vs 16:10 => 8 min late!
      final lateSummary = calculator.calculate(
        nowUtc: now,
        totalRouteDistanceMeters: 60_000,
        currentProgressAlongRouteMeters: 0,
        totalPlannedRidingDuration: const Duration(hours: 1, minutes: 3),
        stops: [
          PlannedRouteStop(
            id: 'fuel-before-ferry',
            name: 'Fuel',
            point: const GeoPoint(latitude: 51.0, longitude: -1.1),
            kind: RouteStopKind.fuel,
            distanceAlongRouteMeters: 30_000,
          ),
          atRiskStop,
        ],
      );
      final lateStatus = lateSummary.mostUrgentDeadline!;
      expect(lateStatus.isLate, isTrue);
      expect(lateStatus.isAtRisk, isFalse);
      expect(lateSummary.hasLateDeadline, isTrue);
      expect(lateStatus.marginDuration, const Duration(minutes: -8));
      expect(lateStatus.badgeText, '8 min late for check-in');
    });
  });
}
