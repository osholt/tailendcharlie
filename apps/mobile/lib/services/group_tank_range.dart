/// Group tank range and low-fuel planning for a ride.
///
/// A group's safe fuel spacing is set by the shortest tank that opted in, not
/// by the average. Spacing is 75% of that limiting range, never tighter than
/// 80 km, so a reserve remains after each planned stop.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/distance_unit.dart';

const _kmPerMile = 1.609344;
const _minimumStopSpacingKm = 80.0;
const _safeRangeFraction = 0.75;

/// A rider's saved tank range. Null from [load] means they have not set one.
@immutable
class BikeFuelRangeProfile {
  const BikeFuelRangeProfile({
    required this.typicalRangeKm,
    required this.reserveWarningKm,
  }) : assert(typicalRangeKm > 0),
       assert(reserveWarningKm >= 0);

  static const typicalRangeKey = 'bike_fuel_typical_range_km_v1';
  static const reserveWarningKey = 'bike_fuel_reserve_warning_km_v1';

  /// Usable range on a full tank, in kilometres.
  final double typicalRangeKm;

  /// Remaining range at which this rider wants a low-fuel warning.
  final double reserveWarningKm;

  /// The saved profile, or null when the rider has not set a range.
  static Future<BikeFuelRangeProfile?> load({
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final typical = prefs.getDouble(typicalRangeKey);
    if (typical == null || !typical.isFinite || typical <= 0) return null;
    final reserve = prefs.getDouble(reserveWarningKey);
    final reserveKm = reserve != null && reserve.isFinite && reserve >= 0
        ? reserve
        : typical * 0.15;
    return BikeFuelRangeProfile(
      typicalRangeKm: typical,
      reserveWarningKm: reserveKm,
    );
  }

  Future<void> save({SharedPreferences? preferences}) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    await prefs.setDouble(typicalRangeKey, typicalRangeKm);
    await prefs.setDouble(reserveWarningKey, reserveWarningKm);
  }

