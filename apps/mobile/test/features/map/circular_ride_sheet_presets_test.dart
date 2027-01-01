import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/features/map/circular_ride_sheet.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/circular_ride_planner.dart';

const _start = GeoPoint(latitude: 51.46, longitude: -2.51);

Future<CircularRideRequest> _choose(
  WidgetTester tester,
  String label, {
  List<CircularRideHeatCell> cells = const [],
  DistanceUnit unit = DistanceUnit.kilometres,
  CircularRideRequest? initial,
}) async {
  late CircularRideRequest result;
  await tester.pumpWidget(
    MaterialApp(
      theme: tecTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = (await CircularRideSheet.show(
                context,
                start: _start,
                distanceUnit: unit,
                initialRequest: initial,
                personalHeatmapCells: cells,
              ))!;
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('spontaneous-loop-presets')), findsOneWidget);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  final form = tester.widget<TextFormField>(
    find.byKey(const Key('circular-distance')),
  );
  expect(find.textContaining('· ${form.controller!.text} '), findsOneWidget);
  expect(
    tester
        .state<FormFieldState<RouteStyle>>(
          find.byKey(const Key('circular-road-style')),
        )
        .value,
    RouteStyle.twisty,
  );
  await tester.tap(find.text('Plan ride'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets(
    'quick preset replaces day length and heat bias, preserving compass and miles',
    (tester) async {
      final request = await _choose(
        tester,
        '1 hr twisty',
        unit: DistanceUnit.miles,
        initial: const CircularRideRequest(
          start: _start,
          distanceMeters: 220000,
          direction: CircularRideDirection.west,
          preferences: RoutePreferences(),
          dayLength: RideDayLength.halfDay,
          heatmapPreference: CircularRideHeatmapPreference.personal,
        ),
      );
      expect(request.distanceMeters, 55000);
      expect(request.preferences.style, RouteStyle.twisty);
      expect(request.preferences.avoidMotorways, isTrue);
      expect(request.direction, CircularRideDirection.west);
      expect(request.heatmapPreference, CircularRideHeatmapPreference.none);
      expect(request.dayLength, RideDayLength.custom);
    },
  );

  testWidgets('two hours selects a 115 km twisty loop', (tester) async {
    final request = await _choose(tester, '2 hr twisty');
    expect(request.distanceMeters, 115000);
    expect(request.preferences.style, RouteStyle.twisty);
  });

  testWidgets('the catalogue café survives submission as a midpoint', (
    tester,
  ) async {
    BikerPlaceCatalogue.debugSetShared(
      const BikerPlaceCatalogue(
        places: [
          BikerPlace(
            id: 'cafe',
            name: 'Rider café',
            address: 'High Street',
            point: GeoPoint(latitude: 51.46, longitude: -2.01),
            source: 'test',
          ),
        ],
      ),
    );
    addTearDown(() => BikerPlaceCatalogue.debugSetShared(null));
    final request = await _choose(tester, 'Via biker café');
    expect(request.direction, CircularRideDirection.east);
    expect(request.plannedStops.single.fraction, .5);
    expect(request.plannedStops.single.waypoint.name, 'Rider café');
  });

  testWidgets(
    'explore avoids the ridden north corridor without favouring it again',
    (tester) async {
      final ridden = circularRideShapingPoints(
        const CircularRideRequest(
          start: _start,
          distanceMeters: 80000,
          direction: CircularRideDirection.north,
          preferences: RoutePreferences(
            style: RouteStyle.twisty,
            avoidMotorways: true,
          ),
        ),
      );
      final request = await _choose(
        tester,
        'Explore new roads',
        cells: [
          for (final p in ridden) CircularRideHeatCell(point: p, weight: 1),
        ],
      );
      expect(request.direction, isNot(CircularRideDirection.north));
      expect(request.distanceMeters, 80000);
      expect(request.heatmapPreference, CircularRideHeatmapPreference.none);
      expect(request.heatmapCells, isEmpty);
    },
  );

  group('changing a café loop', () {
    const loop = CircularRideRequest(
      start: _start,
      distanceMeters: 80000,
      direction: CircularRideDirection.east,
      preferences: RoutePreferences(style: RouteStyle.twisty),
      plannedStops: [
        CircularRideStop(
          fraction: .5,
          kinds: {CircularRideStopKind.meal},
          scheduledAfter: Duration(hours: 1),
          waypoint: RouteWaypoint(
            point: GeoPoint(latitude: 51.46, longitude: -2.01),
            name: 'Rider café',
          ),
        ),
      ],
    );

    Future<CircularRideRequest> change(
      WidgetTester tester, {
      String? direction,
    }) async {
      late CircularRideRequest result;
      await tester.pumpWidget(
        MaterialApp(
          theme: tecTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = (await CircularRideSheet.show(
                    context,
                    start: _start,
                    distanceUnit: DistanceUnit.kilometres,
                    initialRequest: loop,
                  ))!;
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (direction != null) {
        final chip = find.byKey(Key('circular-direction-$direction'));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Plan ride'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('keeps the café when the loop is otherwise the same', (
      tester,
    ) async {
      final request = await change(tester);
      expect(request.plannedStops.single.waypoint.name, 'Rider café');
    });

    testWidgets('drops the café when the loop heads another way', (
      tester,
    ) async {
      final request = await change(
        tester,
        direction: CircularRideDirection.west.label,
      );
      expect(request.direction, CircularRideDirection.west);
      expect(request.plannedStops, isEmpty);
    });
  });
}
