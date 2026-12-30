import 'dart:math' as math;

import '../domain/imported_route.dart';
import 'biker_place_catalogue.dart';
import 'circular_ride_planner.dart';

/// One-tap Free Roam loop presets for spontaneous riding.
enum SpontaneousLoopPreset {
  quickTwisty1h(
    label: 'Quick Twisty (1h)',
    subtitle: 'Approx. 55 km of twisty back roads',
    targetDuration: Duration(hours: 1),
    defaultDistanceMeters: 55_000,
  ),
  halfDay2h(
    label: 'Half-Day Loop (2h)',
    subtitle: 'Approx. 115 km twisty loop',
    targetDuration: Duration(hours: 2),
    defaultDistanceMeters: 115_000,
  ),
  viaBikerCafe(
    label: 'Via Biker Café',
    subtitle: 'Loop via nearest biker café 20–70 km away',
    targetDuration: Duration(minutes: 90),
    defaultDistanceMeters: 90_000,
  ),
  exploreUnridden(
    label: 'Explore Unridden',
    subtitle: 'Heads toward the least-ridden compass bearing',
    targetDuration: Duration(minutes: 90),
    defaultDistanceMeters: 80_000,
  );

  const SpontaneousLoopPreset({
    required this.label,
    required this.subtitle,
    required this.targetDuration,
    required this.defaultDistanceMeters,
  });

  final String label;
  final String subtitle;
  final Duration targetDuration;
  final double defaultDistanceMeters;

  RoutePreferences get defaultPreferences =>
      const RoutePreferences(style: RouteStyle.twisty, avoidMotorways: true);
}

/// Output of resolving a [SpontaneousLoopPreset] into a concrete
/// [CircularRideRequest] ready for [CircularRidePlanner.generate].
class SpontaneousLoopPlanSpec {
  const SpontaneousLoopPlanSpec({
    required this.preset,
    required this.request,
    required this.chosenDirection,
    required this.summary,
    this.selectedCafe,
    this.selectedCafeDistanceMeters,
    this.directionOverlapScores = const {},
  });

  final SpontaneousLoopPreset preset;
  final CircularRideRequest request;
  final CircularRideDirection chosenDirection;
  final String summary;

  /// Chosen midpoint café when [preset] is [SpontaneousLoopPreset.viaBikerCafe]
  /// and a qualifying [BikerPlace] was found within 20–70 km.
  final BikerPlace? selectedCafe;
  final double? selectedCafeDistanceMeters;

  /// Normalized already-ridden overlap score (`0.0` = completely fresh,
  /// `1.0` = completely covered) for each of the 8 compass headings when
  /// [preset] is [SpontaneousLoopPreset.exploreUnridden].
  final Map<CircularRideDirection, double> directionOverlapScores;
}

/// Builds ready-to-route [CircularRideRequest] specifications for every
/// [SpontaneousLoopPreset].
class SpontaneousLoopPresetBuilder {
  const SpontaneousLoopPresetBuilder({
    this.minCafeDistanceMeters = defaultMinCafeDistanceMeters,
    this.maxCafeDistanceMeters = defaultMaxCafeDistanceMeters,
    this.minimumCafeRating = defaultMinimumCafeRating,
    this.coarseCellSizeMeters = defaultCoarseCellSizeMeters,
  });

  static const double defaultMinCafeDistanceMeters = 20_000.0;
  static const double defaultMaxCafeDistanceMeters = 70_000.0;
  static const double defaultMinimumCafeRating = 4.0;
  static const double defaultCoarseCellSizeMeters = 200.0;

  static const double _metersPerDegreeLatitude = 111_320.0;
  static const double _startExclusionMeters = 2_000.0;

  final double minCafeDistanceMeters;
  final double maxCafeDistanceMeters;
  final double minimumCafeRating;
  final double coarseCellSizeMeters;

  /// Encodes [point] into a coarse `~200 m` grid cell key (`"<latCell>:<lonCell>"`).
  static String coarseCellKey(
    GeoPoint point, {
    double cellSizeMeters = defaultCoarseCellSizeMeters,
  }) {
    final (latIdx, lonIdx) = _coarseCellCoords(
      point,
      cellSizeMeters: cellSizeMeters,
    );
    return '$latIdx:$lonIdx';
  }

