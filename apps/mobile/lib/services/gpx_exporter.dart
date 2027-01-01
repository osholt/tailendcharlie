import 'dart:math' as math;

import 'package:xml/xml.dart';

import '../domain/imported_route.dart';

/// Export format profile for [GpxExporter].
enum GpxExportProfile {
  /// Standard GPX 1.1 export preserving the route's paths and waypoints as-is.
  standard,

  /// Mixed-device club GPX 1.1 export (`Garmin / TomTom / BMW CRN / phone`)
  /// combining `<wpt>` mandatory stops, a bounded `<rte>` (`<= 30` points by
  /// default), and a full-resolution `<trk>` breadcrumb track in one file.
  clubCompatible,
}

/// The Tail End Charlie GPX extension namespace.
const gpxTecNamespace = 'https://tailendcharlie.app/gpx/1';

/// Metadata description note written into mixed-device club GPX exports.
const clubGpxExportDescription =
    'Mixed-device club export (Garmin, TomTom, BMW CRN, phone) — '
    'includes track breadcrumb + bounded route + stops';

/// The element that marks a `<wpt>` as a rider's alert rather than a place on a
/// route (#849).
///
/// [GpxParser] drops any waypoint carrying it. Every other `<wpt>` in a GPX file
/// is read back as a route waypoint - a named stop - so a ride's alerts, exported
/// as waypoints for a map or footage tool, would otherwise become stops the next
/// time that file was imported as a route.
const gpxAlertMarkerElement = 'alert';

/// A rider's alert, to be written into a ride's GPX as a waypoint (#849).
///
/// Separate from [RouteWaypoint] on purpose. A [RouteWaypoint] is a stop on a
/// route, and the app reuses a ride's recorded track as a route to ride again;
/// alerts stored among its waypoints would have been ridden to as stops. They are
/// handed to the exporter at the moment of export and kept out of the route.
class GpxAlertWaypoint {
  const GpxAlertWaypoint({
    required this.point,
    required this.name,
    required this.description,
  });

  /// Where the rider was, and - in [GeoPoint.recordedAt] - when. GPX `<time>` is
  /// UTC, as the standard requires.
  final GeoPoint point;
  final String name;
  final String description;
}

/// A human-readable note on the primary survives route storage, road replans
/// and GPX round trips. Only primary stops belong in ImportedRoute.waypoints.
const _backupPrefix = 'Contingency backup fuel stop — ';

RouteWaypoint withFuelBackup(RouteWaypoint primary, RouteWaypoint backup) {
  final point = backup.point;
  final name = (backup.name ?? 'Fuel station').replaceAll(
    RegExp(r'[\r\n]+'),
    ' ',
  );
  return RouteWaypoint(
    point: primary.point,
    name: primary.name,
    symbol: primary.symbol,
    description:
        '${primary.description ?? 'Fuel station'} · '
        '$_backupPrefix$name (${point.latitude.toStringAsFixed(6)}, '
        '${point.longitude.toStringAsFixed(6)})',
  );
}

RouteWaypoint? fuelBackupFor(RouteWaypoint primary) {
  if (primary.symbol != 'Gas Station') return null;
  final note = primary.description ?? '';
  final offset = note.indexOf(_backupPrefix);
  if (offset < 0) return null;
  final match = RegExp(
    r'^(.+) \((-?[\d.]+), (-?[\d.]+)\)$',
  ).firstMatch(note.substring(offset + _backupPrefix.length));
  if (match == null) return null;
  final lat = double.tryParse(match[2]!);
  final lon = double.tryParse(match[3]!);
  if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) {
    return null;
  }
  return RouteWaypoint(
    point: GeoPoint(latitude: lat, longitude: lon),
    name: match[1],
    symbol: 'Gas Station',
    description: 'Alternative to ${primary.name ?? 'planned stop'}',
  );
}

class GpxExporter {
  const GpxExporter();

