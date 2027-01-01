import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/ride_plan.dart';
import 'package:ride_relay/features/map/resolved_route_map_preview.dart';
import 'package:ride_relay/features/map/route_review_screen.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/discovery_layer_preferences.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:ride_relay/services/ride_plan_router.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _start = GeoPoint(latitude: 51.45, longitude: -2.59);
const _end = GeoPoint(latitude: 51.65, longitude: -2.20);
const _endPlace = RidePlanPlace(point: _end, label: 'Stroud');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'alternativeAnchorPoint separates callout anchors for parallel lines',
    () {
      const direct = [
        [
          GeoPoint(latitude: 51.45, longitude: -2.59),
          GeoPoint(latitude: 51.50, longitude: -2.49),
          GeoPoint(latitude: 51.55, longitude: -2.39),
          GeoPoint(latitude: 51.60, longitude: -2.29),
          GeoPoint(latitude: 51.65, longitude: -2.20),
        ],
      ];
      final a1 = alternativeAnchorPoint(direct);
      expect(a1, isNotNull);
      final a2 = alternativeAnchorPoint(direct, avoidPoints: [a1!]);
      expect(a2, isNotNull);
      expect(a2, isNot(a1));
    },
  );

  test(
    'hitTestAlternativeLine selects nearest unselected polyline within radius',
    () {
      const selected = RoutePreviewAlternativeLine(
        id: 'quickest',
        label: 'Direct · 30 min',
        paths: [],
        selected: true,
      );
      const flowing = RoutePreviewAlternativeLine(
        id: 'flowing',
        label: 'Flowing · 38 min',
        paths: [],
      );
      const twisty = RoutePreviewAlternativeLine(
        id: 'twisty',
        label: 'Twisty · 46 min',
        paths: [],
      );
      final screens = <String, List<List<Point<num>>>>{
        'quickest': [
          [const Point(0, 0), const Point(100, 0)],
        ],
        'flowing': [
          [const Point(0, 40), const Point(100, 40)],
        ],
        'twisty': [
          [const Point(0, 90), const Point(100, 90)],
        ],
      };

      // Ignores already-selected line even if closer.
      expect(
        hitTestAlternativeLine(
          [selected, flowing, twisty],
          screens,
          const Point(50, 5),
          radius: 28,
        ),
        isNull,
      );
      expect(
        hitTestAlternativeLine(
          [selected, flowing, twisty],
          screens,
          const Point(50, 48),
          radius: 28,
        ),
        'flowing',
      );
      expect(
        hitTestAlternativeLine(
          [selected, flowing, twisty],
          screens,
          const Point(50, 82),
          radius: 28,
        ),
        'twisty',
      );
    },
  );

  Future<void> openPlan(
    WidgetTester tester,
    _StyleVariantRouting routing, {
    ValueChanged<RidePlanOutcome?>? onDone,
    BasemapConfiguration basemapConfiguration = const BasemapConfiguration(),
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = RidePlanRouter(routingService: routing);
    final position = ValueNotifier<GeoPoint?>(_start);
    addTearDown(position.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: tecTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final outcome = await RouteReviewScreen.showPlan(
                  context,
                  planning: RidePlanEditing(
                    plan: RidePlan.toDestination(_endPlace),
                    route: (plan, location) =>
                        router.route(plan, currentLocation: location),
                    searchService: const _EmptySearch(),
                    currentLocation: position,
                    loadStyleAlternatives: true,
                  ),
                  distanceUnit: DistanceUnit.miles,
                  basemapConfiguration: basemapConfiguration,
                  pointOfInterestLoader: () async => BikerPlaceCatalogue.empty,
                  discoveryLoader: () async =>
                      const MotorcycleDiscoveryCatalogue([]),
                  discoveryPreferencesLoader: DiscoveryLayerPreferences.load,
                );
                onDone?.call(outcome);
              },
              child: const Text('open-plan'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-plan'));
    await (basemapConfiguration.usesMapLibre
        ? _frames(tester)
        : tester.pumpAndSettle());
  }

  testWidgets('identical routes share a line and keep every style selectable', (
    tester,
  ) async {
    final routing = _StyleVariantRouting(
      sameAsDirect: {RouteStyle.flowing, RouteStyle.twisty},
    );
    RidePlanOutcome? outcome;
    await openPlan(tester, routing, onDone: (result) => outcome = result);

    expect(
      find.byKey(const Key('route-review-alternative-lines')),
      findsNothing,
    );
    expect(find.textContaining('route line on the map'), findsNothing);
    for (final style in routing.stylesRequested) {
      expect(
        find.byKey(Key('map-alternative-pill-${style.name}')),
        findsNothing,
      );
      expect(find.byKey(Key('route-style-card-${style.name}')), findsOneWidget);
    }
    final flowing = find.byKey(const Key('route-style-card-flowing'));
    await tester.tap(flowing);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(flowing),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    expect(routing.callCount, 3);
    await tester.tap(find.byKey(const Key('confirm-reviewed-route')));
    await tester.pumpAndSettle();
    expect(outcome!.plan.preferences.style, RouteStyle.flowing);
  });

  testWidgets('shared roads keep the chosen label and a distinct alternative', (
    tester,
  ) async {
    final routing = _StyleVariantRouting(sameAsDirect: {RouteStyle.flowing});
    await openPlan(tester, routing);

    final direct = find.byKey(const Key('map-alternative-pill-quickest'));
    final flowing = find.byKey(const Key('map-alternative-pill-flowing'));
    final twisty = find.byKey(const Key('map-alternative-pill-twisty'));
    expect(direct, findsOneWidget);
    expect(flowing, findsNothing);
    expect(twisty, findsOneWidget);
    await tester.tap(find.byKey(const Key('route-style-card-flowing')));
    await tester.pumpAndSettle();
    expect(direct, findsNothing);
    expect(flowing, findsOneWidget);
    expect(twisty, findsOneWidget);
    expect(routing.callCount, 3);
  });

  testWidgets('redrawing the line updates every style card', (tester) async {
    final routing = _StyleVariantRouting();
    await openPlan(
      tester,
      routing,
      basemapConfiguration: const BasemapConfiguration(
        styleUrl: 'https://tiles.example.test/style.json',
        attribution: 'Test tiles',
      ),
    );
    Finder onCard(String style, String text) => find.descendant(
      of: find.byKey(Key('route-style-card-$style')),
      matching: find.text(text),
    );
    expect(onCard('quickest', '30 min'), findsOneWidget);
    expect(onCard('twisty', '46 min'), findsOneWidget);

    routing.extraMinutes = 5;
    final preview = tester.widget<ResolvedRouteMapPreview>(
      find.byType(ResolvedRouteMapPreview),
    );
    const bend = GeoPoint(latitude: 51.56, longitude: -2.40);
    preview.onReshapeStart!(const RoutePreviewReshapeStart(point: bend));
    await tester.pump();
    preview.onReshapeUpdate!(bend);
    preview.onReshapeEnd!();
    await _frames(tester);

    expect(onCard('quickest', '35 min'), findsOneWidget);
    expect(onCard('twisty', '51 min'), findsOneWidget);
    expect(routing.callCount, 6);

    // The refreshed styles are ready, so choosing one routes nothing more.
    await tester.tap(find.byKey(const Key('route-style-card-twisty')));
    await _frames(tester);
    expect(routing.callCount, 6);
  });

  testWidgets(
    'loads Direct, Flowing and Twisty alternatives in parallel and switches '
    'instantly via both comparison cards and clickable map pills',
    (tester) async {
      final routing = _StyleVariantRouting();
      RidePlanOutcome? outcome;
      await openPlan(tester, routing, onDone: (result) => outcome = result);

      // Primary (Direct) + background Flowing & Twisty fetched once each.
      expect(routing.stylesRequested, {
        RouteStyle.quickest,
        RouteStyle.flowing,
        RouteStyle.twisty,
      });
      final initialCalls = routing.callCount;
      expect(initialCalls, 3);

      // Prominent comparison cards show duration, delta, and twistiness °/km.
      expect(
        find.byKey(const Key('route-style-alternatives-strip')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('route-style-card-quickest')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('route-style-card-flowing')), findsOneWidget);
      expect(find.byKey(const Key('route-style-card-twisty')), findsOneWidget);
      expect(find.text('30 min'), findsWidgets);
      expect(find.text('+8m'), findsOneWidget);
      expect(find.text('+16m'), findsOneWidget);
      expect(find.textContaining('52°/km'), findsOneWidget);

      // Clickable map pills appear on the map for the alternatives.
      expect(
        find.byKey(const Key('map-alternative-pill-twisty')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('map-alternative-pill-flowing')),
        findsOneWidget,
      );

      // Tapping Twisty card switches immediately without re-routing.
      await tester.tap(find.byKey(const Key('route-style-card-twisty')));
      await tester.pumpAndSettle();
      expect(routing.callCount, initialCalls);
      expect(
        find.descendant(
          of: find.byKey(const Key('route-review-summary-strip')),
          matching: find.text('46 min'),
        ),
        findsOneWidget,
      );

      // Tapping Flowing callout pill on the map switches immediately too.
      await tester.tap(find.byKey(const Key('map-alternative-pill-flowing')));
      await tester.pumpAndSettle();
      expect(routing.callCount, initialCalls);
      expect(
        find.descendant(
          of: find.byKey(const Key('route-review-summary-strip')),
          matching: find.text('38 min'),
        ),
        findsOneWidget,
      );

      // Confirm returns the Flowing route & plan.
      await tester.tap(find.byKey(const Key('confirm-reviewed-route')));
      await tester.pumpAndSettle();
      expect(outcome, isNotNull);
      expect(outcome!.plan.preferences.style, RouteStyle.flowing);
    },
  );
}

/// MapLibre waits for a network style, so a test that mounts it cannot wait for
/// the screen to settle.
Future<void> _frames(WidgetTester tester) async {
  for (var frame = 0; frame < 20; frame += 1) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class _StyleVariantRouting
    implements RoadRoutingService, ShapingPointRoadRoutingService {
  _StyleVariantRouting({this.sameAsDirect = const {}});

  final Set<RouteStyle> sameAsDirect;
  int extraMinutes = 0;
  int callCount = 0;
  final Set<RouteStyle> stylesRequested = {};

  Future<RoadRouteResult> _build(
    List<GeoPoint> waypoints,
    RoutePreferences? preferences,
  ) async {
    callCount += 1;
    final style = preferences?.style ?? RouteStyle.quickest;
    stylesRequested.add(style);
    final line = sameAsDirect.contains(style) ? RouteStyle.quickest : style;
    final (offsetLat, distanceMeters, minutes, twistiness) = switch (line) {
      RouteStyle.quickest => (0.0, 32000.0, 30, 10.0),
      RouteStyle.flowing => (0.04, 36000.0, 38, 28.0),
      RouteStyle.twisty => (-0.05, 41000.0, 46, 52.0),
      RouteStyle.veryTwisty => (-0.09, 46000.0, 54, 74.0),
    };
    final mid = GeoPoint(
      latitude:
          (waypoints.first.latitude + waypoints.last.latitude) / 2 + offsetLat,
      longitude: (waypoints.first.longitude + waypoints.last.longitude) / 2,
    );
    return RoadRouteResult(
      points: [waypoints.first, mid, waypoints.last],
      distanceMeters: distanceMeters,
      duration: Duration(minutes: minutes + extraMinutes),
      twistinessScore: twistiness,
      preferences: preferences,
      maneuvers: [RoadRouteManeuver(position: waypoints.last, type: 'arrive')],
    );
  }

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => _build(waypoints, preferences);

  @override
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  }) => _build(waypoints, preferences);
}

class _EmptySearch implements DestinationSearchService {
  const _EmptySearch();

  @override
  Future<List<DestinationMatch>> search(String query) async => const [];
}
