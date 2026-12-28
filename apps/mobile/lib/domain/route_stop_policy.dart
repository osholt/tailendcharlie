import 'dart:math' as math;

import 'imported_route.dart';

/// Semantic category for a point placed along a planned route.
///
/// [shaping] points merely guide the road router and are silently auto-skipped
/// if bypassed — they must never force a rider into a U-turn. All other kinds
/// represent deliberate mandatory stops that stay active until reached or
/// explicitly dismissed by the rider.
enum RouteStopKind {
  shaping('Shaping point', Duration.zero),
  fuel('Fuel stop', Duration(minutes: 15)),
  cafe('Café', Duration(minutes: 45)),
  lunch('Lunch', Duration(minutes: 45)),
  viewpoint('Viewpoint', Duration(minutes: 15)),
  hotel('Hotel', Duration.zero),
  ferryCheckIn('Ferry check-in', Duration(minutes: 30)),
  waypoint('Waypoint', Duration(minutes: 10));

  const RouteStopKind(this.label, this.defaultDwell);

  final String label;
  final Duration defaultDwell;

  bool get isShaping => this == RouteStopKind.shaping;
  bool get isMandatory => !isShaping;
}

/// A stop or shaping control positioned along a planned route.
class PlannedRouteStop {
  PlannedRouteStop({
    required this.id,
    required this.name,
    required this.point,
    required this.kind,
    required this.distanceAlongRouteMeters,
    Duration? plannedDwell,
    DateTime? hardDeadlineUtc,
  }) : assert(distanceAlongRouteMeters >= 0),
       plannedDwell = plannedDwell ?? kind.defaultDwell,
       hardDeadlineUtc = hardDeadlineUtc?.toUtc();

  final String id;
  final String name;
  final GeoPoint point;
  final RouteStopKind kind;
  final double distanceAlongRouteMeters;
  final Duration plannedDwell;

  /// Optional hard check-in or arrival deadline in UTC (e.g. a ferry gate).
  final DateTime? hardDeadlineUtc;

  bool get isShaping => kind.isShaping;
  bool get isMandatory => kind.isMandatory;
  bool get hasHardDeadline => hardDeadlineUtc != null;

  PlannedRouteStop copyWith({
    String? id,
    String? name,
    GeoPoint? point,
    RouteStopKind? kind,
    double? distanceAlongRouteMeters,
    Duration? plannedDwell,
    DateTime? hardDeadlineUtc,
    bool clearHardDeadline = false,
  }) => PlannedRouteStop(
    id: id ?? this.id,
    name: name ?? this.name,
    point: point ?? this.point,
    kind: kind ?? this.kind,
    distanceAlongRouteMeters:
        distanceAlongRouteMeters ?? this.distanceAlongRouteMeters,
    plannedDwell: plannedDwell ?? this.plannedDwell,
    hardDeadlineUtc: clearHardDeadline
        ? null
        : hardDeadlineUtc ?? this.hardDeadlineUtc,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'point': point.toJson(),
    'kind': kind.name,
    'distanceAlongRouteMeters': distanceAlongRouteMeters,
    'plannedDwellSeconds': plannedDwell.inSeconds,
    if (hardDeadlineUtc != null)
      'hardDeadlineUtc': hardDeadlineUtc!.toUtc().toIso8601String(),
  };

  factory PlannedRouteStop.fromJson(Map<String, Object?> json) {
    final rawPoint = json['point'];
    if (rawPoint is! Map) {
      throw const FormatException('PlannedRouteStop point must be an object.');
    }
    final kindName = json['kind'];
    final kind = RouteStopKind.values
        .where((value) => value.name == kindName)
        .firstOrNull;
    if (kind == null) {
      throw FormatException('Unknown RouteStopKind: $kindName');
    }
    final distance = (json['distanceAlongRouteMeters'] as num?)?.toDouble();
    if (distance == null || !distance.isFinite || distance < 0) {
      throw const FormatException('Invalid distanceAlongRouteMeters.');
    }
    final dwellSeconds = (json['plannedDwellSeconds'] as num?)?.toInt();
    final rawDeadline = json['hardDeadlineUtc'];
    return PlannedRouteStop(
      id: (json['id'] as String?)?.trim() ?? '',
      name: (json['name'] as String?)?.trim() ?? kind.label,
      point: GeoPoint.fromJson(Map<String, Object?>.from(rawPoint)),
      kind: kind,
      distanceAlongRouteMeters: distance,
      plannedDwell: dwellSeconds == null
          ? kind.defaultDwell
          : Duration(seconds: math.max(0, dwellSeconds)),
      hardDeadlineUtc: rawDeadline is String
          ? DateTime.tryParse(rawDeadline)?.toUtc()
          : null,
    );
  }
}