  /// Default maximum `<rtept>` count for mixed-device Garmin/TomTom GPX files.
  static const defaultClubMaxRoutePoints = 30;

  String export(
    ImportedRoute route, {
    List<GpxAlertWaypoint> alerts = const [],
    List<RouteWaypoint> contingencyFuelWaypoints = const [],
    GpxExportProfile profile = GpxExportProfile.standard,
    int maxRoutePoints = defaultClubMaxRoutePoints,
  }) {
    if (profile == GpxExportProfile.clubCompatible) {
      return exportClubGpx(
        route,
        maxRoutePoints: maxRoutePoints,
        alerts: alerts,
        contingencyFuelWaypoints: contingencyFuelWaypoints,
      );
    }
    final backups = _backups(route, contingencyFuelWaypoints);
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="UTF-8"');
    builder.element(
      'gpx',
      attributes: {
        'version': '1.1',
        'creator': 'Tail End Charlie',
        'xmlns': 'http://www.topografix.com/GPX/1/1',
        if (route.preferences != null ||
            route.markerReview.isNotEmpty ||
            alerts.isNotEmpty ||
            backups.isNotEmpty)
          'xmlns:tec': gpxTecNamespace,
      },
      nest: () {
        _writeMetadata(builder, route, description: route.description);
        _writeWaypoints(builder, route.waypoints);
        _writeWaypoints(builder, backups, backup: true);
        _writeAlerts(builder, alerts);
        for (final path in route.paths) {
          switch (path.kind) {
            case RoutePathKind.track:
              builder.element(
                'trk',
                nest: () {
                  if (path.name case final name?) {
                    builder.element('name', nest: name);
                  }
                  builder.element(
                    'trkseg',
                    nest: () {
                      for (final point in path.points) {
                        builder.element(
                          'trkpt',
                          attributes: _coordinates(point),
                          nest: () => _writePointDetails(builder, point),
                        );
                      }
                    },
                  );
                },
              );
            case RoutePathKind.route:
              builder.element(
                'rte',
                nest: () {
                  if (path.name case final name?) {
                    builder.element('name', nest: name);
                  }
                  for (final point in path.points) {
                    builder.element(
                      'rtept',
                      attributes: _coordinates(point),
                      nest: () => _writePointDetails(builder, point),
                    );
                  }
                },
              );
          }
        }
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true)}\n';
  }