  /// Converts a collection of previously ridden [GeoPoint]s into a set of
  /// coarse `~200 m` personal heatmap cell keys.
  static Set<String> cellKeysFromPoints(
    Iterable<GeoPoint> points, {
    double cellSizeMeters = defaultCoarseCellSizeMeters,
  }) => {
    for (final point in points)
      coarseCellKey(point, cellSizeMeters: cellSizeMeters),
  };

  /// Resolves [preset] from [start] into a concrete [SpontaneousLoopPlanSpec].
  SpontaneousLoopPlanSpec build({
    required SpontaneousLoopPreset preset,
    required GeoPoint start,
    CircularRideDirection preferredDirection = CircularRideDirection.north,
    RoutePreferences? preferences,
    BikerPlaceCatalogue? bikerPlaceCatalogue,
    Map<String, double> bikerPlaceRatings = const {},
    Set<String> riddenCellKeys = const {},
    Iterable<GeoPoint> riddenPoints = const [],
    double? customDistanceMeters,
    int variant = 0,
  }) {
    final effectivePreferences = preferences ?? preset.defaultPreferences;
    switch (preset) {
      case SpontaneousLoopPreset.quickTwisty1h:
        final distance = customDistanceMeters ?? preset.defaultDistanceMeters;
        return SpontaneousLoopPlanSpec(
          preset: preset,
          chosenDirection: preferredDirection,
          request: CircularRideRequest(
            start: start,
            distanceMeters: distance,
            direction: preferredDirection,
            preferences: effectivePreferences,
            variant: variant,
          ),
          summary:
              '60 min twisty loop heading ${preferredDirection.label} '
              '(~${(distance / 1000).round()} km)',
        );

      case SpontaneousLoopPreset.halfDay2h:
        final distance = customDistanceMeters ?? preset.defaultDistanceMeters;
        return SpontaneousLoopPlanSpec(
          preset: preset,
          chosenDirection: preferredDirection,
          request: CircularRideRequest(
            start: start,
            distanceMeters: distance,
            direction: preferredDirection,
            preferences: effectivePreferences,
            variant: variant,
          ),
          summary:
              '2 hour twisty loop heading ${preferredDirection.label} '
              '(~${(distance / 1000).round()} km)',
        );

      case SpontaneousLoopPreset.viaBikerCafe:
        return _buildViaBikerCafe(
          start: start,
          preferredDirection: preferredDirection,
          preferences: effectivePreferences,
          catalogue: bikerPlaceCatalogue ?? BikerPlaceCatalogue.empty,
          ratingsByPlaceId: bikerPlaceRatings,
          customDistanceMeters: customDistanceMeters,
          variant: variant,
        );

      case SpontaneousLoopPreset.exploreUnridden:
        return _buildExploreUnridden(
          start: start,
          preferredDirection: preferredDirection,
          preferences: effectivePreferences,
          riddenCellKeys: {
            ...riddenCellKeys,
            ...cellKeysFromPoints(
              riddenPoints,
              cellSizeMeters: coarseCellSizeMeters,
            ),
          },
          distanceMeters: customDistanceMeters ?? preset.defaultDistanceMeters,
          variant: variant,
        );
    }
  }

  /// Selects the nearest well-rated [BikerPlace] between [minCafeDistanceMeters]
  /// and [maxCafeDistanceMeters] from [start].
  ({BikerPlace place, double distanceMeters})? selectCafeMidpoint({
    required GeoPoint start,
    required BikerPlaceCatalogue catalogue,
    Map<String, double> ratingsByPlaceId = const {},
  }) {
    final candidates =
        <({BikerPlace place, double distanceMeters, double rating})>[];

    for (final place in catalogue.places) {
      if (!place.isCafe) continue;
      final distance = _haversineMeters(start, place.point);
      if (distance < minCafeDistanceMeters ||
          distance > maxCafeDistanceMeters) {
        continue;
      }
      final rating = ratingsByPlaceId[place.id];
      if (rating != null && rating < minimumCafeRating) {
        continue;
      }
      candidates.add((
        place: place,
        distanceMeters: distance,
        rating: rating ?? 5.0,
      ));
    }

    if (candidates.isEmpty) return null;

    candidates.sort((left, right) {
      final byDistance = left.distanceMeters.compareTo(right.distanceMeters);
      if (byDistance != 0) return byDistance;
      final byRating = right.rating.compareTo(left.rating);
      if (byRating != 0) return byRating;
      return left.place.name.toLowerCase().compareTo(
        right.place.name.toLowerCase(),
      );
    });
    final chosen = candidates.first;
    return (place: chosen.place, distanceMeters: chosen.distanceMeters);
  }

