import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/geo_point.dart';
import '../domain/imported_route.dart' as gpx;
import 'geo_calculations.dart';

enum RouteBendKind { hairpin, sharpBend, switchbackCluster }

class RouteBend {
  const RouteBend({
    required this.kind,
    required this.point,
    required this.distanceMeters,
    required this.signedTurnDegrees,
    required this.spanMeters,
    this.hairpinCount = 0,
  });
  final RouteBendKind kind;
  final GeoPoint point;
  final double distanceMeters;
  final double signedTurnDegrees;
  final double spanMeters;
  final int hairpinCount;

  double get turnDegrees => signedTurnDegrees.abs();
  double get degreesPerMeter => turnDegrees / spanMeters;
}

class RouteCurvatureReport {
  const RouteCurvatureReport({
    required this.hairpins,
    required this.sharpBends,
    required this.switchbackClusters,
  });
  final List<RouteBend> hairpins;
  final List<RouteBend> sharpBends;
  final List<RouteBend> switchbackClusters;

  RouteBend? upcomingHairpin(
    double progressMeters, {
    double lookaheadMeters = 450,
  }) {
    for (final bend in hairpins) {
      if (bend.distanceMeters > progressMeters + lookaheadMeters) break;
      if (bend.distanceMeters >= progressMeters) return bend;
    }
    return null;
  }
}

typedef _Leg = ({
  double midpoint,
  double heading,
  double start,
  GeoPoint point,
});

abstract final class RouteCurvatureAnalyzer {
  static RouteCurvatureReport analyze(List<GeoPoint> points) {
    // Bearings describe whole legs, so measure the span between their centres.
    // Do not infer tight corners across widely spaced track points.
    final legs = <_Leg>[];
    var distance = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final length = GeoCalculations.distanceMeters(a, b);
      if (length < 0.5) continue;
      legs.add((
        midpoint: distance + length / 2,
        heading: GeoCalculations.bearingDegrees(a, b),
        start: distance,
        point: a,
      ));
      distance += length;
    }

    final bends = <RouteBend>[];
    var lastEnd = -1;
    for (var i = 0; i + 1 < legs.length; i++) {
      final first = legs[i];
      var cumulativeChange = 0.0;
      for (var j = i + 1; j < legs.length; j++) {
        final previousLeg = legs[j - 1];
        final last = legs[j];
        final span = last.midpoint - first.midpoint;
        if (span > 90) break;
        cumulativeChange +=
            (last.heading - previousLeg.heading + 540) % 360 - 180;
        final change = cumulativeChange;
        final hairpin = change.abs() >= 115;
        if (!hairpin && (span > 65 || change.abs() < 65)) continue;
        // Overlapping observations of a single turn collapse to the strongest
        // one. Adjacent reversals can share the intervening straight leg.
        if (i < lastEnd) {
          final previous = bends.last;
          if (previous.turnDegrees > change.abs() ||
              (previous.turnDegrees == change.abs() &&
                  previous.spanMeters <= span)) {
            continue;
          }
          bends.removeLast();
        }
        final apex = legs[(i + j + 1) ~/ 2];
        bends.add(
          RouteBend(
            kind: hairpin ? RouteBendKind.hairpin : RouteBendKind.sharpBend,
            point: apex.point,
            distanceMeters: apex.start,
            signedTurnDegrees: change,
            spanMeters: span,
            hairpinCount: hairpin ? 1 : 0,
          ),
        );
        lastEnd = j;
      }
    }
    final hairpins = bends
        .where((b) => b.kind == RouteBendKind.hairpin)
        .toList();
    final clusters = <RouteBend>[];
    // Two or more alternating hairpins no farther than 500 m apart.
    for (var i = 0; i < hairpins.length;) {
      final first = hairpins[i];
      var end = i;
      while (end + 1 < hairpins.length) {
        final a = hairpins[end], b = hairpins[end + 1];
        if (b.distanceMeters - a.distanceMeters > 500 ||
            a.signedTurnDegrees.sign == b.signedTurnDegrees.sign) {
          break;
        }
        end++;
      }
      if (end > i) {
        clusters.add(
          RouteBend(
            kind: RouteBendKind.switchbackCluster,
            point: first.point,
            distanceMeters: first.distanceMeters,
            signedTurnDegrees: first.signedTurnDegrees,
            spanMeters: hairpins[end].distanceMeters - first.distanceMeters,
            hairpinCount: end - i + 1,
          ),
        );
      }
      i = end + 1;
    }
    return RouteCurvatureReport(
      hairpins: List.unmodifiable(hairpins),
      sharpBends: List.unmodifiable(
        bends.where((b) => b.kind == RouteBendKind.sharpBend),
      ),
      switchbackClusters: List.unmodifiable(clusters),
    );
  }
}

class RouteElevationSample {
  const RouteElevationSample({
    required this.distanceMeters,
    required this.elevationMeters,
  });
  final double distanceMeters;
  final double elevationMeters;
}