  /// Exports a single GPX 1.1 file designed for mixed-hardware club rides
  /// (Garmin zūmo XT/XT2, TomTom Rider 550, BMW CRN, Kurviger, and phones).
  ///
  /// The file combines:
  /// - `<wpt>` mandatory stops (preserving all names and coordinates),
  /// - a single bounded `<rte>` with at most [maxRoutePoints] `<rtept>` points
  ///   (preserving start, explicit stops, and evenly distributed shaping points),
  /// - the full high-resolution `<trk>` / `<trkseg>` / `<trkpt>` breadcrumb track
  ///   so devices with recalculation disabled follow the exact same road.
  String exportClubGpx(
    ImportedRoute route, {
    int maxRoutePoints = defaultClubMaxRoutePoints,
    List<GpxAlertWaypoint> alerts = const [],
    List<RouteWaypoint> contingencyFuelWaypoints = const [],
  }) {
    if (maxRoutePoints < 2) {
      throw ArgumentError.value(
        maxRoutePoints,
        'maxRoutePoints',
        'Must be at least 2.',
      );
    }

    final trackSegments = _preferredTrackSegments(route);
    final trackPoints = [for (final segment in trackSegments) ...segment];
    final routePoints = _buildClubRoutePoints(
      route: route,
      trackPoints: trackPoints,
      maxRoutePoints: maxRoutePoints,
    );

    final existingDescription = route.description?.trim();
    final description =
        existingDescription == null || existingDescription.isEmpty
        ? clubGpxExportDescription
        : '$existingDescription · $clubGpxExportDescription';

    final backups = _backups(route, contingencyFuelWaypoints);
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="UTF-8"');
    builder.element(
      'gpx',
      attributes: {
        'version': '1.1',
        'creator': 'Tail End Charlie',
        'xmlns': 'http://www.topografix.com/GPX/1/1',
        if (route.preferences != null ||
            route.markerReview.isNotEmpty ||
            alerts.isNotEmpty ||
            backups.isNotEmpty)
          'xmlns:tec': gpxTecNamespace,
      },
      nest: () {
        _writeMetadata(builder, route, description: description);
        _writeWaypoints(builder, route.waypoints);
        _writeWaypoints(builder, backups, backup: true);
        _writeAlerts(builder, alerts);
        if (routePoints.isNotEmpty) {
          builder.element(
            'rte',
            nest: () {
              builder.element('name', nest: route.name);
              for (final point in routePoints) {
                builder.element(
                  'rtept',
                  attributes: _coordinates(point.point),
                  nest: () {
                    _writePointDetails(builder, point.point);
                    if (point.name case final name?) {
                      builder.element('name', nest: name);
                    }
                    if (point.description case final desc?) {
                      builder.element('desc', nest: desc);
                    }
                  },
                );
              }
            },
          );
        }
        if (trackSegments.isNotEmpty) {
          builder.element(
            'trk',
            nest: () {
              builder.element('name', nest: route.name);
              for (final segment in trackSegments) {
                builder.element(
                  'trkseg',
                  nest: () {
                    for (final point in segment) {
                      builder.element(
                        'trkpt',
                        attributes: _coordinates(point),
                        nest: () => _writePointDetails(builder, point),
                      );
                    }
                  },
                );
              }
            },
          );
        }
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true)}\n';
  }

  String fileName(ImportedRoute route) {
    final slug = _slug(route.name);
    return '${slug.isEmpty ? 'ride-relay-route' : slug}.gpx';
  }

  String clubFileName(ImportedRoute route) {
    final slug = _slug(route.name);
    return '${slug.isEmpty ? 'ride-relay-route' : slug}-club.gpx';
  }

  static String _slug(String name) => name
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  static void _writeMetadata(
    XmlBuilder builder,
    ImportedRoute route, {
    required String? description,
  }) {
    builder.element(
      'metadata',
      nest: () {
        builder.element('name', nest: route.name);
        if (description != null && description.isNotEmpty) {
          builder.element('desc', nest: description);
        }
        builder.element(
          'time',
          nest: route.importedAt.toUtc().toIso8601String(),
        );
        // Preferences belong to the route, so they travel with the file a
        // rider shares rather than staying on the device that planned it.
        // Any other GPX reader ignores an unknown extension element.
        if (route.preferences != null || route.markerReview.isNotEmpty) {
          builder.element(
            'extensions',
            nest: () {
              if (route.preferences case final preferences?) {
                builder.element(
                  'tec:route-preferences',
                  attributes: {
                    'style': preferences.style.apiValue,
                    'avoid-motorways': '${preferences.avoidMotorways}',
                    'avoid-major-roads': '${preferences.avoidMajorRoads}',
                    'avoid-tolls': '${preferences.avoidTolls}',
                    'avoid-ferries': '${preferences.avoidFerries}',
                    'byway-surface': preferences.bywaySurface.apiValue,
                  },
                );
              }
              if (route.markerReview.isNotEmpty) {
                builder.element(
                  'tec:marker-review',
                  nest: () {
                    _writeReviewPoints(
                      builder,
                      'tec:rejected',
                      route.markerReview.rejected,
                    );
                    _writeReviewPoints(
                      builder,
                      'tec:added',
                      route.markerReview.added,
                    );
                  },
                );
              }
            },
          );
        }
      },
    );
  }