  /// Scores all 8 compass headings against [riddenCellKeys] and returns a map
  /// from [CircularRideDirection] to its overlap score (lower means fresher,
  /// less-ridden roads).
  Map<CircularRideDirection, double> scoreDirectionsForUnridden({
    required GeoPoint start,
    required double distanceMeters,
    required Set<String> riddenCellKeys,
    required RoutePreferences preferences,
    int variant = 0,
  }) {
    final scores = <CircularRideDirection, double>{};
    for (final direction in CircularRideDirection.values) {
      if (riddenCellKeys.isEmpty) {
        scores[direction] = 0.0;
        continue;
      }
      final probeRequest = CircularRideRequest(
        start: start,
        distanceMeters: distanceMeters,
        direction: direction,
        preferences: preferences,
        variant: variant,
      );
      final controls = circularRideShapingPoints(probeRequest);
      final corridorPoints = _sampleLoopCorridor(start, controls);
      scores[direction] = _overlapScore(
        corridorPoints,
        start: start,
        riddenCellKeys: riddenCellKeys,
      );
    }
    return Map.unmodifiable(scores);
  }

  SpontaneousLoopPlanSpec _buildViaBikerCafe({
    required GeoPoint start,
    required CircularRideDirection preferredDirection,
    required RoutePreferences preferences,
    required BikerPlaceCatalogue catalogue,
    required Map<String, double> ratingsByPlaceId,
    required double? customDistanceMeters,
    required int variant,
  }) {
    final selected = selectCafeMidpoint(
      start: start,
      catalogue: catalogue,
      ratingsByPlaceId: ratingsByPlaceId,
    );
    if (selected == null) {
      final fallbackDistance =
          customDistanceMeters ??
          SpontaneousLoopPreset.viaBikerCafe.defaultDistanceMeters;
      return SpontaneousLoopPlanSpec(
        preset: SpontaneousLoopPreset.viaBikerCafe,
        chosenDirection: preferredDirection,
        request: CircularRideRequest(
          start: start,
          distanceMeters: fallbackDistance,
          direction: preferredDirection,
          preferences: preferences,
          variant: variant,
        ),
        summary:
            'No biker café found 20–70 km away; using '
            '${preferredDirection.label} twisty loop',
      );
    }

    final bearing = _bearingDegrees(start, selected.place.point);
    final direction = nearestCompassDirection(bearing);
    final loopDistance =
        customDistanceMeters ??
        (selected.distanceMeters * 2.4).clamp(50_000.0, 180_000.0).toDouble();
    final cafeStop = CircularRideStop(
      fraction: 0.5,
      waypoint: RouteWaypoint(
        point: selected.place.point,
        name: selected.place.name,
        description: selected.place.address.isEmpty
            ? null
            : selected.place.address,
      ),
      kinds: const {CircularRideStopKind.comfort, CircularRideStopKind.meal},
    );

    return SpontaneousLoopPlanSpec(
      preset: SpontaneousLoopPreset.viaBikerCafe,
      chosenDirection: direction,
      selectedCafe: selected.place,
      selectedCafeDistanceMeters: selected.distanceMeters,
      request: CircularRideRequest(
        start: start,
        distanceMeters: loopDistance,
        direction: direction,
        preferences: preferences,
        variant: variant,
        plannedStops: [cafeStop],
      ),
      summary:
          'Loop via ${selected.place.name} '
          '(${(selected.distanceMeters / 1000).toStringAsFixed(1)} km away)',
    );
  }

  SpontaneousLoopPlanSpec _buildExploreUnridden({
    required GeoPoint start,
    required CircularRideDirection preferredDirection,
    required RoutePreferences preferences,
    required Set<String> riddenCellKeys,
    required double distanceMeters,
    required int variant,
  }) {
    final scores = scoreDirectionsForUnridden(
      start: start,
      distanceMeters: distanceMeters,
      riddenCellKeys: riddenCellKeys,
      preferences: preferences,
      variant: variant,
    );

    var bestDirection = preferredDirection;
    var bestScore = scores[preferredDirection] ?? double.infinity;
    for (final direction in CircularRideDirection.values) {
      final score = scores[direction] ?? double.infinity;
      if (score + 1e-9 < bestScore) {
        bestScore = score;
        bestDirection = direction;
      }
    }

    final percentOverlap = (bestScore * 100).round();
    return SpontaneousLoopPlanSpec(
      preset: SpontaneousLoopPreset.exploreUnridden,
      chosenDirection: bestDirection,
      directionOverlapScores: scores,
      request: CircularRideRequest(
        start: start,
        distanceMeters: distanceMeters,
        direction: bestDirection,
        preferences: preferences,
        variant: variant,
      ),
      summary:
          'Heading ${bestDirection.label} — lowest ridden overlap '
          '($percentOverlap%)',
    );
  }

