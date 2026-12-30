import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/ride_plan.dart';
import 'package:ride_relay/features/map/fuel_stop_flow.dart';
import 'package:ride_relay/features/map/route_review_screen.dart';
import 'package:ride_relay/internet/internet_relay_client.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/discovery_layer_preferences.dart';
import 'package:ride_relay/services/fuel_preference.dart';
import 'package:ride_relay/services/fuel_prices.dart';
import 'package:ride_relay/services/fuel_station_catalogue.dart';
import 'package:ride_relay/services/gpx_exporter.dart';
import 'package:ride_relay/services/group_tank_range.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:ride_relay/services/planned_fuel_stops.dart';
import 'package:ride_relay/services/ride_plan_router.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Synthetic: a straight line north, and two pumps beside it. No real place.
const _here = GeoPoint(latitude: 52.00, longitude: -1.00);
const _town = GeoPoint(latitude: 52.30, longitude: -1.00);

FuelStationCatalogue _catalogue() => FuelStationCatalogue.fromJson({
  'schemaVersion': 1,
  'attribution': '© OpenStreetMap contributors, ODbL',
  'fuel': [
    // 0.5 km east of the line, 11 km along it.
    [5210000, -99270, 'Near Pump', 1 | 4, 0],
    // On the line, 22 km along it.
    [5220000, -100000, 'Far Pump', 1 | 4, 0],
  ],
  'charging': [],
});

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FuelStationCatalogue.debugSetShared(_catalogue());
    FuelPreferenceController.debugSetShared(
      FuelPreferenceController.inMemory(),
    );
    // No relay in this build: prices are simply not offered.
    RelayFuelPriceClient.debugSetShared(
      RelayFuelPriceClient(
        configuration: const InternetRelayConfiguration(baseUri: null),
      ),
    );
  });

  tearDown(() {
    FuelStationCatalogue.debugSetShared(null);
    FuelPreferenceController.debugSetShared(null);
    RelayFuelPriceClient.debugSetShared(null);
  });

  test('multiple primaries preserve the original stop and shaping order', () {
    const lunch = GeoPoint(latitude: 52.15, longitude: -1);
    final route = ImportedRoute(
      id: 'route',
      name: 'Route',
      importedAt: DateTime.utc(2026),
      sourceFileName: 'route.gpx',
      paths: const [
        RoutePath(kind: RoutePathKind.track, points: [_here, lunch, _town]),
      ],
      waypoints: const [
        RouteWaypoint(point: _here, name: 'Start'),
        RouteWaypoint(point: lunch, name: 'Lunch'),
        RouteWaypoint(point: _town, name: 'End'),
      ],
      shapingPoints: const [
        RouteShapingPoint(
          id: 'a',
          point: GeoPoint(latitude: 52.05, longitude: -1),
          legIndex: 0,
        ),
        RouteShapingPoint(
          id: 'b',
          point: GeoPoint(latitude: 52.13, longitude: -1),
          legIndex: 0,
        ),
        RouteShapingPoint(
          id: 'c',
          point: GeoPoint(latitude: 52.25, longitude: -1),
          legIndex: 1,
        ),
      ],
    );
    final plan = planFuelStops(
      route: fuelStopQueryFor(
        routePath: route.paths.single.points,
      )!.routeAhead!,
      limitingRangeKm: 16,
      reserveKm: 3,
      preference: const FuelPreference(FuelKind.e10),
      options: _catalogue().stations.map((s) => FuelStopOption(station: s)),
      now: DateTime.utc(2026),
    );
    final result = insertPlannedFuelStops(route, plan);
    expect(result.waypoints.map((w) => w.name), [
      'Start',
      'Near Pump',
      'Lunch',
      'Far Pump',
      'End',
    ]);
    expect(result.shapingPoints.map((s) => s.legIndex), [0, 1, 3]);
  });

  test('a rider on the route searches from where they are', () {
    final query = fuelStopQueryFor(
      routePath: const [
        GeoPoint(latitude: 52.0, longitude: -1.0),
        GeoPoint(latitude: 52.3, longitude: -1.0),
      ],
      rider: const GeoPoint(latitude: 52.15, longitude: -1.0),
    )!;

    expect(query.routeAhead!.first.latitude, closeTo(52.15, 1e-6));
    expect(query.routeAhead!.last.latitude, 52.3);
  });

  test('a rider off the route searches the whole route; none at all, '
      'around the rider', () {
    final planned = fuelStopQueryFor(
      routePath: const [
        GeoPoint(latitude: 52.0, longitude: -1.0),
        GeoPoint(latitude: 52.3, longitude: -1.0),
      ],
      rider: const GeoPoint(latitude: 51.0, longitude: -1.0),
    )!;
    expect(planned.routeAhead!.first.latitude, 52.0);

    final noRoute = fuelStopQueryFor(
      rider: const GeoPoint(latitude: 51.0, longitude: -1.0),
    )!;
    expect(noRoute.hasRoute, isFalse);
    expect(noRoute.origin!.latitude, 51.0);

    expect(fuelStopQueryFor(), isNull);
  });

  testWidgets('add all plans once, keeping the backup off the road itinerary', (
    tester,
  ) async {
    await const BikeFuelRangeProfile(
      typicalRangeKm: 60,
      reserveWarningKm: 10,
    ).save();
    final routing = _StraightRouting();
    final router = RidePlanRouter(routingService: routing);
    final plan = RidePlan.toDestination(
      const RidePlanPlace(point: _town, label: 'Town'),
    );
    ImportedRoute? updated;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: RouteReviewScreen(
          route: placeholderPlanRoute(plan, currentLocation: _here),
          distanceUnit: DistanceUnit.kilometres,
          basemapConfiguration: const BasemapConfiguration(),
          planning: RidePlanEditing(
            plan: plan,
            route: (plan, location) =>
                router.route(plan, currentLocation: location),
            searchService: _NoSearch(),
            currentLocation: ValueNotifier<GeoPoint?>(_here),
          ),
          sharedFuelRanges: () => const [
            RiderFuelRange(riderName: 'Alex', typicalRangeKm: 32),
            RiderFuelRange(riderName: 'Jo', typicalRangeKm: 100),
          ],
          onRouteChanged: (value) => updated = value,
          pointOfInterestLoader: () async => BikerPlaceCatalogue.empty,
          discoveryLoader: () async => const MotorcycleDiscoveryCatalogue([]),
          discoveryPreferencesLoader: DiscoveryLayerPreferences.load,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialCalls = routing.calls.length;
    final button = find.byKey(const Key('planned-fuel-stops'));
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      button.hitTestable(),
      100,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Group shortest (Alex)'), findsOneWidget);
    expect(find.textContaining('24.0 km safe range'), findsOneWidget);
    expect(find.text('Save on fuel'), findsOneWidget);
    await tester.tap(find.text('Min detour'));
    await tester.pumpAndSettle();
    expect(find.text('Primary · Far Pump'), findsOneWidget);
    expect(find.text('Contingency backup · Near Pump'), findsOneWidget);
    expect(find.text('No live price — placed by range'), findsNWidgets(2));
    final add = find.byKey(const Key('add-planned-fuel'));
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(routing.calls, hasLength(initialCalls + 1));
    expect(routing.calls.last, hasLength(3));
    final route = updated!;
    expect(route.waypoints[1].name, 'Far Pump');
    expect(route.waypoints[1].symbol, fuelStopSymbol);
    expect(fuelBackupFor(route.waypoints[1])?.name, 'Near Pump');
    expect(
      const GpxExporter().exportClubGpx(route),
      contains('<name>Near Pump</name>'),
    );
    expect(find.text('Backup for Far Pump · Near Pump'), findsOneWidget);
  });

  testWidgets('Navigate to fuel on the plan adds the chosen pump as a stop', (
    tester,
  ) async {
    final routing = _StraightRouting();
    final router = RidePlanRouter(routingService: routing);
    RidePlanOutcome? outcome;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                outcome = await RouteReviewScreen.showPlan(
                  context,
                  planning: RidePlanEditing(
                    plan: RidePlan.toDestination(
                      const RidePlanPlace(point: _town, label: 'Town'),
                    ),
                    route: (plan, location) =>
                        router.route(plan, currentLocation: location),
                    searchService: _NoSearch(),
                    currentLocation: ValueNotifier<GeoPoint?>(_here),
                    acquireCurrentLocation: () async => _here,
                    confirmLabel: (_) => 'Start',
                  ),
                  distanceUnit: DistanceUnit.kilometres,
                  basemapConfiguration: const BasemapConfiguration(),
                  pointOfInterestLoader: () async => BikerPlaceCatalogue.empty,
                  discoveryLoader: () async =>
                      const MotorcycleDiscoveryCatalogue([]),
                  discoveryPreferencesLoader: DiscoveryLayerPreferences.load,
                );
              },
              child: const Text('plan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('plan'));
    await tester.pumpAndSettle();

    final button = find.byKey(const Key('fuel-stop-button'));
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(button, 120, scrollable: list);
    expect(find.text('Navigate to fuel'), findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Fuel ahead on your route'), findsOneWidget);
    expect(
      find.text(
        'Prices are not available yet. Stations are ranked by distance.',
      ),
      findsOneWidget,
    );
    // 11 km plus a 1.3 km detour counted twice beats 22 km on the line.
    final first = find.byKey(const Key('fuel-stop-candidate-0'));
    expect(
      find.descendant(of: first, matching: find.text('Near Pump')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: first, matching: find.text('Add stop')),
    );
    await tester.pumpAndSettle();

    final waypoints = routing.calls.last;
    expect(waypoints, hasLength(3));
    expect(waypoints[1].latitude, closeTo(52.1, 1e-6));

    await tester.tap(find.byKey(const Key('confirm-reviewed-route')));
    await tester.pumpAndSettle();
    final stop = outcome!.route.waypoints[1];
    expect(stop.name, 'Near Pump');
    expect(stop.symbol, fuelStopSymbol);
  });

  testWidgets(
    'hides Navigate to fuel when the destination is already a fuel or charging stop',
    (tester) async {
      final routing = _StraightRouting();
      final router = RidePlanRouter(routingService: routing);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: RouteReviewScreen(
            route: placeholderPlanRoute(
              RidePlan.toDestination(
                const RidePlanPlace(
                  point: _town,
                  label: 'Shell Services',
                  description: 'Fuel station',
                  symbol: fuelStopSymbol,
                ),
              ),
              currentLocation: _here,
            ),
            distanceUnit: DistanceUnit.miles,
            basemapConfiguration: const BasemapConfiguration(),
            planning: RidePlanEditing(
              plan: RidePlan.toDestination(
                const RidePlanPlace(
                  point: _town,
                  label: 'Shell Services',
                  description: 'Fuel station',
                  symbol: fuelStopSymbol,
                ),
              ),
              route: (plan, location) =>
                  router.route(plan, currentLocation: location),
              searchService: _NoSearch(),
              currentLocation: ValueNotifier<GeoPoint?>(_here),
              acquireCurrentLocation: () async => _here,
              confirmLabel: (_) => 'Start',
            ),
            pointOfInterestLoader: () async => BikerPlaceCatalogue.empty,
            discoveryLoader: () async => const MotorcycleDiscoveryCatalogue([]),
            discoveryPreferencesLoader: DiscoveryLayerPreferences.load,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The figures are on screen without scrolling, with the button they are
      // the case for.
      final strip = tester.getRect(
        find.byKey(const Key('route-review-summary-strip')),
      );
      final start = tester.getRect(
        find.byKey(const Key('confirm-reviewed-route')),
      );
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect((Offset.zero & screen).contains(strip.center), isTrue);
      expect((Offset.zero & screen).contains(start.center), isTrue);
      // Destination is already a fuel stop, so Navigate to fuel is hidden.
      expect(find.byKey(const Key('fuel-stop-button')), findsNothing);
    },
  );
}

class _StraightRouting
    implements RoadRoutingService, ShapingPointRoadRoutingService {
  final calls = <List<GeoPoint>>[];

  Future<RoadRouteResult> _route(List<GeoPoint> waypoints) async {
    calls.add(waypoints);
    return RoadRouteResult(
      points: waypoints,
      distanceMeters: 33000,
      duration: const Duration(minutes: 30),
      maneuvers: [RoadRouteManeuver(position: waypoints.last, type: 'arrive')],
    );
  }

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => _route(waypoints);

  @override
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  }) => _route(waypoints);
}

class _NoSearch implements DestinationSearchService {
  @override
  Future<List<DestinationMatch>> search(String query) async => const [];
}