/// Result of evaluating which upcoming stops can be safely auto-skipped.
class ShapingPointSkipEvaluation {
  const ShapingPointSkipEvaluation({
    required this.autoSkippedStops,
    required this.remainingStops,
    required this.bypassedMandatoryStops,
  });

  /// [RouteStopKind.shaping] points that were passed or bypassed and should be
  /// dropped silently without triggering a U-turn.
  final List<PlannedRouteStop> autoSkippedStops;

  /// Stops still active ahead (always includes every un-dismissed mandatory
  /// stop, even if the rider has ridden past its projection).
  final List<PlannedRouteStop> remainingStops;

  /// Mandatory stops that the rider appears to have ridden past without yet
  /// reaching or explicitly dismissing. Surfaced so the UI can offer a manual
  /// "Skip stop" confirmation instead of silently dropping them.
  final List<PlannedRouteStop> bypassedMandatoryStops;

  Set<String> get autoSkippedStopIds => {
    for (final stop in autoSkippedStops) stop.id,
  };

  PlannedRouteStop? get nextActiveStop =>
      remainingStops.isEmpty ? null : remainingStops.first;
}

/// Decides which shaping points to auto-skip during live navigation while
/// strictly protecting mandatory stops from ever being auto-skipped.
class ShapingPointSkipEvaluator {
  const ShapingPointSkipEvaluator({
    this.skipRadiusMeters = defaultSkipRadiusMeters,
    this.passedAlongRouteMarginMeters = defaultPassedAlongRouteMarginMeters,
  }) : assert(skipRadiusMeters >= 0),
       assert(passedAlongRouteMarginMeters >= 0);

  static const double defaultSkipRadiusMeters = 250.0;
  static const double defaultPassedAlongRouteMarginMeters = 300.0;

  final double skipRadiusMeters;
  final double passedAlongRouteMarginMeters;

  ShapingPointSkipEvaluation evaluate({
    required GeoPoint riderPosition,
    required double currentProgressAlongRouteMeters,
    required List<PlannedRouteStop> upcomingStops,
    Set<String> reachedOrDismissedStopIds = const {},
  }) {
    final ordered = [...upcomingStops]
      ..sort(
        (left, right) => left.distanceAlongRouteMeters.compareTo(
          right.distanceAlongRouteMeters,
        ),
      );
    final autoSkipped = <PlannedRouteStop>[];
    final remaining = <PlannedRouteStop>[];
    final bypassedMandatory = <PlannedRouteStop>[];

    for (final stop in ordered) {
      if (reachedOrDismissedStopIds.contains(stop.id)) continue;

      final distanceToStop = _haversineMeters(riderPosition, stop.point);
      final passedAlongRoute =
          currentProgressAlongRouteMeters >
          stop.distanceAlongRouteMeters + passedAlongRouteMarginMeters;

      if (stop.isShaping) {
        if (distanceToStop <= skipRadiusMeters || passedAlongRoute) {
          autoSkipped.add(stop);
        } else {
          remaining.add(stop);
        }
      } else {
        // Mandatory stops are NEVER auto-skipped until reached or dismissed.
        remaining.add(stop);
        if (passedAlongRoute) {
          bypassedMandatory.add(stop);
        }
      }
    }

    return ShapingPointSkipEvaluation(
      autoSkippedStops: List.unmodifiable(autoSkipped),
      remainingStops: List.unmodifiable(remaining),
      bypassedMandatoryStops: List.unmodifiable(bypassedMandatory),
    );
  }
}

double _haversineMeters(GeoPoint first, GeoPoint second) {
  const earthRadiusMeters = 6371008.8;
  const toRadians = math.pi / 180;
  final lat1 = first.latitude * toRadians;
  final lat2 = second.latitude * toRadians;
  final dLat = lat2 - lat1;
  final dLon = (((second.longitude - first.longitude + 540) % 360) - 180) *
      toRadians;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