class RouteElevationProfile {
  RouteElevationProfile._(List<RouteElevationSample> values)
    : samples = List.unmodifiable(values),
      minElevationMeters = values
          .map((s) => s.elevationMeters)
          .reduce(math.min),
      maxElevationMeters = values
          .map((s) => s.elevationMeters)
          .reduce(math.max) {
    var ascent = 0.0, descent = 0.0, gradient = 0.0;
    for (var i = 1; i < values.length; i++) {
      final rise = values[i].elevationMeters - values[i - 1].elevationMeters;
      final run = values[i].distanceMeters - values[i - 1].distanceMeters;
      if (run <= 0) continue;
      ascent += math.max(0.0, rise);
      descent += math.max(0.0, -rise);
      gradient = math.max(gradient, rise.abs() * 100 / run);
    }
    totalAscentMeters = ascent;
    totalDescentMeters = descent;
    maxGradientPct = gradient;
  }

  final List<RouteElevationSample> samples;
  late final double totalAscentMeters;
  late final double totalDescentMeters;
  final double minElevationMeters;
  final double maxElevationMeters;
  late final double maxGradientPct;
  static const highAltitudeThresholdMeters = 1500.0;
  bool get crossesHighAltitude =>
      maxElevationMeters >= highAltitudeThresholdMeters;

  static RouteElevationProfile? fromImportedRoute(gpx.ImportedRoute route) =>
      _primaryPath(route).profile;
}

class _Path {
  _Path(this.points, this.distances);
  final List<GeoPoint> points;
  final List<double> distances;
  final elevations = <RouteElevationSample>[];

  RouteElevationProfile? get profile =>
      elevations.length < 2 ? null : RouteElevationProfile._(elevations);
}

List<double> _distances(List<GeoPoint> points) {
  final result = [0.0];
  for (var i = 1; i < points.length; i++) {
    result.add(
      result.last + GeoCalculations.distanceMeters(points[i - 1], points[i]),
    );
  }
  return result;
}

// Use the longest path like RouteProgressTracker, avoiding jumps between
// disconnected tracks and duplicate waypoints appended by allPoints.
_Path _primaryPath(gpx.ImportedRoute route) {
  final paths = route.paths.isEmpty
      ? [route.waypoints.map((w) => w.point).toList()]
      : route.paths.map((path) => path.points);
  var best = _Path([], [0]);
  for (final path in paths) {
    final points = [
      for (final p in path)
        GeoPoint(latitude: p.latitude, longitude: p.longitude),
    ];
    final distances = _distances(points);
    if (distances.last <= best.distances.last) continue;
    best = _Path(points, distances);
    for (var i = 0; i < path.length; i++) {
      final elevation = path[i].elevationMeters;
      if (elevation == null || !elevation.isFinite) continue;
      if (best.elevations.isNotEmpty &&
          best.elevations.last.distanceMeters == distances[i]) {
        continue;
      }
      best.elevations.add(
        RouteElevationSample(
          distanceMeters: distances[i],
          elevationMeters: elevation,
        ),
      );
    }
  }
  return best;
}

class RouteElevationService {
  const RouteElevationService({this._client});
  final http.Client? _client;

  Future<RouteElevationProfile?> forRoute(gpx.ImportedRoute route) async {
    final path = _primaryPath(route);
    return path.profile ?? await fetchForPoints(path.points);
  }

  /// Open-Meteo accepts up to 100 locations per request. Keep endpoints and
  /// sample by distance to avoid spending the whole budget on one hairpin.
  Future<RouteElevationProfile?> fetchForPoints(List<GeoPoint> points) async {
    if (points.length < 2) return null;
    final distances = _distances(points);
    if (distances.last == 0) return null;
    final count = math.min(100, points.length);
    final indices = <int>{0};
    var index = 1;
    for (var i = 1; i < count - 1; i++) {
      final target = distances.last * i / (count - 1);
      while (distances[index] < target) {
        index++;
      }
      indices.add(points.length <= 100 ? i : index);
    }
    indices.add(points.length - 1);
    final uri = Uri.https('api.open-meteo.com', '/v1/elevation', {
      'latitude': indices
          .map((i) => points[i].latitude.toStringAsFixed(5))
          .join(','),
      'longitude': indices
          .map((i) => points[i].longitude.toStringAsFixed(5))
          .join(','),
    });
    try {
      final response = await (_client?.get(uri) ?? http.get(uri)).timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != 200) return null;
      final heights = jsonDecode(response.body)['elevation'] as List;
      if (heights.length != indices.length) return null;
      final samples = <RouteElevationSample>[];
      for (final (i, vertex) in indices.indexed) {
        final height = heights[i];
        if (height is! num || !height.isFinite) return null;
        samples.add(
          RouteElevationSample(
            distanceMeters: distances[vertex],
            elevationMeters: height.toDouble(),
          ),
        );
      }
      return RouteElevationProfile._(samples);
    } catch (_) {
      return null;
    }
  }
}
