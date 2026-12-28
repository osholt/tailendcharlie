import 'dart:math' as math;

import '../domain/route_stop_policy.dart';

/// Deadline buffer assessment for a hard-deadline stop such as a ferry
/// check-in gate.
class FerryDeadlineStatus {
  const FerryDeadlineStatus({
    required this.stopId,
    required this.stopName,
    required this.deadlineUtc,
    required this.estimatedArrivalUtc,
    required this.marginDuration,
    required this.isAtRisk,
    required this.isLate,
  });

  final String stopId;
  final String stopName;
  final DateTime deadlineUtc;
  final DateTime estimatedArrivalUtc;

  /// Positive when arriving before [deadlineUtc]; negative when late.
  final Duration marginDuration;

  /// True when arriving before [deadlineUtc] but with less than the configured
  /// safety buffer (default 15 minutes).
  final bool isAtRisk;

  /// True when [estimatedArrivalUtc] is after [deadlineUtc].
  final bool isLate;

  bool get isOnTime => !isAtRisk && !isLate;

  /// Crisp rider-facing status badge, e.g. `"+22 min before check-in"` or
  /// `"8 min late for check-in"`.
  String get badgeText {
    if (isLate) {
      final lateMinutes = ((-marginDuration.inSeconds) / 60).ceil();
      return '${_formatMinutes(lateMinutes)} late for check-in';
    }
    final earlyMinutes = marginDuration.inMinutes;
    return '+${_formatMinutes(earlyMinutes)} before check-in';
  }

  static String _formatMinutes(int totalMinutes) {
    final safe = math.max(0, totalMinutes);
    if (safe < 60) return '$safe min';
    final hours = safe ~/ 60;
    final minutes = safe % 60;
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }
}

/// Arrival and departure forecast for a single upcoming [PlannedRouteStop].
class StopEtaEstimate {
  const StopEtaEstimate({
    required this.stop,
    required this.remainingDistanceMeters,
    required this.ridingDurationToStop,
    required this.cumulativeDwellBeforeStop,
    required this.estimatedArrivalUtc,
    required this.estimatedDepartureUtc,
    this.deadlineStatus,
  });

  final PlannedRouteStop stop;
  final double remainingDistanceMeters;
  final Duration ridingDurationToStop;
  final Duration cumulativeDwellBeforeStop;
  final DateTime estimatedArrivalUtc;
  final DateTime estimatedDepartureUtc;
  final FerryDeadlineStatus? deadlineStatus;
}

/// Complete stop-by-stop and final-destination ETA breakdown accounting for
/// planned dwell times and hard deadlines.
class TripEtaSummary {
  const TripEtaSummary({
    required this.calculatedAtUtc,
    required this.remainingDistanceMeters,
    required this.remainingRidingDuration,
    required this.remainingDwellDuration,
    required this.destinationArrivalUtc,
    required this.stopEstimates,
    required this.deadlineStatuses,
  });

  final DateTime calculatedAtUtc;
  final double remainingDistanceMeters;
  final Duration remainingRidingDuration;
  final Duration remainingDwellDuration;
  final DateTime destinationArrivalUtc;
  final List<StopEtaEstimate> stopEstimates;
  final List<FerryDeadlineStatus> deadlineStatuses;

  Duration get totalRemainingDuration =>
      remainingRidingDuration + remainingDwellDuration;

  bool get hasLateDeadline =>
      deadlineStatuses.any((status) => status.isLate);

  bool get hasAtRiskDeadline =>
      deadlineStatuses.any((status) => status.isAtRisk);

  /// The tightest hard deadline on the remaining trip, or null if none exist.
  FerryDeadlineStatus? get mostUrgentDeadline {
    if (deadlineStatuses.isEmpty) return null;
    return deadlineStatuses.reduce(
      (best, candidate) =>
          candidate.marginDuration < best.marginDuration ? candidate : best,
    );
  }
}

/// Computes realistic per-stop ETAs, final destination ETA with cumulative
/// dwell times, and ferry check-in deadline margins.
class TripEtaCalculator {
  const TripEtaCalculator({
    this.atRiskBuffer = defaultAtRiskBuffer,
    this.fallbackAverageSpeedMetersPerSecond =
        defaultFallbackAverageSpeedMetersPerSecond,
  }) : assert(fallbackAverageSpeedMetersPerSecond > 0);

  static const Duration defaultAtRiskBuffer = Duration(minutes: 15);

  /// 60 km/h mixed touring speed used only when neither a planned routing
  /// duration nor an explicit average speed is provided.
  static const double defaultFallbackAverageSpeedMetersPerSecond = 60 / 3.6;

  final Duration atRiskBuffer;
  final double fallbackAverageSpeedMetersPerSecond;

