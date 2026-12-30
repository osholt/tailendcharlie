import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/route_store.dart';
import 'package:ride_relay/features/map/ride_map.dart';
import 'package:ride_relay/features/map/ride_map_feature.dart'
    show
        RideMapCockpitAvailability,
        RideMapCockpitBridge,
        StopBypass,
        nextIntermediateStop,
        primaryRoutePoints,
        routeWithoutStop;
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/gpx_import_source.dart';
import 'package:ride_relay/services/offline_tile_cache.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/route_importer.dart';
import 'package:ride_relay/services/route_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Leaving out the next stop, and finding the way back to the route, from the
/// handlebar or from a car's screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('which stop is next', () {
    ({int index, String? name, double progressMeters})? next(
      double progress, {
      ImportedRoute? route,
    }) {
      final on = route ?? _cafeRoute;
      return nextIntermediateStop(
        on,
        waypointProgressMeters: routeWaypointProgressMeters(on),
        progressMeters: progress,
      );
    }

    test('is never the start or the destination', () {
      expect(next(0)?.name, 'Cafe');
      final cafe = next(0)!.progressMeters;
      expect(next(cafe - 10)?.name, 'Fuel', reason: 'all but there');
      expect(next(cafe + 100)?.name, 'Fuel');
      expect(next(next(cafe + 100)!.progressMeters + 1), isNull);
    });

    test('an unnamed stop can be skipped too', () {
      final route = _routeWith(
        waypoints: [
          _cafeRoute.waypoints.first,
          RouteWaypoint(point: _cafe),
          _cafeRoute.waypoints.last,
        ],
      );
      expect(next(0, route: route)?.index, 1);
      expect(next(0, route: route)?.name, isNull);
    });

    test('a route drawn with waypoints has no stops', () {
      final route = _routeWith(
        waypoints: [
          for (var step = 0; step <= 80; step += 1)
            RouteWaypoint(point: _at(step * 0.0005, 0), name: 'Point $step'),
        ],
      );
      expect(next(0, route: route), isNull);
    });
  });

  test('a skipped stop leaves the line, its turns and its timing alone', () {
    final skipped = routeWithoutStop(_cafeRoute, 1);
    expect(skipped.waypoints.map((stop) => stop.name), [
      'Start',
      'Fuel',
      'Finish',
    ]);
    expect(identical(skipped.paths, _cafeRoute.paths), isTrue);
    expect(skipped.maneuvers, _cafeRoute.maneuvers);
    expect(skipped.plannedDuration, _cafeRoute.plannedDuration);
    expect(
      RouteProgressTracker.fingerprint(skipped),
      RouteProgressTracker.fingerprint(_cafeRoute),
      reason: 'progress carries over',
    );
  });

  group('the road past a skipped stop', () {
    StopBypass bypass({double from = 0}) => StopBypass.around(
      routeWithoutStop(_cafeRoute, 1),
      stopProgressMeters: routeWaypointProgressMeters(_cafeRoute)[1],
      earliestDepartureMeters: from,
      reachMeters: 1500,
    )!;

    test('replaces the detour, with its turns in riding order', () {
      final route = routeWithoutStop(_cafeRoute, 1);
      final way = bypass();
      final next = way.apply(route, _straight(way.departure, way.arrival))!;

      final before = _meters(primaryRoutePoints(route));
      final after = _meters(primaryRoutePoints(next));
      expect(after, lessThan(before - 500));
      expect(
        primaryRoutePoints(next).any((point) => _apart(point, _cafe) < 200),
        isFalse,
      );
      expect(next.maneuvers.map((turn) => turn.name), [
        'Before',
        'Bypass',
        'After',
      ]);
      expect(next.plannedDuration, lessThan(route.plannedDuration!));
      expect(next.id, route.id);
      expect(next.waypoints, route.waypoints);
    });

    test('is refused when it would have the rider turn round', () {
      final route = routeWithoutStop(_cafeRoute, 1);
      final way = bypass();
      final south = GeoPoint(
        latitude: way.departure.latitude - 0.002,
        longitude: way.departure.longitude,
      );
      expect(
        way.apply(
          route,
          _road([way.departure, south, way.departure, way.arrival]),
        ),
        isNull,
      );
    });

    test('is refused when it is no shorter or goes somewhere else', () {
      final route = routeWithoutStop(_cafeRoute, 1);
      final way = bypass();
      expect(
        way.apply(route, _road([way.departure, _at(0.02, 0.03), way.arrival])),
        isNull,
      );
      expect(
        way.apply(route, _straight(way.departure, _at(0.04, 0.02))),
        isNull,
      );
      expect(way.apply(route, _road([way.departure])), isNull);
    });

    test('is not asked for when the rider is all but at the stop', () {
      final at = routeWaypointProgressMeters(_cafeRoute)[1];
      expect(
        StopBypass.around(
          routeWithoutStop(_cafeRoute, 1),
          stopProgressMeters: at,
          earliestDepartureMeters: at - 20,
          reachMeters: 1500,
        ),
        isNull,
      );
    });
  });

  testWidgets('the final four metres update the arrival card', (tester) async {
    final start = _at(0, 0);
    final finish = _at(0.002, 0);
    final route = ImportedRoute(
      id: 'short-trip',
      name: 'Short trip',
      importedAt: _start,
      sourceFileName: '',
      paths: [
        RoutePath(kind: RoutePathKind.route, points: [start, finish]),
      ],
      waypoints: [
        RouteWaypoint(point: start),
        RouteWaypoint(point: finish),
      ],
      maneuvers: [RouteManeuver(position: finish, type: 'arrive')],
    );
    final ride = _Ride(routing: _Routing.offline(), route: route);
    await ride.pump(tester);
    await ride.rideTo(tester, _at(0.00196, 0));
    String prompt() => tester
        .widget<Semantics>(find.byKey(const Key('navigation-guidance-banner')))
        .properties
        .label!;
    expect(prompt(), contains('in 4 m'));
    await ride.rideTo(tester, finish);
    expect(prompt(), contains('Arrived at the destination'));
    expect(find.text('Arrived at the destination'), findsOneWidget);
    await ride.finish(tester);
  });

  group('skipping on the map', () {
    testWidgets('one handlebar press drops the stop for this rider only', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing.offline());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      expect(ride.cockpit.value.canSkipNextStop, isTrue);
      expect(ride.cockpit.value.nextStopName, 'Cafe');

      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Skipped stop: Cafe'), findsOneWidget);
      expect(ride.cockpit.value.nextStopName, 'Fuel');
      expect(ride.changed.last!.waypoints.map((stop) => stop.name), [
        'Start',
        'Fuel',
        'Finish',
      ]);
      expect(ride.cockpit.route, same(ride.changed.last));
      expect(ride.committed, isEmpty, reason: 'the group keeps its route');
      expect((await ride.store.loadActiveRoute())!.waypoints, hasLength(4));
      await ride.finish(tester);
    });

    testWidgets('then takes the road past it when there is one', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      final before = _meters(primaryRoutePoints(_cafeRoute));

      await ride.cockpit.skipNextStop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(ride.routing.requests, hasLength(1));
      final bearing = ride.routing.bearings.single!;
      expect(bearing < 5 || bearing > 355, isTrue, reason: 'riding north');
      final now = ride.changed.last!;
      expect(_meters(primaryRoutePoints(now)), lessThan(before - 500));
      expect(ride.cockpit.value.offRoute, isFalse);

      // Riding the new road is riding the route.
      await ride.rideTo(tester, _at(0.02, 0));
      expect(ride.cockpit.value.offRoute, isFalse);
      expect(ride.cockpit.value.nextStopName, 'Fuel');
      expect(ride.committed, isEmpty);
      await ride.finish(tester);
    });

    testWidgets('a skip survives the map being closed and opened', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing.offline());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      await ride.cockpit.skipNextStop();
      await tester.pump();
      await ride.finish(tester);
      expect(ride.cockpit.value, RideMapCockpitAvailability.none);

      await ride.pump(tester);
      expect(ride.cockpit.value.nextStopName, 'Fuel');
      await ride.finish(tester);
    });

    testWidgets('says so when there is nothing to skip', (tester) async {
      final ride = _Ride(
        routing: _Routing.offline(),
        route: _routeWith(
          waypoints: [_cafeRoute.waypoints.first, _cafeRoute.waypoints.last],
        ),
      );
      await ride.pump(tester);
      expect(ride.cockpit.value.canSkipNextStop, isFalse);
      await expectLater(
        ride.cockpit.skipNextStop(),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            'There is no stop to skip.',
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('There is no stop to skip.'), findsOneWidget);
      await ride.finish(tester);
    });
  });

  group('rejoining', () {
    testWidgets('is offered off the route and leads to a point ahead', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      await ride.rideTo(tester, _at(0.004, 0));
      expect(ride.cockpit.value.canRejoinRoute, isFalse);
      await expectLater(
        ride.cockpit.rejoinRoute(),
        throwsA(isA<FormatException>()),
      );

      // 350 m to the west of it, still heading north.
      await ride.rideTo(tester, _at(0.005, -0.005));
      expect(ride.cockpit.value.offRoute, isTrue);
      expect(ride.cockpit.value.canRejoinRoute, isTrue);

      final rejoined = ride.cockpit.rejoinRoute();
      await tester.pump();
      await rejoined;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final target = ride.routing.requests.single.last;
      expect(target.latitude, greaterThan(_at(0.005, 0).latitude));
      expect(find.text('Rejoining the route ahead.'), findsOneWidget);
      expect(ride.connectors.last, isNotNull);
      expect(ride.cockpit.connector, same(ride.connectors.last));
      expect(ride.cockpit.value.offRoute, isTrue);
      expect(ride.cockpit.value.canRejoinRoute, isFalse, reason: 'under way');
      expect(ride.committed, isEmpty);

      // At the join, and on along the route.
      await ride.rideTo(tester, target);
      await ride.rideTo(
        tester,
        GeoPoint(
          latitude: target.latitude + 0.001,
          longitude: target.longitude,
        ),
      );
      expect(ride.connectors.last, isNull);
      expect(ride.cockpit.value.offRoute, isFalse);
      await ride.finish(tester);
    });

    testWidgets('directions ridden away from give way to a new offer', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      await ride.rideTo(tester, _at(0.005, -0.005));
      final rejoined = ride.cockpit.rejoinRoute();
      await tester.pump();
      await rejoined;
      await ride.rideTo(tester, _at(0.0055, -0.0046));
      await ride.rideTo(tester, _at(0.006, -0.012));

      expect(ride.connectors.last, isNull);
      expect(ride.cockpit.value.canRejoinRoute, isTrue);
      await ride.finish(tester);
    });

    testWidgets('without signal it refuses and can be tried again', (
      tester,
    ) async {
      final ride = _Ride(routing: _Routing.offline());
      await ride.pump(tester);
      await ride.rideTo(tester, _at(0.002, 0));
      await ride.rideTo(tester, _at(0.005, -0.005));
      await expectLater(
        ride.cockpit.rejoinRoute(),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            isNotEmpty,
          ),
        ),
      );
      await tester.pump();
      expect(ride.connectors.nonNulls, isEmpty);
      expect(ride.cockpit.value.canRejoinRoute, isTrue);
      await ride.finish(tester);
    });
  });

  test('with no map open nothing is offered and a press says why', () async {
    final cockpit = RideMapCockpitBridge();
    expect(cockpit.value, RideMapCockpitAvailability.none);
    await expectLater(cockpit.skipNextStop(), throwsFormatException);
    await expectLater(cockpit.rejoinRoute(), throwsFormatException);
    cockpit.dispose();
  });
}

