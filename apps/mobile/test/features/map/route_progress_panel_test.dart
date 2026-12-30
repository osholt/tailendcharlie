import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/riding_display_size.dart';
import 'package:ride_relay/features/map/route_progress_panel.dart';
import 'package:ride_relay/services/route_journey_progress.dart';

void main() {
  Future<void> pumpPanel(
    WidgetTester tester,
    RouteJourneyProgress progress, {
    RidingDisplaySize size = RidingDisplaySize.small,
    DistanceUnit unit = DistanceUnit.miles,
    double width = 366,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: RouteProgressPanel(
                displaySize: size,
                distanceUnit: unit,
                progress: progress,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Text textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key)));

  // Nothing but the destination ahead: the next stop is the end of the route.
  RouteJourneyProgress toDestination({double travelled = 0}) =>
      RouteJourneyProgress(
        remainingDistanceMeters: 16093.44,
        travelledDistanceMeters: travelled,
        remainingTime: const Duration(minutes: 42),
        arrivalTime: DateTime(2026, 10, 4, 15, 42),
        nextWaypointName: 'Destination',
        nextWaypointDistanceMeters: 16093.44,
        nextWaypointArrivalTime: DateTime(2026, 10, 4, 15, 42),
      );

  RouteJourneyProgress withStop(String name, double distanceMeters) =>
      RouteJourneyProgress(
        remainingDistanceMeters: 16093.44,
        remainingTime: const Duration(minutes: 42),
        arrivalTime: DateTime(2026, 10, 4, 15, 42),
        nextWaypointName: name,
        nextWaypointDistanceMeters: distanceMeters,
        nextWaypointArrivalTime: DateTime(2026, 10, 4, 15, 20),
      );

  testWidgets('leads with the arrival, then time and distance, on one row', (
    tester,
  ) async {
    // Wide enough that even the test font, which draws every glyph a full em
    // wide, fits all three: the claim is about the row, not about a phone.
    await pumpPanel(tester, toDestination(), width: 700);

    final arrival = tester.getRect(find.byKey(const Key('eta-arrival')));
    final time = tester.getRect(find.byKey(const Key('eta-remaining-time')));
    final distance = tester.getRect(
      find.byKey(const Key('eta-remaining-distance')),
    );
    expect(textOf(tester, 'eta-arrival').data, contains('3:42'));
    expect(textOf(tester, 'eta-remaining-time').data, '42 min');
    expect(textOf(tester, 'eta-remaining-distance').data, '10.0 mi');
    expect(time.left, greaterThan(arrival.right));
    expect(distance.left, greaterThan(time.right));
    expect(time.center.dy, closeTo(arrival.center.dy, 2));
    expect(distance.center.dy, closeTo(arrival.center.dy, 2));
    expect(
      textOf(tester, 'eta-arrival').style!.fontSize,
      greaterThan(textOf(tester, 'eta-remaining-time').style!.fontSize!),
      reason: 'one figure leads; three equal ones have to be read in turn',
    );
  });

  testWidgets('names the next stop with its distance and arrival', (
    tester,
  ) async {
    await pumpPanel(tester, withStop('Chippenham fuel stop', 8046.72));

    expect(find.text('Chippenham fuel stop'), findsOneWidget);
    expect(find.textContaining('5.0 mi'), findsOneWidget);
    expect(find.textContaining('3:20'), findsOneWidget);
  });

  testWidgets('a stop within GPS error of the end is the end', (tester) async {
    await pumpPanel(tester, toDestination());
    expect(find.text('Destination'), findsNothing);

    await pumpPanel(tester, withStop('The cafe', 16093.44 - 10));
    expect(find.text('The cafe'), findsNothing);

    await pumpPanel(tester, withStop('The cafe', 16093.44 - 400));
    expect(find.text('The cafe'), findsOneWidget);
  });

  testWidgets('leaves out a time it does not know', (tester) async {
    await pumpPanel(
      tester,
      const RouteJourneyProgress(
        remainingDistanceMeters: 4200,
        remainingTime: null,
        arrivalTime: null,
        nextWaypointName: 'Coffee',
        nextWaypointDistanceMeters: 2100,
        nextWaypointArrivalTime: null,
      ),
      unit: DistanceUnit.kilometres,
    );

    expect(textOf(tester, 'eta-remaining-distance').data, '4.2 km');
    expect(find.byKey(const Key('eta-arrival')), findsNothing);
    expect(find.byKey(const Key('eta-remaining-time')), findsNothing);
    expect(find.text('2.1 km'), findsOneWidget);
    expect(find.textContaining('—'), findsNothing);
  });

  testWidgets('says the ETA is waiting on rejoining the route', (tester) async {
    await pumpPanel(
      tester,
      const RouteJourneyProgress(
        remainingDistanceMeters: 4200,
        awaitingRejoin: true,
        remainingTime: null,
        arrivalTime: null,
        nextWaypointName: null,
        nextWaypointDistanceMeters: null,
        nextWaypointArrivalTime: null,
      ),
    );

    expect(find.text('On route'), findsOneWidget);
    expect(find.text('ETA after rejoining'), findsOneWidget);
  });

  // The contract in [RidingDisplaySize]: enlarging never hides a figure.
  for (final size in RidingDisplaySize.values) {
    testWidgets(
      '${size.label} hides no figure at narrow width and large system text',
      (tester) async {
        await pumpPanel(
          tester,
          withStop('A long name for the next fuel stop', 8046.72),
          size: size,
          width: 228,
          textScale: 1.6,
        );

        expect(tester.takeException(), isNull);
        expect(
          textOf(tester, 'eta-arrival').style!.fontSize,
          closeTo(24 * size.scale, 0.01),
        );
        for (final key in ['eta-remaining-time', 'eta-remaining-distance']) {
          expect(
            textOf(tester, key).style!.fontSize,
            closeTo(16 * size.scale, 0.01),
          );
        }
        for (final key in [
          'eta-arrival',
          'eta-remaining-time',
          'eta-remaining-distance',
        ]) {
          final figure = textOf(tester, key);
          expect(figure.maxLines, isNull, reason: key);
          expect(figure.overflow, isNot(TextOverflow.ellipsis), reason: key);
          expect(
            tester.getRect(find.byKey(Key(key))).right,
            lessThanOrEqualTo(228),
            reason: '$key runs off the dock',
          );
        }
      },
    );
  }

  testWidgets('speaks the ridden distance it no longer spends a row on', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpPanel(tester, toDestination(travelled: 12000));

    expect(
      tester.getSemantics(find.byKey(const Key('route-progress-panel'))).label,
      allOf(contains('42 min'), contains('10.0 mi'), contains('ridden')),
    );
    expect(find.textContaining('ridden'), findsNothing);
    semantics.dispose();
  });
}