  TripEtaSummary calculate({
    required DateTime nowUtc,
    required double totalRouteDistanceMeters,
    required double currentProgressAlongRouteMeters,
    required List<PlannedRouteStop> stops,
    Duration? totalPlannedRidingDuration,
    double? averageSpeedMetersPerSecond,
    double durationFactor = 1.0,
    Set<String> completedOrSkippedStopIds = const {},
    Duration currentStopRemainingDwell = Duration.zero,
    bool includeShapingPoints = false,
  }) {
    final now = nowUtc.toUtc();
    final safeTotalDistance = math.max(0.0, totalRouteDistanceMeters);
    final safeProgress = currentProgressAlongRouteMeters.clamp(
      0.0,
      safeTotalDistance,
    );
    final safeFactor =
        durationFactor.isFinite && durationFactor > 0 ? durationFactor : 1.0;
    final effectiveSpeed = _resolveSpeedMetersPerSecond(
      totalRouteDistanceMeters: safeTotalDistance,
      totalPlannedRidingDuration: totalPlannedRidingDuration,
      averageSpeedMetersPerSecond: averageSpeedMetersPerSecond,
      durationFactor: safeFactor,
    );
    final initialDwell = currentStopRemainingDwell.isNegative
        ? Duration.zero
        : currentStopRemainingDwell;

    final upcoming =
        stops
            .where((stop) {
              if (completedOrSkippedStopIds.contains(stop.id)) return false;
              if (stop.isShaping && !includeShapingPoints) return false;
              if (stop.isShaping &&
                  stop.distanceAlongRouteMeters < safeProgress) {
                return false;
              }
              return true;
            })
            .toList(growable: false)
          ..sort(
            (left, right) => left.distanceAlongRouteMeters.compareTo(
              right.distanceAlongRouteMeters,
            ),
          );

    final estimates = <StopEtaEstimate>[];
    final deadlines = <FerryDeadlineStatus>[];
    var cumulativeDwell = initialDwell;

    for (final stop in upcoming) {
      final distanceToStop = math.max(
        0.0,
        stop.distanceAlongRouteMeters - safeProgress,
      );
      final ridingToStop = _durationForDistance(distanceToStop, effectiveSpeed);
      final eta = now.add(ridingToStop).add(cumulativeDwell);
      final stopDwell =
          stop.isShaping || stop.plannedDwell.isNegative
              ? Duration.zero
              : stop.plannedDwell;
      final departure = eta.add(stopDwell);

      FerryDeadlineStatus? deadlineStatus;
      final deadline = stop.hardDeadlineUtc;
      if (deadline != null) {
        final margin = deadline.difference(eta);
        final isLate = margin.isNegative;
        final isAtRisk = !isLate && margin < atRiskBuffer;
        deadlineStatus = FerryDeadlineStatus(
          stopId: stop.id,
          stopName: stop.name,
          deadlineUtc: deadline,
          estimatedArrivalUtc: eta,
          marginDuration: margin,
          isAtRisk: isAtRisk,
          isLate: isLate,
        );
        deadlines.add(deadlineStatus);
      }

      estimates.add(
        StopEtaEstimate(
          stop: stop,
          remainingDistanceMeters: distanceToStop,
          ridingDurationToStop: ridingToStop,
          cumulativeDwellBeforeStop: cumulativeDwell,
          estimatedArrivalUtc: eta,
          estimatedDepartureUtc: departure,
          deadlineStatus: deadlineStatus,
        ),
      );
      cumulativeDwell += stopDwell;
    }

    final remainingDistance = math.max(0.0, safeTotalDistance - safeProgress);
    final remainingRiding = _durationForDistance(
      remainingDistance,
      effectiveSpeed,
    );
    final destinationArrival = now.add(remainingRiding).add(cumulativeDwell);

    return TripEtaSummary(
      calculatedAtUtc: now,
      remainingDistanceMeters: remainingDistance,
      remainingRidingDuration: remainingRiding,
      remainingDwellDuration: cumulativeDwell,
      destinationArrivalUtc: destinationArrival,
      stopEstimates: List.unmodifiable(estimates),
      deadlineStatuses: List.unmodifiable(deadlines),
    );
  }

  double _resolveSpeedMetersPerSecond({
    required double totalRouteDistanceMeters,
    required Duration? totalPlannedRidingDuration,
    required double? averageSpeedMetersPerSecond,
    required double durationFactor,
  }) {
    if (totalPlannedRidingDuration != null &&
        totalPlannedRidingDuration > Duration.zero &&
        totalRouteDistanceMeters > 0) {
      final seconds = totalPlannedRidingDuration.inMilliseconds / 1000.0;
      return (totalRouteDistanceMeters / seconds) / durationFactor;
    }
    if (averageSpeedMetersPerSecond != null &&
        averageSpeedMetersPerSecond.isFinite &&
        averageSpeedMetersPerSecond > 0) {
      return averageSpeedMetersPerSecond / durationFactor;
    }
    return fallbackAverageSpeedMetersPerSecond / durationFactor;
  }

  Duration _durationForDistance(double distanceMeters, double speedMps) {
    if (distanceMeters <= 0 || !distanceMeters.isFinite) return Duration.zero;
    return Duration(milliseconds: (distanceMeters / speedMps * 1000).round());
  }
}
