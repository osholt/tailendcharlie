import '../domain/rider_location.dart';

/// One presence position snapshot carrying optional group-coordination
/// telemetry (tank range and ready-to-roll check-in).
class RelayPresencePosition {
  const RelayPresencePosition({
    required this.location,
    this.fuelRangeKm,
    this.readyToRoll,
  });

  final RiderLocation location;
  final double? fuelRangeKm;
  final bool? readyToRoll;
}

/// One authenticated, replace-only presence update carried by Nearby.
///
/// These updates are never appended to the event journal or relay queue.
class RelayPresenceUpdate {
  const RelayPresenceUpdate({
    required this.riderId,
    required this.sentAt,
    required this.expiresAt,
    required this.clear,
    this.position,
    this.fuelRangeKm,
    this.readyToRoll,
  });

  final String riderId;
  final DateTime sentAt;
  final DateTime expiresAt;
  final bool clear;
  final RiderLocation? position;
  final double? fuelRangeKm;
  final bool? readyToRoll;
}

abstract interface class RelayPresenceGateway {
  Stream<RelayPresenceUpdate> get presenceUpdates;

  Future<void> publishPresence(
    RiderLocation? position, {
    bool clear = false,
    Duration ttl = const Duration(seconds: 45),
  });
}
