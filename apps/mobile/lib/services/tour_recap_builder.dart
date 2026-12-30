import 'dart:math' as math;

import '../domain/completed_ride.dart';
import '../domain/distance_unit.dart';
import '../domain/imported_route.dart';
import '../domain/tour_journal.dart';
import '../domain/touring_trip.dart';
import 'measurement_formatter.dart';

/// Shareable summary metrics for a completed ride or multi-day tour.
class TourRecap {
  const TourRecap({
    required this.title,
    required this.totalDistanceMeters,
    required this.movingDuration,
    required this.countriesCrossed,
    required this.highestElevationMeters,
    required this.hairpinCount,
    required this.journalEntryCount,
    required this.distanceUnit,
    required this.shareableSummaryText,
    this.dayCount = 0,
    this.rideCount = 0,
  });

  final String title;
  final double totalDistanceMeters;
  final Duration movingDuration;
  final List<String> countriesCrossed;
  final double? highestElevationMeters;
  final int hairpinCount;
  final int journalEntryCount;
  final DistanceUnit distanceUnit;
  final String shareableSummaryText;
  final int dayCount;
  final int rideCount;
}

/// Aggregates completed rides, multi-day trips, and geotagged journal entries
/// into a clean [TourRecap] with proper [DistanceUnit] formatting.
class TourRecapBuilder {
  const TourRecapBuilder._();

  static const double _defaultMovingSpeedThresholdMetersPerSecond = 1.0;
  static const Duration _maxContinuousSampleGap = Duration(minutes: 2);
  static const double _metersToFeet = 3.280839895;

  /// Builds a [TourRecap] from any combination of [rides], an optional [trip],
  /// and [journalEntries].
  ///
  /// Local photo paths on [journalEntries] are never included in
  /// [TourRecap.shareableSummaryText].
  static TourRecap build({
    required String title,
    List<CompletedRide> rides = const [],
    TouringTrip? trip,
    List<TourJournalEntry> journalEntries = const [],
    List<String> additionalCountries = const [],
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    double movingSpeedThresholdMetersPerSecond =
        _defaultMovingSpeedThresholdMetersPerSecond,
  }) {
    final normalizedTitle = title.trim().isEmpty
        ? (trip?.name ?? 'Tour Recap')
        : title.trim();

    final tracks = _collectTracks(rides: rides, trip: trip);
    final totalDistanceMeters = _computeTotalDistance(
      rides: rides,
      trip: trip,
      tracks: tracks,
    );
    final movingDuration = _computeMovingDuration(
      rides: rides,
      trip: trip,
      movingSpeedThresholdMetersPerSecond: movingSpeedThresholdMetersPerSecond,
    );
    final countriesCrossed = _collectCountries(
      journalEntries: journalEntries,
      additionalCountries: additionalCountries,
    );
    final highestElevationMeters = _findHighestElevation(
      tracks: tracks,
      journalEntries: journalEntries,
    );
    final hairpinCount = tracks.fold<int>(
      0,
      (sum, track) => sum + countHairpins(track),
    );
    final dayCount = trip?.dayCount ?? (rides.isNotEmpty ? rides.length : 0);

    final summaryText = _formatShareableSummary(
      title: normalizedTitle,
      totalDistanceMeters: totalDistanceMeters,
      movingDuration: movingDuration,
      countriesCrossed: countriesCrossed,
      highestElevationMeters: highestElevationMeters,
      hairpinCount: hairpinCount,
      journalEntryCount: journalEntries.length,
      dayCount: dayCount,
      distanceUnit: distanceUnit,
    );

    return TourRecap(
      title: normalizedTitle,
      totalDistanceMeters: totalDistanceMeters,
      movingDuration: movingDuration,
      countriesCrossed: List.unmodifiable(countriesCrossed),
      highestElevationMeters: highestElevationMeters,
      hairpinCount: hairpinCount,
      journalEntryCount: journalEntries.length,
      distanceUnit: distanceUnit,
      dayCount: dayCount,
      rideCount: rides.length,
      shareableSummaryText: summaryText,
    );
  }