final _start = DateTime.utc(2026, 7, 27, 12);

/// Degrees north and east of the start.
GeoPoint _at(double north, double east) =>
    GeoPoint(latitude: 51.46 + north, longitude: -2.5 + east);

/// 1 km off to the east of a road that otherwise runs due north.
final _cafe = _at(0.02, 0.0145);

ImportedRoute _routeWith({required List<RouteWaypoint> waypoints}) =>
    ImportedRoute(
      id: 'cockpit',
      name: 'cockpit',
      importedAt: DateTime.utc(2026, 7, 27),
      sourceFileName: 'cockpit.gpx',
      paths: [
        RoutePath(
          kind: RoutePathKind.route,
          points: [
            for (var step = 0; step <= 30; step += 1) _at(step * 0.0005, 0),
            for (var step = 1; step <= 10; step += 1)
              _at(0.015 + step * 0.0005, step * 0.00145),
            for (var step = 1; step <= 10; step += 1)
              _at(0.02 + step * 0.0005, 0.0145 - step * 0.00145),
            for (var step = 51; step <= 120; step += 1) _at(step * 0.0005, 0),
          ],
        ),
      ],
      waypoints: waypoints,
      maneuvers: [
        RouteManeuver(
          position: _at(0.006, 0),
          type: 'turn',
          modifier: 'left',
          name: 'Before',
        ),
        RouteManeuver(
          position: _at(0.015, 0),
          type: 'turn',
          modifier: 'right',
          name: 'To the cafe',
        ),
        RouteManeuver(position: _cafe, type: 'arrive', name: 'Cafe'),
        RouteManeuver(
          position: _at(0.045, 0),
          type: 'turn',
          modifier: 'right',
          name: 'After',
        ),
      ],
      plannedDuration: const Duration(minutes: 12),
    );

