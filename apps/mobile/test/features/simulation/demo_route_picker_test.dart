import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/features/simulation/demo_route_picker.dart';
import 'package:ride_relay/services/demo_route_loader.dart';
import 'package:ride_relay/services/navigation_guidance.dart';

void main() {
  /// Opens the picker from a button and records what it returned.
  Future<List<DemoRoute?>> open(
    WidgetTester tester, {
    required DemoRoute current,
    DistanceUnit? distanceUnit,
  }) async {
    final results = <DemoRoute?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => results.add(
                  await showDemoRoutePicker(
                    context,
                    current: current,
                    distanceUnit: distanceUnit,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('lists every bundled route, with the current one marked (#934)', (
    tester,
  ) async {
    await open(tester, current: DemoRoutes.france);

    expect(find.text('Choose a demo route'), findsOneWidget);
    for (final route in DemoRoutes.all) {
      expect(find.byKey(Key('demo-route-${route.id}')), findsOneWidget);
      expect(find.text(route.title), findsOneWidget);
    }
    Icon markerOf(DemoRoute route) => tester.widget<Icon>(
      find.descendant(
        of: find.byKey(Key('demo-route-${route.id}')),
        matching: find.byType(Icon),
      ),
    );
    expect(markerOf(DemoRoutes.france).icon, Icons.radio_button_checked);
    expect(markerOf(DemoRoutes.cotswolds).icon, Icons.radio_button_unchecked);
    expect(markerOf(DemoRoutes.spain).icon, Icons.radio_button_unchecked);
    expect(markerOf(DemoRoutes.germany).icon, Icons.radio_button_unchecked);
    expect(markerOf(DemoRoutes.usa).icon, Icons.radio_button_unchecked);
    // A rider chooses by country and which side the traffic keeps to.
    expect(find.textContaining('left-hand traffic'), findsOneWidget);
    expect(find.textContaining('right-hand traffic'), findsNWidgets(4));
  });

  testWidgets('tapping a route returns it', (tester) async {
    final results = await open(tester, current: DemoRoutes.cotswolds);

    await tester.tap(find.byKey(Key('demo-route-${DemoRoutes.france.id}')));
    await tester.pumpAndSettle();

    expect(results, [same(DemoRoutes.france)]);
  });

  testWidgets('dismissing returns nothing, which is not the default', (
    tester,
  ) async {
    final results = await open(tester, current: DemoRoutes.cotswolds);

    // Tap the scrim above the sheet.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(results, [isNull]);
  });

  testWidgets('formats route distances in miles or kilometres per rider unit', (
    tester,
  ) async {
    await open(
      tester,
      current: DemoRoutes.cotswolds,
      distanceUnit: DistanceUnit.miles,
    );
    expect(find.textContaining('15.2 mi'), findsOneWidget);
    expect(find.textContaining('11.1 mi'), findsOneWidget);
    expect(find.textContaining('19.8 mi'), findsOneWidget);
    expect(find.textContaining('17.0 mi'), findsOneWidget);
    expect(find.textContaining('16.7 mi'), findsOneWidget);
    expect(find.textContaining('24.5 km'), findsNothing);
    expect(find.textContaining('17.9 km'), findsNothing);
    expect(find.textContaining('31.8 km'), findsNothing);
    expect(find.textContaining('27.3 km'), findsNothing);
    expect(find.textContaining('26.9 km'), findsNothing);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await open(
      tester,
      current: DemoRoutes.cotswolds,
      distanceUnit: DistanceUnit.kilometres,
    );
    expect(find.textContaining('24.5 km'), findsOneWidget);
    expect(find.textContaining('17.9 km'), findsOneWidget);
    expect(find.textContaining('31.8 km'), findsOneWidget);
    expect(find.textContaining('27.3 km'), findsOneWidget);
    expect(find.textContaining('26.9 km'), findsOneWidget);
  });

  test('loads the bundled Spain demo route offline with confirmed right-hand '
      'traffic and roundabouts', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final route = await const BundledDemoRouteLoader(DemoRoutes.spain).load();

    expect(route.name, 'Ronda to Grazalema — Andalucía');
    expect(route.sourceFileName, 'demo_route_spain.gpx');
    expect(route.pathPointCount, greaterThan(1000));
    expect(route.waypoints, hasLength(2));
    expect(route.waypoints.first.name, 'Ronda');
    expect(route.waypoints.last.name, 'Grazalema');
    expect(route.maneuvers, isNotEmpty);
    expect(
      route.maneuvers.every(
        (maneuver) =>
            maneuver.drivingSide == 'right' && maneuver.trafficSideConfirmed,
      ),
      isTrue,
    );

    final instructions = collapseManeuvers(
      route.maneuvers,
      path: route.paths.single.points,
    );
    expect(instructions, isNotEmpty);
    expect(
      instructions.every((instruction) => instruction.leftHandTraffic == false),
      isTrue,
    );
    final roundabouts = instructions
        .where((instruction) => instruction.isRoundabout)
        .toList(growable: false);
    expect(roundabouts, hasLength(2));
    expect(roundabouts.map((r) => r.exitNumber), [1, 2]);
  });

  test('loads the bundled Germany Black Forest demo route offline with '
      'confirmed right-hand traffic', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final route = await const BundledDemoRouteLoader(DemoRoutes.germany).load();

    expect(route.name, 'Baden-Baden to Mummelsee — Germany');
    expect(route.sourceFileName, 'demo_route_germany.gpx');
    expect(route.pathPointCount, greaterThan(1000));
    expect(route.waypoints, hasLength(2));
    expect(route.waypoints.first.name, 'Baden-Baden');
    expect(route.waypoints.last.name, 'Mummelsee');
    expect(route.maneuvers, isNotEmpty);
    expect(
      route.maneuvers.every(
        (maneuver) =>
            maneuver.drivingSide == 'right' && maneuver.trafficSideConfirmed,
      ),
      isTrue,
    );

    final instructions = collapseManeuvers(
      route.maneuvers,
      path: route.paths.single.points,
    );
    expect(instructions, isNotEmpty);
    expect(
      instructions.every((instruction) => instruction.leftHandTraffic == false),
      isTrue,
    );
    final roundabouts = instructions
        .where((instruction) => instruction.isRoundabout)
        .toList(growable: false);
    expect(roundabouts, hasLength(1));
    expect(roundabouts.single.exitNumber, 2);
  });

  test('loads the bundled USA Colorado demo route offline with confirmed '
      'right-hand traffic and formats summary in miles', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final route = await const BundledDemoRouteLoader(DemoRoutes.usa).load();

    expect(route.name, 'Boulder to Nederland — USA');
    expect(route.sourceFileName, 'demo_route_usa.gpx');
    expect(route.pathPointCount, greaterThan(1000));
    expect(route.waypoints, hasLength(2));
    expect(route.waypoints.first.name, 'Boulder');
    expect(route.waypoints.last.name, 'Nederland');
    expect(route.maneuvers, isNotEmpty);
    expect(
      route.maneuvers.every(
        (maneuver) =>
            maneuver.drivingSide == 'right' && maneuver.trafficSideConfirmed,
      ),
      isTrue,
    );

    final instructions = collapseManeuvers(
      route.maneuvers,
      path: route.paths.single.points,
    );
    expect(instructions, isNotEmpty);
    expect(
      instructions.every((instruction) => instruction.leftHandTraffic == false),
      isTrue,
    );
    final roundabouts = instructions
        .where((instruction) => instruction.isRoundabout)
        .toList(growable: false);
    expect(roundabouts, hasLength(1));
    expect(roundabouts.single.exitNumber, 3);

    expect(
      formatDemoRouteSummary(DemoRoutes.usa.summary, DistanceUnit.miles),
      '16.7 mi of Colorado canyon curves into the Rockies',
    );
    expect(
      formatDemoRouteSummary(DemoRoutes.usa.summary, DistanceUnit.kilometres),
      '26.9 km of Colorado canyon curves into the Rockies',
    );
  });
}