  /// Counts switchback hairpins along a polyline.
  ///
  /// Resamples points at ~25 m spacing so GPS noise never triggers false turns,
  /// then detects tight reversals where heading turns by at least 125° over a
  /// short bend span (<= 180 m) with a 100 m cooldown so wide hairpins are
  /// counted once.
  static int countHairpins(List<GeoPoint> points) {
    if (points.length < 3) return 0;

    final resampled = <GeoPoint>[points.first];
    for (var i = 1; i < points.length; i += 1) {
      if (_haversineMeters(resampled.last, points[i]) >= 25.0) {
        resampled.add(points[i]);
      }
    }
    if (resampled.length < 3) return 0;

    final segmentBearings = <double>[];
    final segmentLengths = <double>[];
    for (var i = 0; i < resampled.length - 1; i += 1) {
      segmentBearings.add(_bearingDegrees(resampled[i], resampled[i + 1]));
      segmentLengths.add(_haversineMeters(resampled[i], resampled[i + 1]));
    }
    if (segmentBearings.length < 2) return 0;

    var hairpins = 0;
    var cooldownMeters = 0.0;
    const minHairpinTurnDegrees = 125.0;
    const maxHairpinSpanMeters = 180.0;
    const cooldownAfterHairpinMeters = 100.0;

    for (var start = 0; start < segmentBearings.length - 1; start += 1) {
      if (cooldownMeters > 0) {
        cooldownMeters = math.max(0.0, cooldownMeters - segmentLengths[start]);
        continue;
      }

      var signedTurn = 0.0;
      var spanMeters = 0.0;
      var matchedEnd = -1;
      for (var end = start + 1; end < segmentBearings.length; end += 1) {
        final delta = _signedBearingDelta(
          segmentBearings[end - 1],
          segmentBearings[end],
        );
        // Stop accumulating if the curve reverses direction (S-bend, not hairpin).
        if (signedTurn.abs() > 25 &&
            delta.abs() > 25 &&
            (signedTurn.sign != delta.sign)) {
          break;
        }
        signedTurn += delta;
        spanMeters += segmentLengths[end - 1];
        if (spanMeters > maxHairpinSpanMeters) break;

        if (signedTurn.abs() >= minHairpinTurnDegrees) {
          matchedEnd = end;
          break;
        }
      }

      if (matchedEnd != -1) {
        hairpins += 1;
        start = matchedEnd;
        cooldownMeters = cooldownAfterHairpinMeters;
      }
    }
    return hairpins;
  }

  static List<List<GeoPoint>> _collectTracks({
    required List<CompletedRide> rides,
    required TouringTrip? trip,
  }) {
    final tracks = <List<GeoPoint>>[];
    if (rides.isNotEmpty) {
      for (final ride in rides) {
        final route = ride.traveledRoute ?? ride.plannedRoute;
        if (route == null) continue;
        for (final path in route.paths) {
          if (path.points.isNotEmpty) {
            tracks.add(path.points);
          }
        }
      }
    } else if (trip != null) {
      for (final day in trip.days) {
        final route = day.embeddedRoute;
        if (route == null) continue;
        for (final path in route.paths) {
          if (path.points.isNotEmpty) {
            tracks.add(path.points);
          }
        }
      }
    }
    return tracks;
  }

  static double _computeTotalDistance({
    required List<CompletedRide> rides,
    required TouringTrip? trip,
    required List<List<GeoPoint>> tracks,
  }) {
    if (rides.isNotEmpty) {
      var total = 0.0;
      for (final ride in rides) {
        if (ride.totalDistanceMeters > 0) {
          total += ride.totalDistanceMeters;
        } else {
          final route = ride.traveledRoute ?? ride.plannedRoute;
          if (route != null) {
            for (final path in route.paths) {
              total += _polylineLength(path.points);
            }
          }
        }
      }
      return total;
    }
    if (trip != null && trip.totalDistanceMeters > 0) {
      return trip.totalDistanceMeters;
    }
    return tracks.fold(0.0, (sum, track) => sum + _polylineLength(track));
  }

  static Duration _computeMovingDuration({
    required List<CompletedRide> rides,
    required TouringTrip? trip,
    required double movingSpeedThresholdMetersPerSecond,
  }) {
    if (rides.isNotEmpty) {
      var totalMillis = 0;
      for (final ride in rides) {
        final trackDuration = _movingDurationFromRoute(
          ride.traveledRoute,
          movingSpeedThresholdMetersPerSecond,
        );
        totalMillis += (trackDuration ?? ride.duration).inMilliseconds;
      }
      return Duration(milliseconds: totalMillis);
    }
    return trip?.totalEstimatedDuration ?? Duration.zero;
  }

