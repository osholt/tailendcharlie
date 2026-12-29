import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/domain/imported_route.dart' as gpx;
import 'package:ride_relay/services/route_elevation_curvature.dart';

void main() {
  GeoPoint point(double x, double y) =>
      GeoPoint(latitude: y / 111195, longitude: x / 111195);

  test('alternating hairpins cluster and lookahead skips passed turns', () {
    final report = RouteCurvatureAnalyzer.analyze([
      point(0, 0),
      point(30, 0),
      point(30, 0),
      point(0, 10),
      point(30, 10),
    ]);
    expect(report.hairpins, hasLength(2));
    expect(report.sharpBends, isEmpty);
    expect(report.switchbackClusters.single.hairpinCount, 2);
    expect(report.upcomingHairpin(0, lookaheadMeters: 20), isNull);
    expect(report.upcomingHairpin(0)!.distanceMeters, closeTo(30, .1));
    expect(report.upcomingHairpin(31), same(report.hairpins.last));
    expect(report.upcomingHairpin(100), isNull);
  });

  test(
    'densely traced semicircle produces one hairpin without sharp duplicates',
    () {
      final report = RouteCurvatureAnalyzer.analyze([
        for (var i = 0; i <= 18; i++)
          point(
            22 * math.cos(i * math.pi / 18),
            22 * math.sin(i * math.pi / 18),
          ),
      ]);
      expect(report.hairpins.single.turnDegrees, closeTo(170, .1));
      expect(report.sharpBends, isEmpty);
    },
  );

  test(
    'right-hand hairpin of 180 degrees or more preserves positive right sign',
    () {
      // North -> East -> South -> Southwest: cumulative right turn of ~210 deg.
      final report = RouteCurvatureAnalyzer.analyze([
        point(0, 0),
        point(0, 20),
        point(20, 20),
        point(20, 0),
        point(10, -10),
      ]);
      expect(report.hairpins, isNotEmpty);
      expect(
        report.hairpins.first.signedTurnDegrees,
        greaterThanOrEqualTo(180),
      );
    },
  );

  test('sharp bends, long legs and straight lines', () {
    expect(
      RouteCurvatureAnalyzer.analyze([
        point(0, 0),
        point(30, 0),
        point(30, 30),
      ]).sharpBends.single.turnDegrees,
      closeTo(90, .1),
    );
    for (final line in <List<GeoPoint>>[
      [],
      [point(0, 0), point(10, 0), point(30, 0)],
      [point(0, 0), point(200, 0), point(0, 30)],
    ]) {
      final report = RouteCurvatureAnalyzer.analyze(line);
      expect(report.hairpins, isEmpty);
      expect(report.sharpBends, isEmpty);
    }
  });

  gpx.ImportedRoute route(List<double?> heights) => gpx.ImportedRoute(
    id: 'test',
    name: 'Track',
    importedAt: DateTime.utc(2026),
    sourceFileName: 'ride.gpx',
    paths: [
      gpx.RoutePath(
        kind: gpx.RoutePathKind.track,
        points: [
          for (final (i, height) in heights.indexed)
            gpx.GeoPoint(
              latitude: 0,
              longitude: i / 1000,
              elevationMeters: height,
            ),
        ],
      ),
    ],
    waypoints: [],
  );

  test(
    'uses GPX without network and retains distance through missing heights',
    () async {
      var called = false;
      final service = RouteElevationService(
        client: MockClient((_) async {
          called = true;
          return http.Response('', 503);
        }),
      );
      final profile = await service.forRoute(route([1480, null, 1500, 1495]));
      expect(called, isFalse);
      expect(profile!.samples, hasLength(3));
      expect(profile.samples.last.distanceMeters, closeTo(333.6, .1));
      expect(profile.totalAscentMeters, 20);
      expect(profile.totalDescentMeters, 5);
      expect(profile.minElevationMeters, 1480);
      expect(profile.maxElevationMeters, 1500);
      expect(profile.crossesHighAltitude, isTrue);
      expect(profile.maxGradientPct, closeTo(9, .1));
    },
  );

  test(
    'Open-Meteo fallback respects batch limit and preserves endpoints',
    () async {
      final service = RouteElevationService(
        client: MockClient((request) async {
          expect(request.url.path, '/v1/elevation');
          final lons = request.url.queryParameters['longitude']!.split(',');
          expect(lons, hasLength(100));
          expect(double.parse(lons.last), .3);
          return http.Response(
            jsonEncode({'elevation': List.generate(100, (i) => i)}),
            200,
          );
        }),
      );
      final profile = await service.forRoute(route(List.filled(301, null)));
      expect(profile!.totalAscentMeters, 99);
      expect(profile.crossesHighAltitude, isFalse);
    },
  );

  test('offline or incomplete elevation returns null', () async {
    for (final client in [
      MockClient((_) async => throw http.ClientException('offline')),
      MockClient((_) async => http.Response('{"elevation":[100,null]}', 200)),
    ]) {
      expect(
        await RouteElevationService(
          client: client,
        ).forRoute(route([null, null])),
        isNull,
      );
    }
  });
}