  static List<RouteWaypoint> _backups(
    ImportedRoute route,
    List<RouteWaypoint> extra,
  ) {
    String key(RouteWaypoint w) =>
        '${w.point.latitude.toStringAsFixed(6)},${w.point.longitude.toStringAsFixed(6)}';
    final seen = route.waypoints.map(key).toSet();
    return [
      for (final waypoint in [
        ...extra,
        ...route.waypoints.map(fuelBackupFor).nonNulls,
      ])
        if (seen.add(key(waypoint)))
          RouteWaypoint(
            name: waypoint.name ?? 'Backup fuel',
            point: waypoint.point,
            description:
                '$_backupPrefix${waypoint.description ?? waypoint.name ?? 'Optional stop'}',
            symbol: 'Gas Station',
          ),
    ];
  }

  static void _writeWaypoints(
    XmlBuilder builder,
    List<RouteWaypoint> waypoints, {
    bool backup = false,
  }) {
    for (final waypoint in waypoints) {
      builder.element(
        'wpt',
        attributes: _coordinates(waypoint.point),
        nest: () {
          _writePointDetails(builder, waypoint.point);
          if (waypoint.name case final name?) {
            builder.element('name', nest: name);
          }
          if (waypoint.description case final description?) {
            builder.element('desc', nest: description);
          }
          if (waypoint.symbol case final symbol?) {
            builder.element('sym', nest: symbol);
          }
          if (backup) {
            // Older TEC readers already know to skip these non-routing pins.
            builder.element(
              'extensions',
              nest: () => builder.element(
                'tec:$gpxAlertMarkerElement',
                attributes: {'kind': 'contingency-fuel'},
              ),
            );
          }
        },
      );
    }
  }

  static void _writeAlerts(XmlBuilder builder, List<GpxAlertWaypoint> alerts) {
    for (final alert in alerts) {
      builder.element(
        'wpt',
        attributes: _coordinates(alert.point),
        nest: () {
          _writePointDetails(builder, alert.point);
          builder.element('name', nest: alert.name);
          builder.element('desc', nest: alert.description);
          // A symbol most GPS tools draw as a warning. It is free text in
          // the standard, so a tool that has no such symbol shows its default.
          builder.element('sym', nest: 'Danger Area');
          builder.element(
            'extensions',
            nest: () => builder.element('tec:$gpxAlertMarkerElement'),
          );
        },
      );
    }
  }

  /// Selects the authoritative breadcrumb geometry for `<trk>`: prefers track
  /// paths when present so a route that already holds both a dense track and a
  /// sparse route does not double-trace itself.
  static List<List<GeoPoint>> _preferredTrackSegments(ImportedRoute route) {
    final trackPaths = route.paths
        .where(
          (path) => path.kind == RoutePathKind.track && path.points.isNotEmpty,
        )
        .map((path) => path.points)
        .toList(growable: false);
    if (trackPaths.isNotEmpty) return trackPaths;
    final routePaths = route.paths
        .where((path) => path.points.isNotEmpty)
        .map((path) => path.points)
        .toList(growable: false);
    if (routePaths.isNotEmpty) return routePaths;
    if (route.waypoints.isNotEmpty) {
      return [
        [for (final waypoint in route.waypoints) waypoint.point],
      ];
    }
    return const [];
  }

