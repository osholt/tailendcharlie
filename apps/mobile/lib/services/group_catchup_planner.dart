/// Catch-up targets for a rider who has fallen behind or left the route.
///
/// Straight-line distance is honest about what this planner knows: it does
/// not invent a road route. Wave 2 can hand the chosen [GeoPoint] to the
/// existing routing stack.
library;

import 'package:flutter/foundation.dart';

import '../domain/distance_unit.dart';
import '../domain/geo_point.dart';
import 'geo_calculations.dart';
import 'measurement_formatter.dart';

/// Where a separated rider should aim.
enum GroupCatchupOption {
  /// Ride toward the leader's live position.
  catchLeaderLive,

  /// Meet the group at the next planned café or stop.
  meetAtNextStop,

  /// Get back onto the planned route and continue with the group.
  rejoinPlannedRoute,
}

/// A remaining planned stop the group may wait at.
@immutable
class PlannedCatchupStop {
  const PlannedCatchupStop({
    required this.name,
    required this.point,
    required this.distanceAlongRouteMeters,
  });

  final String name;
  final GeoPoint point;
  final double distanceAlongRouteMeters;
}

/// One catch-up recommendation, with the alternatives that were considered.
@immutable
class GroupCatchupProposal {
  const GroupCatchupProposal({
    required this.option,
    required this.target,
    required this.targetName,
    required this.straightLineMeters,
    required this.explanation,
    this.alternatives = const [],
  });

  final GroupCatchupOption option;
  final GeoPoint target;
  final String targetName;
  final double straightLineMeters;
  final String explanation;
  final List<GroupCatchupOption> alternatives;
}

/// Picks the smartest catch-up target from live positions and remaining stops.
abstract final class GroupCatchupPlanner {
  /// A rider more than this far behind the leader is treated as separated.
  static const behindThresholdMeters = 2000.0;

  /// Off-route beyond this is treated as separated, matching a missed-road
  /// rather than a missed-lane.
  static const offRouteThresholdMeters = 500.0;

  /// A leader fix older than this is not used as a live intercept.
  static const staleLeaderFix = Duration(seconds: 90);

  static GroupCatchupProposal propose({
    required GeoPoint riderPosition,
    GeoPoint? leaderPosition,
    Duration? leaderFixAge,
    required List<PlannedCatchupStop> remainingStops,
    required double riderProgressMeters,
    double? leaderProgressMeters,
    double distanceFromRouteMeters = 0,
    GeoPoint? rejoinPoint,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
  }) {
    final formatter = MeasurementFormatter(distanceUnit);
    final leaderFresh =
        leaderPosition != null &&
        (leaderFixAge == null || leaderFixAge <= staleLeaderFix);
    final behindMeters = leaderProgressMeters == null
        ? 0.0
        : leaderProgressMeters - riderProgressMeters;
    final isBehind = behindMeters > behindThresholdMeters;
    final isOffRoute = distanceFromRouteMeters > offRouteThresholdMeters;
    final nextStop = _nextStopAhead(remainingStops, riderProgressMeters);

    if (!isBehind && !isOffRoute) {
      final target = rejoinPoint ?? riderPosition;
      return GroupCatchupProposal(
        option: GroupCatchupOption.rejoinPlannedRoute,
        target: target,
        targetName: 'Planned route',
        straightLineMeters: GeoCalculations.distanceMeters(
          riderPosition,
          target,
        ),
        explanation: 'You are with the group on the planned route.',
      );
    }

    final options = <GroupCatchupOption>[
      if (nextStop != null) GroupCatchupOption.meetAtNextStop,
      if (leaderFresh) GroupCatchupOption.catchLeaderLive,
      GroupCatchupOption.rejoinPlannedRoute,
    ];

    if (nextStop != null && (isBehind || isOffRoute)) {
      final meters = GeoCalculations.distanceMeters(
        riderPosition,
        nextStop.point,
      );
      return GroupCatchupProposal(
        option: GroupCatchupOption.meetAtNextStop,
        target: nextStop.point,
        targetName: nextStop.name,
        straightLineMeters: meters,
        explanation:
            'Meet the group at ${nextStop.name}, '
            '${formatter.distance(meters)} away in a straight line.',
        alternatives: [
          for (final option in options)
            if (option != GroupCatchupOption.meetAtNextStop) option,
        ],
      );
    }

    if (leaderFresh && isBehind) {
      final meters = GeoCalculations.distanceMeters(
        riderPosition,
        leaderPosition,
      );
      return GroupCatchupProposal(
        option: GroupCatchupOption.catchLeaderLive,
        target: leaderPosition,
        targetName: 'Leader',
        straightLineMeters: meters,
        explanation:
            'Ride toward the leader, '
            '${formatter.distance(meters)} away in a straight line.',
        alternatives: [
          for (final option in options)
            if (option != GroupCatchupOption.catchLeaderLive) option,
        ],
      );
    }

    final target = rejoinPoint ?? riderPosition;
    final meters = GeoCalculations.distanceMeters(riderPosition, target);
    final staleNote = leaderPosition != null && !leaderFresh
        ? ' The leader\'s last position is too old to chase.'
        : '';
    return GroupCatchupProposal(
      option: GroupCatchupOption.rejoinPlannedRoute,
      target: target,
      targetName: 'Planned route',
      straightLineMeters: meters,
      explanation:
          'Rejoin the planned route, '
          '${formatter.distance(meters)} away in a straight line.$staleNote',
      alternatives: [
        for (final option in options)
          if (option != GroupCatchupOption.rejoinPlannedRoute) option,
      ],
    );
  }

  static PlannedCatchupStop? _nextStopAhead(
    List<PlannedCatchupStop> remainingStops,
    double riderProgressMeters,
  ) {
    PlannedCatchupStop? next;
    for (final stop in remainingStops) {
      if (stop.distanceAlongRouteMeters + 50 < riderProgressMeters) continue;
      if (next == null ||
          stop.distanceAlongRouteMeters < next.distanceAlongRouteMeters) {
        next = stop;
      }
    }
    return next;
  }
}
