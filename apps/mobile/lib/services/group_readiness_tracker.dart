/// Café / stop "ready to roll" check-in for a parked group.
///
/// A rider is parked only after remaining stationary for at least three
/// minutes, so a brief stop at lights does not flip the banner. Ready is an
/// explicit check-in; parked riders who have not tapped ready are who the
/// group is waiting on.
library;

import 'package:flutter/foundation.dart';

/// Per-rider readiness at a stop.
enum RiderReadiness {
  /// Explicitly checked in as ready to leave.
  ready,

  /// Stationary for at least [GroupReadinessTracker.parkedAfter].
  parked,

  /// Moving, or stationary for less than the parked threshold.
  riding,
}

/// One rider's latest readiness sample.
@immutable
class RiderReadinessSample {
  const RiderReadinessSample({
    required this.riderId,
    required this.riderName,
    required this.readiness,
  });

  final String riderId;
  final String riderName;
  final RiderReadiness readiness;
}

/// Glanceable group check-in state.
@immutable
class ReadinessSummary {
  const ReadinessSummary({
    required this.readyCount,
    required this.totalCount,
    required this.waitingOnNames,
    required this.allReady,
    required this.bannerText,
  });

  final int readyCount;
  final int totalCount;
  final List<String> waitingOnNames;
  final bool allReady;
  final String bannerText;
}

/// Tracks parked state and per-rider ready check-ins.
class GroupReadinessTracker {
  GroupReadinessTracker({this.parkedAfter = const Duration(minutes: 3)})
    : assert(parkedAfter > Duration.zero);

  /// How long a rider must remain stationary before they count as parked.
  final Duration parkedAfter;

  final Map<String, _RiderTrack> _riders = {};

  /// Records one rider's latest motion and optional ready tap.
  ///
  /// [isStationary] should already absorb GPS wander. [markedReady] is sticky
  /// until [clearReady] or the rider starts moving again.
  void updateRider({
    required String riderId,
    required String riderName,
    required bool isStationary,
    required DateTime now,
    bool markedReady = false,
  }) {
    final existing = _riders[riderId];
    if (!isStationary) {
      _riders[riderId] = _RiderTrack(
        riderId: riderId,
        riderName: riderName,
        stationarySince: null,
        markedReady: false,
        lastSeen: now,
      );
      return;
    }

    final stationarySince = existing?.stationarySince ?? now;
    final ready = markedReady || (existing?.markedReady ?? false);
    _riders[riderId] = _RiderTrack(
      riderId: riderId,
      riderName: riderName,
      stationarySince: stationarySince,
      markedReady: ready,
      lastSeen: now,
    );
  }

  /// Marks a parked rider ready without changing their stationary clock.
  void markReady(String riderId, {required DateTime now}) {
    final existing = _riders[riderId];
    if (existing == null) return;
    _riders[riderId] = existing.copyWith(markedReady: true, lastSeen: now);
  }

  void clearReady(String riderId, {required DateTime now}) {
    final existing = _riders[riderId];
    if (existing == null) return;
    _riders[riderId] = existing.copyWith(markedReady: false, lastSeen: now);
  }

  void removeRider(String riderId) => _riders.remove(riderId);

  void reset() => _riders.clear();

  RiderReadiness readinessOf(String riderId, {required DateTime now}) {
    final rider = _riders[riderId];
    if (rider == null) return RiderReadiness.riding;
    return rider.readinessAt(now, parkedAfter);
  }

  List<RiderReadinessSample> samples({required DateTime now}) => [
    for (final rider in _riders.values)
      RiderReadinessSample(
        riderId: rider.riderId,
        riderName: rider.riderName,
        readiness: rider.readinessAt(now, parkedAfter),
      ),
  ];

  ReadinessSummary summary({required DateTime now}) {
    if (_riders.isEmpty) {
      return const ReadinessSummary(
        readyCount: 0,
        totalCount: 0,
        waitingOnNames: [],
        allReady: false,
        bannerText: 'No riders yet',
      );
    }

    final waiting = <String>[];
    var readyCount = 0;
    for (final rider in _riders.values) {
      if (rider.readinessAt(now, parkedAfter) == RiderReadiness.ready) {
        readyCount += 1;
      } else {
        waiting.add(rider.riderName);
      }
    }
    waiting.sort();
    final total = _riders.length;
    final allReady = readyCount == total;
    return ReadinessSummary(
      readyCount: readyCount,
      totalCount: total,
      waitingOnNames: List<String>.unmodifiable(waiting),
      allReady: allReady,
      bannerText: allReady
          ? 'Everyone ready to roll'
          : '$readyCount / $total ready · waiting on ${_joinNames(waiting)}',
    );
  }
}

class _RiderTrack {
  const _RiderTrack({
    required this.riderId,
    required this.riderName,
    required this.stationarySince,
    required this.markedReady,
    required this.lastSeen,
  });

  final String riderId;
  final String riderName;
  final DateTime? stationarySince;
  final bool markedReady;
  final DateTime lastSeen;

  RiderReadiness readinessAt(DateTime now, Duration parkedAfter) {
    if (markedReady) return RiderReadiness.ready;
    final since = stationarySince;
    if (since != null && now.difference(since) >= parkedAfter) {
      return RiderReadiness.parked;
    }
    return RiderReadiness.riding;
  }

  _RiderTrack copyWith({bool? markedReady, DateTime? lastSeen}) => _RiderTrack(
    riderId: riderId,
    riderName: riderName,
    stationarySince: stationarySince,
    markedReady: markedReady ?? this.markedReady,
    lastSeen: lastSeen ?? this.lastSeen,
  );
}

String _joinNames(List<String> names) {
  if (names.isEmpty) return '';
  if (names.length == 1) return names.single;
  if (names.length == 2) return '${names[0]} and ${names[1]}';
  return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}