final _cafeRoute = _routeWith(
  waypoints: [
    RouteWaypoint(point: _at(0, 0), name: 'Start'),
    RouteWaypoint(point: _cafe, name: 'Cafe'),
    RouteWaypoint(point: _at(0.04, 0), name: 'Fuel'),
    RouteWaypoint(point: _at(0.06, 0), name: 'Finish'),
  ],
);

double _apart(GeoPoint a, GeoPoint b) => _meters([a, b]);

double _meters(List<GeoPoint> points) => RouteProgressTracker()
    .update(
      ImportedRoute(
        id: 'measure',
        name: 'measure',
        importedAt: _start,
        sourceFileName: '',
        paths: [RoutePath(kind: RoutePathKind.route, points: points)],
        waypoints: const [],
      ),
      points.first,
    )
    .totalMeters;

RoadRouteResult _road(List<GeoPoint> points) => RoadRouteResult(
  points: points,
  distanceMeters: points.length < 2 ? 0 : _meters(points),
  duration: const Duration(minutes: 1),
  maneuvers: [
    RoadRouteManeuver(position: points.first, type: 'depart'),
    if (points.length > 2)
      RoadRouteManeuver(
        position: points[points.length ~/ 2],
        type: 'turn',
        modifier: 'left',
        name: 'Bypass',
      ),
    RoadRouteManeuver(position: points.last, type: 'arrive'),
  ],
);