  /// Clears a previously saved range so [load] returns null again.
  static Future<void> clear({SharedPreferences? preferences}) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    await prefs.remove(typicalRangeKey);
    await prefs.remove(reserveWarningKey);
  }

  Map<String, Object?> toJson() => {
    'typicalRangeKm': typicalRangeKm,
    'reserveWarningKm': reserveWarningKm,
  };

  factory BikeFuelRangeProfile.fromJson(Map<String, Object?> json) =>
      BikeFuelRangeProfile(
        typicalRangeKm: (json['typicalRangeKm']! as num).toDouble(),
        reserveWarningKm: (json['reserveWarningKm']! as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is BikeFuelRangeProfile &&
      typicalRangeKm == other.typicalRangeKm &&
      reserveWarningKm == other.reserveWarningKm;

  @override
  int get hashCode => Object.hash(typicalRangeKm, reserveWarningKm);
}

/// One participating rider's shared tank range.
@immutable
class RiderFuelRange {
  const RiderFuelRange({
    required this.riderName,
    required this.typicalRangeKm,
    this.sharesRange = true,
  });

  final String riderName;
  final double typicalRangeKm;

  /// False when the rider declined to share a range with the group.
  final bool sharesRange;
}

/// The group's limiting tank and the fuel-stop spacing it implies.
@immutable
class GroupTankRangeSummary {
  const GroupTankRangeSummary({
    required this.limitingRiderName,
    required this.limitingRangeKm,
    required this.safeStopSpacingKm,
    required this.suggestedStopKm,
    required this.routeDistanceKm,
    required this.sharingRiderCount,
  });

  final String limitingRiderName;
  final double limitingRangeKm;
  final double safeStopSpacingKm;
  final List<double> suggestedStopKm;
  final double routeDistanceKm;
  final int sharingRiderCount;

  /// Builds a plan from riders who opted to share a usable range.
  ///
  /// Returns null when nobody shared a positive range, so the UI can hide the
  /// planner rather than invent a tank size.
  static GroupTankRangeSummary? compute(
    List<RiderFuelRange> riders, {
    required double routeDistanceKm,
  }) {
    if (!routeDistanceKm.isFinite || routeDistanceKm < 0) {
      throw ArgumentError.value(
        routeDistanceKm,
        'routeDistanceKm',
        'Must be a finite, non-negative distance.',
      );
    }

    RiderFuelRange? limiting;
    var sharing = 0;
    for (final rider in riders) {
      if (!rider.sharesRange) continue;
      if (!rider.typicalRangeKm.isFinite || rider.typicalRangeKm <= 0) {
        continue;
      }
      sharing += 1;
      if (limiting == null || rider.typicalRangeKm < limiting.typicalRangeKm) {
        limiting = rider;
      }
    }
    if (limiting == null) return null;

    final spacing = _safeSpacingKm(limiting.typicalRangeKm);
    return GroupTankRangeSummary(
      limitingRiderName: limiting.riderName,
      limitingRangeKm: limiting.typicalRangeKm,
      safeStopSpacingKm: spacing,
      suggestedStopKm: _stopMarksKm(routeDistanceKm, spacing),
      routeDistanceKm: routeDistanceKm,
      sharingRiderCount: sharing,
    );
  }

  /// Glanceable group copy, e.g.
  /// `Shortest range: 115 mi (Alex) · Plan fuel every ~85 mi`.
  String formatCopy(DistanceUnit unit) {
    final range = _formatWholeDistance(limitingRangeKm, unit);
    final spacing = _formatWholeDistance(safeStopSpacingKm, unit);
    return 'Shortest range: $range ($limitingRiderName) · '
        'Plan fuel every ~$spacing';
  }

  static double _safeSpacingKm(double limitingRangeKm) {
    final spaced = limitingRangeKm * _safeRangeFraction;
    return spaced < _minimumStopSpacingKm ? _minimumStopSpacingKm : spaced;
  }

  static List<double> _stopMarksKm(double routeDistanceKm, double spacingKm) {
    if (routeDistanceKm <= spacingKm || spacingKm <= 0) return const [];
    final marks = <double>[];
    for (var mark = spacingKm; mark < routeDistanceKm; mark += spacingKm) {
      marks.add(mark);
    }
    return List<double>.unmodifiable(marks);
  }
}

/// A rider's low-fuel notice for the group.
@immutable
class LowFuelAlertPayload {
  const LowFuelAlertPayload({
    required this.riderName,
    required this.estimatedRemainingKm,
  });

  final String riderName;
  final double estimatedRemainingKm;

  /// Short group notice, e.g. `Alex is low on fuel · about 18 mi left`.
  String formatNotice(DistanceUnit unit) {
    final remaining = _formatWholeDistance(
      estimatedRemainingKm < 0 ? 0 : estimatedRemainingKm,
      unit,
    );
    return '$riderName is low on fuel · about $remaining left';
  }
}

String _formatWholeDistance(double kilometres, DistanceUnit unit) {
  return switch (unit) {
    DistanceUnit.miles => '${(kilometres / _kmPerMile).round()} mi',
    DistanceUnit.kilometres => '${kilometres.round()} km',
  };
}

/// Range for a full-tank departure. A shorter personal reserve window still
/// applies when a different rider has the smallest tank.
class FuelPlanningRange {
  const FuelPlanningRange({
    required this.limitingRangeKm,
    required this.reserveKm,
    required this.sourceLabel,
  });

  final double limitingRangeKm;
  final double reserveKm;
  final String sourceLabel;

  double get safeRangeKm {
    if (!limitingRangeKm.isFinite ||
        limitingRangeKm <= 0 ||
        !reserveKm.isFinite ||
        reserveKm < 0) {
      throw ArgumentError('Invalid tank range or reserve.');
    }
    // An invalid saved reserve must never make progress zero or extend a tank.
    return (limitingRangeKm - reserveKm)
        .clamp(limitingRangeKm < 1 ? limitingRangeKm : 1.0, limitingRangeKm)
        .toDouble();
  }

  static FuelPlanningRange? resolve({
    BikeFuelRangeProfile? solo,
    GroupTankRangeSummary? group,
  }) {
    if (group == null) {
      return solo == null
          ? null
          : FuelPlanningRange(
              limitingRangeKm: solo.typicalRangeKm,
              reserveKm: solo.reserveWarningKm,
              sourceLabel: 'Solo tank',
            );
    }
    final localLimits =
        solo != null && solo.typicalRangeKm < group.limitingRangeKm;
    final range = localLimits ? solo.typicalRangeKm : group.limitingRangeKm;
    // The legacy 80 km suggestion floor can exceed a small bike's entire tank.
    final groupSafe = group.safeStopSpacingKm >= group.limitingRangeKm
        ? group.limitingRangeKm * _safeRangeFraction
        : group.safeStopSpacingKm;
    final localSafe = solo == null
        ? range
        : solo.typicalRangeKm - solo.reserveWarningKm;
    return FuelPlanningRange(
      limitingRangeKm: range,
      reserveKm: range - (localSafe < groupSafe ? localSafe : groupSafe),
      sourceLabel:
          'Group shortest (${localLimits ? 'you' : group.limitingRiderName})',
    );
  }
}