  static List<_ClubRoutePoint> _buildClubRoutePoints({
    required ImportedRoute route,
    required List<GeoPoint> trackPoints,
    required int maxRoutePoints,
  }) {
    final waypoints = route.waypoints;
    if (trackPoints.isEmpty) {
      if (waypoints.isEmpty) return const [];
      return _sampleWaypointsOnly(waypoints, maxRoutePoints);
    }
    if (trackPoints.length == 1) {
      final single = waypoints.isNotEmpty ? waypoints.first : null;
      return [
        _ClubRoutePoint(
          point: single?.point ?? trackPoints.first,
          trackIndex: 0,
          name: single?.name,
          description: single?.description,
        ),
      ];
    }

    const endpointMatchMeters = 150.0;
    RouteWaypoint? startWaypoint;
    RouteWaypoint? endWaypoint;
    final intermediateWaypoints = <RouteWaypoint>[];

    if (waypoints.isNotEmpty) {
      var startIndex = 0;
      var endIndex = waypoints.length - 1;
      if (_approxMeters(waypoints.first.point, trackPoints.first) <=
          endpointMatchMeters) {
        startWaypoint = waypoints.first;
        startIndex = 1;
      }
      if (endIndex >= startIndex &&
          _approxMeters(waypoints.last.point, trackPoints.last) <=
              endpointMatchMeters) {
        endWaypoint = waypoints.last;
        endIndex -= 1;
      }
      for (var i = startIndex; i <= endIndex; i += 1) {
        intermediateWaypoints.add(waypoints[i]);
      }
    }

    final startAnchor = _ClubRoutePoint(
      point: startWaypoint?.point ?? trackPoints.first,
      trackIndex: 0,
      name: startWaypoint?.name,
      description: startWaypoint?.description,
    );
    final endAnchor = _ClubRoutePoint(
      point: endWaypoint?.point ?? trackPoints.last,
      trackIndex: trackPoints.length - 1,
      name: endWaypoint?.name,
      description: endWaypoint?.description,
    );

    // Project intermediate stops monotonically along the track so circular
    // loops and figure-8s keep stops in true riding order.
    final projectedStops = <_ClubRoutePoint>[];
    var searchStart = 0;
    for (final waypoint in intermediateWaypoints) {
      var idx = _nearestTrackIndex(
        waypoint.point,
        trackPoints,
        startIndex: searchStart,
      );
      if (idx <= 0) idx = 1;
      if (idx >= trackPoints.length - 1) idx = trackPoints.length - 2;
      if (idx > searchStart) searchStart = idx;
      projectedStops.add(
        _ClubRoutePoint(
          point: waypoint.point,
          trackIndex: idx,
          name: waypoint.name,
          description: waypoint.description,
        ),
      );
    }

    // Never exceed maxRoutePoints (TomTom/Garmin hard limit).
    final maxIntermediate = maxRoutePoints - 2;
    final keptStops = projectedStops.length <= maxIntermediate
        ? projectedStops
        : _evenlySample(projectedStops, maxIntermediate);

    final anchors = <_ClubRoutePoint>[startAnchor, ...keptStops, endAnchor];
    final remainingBudget = maxRoutePoints - anchors.length;
    if (remainingBudget <= 0) {
      return anchors;
    }

    // Precompute cumulative arc length along the track so shaping points are
    // distributed proportionally by distance across each leg.
    final cumulativeMeters = List<double>.filled(trackPoints.length, 0);
    for (var i = 1; i < trackPoints.length; i += 1) {
      cumulativeMeters[i] =
          cumulativeMeters[i - 1] +
          _approxMeters(trackPoints[i - 1], trackPoints[i]);
    }

    final spanCount = anchors.length - 1;
    final spanLengths = List<double>.generate(spanCount, (span) {
      final from = anchors[span].trackIndex;
      final to = anchors[span + 1].trackIndex;
      if (to <= from + 1) return 0;
      final dist = cumulativeMeters[to] - cumulativeMeters[from];
      return dist > 0 ? dist : (to - from).toDouble();
    });
    final spanCapacities = List<int>.generate(spanCount, (span) {
      final from = anchors[span].trackIndex;
      final to = anchors[span + 1].trackIndex;
      return math.max(0, to - from - 1);
    });

    final allocations = _allocateShapingBudget(
      budget: remainingBudget,
      weights: spanLengths,
      capacities: spanCapacities,
    );

    final result = <_ClubRoutePoint>[];
    for (var span = 0; span < spanCount; span += 1) {
      result.add(anchors[span]);
      final count = allocations[span];
      if (count <= 0) continue;
      final fromIdx = anchors[span].trackIndex;
      final toIdx = anchors[span + 1].trackIndex;
      final pickedIndexes = _pickShapingIndexes(
        fromIndex: fromIdx,
        toIndex: toIdx,
        count: count,
        cumulativeMeters: cumulativeMeters,
        explicitShapingPoints: route.shapingPoints,
        trackPoints: trackPoints,
      );
      for (final index in pickedIndexes) {
        result.add(
          _ClubRoutePoint(point: trackPoints[index], trackIndex: index),
        );
      }
    }
    result.add(anchors.last);
    return result;
  }