RoadRouteResult _straight(GeoPoint from, GeoPoint to) => _road([
  for (var step = 0; step <= 20; step += 1)
    GeoPoint(
      latitude: from.latitude + (to.latitude - from.latitude) * step / 20,
      longitude: from.longitude + (to.longitude - from.longitude) * step / 20,
    ),
]);

class _Routing implements RoadRoutingService {
  _Routing() : _offline = false;
  _Routing.offline() : _offline = true;

  final bool _offline;
  final requests = <List<GeoPoint>>[];
  final bearings = <double?>[];

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    requests.add(waypoints);
    bearings.add(originBearingDegrees);
    if (_offline) throw const RoadRoutingException('No signal.');
    return _straight(waypoints.first, waypoints.last);
  }
}

class _Ride {
  _Ride({required this.routing, ImportedRoute? route})
    : store = InMemoryRouteStore(route ?? _cafeRoute) {
    addTearDown(cockpit.dispose);
    addTearDown(position.dispose);
  }

  final _Routing routing;
  final InMemoryRouteStore store;
  final cockpit = RideMapCockpitBridge();
  final position = ValueNotifier<MapNavigationPosition?>(null);
  final changed = <ImportedRoute?>[];
  final committed = <ImportedRoute?>[];
  final connectors = <ImportedRoute?>[];
  int _second = 0;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final directory = Directory.systemTemp.createTempSync('cockpit');
    addTearDown(() => directory.deleteSync(recursive: true));
    await tester.pumpWidget(
      MaterialApp(
        home: RideMapScreen(
          key: UniqueKey(),
          routeStore: store,
          routeImporter: RouteImporter(source: const _NoFileSource()),
          roadRoutingService: routing,
          offlineTileCache: OfflineTileCache(
            rootDirectory: directory,
            configuration: const BasemapConfiguration(),
            httpClient: MockClient((_) async => http.Response('', 404)),
          ),
          navigationPosition: position,
          onRouteChanged: changed.add,
          onRouteCommitted: committed.add,
          onRouteStartConnectorChanged: connectors.add,
          cockpitBridge: cockpit,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Rides there in small steps, as fixes arrive.
  Future<void> rideTo(WidgetTester tester, GeoPoint to) async {
    final from = position.value?.point ?? _at(0, 0);
    for (var step = 1; step <= 8; step += 1) {
      _second += 5;
      position.value = MapNavigationPosition(
        point: GeoPoint(
          latitude: from.latitude + (to.latitude - from.latitude) * step / 8,
          longitude:
              from.longitude + (to.longitude - from.longitude) * step / 8,
        ),
        recordedAt: _start.add(Duration(seconds: _second)),
        speedMetersPerSecond: 14,
        headingDegrees: 0,
        accuracyMeters: 5,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
  }
}

class _NoFileSource implements GpxImportSource {
  const _NoFileSource();

  @override
  Future<PickedGpxFile?> pickGpxFile() async => null;
}
