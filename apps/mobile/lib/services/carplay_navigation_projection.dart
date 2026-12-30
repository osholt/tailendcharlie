import '../domain/distance_unit.dart';
import '../domain/imported_route.dart';
import 'guidance_time_remaining.dart';
import 'navigation_guidance.dart';
import 'route_journey_progress.dart';

/// What the rider can do about the route from a projected screen.
///
/// Only what is on offer is sent: a missing key means false or unknown to every
/// decoder, so a snapshot with nothing to offer is the one that was sent before
/// these fields existed.
Map<String, Object?> projectCockpitActions({
  bool canSkipNextStop = false,
  String? nextStopName,
  bool offRoute = false,
  bool canRejoinRoute = false,
}) {
  final name = nextStopName?.trim();
  return {
    if (canSkipNextStop) 'canSkipNextStop': true,
    if (name != null && name.isNotEmpty) 'nextStopName': name,
    if (offRoute) 'offRoute': true,
    if (canRejoinRoute) 'canRejoinRoute': true,
  };
}

/// Navigation state intended only for the native CarPlay adapter.
///
/// This payload is deliberately additive to the legacy shared snapshot. Android
/// Auto can continue decoding the existing top-level fields while CarPlay moves
/// to typed manoeuvres and explicit lifecycle state one capability at a time.
Map<String, Object?> projectCarPlayNavigationV2({
  required String sourceId,
  required int sequence,
  required DateTime generatedAt,
  required String ridePhase,
  required ImportedRoute? route,
  bool navigationEnabled = true,
  bool navigationPaused = false,
  required NavigationGuidance? guidance,
  required DistanceUnit? distanceUnit,
  required String? localeIdentifier,
  required double? speedMetersPerSecond,
  required RouteJourneyProgress? journeyProgress,
  bool canSkipNextStop = false,
  String? nextStopName,
  bool offRoute = false,
  bool canRejoinRoute = false,
}) {
  final actions = projectCockpitActions(
    canSkipNextStop: canSkipNextStop,
    nextStopName: nextStopName,
    offRoute: offRoute,
    canRejoinRoute: canRejoinRoute,
  );
  final projectedRoute = navigationEnabled ? route : null;
  final projectedGuidance = navigationEnabled ? guidance : null;
  final navigationPhase = switch ((
    projectedRoute,
    ridePhase,
    navigationPaused,
  )) {
    (null, _, _) => 'inactive',
    (_, 'endedRide', _) => 'ended',
    (_, 'activeRide', true) => 'paused',
    (_, 'activeRide' || 'home', false) => 'navigating',
    _ => 'routeReady',
  };
  final trafficSide = _trafficSide(
    projectedGuidance?.instruction,
    projectedRoute?.maneuvers.firstOrNull,
  );

  return {
    'schemaVersion': 2,
    'sourceId': sourceId,
    'sequence': sequence,
    'generatedAtMillis': generatedAt.millisecondsSinceEpoch,
    'rideLifecycle': {'phase': ridePhase},
    'navigationLifecycle': {'phase': navigationPhase},
    'trip': projectedRoute == null
        ? null
        : {
            'id': projectedRoute.id,
            'routeChoiceId': '${projectedRoute.id}:primary',
            'name': projectedRoute.name,
            'trafficSide': trafficSide,
          },
    'currentManeuver': projectedGuidance == null
        ? null
        : _maneuverSnapshot(
            maneuver: projectedGuidance.maneuver,
            instruction: projectedGuidance.instruction,
            distanceMeters: projectedGuidance.distanceMeters,
            secondsRemaining: guidanceSecondsRemaining(
              distanceMeters: projectedGuidance.distanceMeters,
              speedMetersPerSecond: speedMetersPerSecond,
            ),
          ),
    'followingManeuver': switch ((
      projectedGuidance?.followingManeuver,
      projectedGuidance?.followingInstruction,
    )) {
      (final maneuver?, final instruction?) => _maneuverSnapshot(
        maneuver: maneuver,
        instruction: instruction,
        distanceMeters: projectedGuidance?.followingDistanceMeters,
      ),
      _ => null,
    },
    'journey': journeyProgress?.toSnapshot(),
    'units': {
      'distance': distanceUnit?.name,
      'speed': switch (distanceUnit) {
        DistanceUnit.miles => 'milesPerHour',
        DistanceUnit.kilometres => 'kilometresPerHour',
        null => null,
      },
    },
    'localeIdentifier': localeIdentifier,
    if (actions.isNotEmpty) 'actions': actions,
  };
}

Map<String, Object?> _maneuverSnapshot({
  required RouteManeuver maneuver,
  required ManeuverInstruction instruction,
  required double? distanceMeters,
  double? secondsRemaining,
}) => {
  'id': maneuver.identity,
  'kind': instruction.kind.name,
  'direction': instruction.direction.name,
  'engineType': maneuver.type,
  'engineModifier': maneuver.modifier,
  'instructionVariants': _variants([
    instruction.text,
    instruction.standaloneText,
  ]),
  'roadNameVariants': _variants([
    instruction.roadLabel,
    instruction.roadName,
    instruction.roadRef,
  ]),
  'position': {
    'latitude': maneuver.position.latitude,
    'longitude': maneuver.position.longitude,
  },
  'exitNumber': instruction.exitNumber ?? maneuver.exitNumber,
  'trafficSide': _trafficSide(instruction, maneuver),
  'distanceMeters': _nonNegativeFinite(distanceMeters),
  'secondsRemaining': _nonNegativeFinite(secondsRemaining),
  'bearingBeforeDegrees': _finite(maneuver.bearingBeforeDegrees),
  'bearingAfterDegrees': _finite(maneuver.bearingAfterDegrees),
  'departureBearingDegrees': _finite(instruction.departureBearingDegrees),
  'stepCount': instruction.stepCount,
  'lanes': [
    for (final lane in instruction.lanes)
      {'indications': lane.indications, 'valid': lane.valid},
  ],
};

List<String> _variants(Iterable<String?> candidates) {
  final variants = <String>[];
  for (final candidate in candidates) {
    final value = candidate?.trim();
    if (value == null || value.isEmpty || variants.contains(value)) continue;
    variants.add(value);
  }
  return variants;
}

String _trafficSide(ManeuverInstruction? instruction, RouteManeuver? maneuver) {
  final explicit = instruction?.leftHandTraffic;
  if (explicit != null) return explicit ? 'left' : 'right';
  return switch (maneuver?.drivingSide?.trim().toLowerCase()) {
    'left' => 'left',
    'right' => 'right',
    _ => 'unknown',
  };
}

double? _nonNegativeFinite(double? value) {
  final finite = _finite(value);
  return finite != null && finite >= 0 ? finite : null;
}

double? _finite(double? value) => value?.isFinite == true ? value : null;