  static List<_ClubRoutePoint> _sampleWaypointsOnly(
    List<RouteWaypoint> waypoints,
    int maxRoutePoints,
  ) {
    final all = [
      for (var i = 0; i < waypoints.length; i += 1)
        _ClubRoutePoint(
          point: waypoints[i].point,
          trackIndex: i,
          name: waypoints[i].name,
          description: waypoints[i].description,
        ),
    ];
    if (all.length <= maxRoutePoints) return all;
    return [
      all.first,
      ..._evenlySample(all.sublist(1, all.length - 1), maxRoutePoints - 2),
      all.last,
    ];
  }

  static List<T> _evenlySample<T>(List<T> items, int count) {
    if (count <= 0 || items.isEmpty) return const [];
    if (items.length <= count) return List<T>.of(items);
    final selected = <T>[];
    for (var i = 0; i < count; i += 1) {
      final idx = ((i + 0.5) * items.length / count).floor().clamp(
        0,
        items.length - 1,
      );
      selected.add(items[idx]);
    }
    return selected;
  }

  static List<int> _allocateShapingBudget({
    required int budget,
    required List<double> weights,
    required List<int> capacities,
  }) {
    final count = weights.length;
    final allocated = List<int>.filled(count, 0);
    var remaining = math.min(
      budget,
      capacities.fold<int>(0, (sum, cap) => sum + cap),
    );
    if (remaining <= 0) return allocated;

    final totalWeight = weights.fold<double>(0, (sum, w) => sum + w);
    final remainders = List<double>.filled(count, 0);
    for (var i = 0; i < count; i += 1) {
      if (capacities[i] == 0) continue;
      final exact = totalWeight > 0
          ? remaining * weights[i] / totalWeight
          : remaining / count;
      final whole = math.min(capacities[i], exact.floor());
      allocated[i] = whole;
      remainders[i] = exact - whole;
    }
    var used = allocated.fold<int>(0, (sum, value) => sum + value);
    while (used < remaining) {
      var bestIndex = -1;
      var bestScore = -1.0;
      for (var i = 0; i < count; i += 1) {
        if (allocated[i] >= capacities[i]) continue;
        final score = remainders[i] + (weights[i] > 0 ? 1e-9 * weights[i] : 0);
        if (score > bestScore) {
          bestScore = score;
          bestIndex = i;
        }
      }
      if (bestIndex < 0) break;
      allocated[bestIndex] += 1;
      remainders[bestIndex] = -1;
      used += 1;
    }
    return allocated;
  }