  static Duration? _movingDurationFromRoute(
    ImportedRoute? route,
    double movingSpeedThresholdMetersPerSecond,
  ) {
    if (route == null) return null;
    var hasTimedSegments = false;
    var movingMillis = 0;
    for (final path in route.paths) {
      final points = path.points;
      for (var i = 1; i < points.length; i += 1) {
        final prev = points[i - 1];
        final curr = points[i];
        final prevAt = prev.recordedAt;
        final currAt = curr.recordedAt;
        if (prevAt == null || currAt == null) continue;
        final gap = currAt.difference(prevAt);
        if (gap <= Duration.zero || gap > _maxContinuousSampleGap) continue;
        hasTimedSegments = true;
        final distance = _haversineMeters(prev, curr);
        final speedMps = distance / (gap.inMilliseconds / 1000.0);
        if (speedMps >= movingSpeedThresholdMetersPerSecond) {
          movingMillis += gap.inMilliseconds;
        }
      }
    }
    return hasTimedSegments ? Duration(milliseconds: movingMillis) : null;
  }

  static List<String> _collectCountries({
    required List<TourJournalEntry> journalEntries,
    required List<String> additionalCountries,
  }) {
    final seen = <String>{};
    final ordered = <String>[];

    void addCode(String? raw) {
      if (raw == null) return;
      final normalized = raw.trim().toUpperCase();
      if (normalized.isEmpty) return;
      if (seen.add(normalized)) {
        ordered.add(normalized);
      }
    }

    for (final country in additionalCountries) {
      addCode(country);
    }
    final chronological = [...journalEntries]
      ..sort((left, right) => left.timestampUtc.compareTo(right.timestampUtc));
    for (final entry in chronological) {
      addCode(entry.countryCode);
    }
    return ordered;
  }

  static double? _findHighestElevation({
    required List<List<GeoPoint>> tracks,
    required List<TourJournalEntry> journalEntries,
  }) {
    double? highest;
    void consider(double? elevation) {
      if (elevation == null || !elevation.isFinite) return;
      if (highest == null || elevation > highest!) {
        highest = elevation;
      }
    }

    for (final track in tracks) {
      for (final point in track) {
        consider(point.elevationMeters);
      }
    }
    for (final entry in journalEntries) {
      consider(entry.elevationMeters);
      consider(entry.point.elevationMeters);
    }
    return highest;
  }

  static String _formatShareableSummary({
    required String title,
    required double totalDistanceMeters,
    required Duration movingDuration,
    required List<String> countriesCrossed,
    required double? highestElevationMeters,
    required int hairpinCount,
    required int journalEntryCount,
    required int dayCount,
    required DistanceUnit distanceUnit,
  }) {
    final formatter = MeasurementFormatter(distanceUnit);
    final buffer = StringBuffer()..writeln(title);

    final stats = <String>[
      formatter.distance(totalDistanceMeters),
      _formatDuration(movingDuration),
      if (dayCount > 1) '$dayCount days',
    ];
    buffer.writeln(stats.join(' · '));

    if (countriesCrossed.isNotEmpty) {
      buffer.writeln('Countries: ${countriesCrossed.join(' → ')}');
    }
    if (highestElevationMeters != null) {
      final elevationLabel = switch (distanceUnit) {
        DistanceUnit.miles =>
          '${(highestElevationMeters * _metersToFeet).round()} ft',
        DistanceUnit.kilometres => '${highestElevationMeters.round()} m',
      };
      buffer.writeln('Highest elevation: $elevationLabel');
    }
    if (hairpinCount > 0) {
      final noun = hairpinCount == 1 ? 'hairpin' : 'hairpins';
      buffer.writeln('Hairpins: $hairpinCount $noun');
    }
    if (journalEntryCount > 0) {
      final noun = journalEntryCount == 1 ? 'journal note' : 'journal notes';
      buffer.writeln('Journal: $journalEntryCount $noun');
    }
    return buffer.toString().trimRight();
  }

  static String _formatDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }
}

double _polylineLength(List<GeoPoint> points) {
  var total = 0.0;
  for (var i = 1; i < points.length; i += 1) {
    total += _haversineMeters(points[i - 1], points[i]);
  }
  return total;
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

double _signedBearingDelta(double fromDegrees, double toDegrees) =>
    ((toDegrees - fromDegrees + 540) % 360) - 180;