  /// Maps any bearing in degrees `[0, 360)` to the nearest 8-point
  /// [CircularRideDirection].
  static CircularRideDirection nearestCompassDirection(double bearingDegrees) {
    final normalized = ((bearingDegrees % 360) + 360) % 360;
    final bucket = ((normalized + 22.5) ~/ 45) % 8;
    return CircularRideDirection.values[bucket];
  }

  List<GeoPoint> _sampleLoopCorridor(GeoPoint start, List<GeoPoint> controls) {
    final vertices = <GeoPoint>[start, ...controls, start];
    final samples = <GeoPoint>[];
    final stepMeters = coarseCellSizeMeters;

    for (var i = 0; i < vertices.length - 1; i += 1) {
      final a = vertices[i];
      final b = vertices[i + 1];
      final legLength = _haversineMeters(a, b);
      final steps = math.max(1, (legLength / stepMeters).ceil());
      for (var step = 0; step <= steps; step += 1) {
        final t = step / steps;
        samples.add(
          GeoPoint(
            latitude: a.latitude + (b.latitude - a.latitude) * t,
            longitude: a.longitude + (b.longitude - a.longitude) * t,
          ),
        );
      }
    }
    return samples;
  }

  double _overlapScore(
    List<GeoPoint> corridorPoints, {
    required GeoPoint start,
    required Set<String> riddenCellKeys,
  }) {
    final visitedCells = <(int, int)>{};
    var weightedHits = 0.0;

    for (final point in corridorPoints) {
      if (_haversineMeters(start, point) < _startExclusionMeters) continue;
      final coords = _coarseCellCoords(
        point,
        cellSizeMeters: coarseCellSizeMeters,
      );
      if (!visitedCells.add(coords)) continue;

      final exactKey = '${coords.$1}:${coords.$2}';
      if (riddenCellKeys.contains(exactKey)) {
        weightedHits += 1.0;
        continue;
      }

      // Check immediate 8 neighbouring ~200 m cells so a road running just
      // beside the idealised loop polygon still contributes overlap.
      var adjacentHit = false;
      for (var dLat = -1; dLat <= 1 && !adjacentHit; dLat += 1) {
        for (var dLon = -1; dLon <= 1 && !adjacentHit; dLon += 1) {
          if (dLat == 0 && dLon == 0) continue;
          if (riddenCellKeys.contains(
            '${coords.$1 + dLat}:${coords.$2 + dLon}',
          )) {
            adjacentHit = true;
          }
        }
      }
      if (adjacentHit) {
        weightedHits += 0.35;
      }
    }

    if (visitedCells.isEmpty) return 0.0;
    return (weightedHits / visitedCells.length).clamp(0.0, 1.0);
  }

  static (int, int) _coarseCellCoords(
    GeoPoint point, {
    required double cellSizeMeters,
  }) {
    final latStep = cellSizeMeters / _metersPerDegreeLatitude;
    final latIdx = (point.latitude / latStep).floor();
    final bandCenterLatRad = ((latIdx + 0.5) * latStep) * math.pi / 180;
    final cosLat = math.max(0.1, math.cos(bandCenterLatRad).abs());
    final lonStep = latStep / cosLat;
    final lonIdx = (point.longitude / lonStep).floor();
    return (latIdx, lonIdx);
  }
}

double _haversineMeters(GeoPoint first, GeoPoint second) {
  const earthRadiusMeters = 6371008.8;
  const toRadians = math.pi / 180;
  final lat1 = first.latitude * toRadians;
  final lat2 = second.latitude * toRadians;
  final dLat = lat2 - lat1;
  final dLon =
      (((second.longitude - first.longitude + 540) % 360) - 180) * toRadians;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _bearingDegrees(GeoPoint from, GeoPoint to) {
  const toRadians = math.pi / 180;
  final lat1 = from.latitude * toRadians;
  final lat2 = to.latitude * toRadians;
  final dLon =
      (((to.longitude - from.longitude + 540) % 360) - 180) * toRadians;
  final y = math.sin(dLon) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}
