import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/route_geometry_enricher.dart';

void main() {
  final points = List.generate(
    23,
    (i) => GeoPoint(latitude: 51, longitude: i / 100),
  );
  ImportedRoute gpx({bool stops = false, bool path = true}) => ImportedRoute(
    id: 'gpx',
    name: 'GPX',
    importedAt: DateTime.utc(2026),
    sourceFileName: 'ride.gpx',
    paths: [if (path) RoutePath(kind: RoutePathKind.route, points: points)],
    waypoints: [
      if (stops)
        for (final point in points) RouteWaypoint(point: point),
    ],
  );

  test(
    'a dense GPX path uses at most ten locations including both ends',
    () async {
      final service = _Router();
      final result = await RouteGeometryEnricher(
        routingService: service,
      ).enrich(gpx());
      expect(service.calls.single, hasLength(10));
      expect(result.route.paths.single.points.first, points.first);
      expect(result.route.paths.single.points.last, points.last);
      expect(result.route.paths.single.kind, RoutePathKind.track);
    },
  );

  for (final path in [true, false]) {
    test('all GPX stops survive bounded requests with path=$path', () async {
      final service = _Router();
      final result = await RouteGeometryEnricher(
        routingService: service,
      ).enrich(gpx(stops: true, path: path));
      expect(service.calls.map((call) => call.length), [10, 10, 5]);
      expect(result.route.paths.single.points, points);
      expect(result.warning, isNull);
    });
  }

  test('larger sampling budgets keep artificial chunk joins silent', () async {
    final service = _Router();
    final result = await RouteGeometryEnricher(
      routingService: service,
      maximumViaPoints: 50,
    ).enrich(gpx());
    expect(service.calls.map((call) => call.length), [10, 10, 5]);
    expect(result.route.paths.single.points, points);
    expect(result.route.maneuvers.map((step) => step.type), [
      'depart',
      'arrive',
    ]);
  });

  test(
    'a failed section leaves the original path and a readable warning',
    () async {
      final service = _Router(failAt: 2);
      final route = gpx(stops: true);
      final result = await RouteGeometryEnricher(
        routingService: service,
      ).enrich(route);
      expect(result.route, same(route));
      expect(result.warning, contains('Could not match'));
      expect(result.warning, isNot(contains('FormatException')));
      expect(result.warning, isNot(contains('Exceeded max locations')));
    },
  );
}

class _Router implements RoadRoutingService {
  _Router({this.failAt});
  final int? failAt;
  final calls = <List<GeoPoint>>[];
  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    calls.add(waypoints);
    if (calls.length == failAt || waypoints.length > 10) {
      throw const FormatException(
        'Motorcycle routing failed: Exceeded max locations: 10',
      );
    }
    return RoadRouteResult(
      points: waypoints,
      distanceMeters: 1000,
      duration: const Duration(minutes: 1),
      maneuvers: [
        for (var i = 1; i < waypoints.length; i++) ...[
          RoadRouteManeuver(position: waypoints[i - 1], type: 'depart'),
          RoadRouteManeuver(position: waypoints[i], type: 'arrive'),
        ],
      ],
    );
  }
}
