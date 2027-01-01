import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/features/map/circular_ride_sheet.dart';
import 'package:ride_relay/services/circular_ride_planner.dart';
import 'package:ride_relay/services/road_routing.dart';

void main() {
  testWidgets('returns direction distance and road character', (tester) async {
    CircularRideRequest? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await CircularRideSheet.show(
                  context,
                  start: const GeoPoint(latitude: 51.46, longitude: -2.51),
                  distanceUnit: DistanceUnit.miles,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('circular-direction-SW')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('circular-direction-SW')));
    await tester.enterText(find.byKey(const Key('circular-distance')), '100');
    await tester.tap(find.byKey(const Key('generate-circular-ride')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.direction, CircularRideDirection.southWest);
    expect(result!.distanceMeters, closeTo(160934.4, 0.1));
    expect(result!.preferences.style, RouteStyle.flowing);
    expect(result!.preferences.avoidMotorways, isTrue);
  });

  testWidgets('a loop starts from a chosen place when there is no fix', (
    tester,
  ) async {
    // #847: the start used to be the current position or nothing at all.
    CircularRideRequest? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await CircularRideSheet.show(
                  context,
                  start: null,
                  distanceUnit: DistanceUnit.miles,
                  searchService: const _MeetingPointSearch(),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Your location'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('generate-circular-ride')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('generate-circular-ride')));
    await tester.pumpAndSettle();
    expect(result, isNull, reason: 'there is nowhere to start from yet');
    expect(find.textContaining('Choose where the loop starts'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('circular-ride-change-start')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('circular-ride-change-start')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('place-search-field')), 'meet');
    await tester.tap(find.byKey(const Key('place-search-submit')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('place-search-result-Meeting point, Shire')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Meeting point'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('generate-circular-ride')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('generate-circular-ride')));
    await tester.pumpAndSettle();
    expect(result?.start, const GeoPoint(latitude: 52.02, longitude: -1.05));
  });

  testWidgets('day preset supplies distance and break frequency', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CircularRideSheet(
            start: GeoPoint(latitude: 51.46, longitude: -2.51),
            distanceUnit: DistanceUnit.kilometres,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('circular-day-length')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Half day').last);
    await tester.pumpAndSettle();

    final distance = tester.widget<TextFormField>(
      find.byKey(const Key('circular-distance')),
    );
    expect(distance.controller!.text, '220');
    expect(find.byKey(const Key('circular-fuel-frequency')), findsOneWidget);
    expect(find.byKey(const Key('circular-comfort-frequency')), findsOneWidget);
    expect(find.byKey(const Key('circular-meal-time')), findsOneWidget);
  });

  testWidgets('one button, on screen whatever is scrolled above it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_sheet(DistanceUnit.miles));
    final button = find.byKey(const Key('generate-circular-ride'));
    expect(button.hitTestable(), findsOneWidget);
    expect(find.text('Plan ride'), findsOneWidget);
    final before = tester.getRect(button);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(button), before);
  });

  testWidgets('distance limits are in the unit being typed', (tester) async {
    for (final (unit, wrong, message) in [
      (DistanceUnit.miles, '4', 'Choose between 5 mi and 500 mi.'),
      (DistanceUnit.miles, '501', 'Choose between 5 mi and 500 mi.'),
      (DistanceUnit.kilometres, '7', 'Choose between 8 km and 800 km.'),
    ]) {
      await tester.pumpWidget(_sheet(unit));
      await tester.enterText(find.byKey(const Key('circular-distance')), wrong);
      await tester.tap(find.byKey(const Key('generate-circular-ride')));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget, reason: '$wrong $unit');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the compass is two rows of four equal glove-sized targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_sheet(DistanceUnit.miles));
    final rects = [
      for (final direction in CircularRideDirection.values)
        tester.getRect(
          find.byKey(Key('circular-direction-${direction.label}')),
        ),
    ];
    expect(rects, hasLength(8));
    for (final rect in rects) {
      expect(rect.width, closeTo(rects.first.width, 0.5));
      expect(rect.height, greaterThanOrEqualTo(56));
    }
    expect(rects.take(4).map((rect) => rect.top).toSet(), hasLength(1));
    expect(rects.skip(4).map((rect) => rect.top).toSet(), hasLength(1));
  });

  testWidgets('road popularity is offered for where the loop starts', (
    tester,
  ) async {
    // Every ridden road is on the rider's own doorstep, which is left out of the
    // reckoning for a loop from home and is not for one from somewhere else.
    final cells = [
      for (var step = 0; step < 60; step += 1)
        CircularRideHeatCell(
          point: GeoPoint(latitude: 57.4 + step * 0.00001, longitude: -4.2),
          weight: 1,
        ),
    ];
    const here = GeoPoint(latitude: 57.4, longitude: -4.2);
    const meeting = GeoPoint(latitude: 52.02, longitude: -1.05);
    expect(circularRideHeatmapBiasAvailable(cells, start: here), isFalse);
    expect(circularRideHeatmapBiasAvailable(cells, start: meeting), isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CircularRideSheet(
            start: here,
            distanceUnit: DistanceUnit.miles,
            searchService: const _MeetingPointSearch(),
            personalHeatmapCells: cells,
          ),
        ),
      ),
    );
    final more = find.text('More road options');
    expect(find.byKey(const Key('circular-heatmap-preference')), findsNothing);
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    Future<bool> offered() async {
      final field = find.byKey(const Key('circular-heatmap-preference'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      final yes = find.text('Prefer my ridden roads').evaluate().isNotEmpty;
      await tester.tap(find.text('Off').last);
      await tester.pumpAndSettle();
      return yes;
    }

    expect(await offered(), isFalse);
    final change = find.byKey(const Key('circular-ride-change-start'));
    await tester.ensureVisible(change);
    await tester.pumpAndSettle();
    await tester.tap(change);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('place-search-field')), 'meet');
    await tester.tap(find.byKey(const Key('place-search-submit')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('place-search-result-Meeting point, Shire')),
    );
    await tester.pumpAndSettle();
    expect(await offered(), isTrue);
  });

  testWidgets('restores a previous request for editing or retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CircularRideSheet(
            start: const GeoPoint(latitude: 51.46, longitude: -2.51),
            distanceUnit: DistanceUnit.miles,
            initialRequest: const CircularRideRequest(
              start: GeoPoint(latitude: 51.46, longitude: -2.51),
              distanceMeters: 160934.4,
              direction: CircularRideDirection.northWest,
              preferences: RoutePreferences(
                style: RouteStyle.twisty,
                avoidMotorways: false,
                avoidMajorRoads: true,
              ),
              dayLength: RideDayLength.custom,
            ),
          ),
        ),
      ),
    );

    final distance = tester.widget<TextFormField>(
      find.byKey(const Key('circular-distance')),
    );
    expect(distance.controller!.text, '100');
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('circular-direction-NW')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<DropdownButtonFormField<RouteStyle>>(
            find.byKey(const Key('circular-road-style')),
          )
          .initialValue,
      RouteStyle.twisty,
    );
    final motorway = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Avoid motorways'),
    );
    final majorRoads = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Prefer quieter roads'),
    );
    expect(motorway.value, isFalse);
    expect(majorRoads.value, isTrue);
  });
}

Widget _sheet(DistanceUnit unit) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.bottomCenter,
      child: CircularRideSheet(
        start: const GeoPoint(latitude: 51.46, longitude: -2.51),
        distanceUnit: unit,
      ),
    ),
  ),
);

class _MeetingPointSearch implements DestinationSearchService {
  const _MeetingPointSearch();

  @override
  Future<List<DestinationMatch>> search(String query) async => const [
    DestinationMatch(
      label: 'Meeting point, Shire',
      point: GeoPoint(latitude: 52.02, longitude: -1.05),
    ),
  ];
}
