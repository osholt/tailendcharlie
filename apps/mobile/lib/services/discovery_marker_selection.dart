import 'dart:math' as math;

import '../domain/imported_route.dart';

/// Below continental scale even spaced icons obscure more than they explain.
const discoveryMinimumZoom = 6.0;

/// How far apart fuel and charger pins must stay once their labels are on.
///
/// A bare pin fits in the 56 px the other markers use; a price or availability
/// label beside it does not, and neighbouring labels ran into each other.
const minFuelLabelSpacingPx = 92.0;

/// How much a marker tells the rider, best first. When two markers want the
/// same space, the more useful one gets it.
enum DiscoveryMarkerUsefulness {
  /// Something a rider can act on: a reviewed road, a biker café, a station
  /// with a price, a charger known to be available.
  useful,

  /// Nothing claimed either way, such as a station with no live price.
  standard,

  /// A discovery road nobody has reviewed. Hidden unless the rider opts in.
  pending,
}

class DiscoveryMarkerCandidate<T> {
  const DiscoveryMarkerCandidate({
    required this.id,
    required this.point,
    required this.value,
    this.group = '',
    this.usefulness = DiscoveryMarkerUsefulness.standard,
  });
  final String id;
  final GeoPoint point;
  final T value;
  final String group;
  final DiscoveryMarkerUsefulness usefulness;
}

/// Keep useful discoveries at regional zooms, with one shared space budget for
/// cafés and roads. Positions use logical map pixels, independent of device DPI.
///
/// Space goes to the most useful markers first (see
/// [DiscoveryMarkerUsefulness]), shared between groups within each level. IDs
/// only break ties, which keeps markers from changing simply because catalogue
/// order changes. The result is in that order, most useful first.
///
/// Pass `hidePendingByDefault: false` when the rider has opted in to roads that
/// have not been reviewed.
List<T> selectDiscoveryMarkers<T>(
  Iterable<DiscoveryMarkerCandidate<T>> candidates, {
  required double zoom,
  List<GeoPoint> viewport = const [],
  double minimumZoom = discoveryMinimumZoom,
  double separationPixels = 56,
  int maximumMarkers = 64,
  double tileSize = 256,
  bool hidePendingByDefault = true,
}) {
  if (!zoom.isFinite || zoom < minimumZoom || maximumMarkers <= 0) {
    return [];
  }
  final worldSize = tileSize * math.pow(2, zoom);
  math.Point<double> project(GeoPoint point) {
    final sin = math.sin(
      point.latitude.clamp(-85.051129, 85.051129) * math.pi / 180,
    );
    return math.Point(
      (point.longitude + 180) / 360 * worldSize,
      (.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * worldSize,
    );
  }

  final bounds = viewport.map(project).toList();
  final west = bounds.isEmpty
      ? double.negativeInfinity
      : bounds.map((p) => p.x).reduce(math.min);
  final east = bounds.isEmpty
      ? double.infinity
      : bounds.map((p) => p.x).reduce(math.max);
  final north = bounds.isEmpty
      ? double.negativeInfinity
      : bounds.map((p) => p.y).reduce(math.min);
  final south = bounds.isEmpty
      ? double.infinity
      : bounds.map((p) => p.y).reduce(math.max);
  final tiers = {
    for (final usefulness in DiscoveryMarkerUsefulness.values)
      usefulness: <String, List<DiscoveryMarkerCandidate<T>>>{},
  };
  for (final candidate in candidates) {
    if (hidePendingByDefault &&
        candidate.usefulness == DiscoveryMarkerUsefulness.pending) {
      continue;
    }
    final point = project(candidate.point);
    if (point.x < west ||
        point.x > east ||
        point.y < north ||
        point.y > south) {
      continue;
    }
    tiers[candidate.usefulness]!
        .putIfAbsent(candidate.group, () => [])
        .add(candidate);
  }
  final sorted = [
    for (final groups in tiers.values) ..._alternateGroups(groups),
  ];
  final selected = <T>[];
  final positions = <math.Point<double>>[];
  for (final candidate in sorted) {
    final point = project(candidate.point);
    if (!point.x.isFinite ||
        !point.y.isFinite ||
        point.x < west ||
        point.x > east ||
        point.y < north ||
        point.y > south) {
      continue;
    }
    if (positions.any((old) => old.distanceTo(point) < separationPixels)) {
      continue;
    }
    selected.add(candidate.value);
    positions.add(point);
    if (selected.length >= maximumMarkers) break;
  }
  return selected;
}

/// One candidate from each group in turn, so many cafés cannot use every slot
/// before the first riding road is considered.
Iterable<DiscoveryMarkerCandidate<T>> _alternateGroups<T>(
  Map<String, List<DiscoveryMarkerCandidate<T>>> groups,
) sync* {
  for (final group in groups.values) {
    group.sort((a, b) => a.id.compareTo(b.id));
  }
  final keys = groups.keys.toList()..sort();
  for (
    var index = 0;
    groups.values.any((group) => index < group.length);
    index++
  ) {
    for (final key in keys) {
      if (index < groups[key]!.length) yield groups[key]![index];
    }
  }
}

/// Thins fuel stations and chargers **after** prices and live charger readings
/// have been attached.
///
/// Attaching can add chargers the catalogue never had, and it is what decides
/// which pins carry a label, so thinning only the catalogue beforehand left
/// labels overlapping. Same rules as [selectDiscoveryMarkers], spaced for the
/// labels.
List<T> thinLabelledFuelMarkers<T>(
  Iterable<DiscoveryMarkerCandidate<T>> candidates, {
  required double zoom,
  List<GeoPoint> viewport = const [],
  double tileSize = 256,
  int maximumMarkers = 40,
}) => selectDiscoveryMarkers(
  candidates,
  zoom: zoom,
  viewport: viewport,
  separationPixels: minFuelLabelSpacingPx,
  maximumMarkers: maximumMarkers,
  tileSize: tileSize,
);