  static List<int> _pickShapingIndexes({
    required int fromIndex,
    required int toIndex,
    required int count,
    required List<double> cumulativeMeters,
    required List<RouteShapingPoint> explicitShapingPoints,
    required List<GeoPoint> trackPoints,
  }) {
    final available = toIndex - fromIndex - 1;
    if (count <= 0 || available <= 0) return const [];
    if (available <= count) {
      return [for (var i = fromIndex + 1; i < toIndex; i += 1) i];
    }

    final chosen = <int>{};
    // Honour explicit user-placed shaping points that fall inside this span.
    for (final shaping in explicitShapingPoints) {
      if (chosen.length >= count) break;
      final idx = _nearestTrackIndex(
        shaping.point,
        trackPoints,
        startIndex: fromIndex + 1,
        endIndex: toIndex - 1,
      );
      if (idx > fromIndex && idx < toIndex) {
        chosen.add(idx);
      }
    }

    final needed = count - chosen.length;
    if (needed > 0) {
      final startDist = cumulativeMeters[fromIndex];
      final spanDist = cumulativeMeters[toIndex] - startDist;
      for (var step = 1; step <= needed; step += 1) {
        final fraction = step / (needed + 1);
        int candidate;
        if (spanDist > 0) {
          final targetDist = startDist + spanDist * fraction;
          candidate = _indexForDistance(
            cumulativeMeters,
            targetDist,
            fromIndex + 1,
            toIndex - 1,
          );
        } else {
          candidate = (fromIndex + (toIndex - fromIndex) * fraction)
              .round()
              .clamp(fromIndex + 1, toIndex - 1);
        }
        // Avoid colliding with an already chosen index inside the span.
        if (!chosen.add(candidate)) {
          for (var delta = 1; delta < available; delta += 1) {
            if (candidate + delta < toIndex && chosen.add(candidate + delta)) {
              break;
            }
            if (candidate - delta > fromIndex &&
                chosen.add(candidate - delta)) {
              break;
            }
          }
        }
      }
    }
    final sorted = chosen.toList()..sort();
    return sorted;
  }

  static int _indexForDistance(
    List<double> cumulativeMeters,
    double target,
    int low,
    int high,
  ) {
    var lo = low;
    var hi = high;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (cumulativeMeters[mid] < target) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo > low &&
        (target - cumulativeMeters[lo - 1]).abs() <
            (cumulativeMeters[lo] - target).abs()) {
      return lo - 1;
    }
    return lo;
  }

  static int _nearestTrackIndex(
    GeoPoint point,
    List<GeoPoint> trackPoints, {
    int startIndex = 0,
    int? endIndex,
  }) {
    final last = (endIndex ?? trackPoints.length - 1).clamp(
      0,
      trackPoints.length - 1,
    );
    final first = startIndex.clamp(0, last);
    var bestIndex = first;
    var bestMeters = double.infinity;
    for (var i = first; i <= last; i += 1) {
      final d = _approxMeters(point, trackPoints[i]);
      if (d < bestMeters) {
        bestMeters = d;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  static double _approxMeters(GeoPoint a, GeoPoint b) {
    const metersPerDegreeLat = 111132.0;
    final avgLatRad = ((a.latitude + b.latitude) * 0.5) * math.pi / 180.0;
    final dx =
        (b.longitude - a.longitude) *
        metersPerDegreeLat *
        math.cos(avgLatRad).abs();
    final dy = (b.latitude - a.latitude) * metersPerDegreeLat;
    return math.sqrt(dx * dx + dy * dy);
  }

  static Map<String, String> _coordinates(GeoPoint point) => {
    'lat': point.latitude.toStringAsFixed(7),
    'lon': point.longitude.toStringAsFixed(7),
  };

  static void _writeReviewPoints(
    XmlBuilder builder,
    String element,
    List<MarkerReviewPoint> points,
  ) {
    for (final point in points) {
      builder.element(
        element,
        attributes: {
          'id': point.id,
          ..._coordinates(point.position),
          'label': ?point.label,
        },
      );
    }
  }

  static void _writePointDetails(XmlBuilder builder, GeoPoint point) {
    if (point.elevationMeters case final elevation?) {
      builder.element('ele', nest: elevation.toStringAsFixed(3));
    }
    if (point.recordedAt case final recordedAt?) {
      builder.element('time', nest: recordedAt.toUtc().toIso8601String());
    }
  }
}

class _ClubRoutePoint {
  const _ClubRoutePoint({
    required this.point,
    required this.trackIndex,
    this.name,
    this.description,
  });

  final GeoPoint point;
  final int trackIndex;
  final String? name;
  final String? description;
}
