import '../../app/tec_theme.dart';
import '../../controllers/eta_calibration_controller.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../controllers/distance_unit_controller.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../controllers/foreground_location_controller.dart';
import '../../controllers/internet_relay_controller.dart';
import '../../controllers/location_sharing_coordinator.dart';
import '../../controllers/location_sharing_guard.dart';
import '../../controllers/map_style_mode_controller.dart';
import '../../controllers/marker_assistance_controller.dart';
import '../../controllers/nearby_relay_controller.dart';
import '../../controllers/observer_access_controller.dart';
import '../../controllers/pre_start_presence_controller.dart';
import '../../controllers/ride_controller.dart';
import '../../controllers/ride_location_lifecycle_controller.dart';
import '../../controllers/demo_route_choice_controller.dart';
import '../../controllers/mini_map_display_controller.dart';
import '../../controllers/speed_adaptive_zoom_controller.dart';
import '../../controllers/route_progress_display_controller.dart';
import '../../controllers/road_rating_controller.dart';
import '../../controllers/ride_push_notification_controller.dart';
import '../../controllers/ride_simulation_controller.dart';
import '../../controllers/rider_profile_controller.dart';
import '../../controllers/shared_route_controller.dart';
import '../home/ride_with_others_sheet.dart';
import '../../controllers/spoken_guidance_controller.dart';
import '../../controllers/speed_limit_display_controller.dart';
import '../../controllers/test_control_controller.dart';
import '../../controllers/situational_awareness_controller.dart';
import '../../data/in_memory_event_store.dart';
import '../../data/json_file_route_store.dart';
import '../../data/secure_observer_grant_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/event_store.dart';
import '../../domain/completed_ride_store.dart';
import '../../domain/geo_point.dart' as awareness_geo;
import '../../domain/hazard.dart';
import '../../domain/imported_route.dart' as route_domain;
import '../../domain/map_style_mode.dart';
import '../../domain/quick_message.dart';
import '../../domain/ride_coordination_mode.dart';
import '../../domain/ride_event.dart';
import '../../domain/ride_role.dart';
import '../../domain/ride_session.dart';
import '../../domain/rider_location.dart';
import '../../domain/rider_color.dart';
import '../../domain/rider_marker_outline.dart';
import '../../domain/route_alert.dart';
import '../../domain/route_authority.dart';
import '../../domain/route_store.dart';
import '../../internet/internet_relay_client.dart';
import '../../internet/internet_relay_worker.dart';
import '../../internet/observer_access_client.dart';
import '../../internet/push_registration_client.dart';
import '../../internet/shared_preferences_internet_cursor_store.dart';
import '../../relay/live_presence.dart';
import '../../relay/native_nearby_transport.dart';
import '../../relay/relay_engine.dart';
import '../../relay/sqlite_relay_queue.dart';
import '../../services/carplay_bridge.dart';
import '../../services/carplay_route_preview.dart';
import '../../services/carplay_tec_status.dart';
import '../../services/android_auto_navigation_projection.dart';
import '../../services/geo_calculations.dart';
import '../../services/spoken_audio_mode.dart';
import '../../services/spoken_guidance_schedule.dart';
import '../../services/spoken_guidance.dart';
import '../../services/test_control_registry.dart';
import '../../services/basemap_configuration.dart';
import '../../services/demo_route_loader.dart';
import '../../services/device_location_source.dart';
import '../../services/external_hazard_provider.dart';
import '../../services/auto_day_night_policy.dart';
import '../../services/crash_detection_service.dart';
import '../../services/fixed_speed_camera_catalogue.dart';
import '../../services/fixed_speed_camera_provider.dart';
import '../../services/gpx_import_source.dart';
import '../../services/group_catchup_planner.dart';
import '../../services/group_readiness_tracker.dart';
import '../../services/group_tank_range.dart';
import '../../services/handlebar_controller.dart';
import '../../services/leader_ride_status.dart';
import '../../services/leader_tec_audio_alert.dart';
import '../../services/measurement_formatter.dart';
import '../../services/native_push_token_source.dart';
import '../../services/position_report_policy.dart';
import '../../services/rain_lock_controller.dart';
import '../../services/received_quick_message.dart';
import '../../services/navigation_guidance.dart';
import '../../services/route_decision_point_extractor.dart';
import '../../services/ride_completion_detector.dart';
import '../../services/route_progress.dart';
import '../../services/rider_travel_direction.dart';
import '../../services/route_journey_progress.dart';
import '../../services/ride_membership.dart';
import '../../controllers/ride_diagnostics_controller.dart';
import '../../services/ride_diagnostics_log_writer.dart';
import '../../services/ride_diagnostics_recorder.dart';
import '../../services/ride_diagnostics_transition.dart';
import '../../services/transport_evidence_ledger.dart';
import '../../services/transport_evidence_presentation.dart';
import '../../services/ride_summary_exporter.dart';
import '../../services/enforcement_alert_detector.dart';
import '../../services/enforcement_alert_presentation.dart';
import '../../services/leader_broadcast.dart';
import '../../services/hazard_map_relevance.dart';
import '../../services/relay_traffic_hazard_provider.dart';
import '../../services/relay_traffic_reroute_provider.dart';
import '../../services/rejoin_route_share.dart';
import '../../services/rider_contact_share.dart';
import '../../services/road_jurisdiction.dart';
import '../../services/bike_profile_store.dart';
import '../../services/road_routing.dart';
import '../../services/verified_road_routing.dart';
import '../../services/ride_connectivity_summary.dart';
import '../../services/tec_gap_trend.dart';
import '../../services/route_rejoin_planner.dart';
import '../../services/trail_display_simplifier.dart';
import '../map/discovery_layer_toggles.dart';
import '../map/hazard_map_symbol.dart';
import '../map/maneuver_diagnostics.dart';
import '../map/maneuver_list_screen.dart';
import '../map/map_menu_sheet.dart';
import '../map/motorcycle_icon.dart';
import '../map/ride_dock.dart';
import '../map/ride_map.dart';
import '../map/route_review_screen.dart';
import '../map/sheet_close_button.dart';
import '../settings/emergency_info_sheet.dart';
import '../settings/notification_preferences_sheet.dart';
import '../settings/settings_group.dart';
import '../settings/unit_settings_sheet.dart';
import 'ice_share_inbox_sheet.dart';
import 'location_sharing_widgets.dart';
import '../situational_awareness/situational_awareness_screen.dart';
import '../simulation/demo_route_picker.dart';
import '../simulation/ride_simulation_screen.dart';
import 'crash_countdown_dialog.dart';
import 'end_ride_confirmation.dart';
import 'ended_ride_screen.dart';
import 'observer_access_sheet.dart';
import 'ride_dashboard.dart';
import 'ride_roster_sheet.dart';

/// Whether a newly calculated route should wait before replacing the current
/// junction instruction.
///
/// Ride 392725 produced a reroute 47 m before a roundabout. Applying it changed
/// the exit while the rider was already committed, then announced a second
/// instruction at 0 m. A route can be calculated there, but it must not take
/// over until the rider is clear.
@visibleForTesting
bool shouldDeferRejoinNavigation({
  required bool hasRoutedPlan,
  required double? distanceToCurrentManeuverMeters,
  required double? metersSincePreviousManeuver,
}) {
  if (!hasRoutedPlan) return false;
  final current = distanceToCurrentManeuverMeters;
  if (current != null && current <= guidanceJunctionClearanceMeters) {
    return true;
  }
  final since = metersSincePreviousManeuver;
  return since != null && since < guidanceJunctionClearanceMeters;
}

/// Junctions the virtual second bike may mark during Ride Lab.
///
/// Navigation keeps a roundabout's paired exit step so it can derive the road
/// taken and draw the correct symbol. A marker belongs at the entry only, so
/// the simulation's junction list deliberately keeps decision steps alone.
@visibleForTesting
List<RoadRouteManeuver> simulationMarkerManeuvers(
  List<RoadRouteManeuver> maneuvers,
) => maneuvers
    .where((maneuver) => maneuver.requiresSecondBikeDrop)
    .toList(growable: false);

/// The junctions Ride Lab marks on a bundled demo [route], read from that same
/// route's own decisions (#934), or null when [route] is not one of the bundled
/// demos or its file is damaged (the caller then falls back to the GPX
/// waypoints, a less detailed but still valid set).
///
/// Each demo reads *its own* decisions: a Cotswolds simulation marking the
/// junctions of the French route would put every marker hundreds of miles away.
@visibleForTesting
Future<List<awareness_geo.GeoPoint>?> bundledDemoJunctions(
  route_domain.ImportedRoute? route,
) async {
  final bundled = DemoRoutes.forSourceFileName(route?.sourceFileName);
  if (bundled == null) return null;
  try {
    return simulationMarkerManeuvers(
          await BundledDemoRouteLoader(bundled).loadManeuvers(),
        )
        .map(
          (maneuver) => awareness_geo.GeoPoint(
            latitude: maneuver.position.latitude,
            longitude: maneuver.position.longitude,
          ),
        )
        .toList(growable: false);
  } on FormatException {
    return null;
  }
}

/// The only thing an observer link publishes.
///
/// Its argument list is the privacy boundary: an observer is a separate
/// authorisation decision (#36), so nothing that a rider shared *inside* the
/// ride is an input here. That covers the ICE contact, a rejoin breadcrumb
/// (#128) and a rider's own phone number (#188) — none of them has a parameter
/// to populate, by accident or otherwise.
@visibleForTesting
ObserverPublishedSnapshot buildLocalObserverSnapshot({
  required RideSession session,
  required DateTime snapshotGeneratedAt,
  required String rideStatus,
  required DateTime statusUpdatedAt,
  required DateTime assistanceUpdatedAt,
  required LocationSample? localLocation,
  required ObserverPublishedAssistance? assistance,
}) {
  return ObserverPublishedSnapshot(
    subjectName: session.displayName,
    snapshotGeneratedAt: snapshotGeneratedAt,
    rideStatus: rideStatus,
    statusUpdatedAt: statusUpdatedAt,
    assistanceUpdatedAt: assistanceUpdatedAt,
    position: localLocation == null
        ? null
        : ObserverPublishedPosition(
            latitude: localLocation.position.latitude,
            longitude: localLocation.position.longitude,
            accuracyMeters: localLocation.accuracyMeters,
            recordedAt: localLocation.recordedAt,
          ),
    assistance: assistance,
  );
}

/// The leader-published, bounded whole-group watcher snapshot.
///
/// This deliberately accepts only the reconciled live roster, current rendered
/// positions and planned route. Durable events, trails, nearby identifiers,
/// contact/ICE state and ride credentials are not inputs, so they cannot leak
/// into a watcher response by accident.
@visibleForTesting
ObserverPublishedSnapshot buildGroupObserverSnapshot({
  required RideSession session,
  required DateTime snapshotGeneratedAt,
  required String rideStatus,
  required DateTime statusUpdatedAt,
  required DateTime assistanceUpdatedAt,
  required Iterable<RideParticipant> liveParticipants,
  required Iterable<RiderLocation> renderedPositions,
  required LocationSample? localLocation,
  required route_domain.ImportedRoute? route,
}) {
  final positionsByRider = {
    for (final location in renderedPositions) location.riderId: location.sample,
  };
  if (localLocation != null) {
    positionsByRider[session.localRiderId] = localLocation;
  }
  final participants = liveParticipants
      .take(50)
      .map((participant) {
        final sample = positionsByRider[participant.riderId];
        final color = participant.riderColor.color
            .toARGB32()
            .toRadixString(16)
            .padLeft(8, '0')
            .substring(2)
            .toUpperCase();
        return ObserverPublishedGroupParticipant(
          displayName: _boundedObserverText(participant.displayName, 80),
          role: participant.role.name,
          color: '#$color',
          position: sample == null
              ? null
              : ObserverPublishedPosition(
                  latitude: sample.position.latitude,
                  longitude: sample.position.longitude,
                  accuracyMeters: sample.accuracyMeters,
                  recordedAt: sample.recordedAt,
                ),
        );
      })
      .toList(growable: false);
  final routePoints = _boundedObserverRoutePoints(route);
  return ObserverPublishedSnapshot(
    scope: ObserverAccessScope.group,
    subjectName: _boundedObserverText(
      session.rideName ?? 'Group ride led by ${session.displayName}',
      80,
    ),
    snapshotGeneratedAt: snapshotGeneratedAt,
    rideStatus: rideStatus,
    statusUpdatedAt: statusUpdatedAt,
    assistanceUpdatedAt: assistanceUpdatedAt,
    participants: participants,
    route: route == null || routePoints.length < 2
        ? null
        : ObserverPublishedRoute(
            name: _boundedObserverText(route.name, 80),
            points: routePoints,
          ),
  );
}

String _boundedObserverText(String value, int maximumLength) {
  final trimmed = value.trim();
  if (trimmed.length <= maximumLength) return trimmed;
  return trimmed.substring(0, maximumLength);
}

List<ObserverPublishedRoutePoint> _boundedObserverRoutePoints(
  route_domain.ImportedRoute? route, {
  int maximum = 500,
}) {
  if (route == null || maximum < 2) return const [];
  final source = [
    for (final path in route.paths)
      for (final point in path.points) point,
    if (route.paths.isEmpty)
      for (final waypoint in route.waypoints) waypoint.point,
  ];
  if (source.length < 2) return const [];
  final indexes = source.length <= maximum
      ? List<int>.generate(source.length, (index) => index)
      : List<int>.generate(
          maximum,
          (index) => (index * (source.length - 1) / (maximum - 1)).round(),
        );
  return List.unmodifiable([
    for (final index in indexes)
      ObserverPublishedRoutePoint(
        latitude: source[index].latitude,
        longitude: source[index].longitude,
      ),
  ]);
}

/// Owns the active-ride feature lifecycle and keeps each feature independently
/// testable. Native permissions are requested only by the installed app, not by
/// widget tests that construct [RideRelayApp].
class ActiveRideShell extends StatefulWidget {
  const ActiveRideShell({
    super.key,
    required this.rideController,
    required this.distanceUnits,
    required this.mapStyleMode,
    required this.eventStore,
    required this.enableNativeServices,
    required this.riderProfile,
    required this.sharedRoutes,
    required this.speedLimitDisplay,
    this.routeProgressDisplay,
    this.miniMapDisplay,
    this.demoRouteChoice,
    this.speedAdaptiveZoom,
    this.completedRideStore,
    this.globalRideHeatmap,
    this.pushTokenSource,
    this.pushRegistrationApi,
    this.roadRatings,
    this.testControl,
    this.testControlRegistry,
    this.spokenGuidance,
    this.rideDiagnostics,
    this.onJoinGroupRequested,
    this.handlebarPreferences,
    this.crashDetection,
    this.accelerationG,
    this.ambientLux,
    this.catchupRoutingService,
    this.preStartPresenceApi,
  });

  final RideController rideController;

  /// The rider's handlebar layout. Null reads the saved one.
  final HandlebarControllerPreferences? handlebarPreferences;

  /// Whether the rider asked for crash detection. Null reads the saved choice,
  /// and only where there is [accelerationG] to watch.
  final CrashDetectionPreferences? crashDetection;

  /// Total acceleration in g, about 1 at rest. Crash detection cannot arm
  /// without it, whatever the rider chose, and nothing in this build supplies
  /// it yet.
  final Stream<double>? accelerationG;

  /// The light on the phone, for a map that goes dark in a tunnel. Null leaves
  /// the sun-based map to the sun.
  final ValueListenable<double?>? ambientLux;

  /// Supplied by tests, for the way to the leader, the next stop or the route.
  final RoadRoutingService? catchupRoutingService;

  /// Optional presence transport injected by tests or custom harnesses so live
  /// multi-rider telemetry can sync without native GPS or radio plugins.
  final PreStartPresenceApi? preStartPresenceApi;

  /// Both null unless this build carries the test-control define. The shell
  /// forwards [testControl] to the settings sheet and publishes each
  /// situational-awareness controller it creates into [testControlRegistry], so
  /// the driven surface always talks to the live one.
  final TestControlController? testControl;
  final TestControlRegistry? testControlRegistry;

  /// Whether turn instructions are spoken. Null in surfaces that do not offer it,
  /// which is treated as off (#286).
  final SpokenGuidanceController? spokenGuidance;

  /// Records what the app said beside what the bike did (#419). Null, or off,
  /// in every ordinary build.
  final RideDiagnosticsController? rideDiagnostics;

  /// Returns an unstarted solo rider to the established group-join sheet.
  /// The shell owns leaving because it must stop its ride-scoped services first;
  /// the app owns opening Home's sheet after this shell has been removed (#261).
  final VoidCallback? onJoinGroupRequested;

  final DistanceUnitController distanceUnits;
  final MapStyleModeController mapStyleMode;
  final EventStore eventStore;
  final bool enableNativeServices;
  final RiderProfileController riderProfile;
  final SharedRouteController sharedRoutes;
  final SpeedLimitDisplayController speedLimitDisplay;
  final RouteProgressDisplayController? routeProgressDisplay;

  /// Whether to draw the group mini-map; the rider's own choice, and failing
  /// that their role (#850). Null draws it whenever there is a group to show.
  final MiniMapDisplayController? miniMapDisplay;

  /// Which bundled demo route a Ride Lab simulation rides, and remembers (#934).
  /// Null where it is not wired, which rides the default route.
  final DemoRouteChoiceController? demoRouteChoice;
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final CompletedRideStore? completedRideStore;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final PushTokenSource? pushTokenSource;
  final PushRegistrationApi? pushRegistrationApi;

  /// Drives the end-of-ride catalogued-road rating card (#159). Null in a build
  /// with no catalogue service configured, and the card is then never built.
  final RoadRatingController? roadRatings;

  @override
  State<ActiveRideShell> createState() => _ActiveRideShellState();
}

/// Watches one ride for a crash, and says when to ask and when to call for help.
///
/// Decides nothing itself: [CrashDetectionEngine] does. What it adds is the
/// clock, the sensor, and the zero that a stopped bike never reports.
@visibleForTesting
class RideCrashMonitor {
  RideCrashMonitor({
    required this.accelerationG,
    required this.isEnabled,
    required this.isRiding,
    required this.onCountdown,
    required this.onEscalated,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    engine.addListener(_onEngineChanged);
  }

  /// How long without a fix before the bike counts as stopped. The location
  /// stream has a distance filter, so standing still is silence. At a speed the
  /// engine calls riding a fix comes every two seconds, and the engine only
  /// waits eight for the stop.
  static const stoppedAfterSilence = Duration(seconds: 4);

  final Stream<double> accelerationG;
  final bool Function() isEnabled;
  final bool Function() isRiding;

  /// A crash looks likely and the countdown has begun.
  final VoidCallback onCountdown;

  /// Nobody answered, or the rider asked for help now. Called once per crash.
  final VoidCallback onEscalated;
  final DateTime Function() _now;
  final engine = CrashDetectionEngine();

  StreamSubscription<double>? _readings;
  Timer? _ticker;
  DateTime? _lastFixAt;
  double? _lastSpeed;
  bool _countdownAnnounced = false;
  bool _disposed = false;

  bool get isArmed => _readings != null;

  /// Arms or disarms for the ride and the setting as they now are.
  void update() {
    if (_disposed) return;
    if (isEnabled() && isRiding()) {
      if (isArmed) return;
      _readings = accelerationG.listen(_onReading, onError: (Object _) {});
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => engine.tick(_now()),
      );
    } else if (engine.state is! CrashCountdownActive) {
      // A question already on screen is answered first, even if the leader ends
      // the ride while the rider is lying in the road.
      _disarm();
    }
  }

  void observeFix({required double? speedMetersPerSecond}) {
    _lastFixAt = _now();
    _lastSpeed = speedMetersPerSecond;
  }

  double get _speed {
    final lastFixAt = _lastFixAt;
    if (lastFixAt == null) return double.nan;
    if (_now().difference(lastFixAt) >= stoppedAfterSilence) return 0;
    return _lastSpeed ?? double.nan;
  }

  void _onReading(double accelG) => engine.addSample(
    MotionSample(
      timestamp: _now(),
      accelG: accelG,
      speedMetersPerSecond: _speed,
    ),
  );

  void _onEngineChanged() {
    switch (engine.state) {
      case CrashCountdownActive():
        if (_countdownAnnounced) return;
        _countdownAnnounced = true;
        onCountdown();
      case CrashEscalated():
        _countdownAnnounced = false;
        onEscalated();
        // Watching again, after the engine's own pause for being picked up.
        engine.cancel();
      case CrashIdle():
        _countdownAnnounced = false;
        update();
      case CrashImpactDetected() || CrashCancelled():
        break;
    }
  }

  void _disarm() {
    unawaited(_readings?.cancel());
    _readings = null;
    _ticker?.cancel();
    _ticker = null;
    _lastFixAt = null;
    _lastSpeed = null;
    if (engine.state is! CrashIdle) engine.reset();
  }

  void dispose() {
    _disposed = true;
    engine.removeListener(_onEngineChanged);
    _disarm();
    engine.dispose();
  }
}

/// One way back to the group. [target] is null when it is not on offer, and
/// [detail] then says why.
@visibleForTesting
class GroupCatchupChoice {
  const GroupCatchupChoice({
    required this.option,
    required this.title,
    required this.detail,
    this.target,
  });

  final GroupCatchupOption option;
  final String title;
  final String detail;
  final awareness_geo.GeoPoint? target;
}

@visibleForTesting
class GroupCatchupPlan {
  const GroupCatchupPlan({
    required this.headline,
    required this.choices,
    this.suggested,
  });

  final String headline;
  final List<GroupCatchupChoice> choices;

  /// Null when the rider is with the group, or nobody can say.
  final GroupCatchupOption? suggested;
}

/// Where a rider could aim to be back with the group, from what this phone knows.
///
/// [GroupCatchupPlanner] picks between the targets. It reads "nothing says you
/// are behind" as "you are with the group", so the words for a leader nobody can
/// see, or one the rider has overtaken, are decided here.
@visibleForTesting
GroupCatchupPlan groupCatchupPlan({
  required awareness_geo.GeoPoint riderPosition,
  required double riderProgressMeters,
  required route_domain.ImportedRoute? route,
  required awareness_geo.GeoPoint? leaderPosition,
  required Duration? leaderFixAge,
  required DistanceUnit distanceUnit,
}) {
  final formatter = MeasurementFormatter(distanceUnit);
  double away(awareness_geo.GeoPoint point) =>
      GeoCalculations.distanceMeters(riderPosition, point);
  String straightLine(awareness_geo.GeoPoint point) =>
      '${formatter.distance(away(point))} away in a straight line';

  final line = _primaryRouteLine(route);
  final leaderFresh =
      leaderPosition != null &&
      leaderFixAge != null &&
      leaderFixAge <= GroupCatchupPlanner.staleLeaderFix;

  // A route that passes the same place twice has two answers for how far round
  // the leader is. The one nearest this rider never invents a gap.
  double? leaderProgress;
  if (leaderFresh) {
    for (final pass in GeoCalculations.passesNear(
      leaderPosition,
      line,
      corridorMeters: RouteProgressTracker.defaultMaximumTrackingDistanceMeters,
    )) {
      final along = pass.distanceAlongRouteMeters;
      if (leaderProgress == null ||
          (along - riderProgressMeters).abs() <
              (leaderProgress - riderProgressMeters).abs()) {
        leaderProgress = along;
      }
    }
    // Off the route or without one, the straight line is the least it can be.
    leaderProgress ??= riderProgressMeters + away(leaderPosition);
  }

  final groupProgress =
      leaderProgress == null || leaderProgress < riderProgressMeters
      ? riderProgressMeters
      : leaderProgress;
  final stops = <PlannedCatchupStop>[];
  if (route != null) {
    final progresses = routeWaypointProgressMeters(route);
    for (final (index, progress) in progresses.indexed) {
      // A stop the leader has already left is not where the group will be.
      if (progress <= groupProgress + 50) continue;
      final waypoint = route.waypoints[index];
      final name = waypoint.name?.trim() ?? '';
      stops.add(
        PlannedCatchupStop(
          name: name.isEmpty ? 'the next stop' : name,
          point: _awarenessPoint(waypoint.point),
          distanceAlongRouteMeters: progress,
        ),
      );
    }
  }

  final onto = line.length < 2
      ? null
      : GeoCalculations.projectOntoPolyline(riderPosition, line);
  final rejoinPoint = onto == null
      ? null
      : _pointAlong(line, onto.distanceAlongRouteMeters);
  final offRoute = onto?.distanceFromRouteMeters ?? 0;
  final proposal = GroupCatchupPlanner.propose(
    riderPosition: riderPosition,
    leaderPosition: leaderPosition,
    // An undated fix is one nobody can vouch for.
    leaderFixAge: leaderFixAge ?? const Duration(days: 1),
    remainingStops: stops,
    riderProgressMeters: riderProgressMeters,
    leaderProgressMeters: leaderProgress,
    distanceFromRouteMeters: offRoute,
    rejoinPoint: rejoinPoint,
    distanceUnit: distanceUnit,
  );

  final nextStop = stops.firstOrNull;
  final choices = [
    GroupCatchupChoice(
      option: GroupCatchupOption.catchLeaderLive,
      title: 'Catch up to Leader',
      detail: leaderPosition == null
          ? 'No position from the leader yet'
          : leaderFresh
          ? '${straightLine(leaderPosition)}. Goes to where they are now.'
          : 'The leader’s last position is too old to ride to',
      target: leaderFresh ? leaderPosition : null,
    ),
    GroupCatchupChoice(
      option: GroupCatchupOption.meetAtNextStop,
      title: 'Meet at next stop',
      detail: nextStop == null
          ? 'No planned stop left ahead of the group'
          : '${nextStop.name}, ${straightLine(nextStop.point)}',
      target: nextStop?.point,
    ),
    GroupCatchupChoice(
      option: GroupCatchupOption.rejoinPlannedRoute,
      title: 'Rejoin planned route',
      detail: rejoinPoint == null
          ? 'This ride has no planned route'
          : offRoute <= 50
          ? 'You are on the route'
          : straightLine(rejoinPoint),
      target: offRoute <= 50 ? null : rejoinPoint,
    ),
  ];
  GroupCatchupOption? offered(GroupCatchupOption option) =>
      choices.any((choice) => choice.option == option && choice.target != null)
      ? option
      : null;

  final behind =
      leaderProgress != null &&
      leaderProgress - riderProgressMeters >
          GroupCatchupPlanner.behindThresholdMeters;
  if (behind || offRoute > GroupCatchupPlanner.offRouteThresholdMeters) {
    return GroupCatchupPlan(
      headline: proposal.explanation,
      choices: choices,
      suggested: offered(proposal.option),
    );
  }
  if (!leaderFresh) {
    return GroupCatchupPlan(
      headline:
          'There is no recent position for the leader, so this phone cannot '
          'tell how far behind you are.',
      choices: choices,
    );
  }
  if (away(leaderPosition) > GroupCatchupPlanner.behindThresholdMeters) {
    return GroupCatchupPlan(
      headline: 'You are ahead of the leader, ${straightLine(leaderPosition)}.',
      choices: choices,
      suggested: offered(GroupCatchupOption.meetAtNextStop),
    );
  }
  return GroupCatchupPlan(
    headline: 'You are with the leader, ${straightLine(leaderPosition)}.',
    choices: choices,
  );
}

awareness_geo.GeoPoint _awarenessPoint(route_domain.GeoPoint point) =>
    awareness_geo.GeoPoint(
      latitude: point.latitude,
      longitude: point.longitude,
    );

/// The longest path, which is the one route progress is measured along.
List<awareness_geo.GeoPoint> _primaryRouteLine(
  route_domain.ImportedRoute? route,
) {
  var longest = const <awareness_geo.GeoPoint>[];
  var longestLength = -1.0;
  for (final path in route?.paths ?? const <route_domain.RoutePath>[]) {
    final points = path.points.map(_awarenessPoint).toList(growable: false);
    var length = 0.0;
    for (var index = 1; index < points.length; index += 1) {
      length += GeoCalculations.distanceMeters(
        points[index - 1],
        points[index],
      );
    }
    if (length > longestLength) {
      longest = points;
      longestLength = length;
    }
  }
  return longest;
}

awareness_geo.GeoPoint _pointAlong(
  List<awareness_geo.GeoPoint> line,
  double meters,
) {
  var left = meters;
  for (var index = 1; index < line.length; index += 1) {
    final from = line[index - 1];
    final to = line[index];
    final length = GeoCalculations.distanceMeters(from, to);
    if (length > 0 && left <= length) {
      final part = left / length;
      return awareness_geo.GeoPoint(
        latitude: from.latitude + (to.latitude - from.latitude) * part,
        longitude: from.longitude + (to.longitude - from.longitude) * part,
      );
    }
    left -= length;
  }
  return line.last;
}

/// The ways back to the group, and what this rider's tank allows.
class _GroupCatchupSheet extends StatelessWidget {
  const _GroupCatchupSheet({
    required this.plan,
    required this.tankLine,
    required this.directionsRunning,
    required this.onStopDirections,
    required this.onLowFuel,
  });

  final GroupCatchupPlan plan;
  final String? tankLine;
  final bool directionsRunning;
  final VoidCallback onStopDirections;
  final VoidCallback onLowFuel;

  static IconData _icon(GroupCatchupOption option) => switch (option) {
    GroupCatchupOption.catchLeaderLive => Icons.sports_motorsports_rounded,
    GroupCatchupOption.meetAtNextStop => Icons.local_cafe_rounded,
    GroupCatchupOption.rejoinPlannedRoute => Icons.route_rounded,
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Catch up to group',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SheetCloseButton(),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    plan.headline,
                    key: const Key('catchup-headline'),
                    style: const TextStyle(color: TecColors.textMuted),
                  ),
                  const SizedBox(height: TecSize.margin),
                  for (final choice in plan.choices)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TecSize.gap),
                      child: Material(
                        color: TecColors.surface2,
                        borderRadius: BorderRadius.circular(TecRadius.control),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          key: Key('catchup-option-${choice.option.name}'),
                          enabled: choice.target != null,
                          minTileHeight: TecSize.riding,
                          leading: Icon(_icon(choice.option)),
                          title: Text(choice.title),
                          subtitle: Text(choice.detail),
                          trailing: choice.option == plan.suggested
                              ? const Text(
                                  'Suggested',
                                  style: TextStyle(
                                    color: TecColors.caution,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(choice),
                        ),
                      ),
                    ),
                  if (tankLine case final line?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        line,
                        key: const Key('catchup-tank-range'),
                        style: const TextStyle(color: TecColors.textMuted),
                      ),
                    ),
                  const SizedBox(height: TecSize.gap),
                  FilledButton.tonalIcon(
                    key: const Key('catchup-low-fuel-button'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      onLowFuel();
                    },
                    icon: const Icon(Icons.local_gas_station_rounded),
                    label: const Text('Tell the group I need fuel'),
                  ),
                  if (directionsRunning) ...[
                    const SizedBox(height: TecSize.gap),
                    FilledButton.tonalIcon(
                      key: const Key('catchup-stop-button'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        onStopDirections();
                      },
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Stop catch-up directions'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Prevents an active ride from mounting the map against its legacy global
/// fallback while the ride-scoped route store is still opening.
///
/// Returning only the store for the current ride type also ensures a genuinely
/// new ride cannot inherit another ride's selected route.
@visibleForTesting
RouteStore? activeRideMapStoreWhenReady({
  required bool initializing,
  required bool isSimulation,
  required RouteStore? rideRouteStore,
  required RouteStore? simulationRouteStore,
}) {
  if (initializing) return null;
  return isSimulation ? simulationRouteStore : rideRouteStore;
}

/// What the ride map should present of the quick messages in the journal, and
/// the most urgent one per sender so their marker can say what they raised.
///
/// [ReceivedQuickMessageReducer] decides what is admissible; this decides what
/// is still *this rider's* to act on, and works out where each sender is:
///
/// * another rider's message stays until this phone acknowledges it, so a rider
///   who glances away cannot lose it;
/// * this rider's own message appears only once somebody has acknowledged it,
///   as a receipt — nobody needs their own alert read back to them;
/// * the sender's **live** fix is preferred, because where they are now is what
///   a leader turning round needs, falling back to the fix relayed with the
///   message. A rider stopped for fuel is not moving, and their location events
///   age out of the 30-minute retention band long before the two-hour message
///   does, so the relayed fix is what outlasts them.
///
/// Extracted so the decision a two-device test exercises is testable without
/// two devices (#151).
@visibleForTesting
({
  List<RideQuickMessageAlert> alerts,
  Map<String, ReceivedQuickMessage> bySender,
})
presentableQuickMessageAlerts({
  required Iterable<ReceivedQuickMessage> messages,
  required String localRiderId,
  required awareness_geo.GeoPoint? readerPosition,
  Map<String, awareness_geo.GeoPoint> livePositions = const {},
  List<awareness_geo.GeoPoint> route = const [],
}) {
  final alerts = <RideQuickMessageAlert>[];
  final bySender = <String, ReceivedQuickMessage>{};
  // The same rider saying the same thing again is one fact, not another prompt.
  // Keyed by sender and the label the rider actually reads, so someone who
  // raises `Stopped` three times is acknowledged once (#178), a `Stopped` and a
  // `Mechanical` from them stay separate because those are two things to know,
  // and a kind this build has never heard of still groups by its own words.
  final repeatsOfIndex = <({String senderRiderId, String label}), int>{};
  for (final message in messages) {
    if (message.raisedFromLocalRider) {
      if (!message.isAcknowledged) continue;
    } else {
      if (message.acknowledgedBy(localRiderId)) continue;
      bySender.putIfAbsent(message.senderRiderId, () => message);
      final key = (senderRiderId: message.senderRiderId, label: message.label);
      final existing = repeatsOfIndex[key];
      if (existing != null) {
        final kept = alerts[existing];
        alerts[existing] = RideQuickMessageAlert(
          message: kept.message,
          origin: kept.origin,
          repeats: [...kept.repeats, message],
        );
        continue;
      }
      repeatsOfIndex[key] = alerts.length;
    }
    final live = livePositions[message.senderRiderId];
    alerts.add(
      RideQuickMessageAlert(
        message: message,
        origin: QuickMessageOrigin.between(
          readerPosition: readerPosition,
          senderPosition: live ?? message.raisedAtPosition,
          route: route,
          positionIsLive: live != null,
        ),
      ),
    );
  }
  return (
    alerts: List.unmodifiable(alerts),
    bySender: Map.unmodifiable(bySender),
  );
}

/// Riders holding the Tail End Charlie role right now.
///
/// Resolved from the reconciled membership model rather than a location
/// snapshot, so a TEC who has joined but not yet reported a position still
/// counts as registered, and so the role disappearing (the TEC leaves the ride
/// or moves to another role) is picked up mid-ride without a restart. Only
/// riders still included in the live roster count: a departed TEC is no TEC.
///
/// Ride Lab drives its whole virtual group locally, so pass its roster as
/// [simulatedRiders] and it becomes the equivalent authority there.
@visibleForTesting
Set<String> registeredTecRiderIds({
  required Iterable<SimulatedRiderSnapshot>? simulatedRiders,
  required Iterable<RideParticipant> liveParticipants,
}) {
  if (simulatedRiders != null) {
    return simulatedRiders
        .where((rider) => rider.role == RideRole.tailEndCharlie)
        .map((rider) => rider.id)
        .toSet();
  }
  return liveParticipants
      .where(
        (participant) =>
            participant.role == RideRole.tailEndCharlie &&
            participant.isIncludedInLiveCount,
      )
      .map((participant) => participant.riderId)
      .toSet();
}

/// The labelled action surface embedded directly in the Ride destination.
///
/// These actions used to sit behind a hamburger on both the map and dashboard.
/// Keeping them on the page means there is no second navigation system to
/// discover, while the moving map keeps only its large riding-time controls.
/// Asks for a ride's new name (#894). Saving an empty name clears it.
class RenameRideDialog extends StatefulWidget {
  const RenameRideDialog({super.key, required this.initialName});

  final String initialName;

  @override
  State<RenameRideDialog> createState() => _RenameRideDialogState();
}

class _RenameRideDialogState extends State<RenameRideDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_name.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ride name'),
    content: TextField(
      key: const Key('rename-ride-field'),
      controller: _name,
      autofocus: true,
      maxLength: RideSession.maximumRideNameLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(
        hintText: 'Leave empty to use the ride code',
      ),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('rename-ride-save'),
        onPressed: _save,
        child: const Text('Save'),
      ),
    ],
  );
}

class _RideActionsPanel extends StatelessWidget {
  const _RideActionsPanel({
    required this.canChangeRoute,
    required this.canEditRoute,
    required this.onEditRoute,
    required this.onAlertsAndReports,
    required this.onShareSummary,
    required this.onOpenRoster,
    required this.onShareRoster,
    required this.onChangeRoute,
    required this.maneuverCount,
    required this.onShowManeuvers,
    required this.onEmergencyInfo,
    required this.onNotifications,
    required this.canManageObserverAccess,
    required this.onObserverAccess,
    required this.canShareIceInfo,
    required this.onShareIceInfo,
    required this.receivedIceShareCount,
    required this.onViewIceShares,
    required this.hasOwnPhoneNumber,
    required this.ownPhoneNumberShared,
    required this.ownPhoneNumberRecipientLabel,
    required this.onShareOwnPhoneNumber,
    required this.ridePaused,
    required this.canToggleRidePause,
    required this.onToggleRidePause,
    required this.onLeaveOrEndRide,
    this.onRideWithOthers,
    this.onRideOnAlone,
    required this.coordinationMode,
    required this.rideName,
    required this.onRenameRide,
    this.groupActions = const [],
    this.isSimulation = false,
  });

  /// Setting off together and getting back together. Empty on a solo ride.
  final List<Widget> groupActions;

  final bool isSimulation;

  /// The ride's name on this phone, or null when it is known by its code.
  final String? rideName;

  /// Renames the ride after it was created (#894).
  final VoidCallback onRenameRide;

  final bool canChangeRoute;

  /// A leader with a route can reopen it on the plan surface (#847).
  final bool canEditRoute;
  final VoidCallback onEditRoute;
  final VoidCallback onAlertsAndReports;
  final VoidCallback onShareSummary;
  final VoidCallback onOpenRoster;
  final VoidCallback onShareRoster;
  final VoidCallback onChangeRoute;
  final int maneuverCount;
  final VoidCallback onShowManeuvers;
  final VoidCallback onEmergencyInfo;
  final VoidCallback onNotifications;
  final bool canManageObserverAccess;
  final VoidCallback onObserverAccess;
  final bool canShareIceInfo;
  final VoidCallback onShareIceInfo;
  final int receivedIceShareCount;
  final VoidCallback onViewIceShares;

  /// #188. The tile is always shown, because "you have not added a number" is
  /// worth saying: a rider who never sees the control cannot know the option
  /// exists, and the emergency sheet's silence would look like a fault.
  final bool hasOwnPhoneNumber;
  final bool ownPhoneNumberShared;
  final String ownPhoneNumberRecipientLabel;
  final VoidCallback onShareOwnPhoneNumber;
  final bool ridePaused;
  final bool canToggleRidePause;
  final VoidCallback onToggleRidePause;
  final VoidCallback onLeaveOrEndRide;

  /// Solo to group, for a solo ride: the route and the ride carry on as a
  /// group ride with a code (#847). Null where it does not apply.
  final VoidCallback? onRideWithOthers;

  /// Group to solo: leave the group and keep navigating its route alone
  /// (#847). Null where it does not apply.
  final VoidCallback? onRideOnAlone;

  /// Whether this ride has anyone else in it. A solo ride is still led by the
  /// rider, so every surface that branches on "am I the leader" says group
  /// things to somebody riding alone unless it is told otherwise (#362).
  final RideCoordinationMode coordinationMode;

  @override
  Widget build(BuildContext context) {
    final hasRoute = maneuverCount > 0 || canEditRoute || canChangeRoute;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsGroup(
            title: 'Ride actions',
            children: [
              ListTile(
                key: const Key('ride-actions-alerts'),
                leading: const Icon(Icons.warning_amber_outlined),
                title: const Text('Alerts and reports'),
                subtitle: Text(
                  coordinationMode.isGroup
                      ? 'Road alerts, riders off route and traffic'
                      : 'Road alerts and traffic',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onAlertsAndReports,
              ),
              if (coordinationMode.isGroup)
                ListTile(
                  key: const Key('ride-menu-open-roster'),
                  leading: const Icon(Icons.groups_2_outlined),
                  title: const Text('Ride roster'),
                  subtitle: const Text(
                    'Who’s riding and when they last checked in',
                  ),
                  onTap: onOpenRoster,
                ),
              ...groupActions,
              ListTile(
                key: const Key('ride-menu-rename'),
                leading: const Icon(Icons.drive_file_rename_outline),
                title: Text(rideName ?? 'Name this ride'),
                subtitle: Text(
                  rideName == null
                      ? 'Known by its code until it has a name'
                      : 'Ride name on this phone and in My rides',
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: onRenameRide,
              ),
            ],
          ),
          if (hasRoute)
            SettingsGroup(
              title: 'Route',
              children: [
                if (maneuverCount > 0)
                  ListTile(
                    key: const Key('ride-menu-maneuvers'),
                    leading: const Icon(Icons.list_alt),
                    title: const Text('All turns'),
                    subtitle: Text(
                      '$maneuverCount instruction${maneuverCount == 1 ? '' : 's'} '
                      'for this route',
                    ),
                    onTap: onShowManeuvers,
                  ),
                // Edit before replace (#847): the confirmed route's start,
                // stops, drawn adjustments and options come back on the plan
                // surface, and confirming publishes a new revision to the group.
                if (canEditRoute)
                  ListTile(
                    key: const Key('ride-menu-edit-route'),
                    leading: const Icon(Icons.edit_road_outlined),
                    title: const Text('Edit route'),
                    subtitle: const Text('Start, stops and route options'),
                    onTap: onEditRoute,
                  ),
                if (canChangeRoute)
                  ListTile(
                    key: const Key('ride-menu-change-route'),
                    leading: const Icon(Icons.alt_route_outlined),
                    title: const Text('Replace route'),
                    subtitle: const Text(
                      'Plan a new destination, use a saved route, or import a GPX file',
                    ),
                    onTap: onChangeRoute,
                  ),
              ],
            ),
          SettingsGroup(
            title: 'Sharing',
            children: [
              ListTile(
                key: const Key('ride-actions-share-summary'),
                leading: const Icon(Icons.summarize_outlined),
                title: const Text('Share ride summary'),
                subtitle: const Text('Current ride details and recorded route'),
                onTap: onShareSummary,
              ),
              if (canManageObserverAccess)
                ListTile(
                  key: const Key('ride-menu-observer-access'),
                  leading: const Icon(Icons.visibility_outlined),
                  title: const Text('Share watcher link'),
                  subtitle: const Text(
                    'Private, read-only web view for a trusted contact',
                  ),
                  onTap: onObserverAccess,
                ),
              ExpansionTile(
                key: const Key('ride-more-options'),
                shape: const Border(),
                leading: const Icon(Icons.more_horiz),
                title: Text(
                  coordinationMode.isGroup
                      ? 'Contacts and notifications'
                      : 'Emergency info and notifications',
                ),
                children: [
                  if (coordinationMode.isGroup)
                    ListTile(
                      key: const Key('ride-menu-share-roster'),
                      leading: const Icon(Icons.groups_outlined),
                      title: const Text('Share rider list'),
                      subtitle: const Text(
                        'Names and roles, to paste into a group chat you create',
                      ),
                      onTap: onShareRoster,
                    ),
                  ListTile(
                    key: const Key('ride-menu-emergency-info'),
                    leading: const Icon(Icons.medical_information_outlined),
                    title: const Text('Emergency info'),
                    subtitle: const Text(
                      'Edit your details and sharing settings',
                    ),
                    onTap: onEmergencyInfo,
                  ),
                  ListTile(
                    key: const Key('ride-menu-notifications'),
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Ride notifications'),
                    subtitle: const Text(
                      'Background alert permission and preferences',
                    ),
                    onTap: onNotifications,
                  ),
                  if (coordinationMode.isGroup && canShareIceInfo)
                    ListTile(
                      key: const Key('ride-menu-share-ice-info'),
                      leading: const Icon(Icons.contact_emergency_outlined),
                      title: const Text('Share my emergency contact'),
                      subtitle: const Text(
                        'Shares it with the whole group, now',
                      ),
                      onTap: onShareIceInfo,
                    ),
                  if (coordinationMode.isGroup || ownPhoneNumberShared)
                    ListTile(
                      key: const Key('ride-menu-share-own-number'),
                      leading: const Icon(Icons.phone_forwarded_outlined),
                      title: Text(
                        ownPhoneNumberShared
                            ? 'Your number is shared'
                            : 'Share my phone number',
                      ),
                      subtitle: Text(
                        !hasOwnPhoneNumber
                            ? 'Optional. Add your number first, so they can ring you '
                                  'if you stop'
                            : ownPhoneNumberShared
                            ? 'Sent to $ownPhoneNumberRecipientLabel for this ride. '
                                  'Cleared when the ride ends'
                            : 'Gives it to $ownPhoneNumberRecipientLabel for this '
                                  'ride only',
                      ),
                      onTap: onShareOwnPhoneNumber,
                    ),
                  if (coordinationMode.isGroup || receivedIceShareCount > 0)
                    ListTile(
                      key: const Key('ride-menu-view-ice-shares'),
                      leading: Badge(
                        isLabelVisible: receivedIceShareCount > 0,
                        label: Text('$receivedIceShareCount'),
                        child: const Icon(Icons.contacts_outlined),
                      ),
                      title: const Text('Shared emergency contacts'),
                      subtitle: const Text(
                        'From other riders, for this ride only',
                      ),
                      onTap: onViewIceShares,
                    ),
                ],
              ),
            ],
          ),
          SettingsGroup(
            title: 'Pause or leave',
            children: [
              if (canToggleRidePause)
                ListTile(
                  key: const Key('ride-menu-toggle-pause'),
                  leading: Icon(ridePaused ? Icons.play_arrow : Icons.pause),
                  title: Text(ridePaused ? 'Resume ride' : 'Pause ride'),
                  subtitle: Text(
                    coordinationMode.isGroup
                        ? 'Pauses tracking and progress for the whole group'
                        : 'Pauses tracking and progress',
                  ),
                  onTap: onToggleRidePause,
                ),
              if (onRideWithOthers case final rideWithOthers?)
                ListTile(
                  key: const Key('ride-menu-ride-with-others'),
                  leading: const Icon(Icons.group_add_outlined),
                  title: const Text('Ride with others'),
                  subtitle: const Text(
                    'Make this a group ride with a code; your route comes too',
                  ),
                  onTap: rideWithOthers,
                ),
              if (onRideOnAlone case final rideOnAlone?)
                ListTile(
                  key: const Key('ride-menu-ride-on-alone'),
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Ride on alone'),
                  subtitle: const Text(
                    'Leave the group and keep navigating this route on your own',
                  ),
                  onTap: rideOnAlone,
                ),
              ListTile(
                key: const Key('ride-actions-leave-or-end'),
                leading: const Icon(Icons.logout),
                title: Text(
                  isSimulation
                      ? 'Leave simulation'
                      : coordinationMode.isGroup
                      ? 'Leave or end ride'
                      : 'End ride',
                ),
                subtitle: Text(
                  isSimulation
                      ? leaveSimulationConsequence
                      : coordinationMode.isGroup
                      ? 'Leaders can end it for everyone; other riders leave alone'
                      : 'Ends your ride and stops recording',
                ),
                onTap: onLeaveOrEndRide,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The panel under the map before a ride starts.
///
/// The map is what a gathering group looks at, so it has the whole of the screen
/// above this. The panel is what a rider at a standstill has to do next: read the
/// code out, see who is here, check the route, and **Start ride** - the widest
/// thing on the screen and the only one in the app's own colour. Names are in the
/// roster and the start confirmation says when sharing begins, so neither is
/// repeated here.
///
/// A demo has no code to read out, nobody to wait for and a route that was
/// chosen for it, so there it is **Start ride** and the way out (#933).
class _PreStartRidePanel extends StatelessWidget {
  const _PreStartRidePanel({
    required this.rideCode,
    required this.participants,
    required this.coordinationMode,
    required this.isLeader,
    required this.busy,
    required this.routeName,
    required this.onStartRide,
    required this.onChooseRoute,
    required this.onLeave,
    this.onOpenRoster,
    this.onJoinGroup,
    this.isSimulation = false,
  });

  final String rideCode;
  final List<RideParticipant> participants;
  final RideCoordinationMode coordinationMode;
  final bool isLeader;
  final bool busy;
  final String? routeName;
  final VoidCallback onStartRide;
  final VoidCallback onChooseRoute;

  /// Leaving a ride made by mistake is an ordinary thing to do, and it is here
  /// rather than in a menu (#579).
  final VoidCallback onLeave;
  final VoidCallback? onOpenRoster;
  final VoidCallback? onJoinGroup;
  final bool isSimulation;

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Material(
      key: const Key('pre-start-compact-bar'),
      color: TecColors.surface1,
      child: SafeArea(
        top: false,
        child: Padding(
          // A landscape phone is under 400 pt tall, so the row gets a little less
          // air there and exactly the same buttons.
          padding: EdgeInsets.symmetric(
            horizontal: TecSize.margin,
            vertical: landscape ? 6 : TecSize.gap,
          ),
          child: isSimulation
              ? _row(_actions())
              : landscape
              ? _row([(3, _roster()), (3, _route()), ..._actions()])
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _row([(1, _roster()), (1, _route())]),
                    const SizedBox(height: TecSize.gap),
                    _row(_actions()),
                  ],
                ),
        ),
      ),
    );
  }

  /// One row of the panel. Widths are shares of the row and the height is one
  /// number, so nothing in it can be a different size because of what it says.
  static Widget _row(List<(int, Widget)> cells) => SizedBox(
    height: TecSize.control,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (flex, cell)) in cells.indexed) ...[
          if (index > 0) const SizedBox(width: TecSize.gap),
          Expanded(flex: flex, child: cell),
        ],
      ],
    ),
  );

  /// What a rider does here: the way out, others to ride with, and **Start
  /// ride**, which is the widest and the only one in the app's own colour.
  List<(int, Widget)> _actions() {
    final join = isLeader && !coordinationMode.isGroup && !isSimulation
        ? onJoinGroup
        : null;
    // Shares of a row, so the padding only has to keep a word off the corners.
    const padding = EdgeInsets.symmetric(horizontal: 8);
    Widget word(String text) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
    return [
      (
        2,
        OutlinedButton(
          key: const Key('leave-ride-button'),
          style: OutlinedButton.styleFrom(padding: padding),
          onPressed: onLeave,
          child: word('Leave'),
        ),
      ),
      if (join != null)
        (
          3,
          OutlinedButton(
            key: const Key('join-group-before-start-button'),
            style: OutlinedButton.styleFrom(padding: padding),
            onPressed: busy ? null : join,
            child: word('Join group'),
          ),
        ),
      if (isLeader)
        (
          4,
          FilledButton(
            key: const Key('start-ride-button'),
            style: FilledButton.styleFrom(padding: padding),
            onPressed: busy ? null : onStartRide,
            child: word('Start ride'),
          ),
        )
      else
        (
          4,
          const Center(
            child: Text(
              'The leader starts the ride',
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TecColors.textMuted,
                fontSize: 16,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
    ];
  }

  /// The code to read out and how many have come, which opens who they are.
  Widget _roster() => _tile(
    icon: coordinationMode.isGroup
        ? Icons.groups_rounded
        : Icons.two_wheeler_rounded,
    onTap: coordinationMode.isGroup ? onOpenRoster : null,
    // Shrunk to fit rather than cut short: a code with its end missing is no use
    // to the rider it is being read out to.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        coordinationMode.isGroup
            ? '$rideCode · ${participants.length} here'
            : 'Solo ride',
        key: const Key('pre-start-roster'),
        maxLines: 1,
        style: _tileText.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );

  /// The route, which the leader can open.
  Widget _route() {
    final route = routeName;
    return _tile(
      key: isLeader ? const Key('pre-start-choose-route') : null,
      icon: route == null ? Icons.route_outlined : Icons.check_circle_rounded,
      iconColor: route == null ? TecColors.caution : TecColors.ok,
      enabled: !busy,
      onTap: isLeader ? onChooseRoute : null,
      child: Text(
        route ?? (isLeader ? 'Choose route' : 'No route yet'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _tileText,
      ),
    );
  }

  static const _tileText = TextStyle(
    color: TecColors.text,
    fontSize: 16,
    height: 1.15,
    fontWeight: FontWeight.w700,
  );

  /// A fact that may open something. Filled when it does, like every other
  /// button, and plain when it is only there to be read.
  static Widget _tile({
    required IconData icon,
    required Widget child,
    required VoidCallback? onTap,
    Key? key,
    Color iconColor = TecColors.text,
    bool enabled = true,
  }) => Semantics(
    button: onTap != null,
    child: Material(
      color: onTap == null ? Colors.transparent : TecColors.surface3,
      borderRadius: BorderRadius.circular(TecRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, size: 24, color: iconColor),
              const SizedBox(width: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One destination of the active ride, named once.
///
/// The navigation bar, the landscape rail and the ride menu all read this list,
/// so they cannot disagree about what exists or what it is called. That matters
/// because the ride menu is the *only* way to reach these while the rider is
/// moving (#404): a copy that drifted would strand the rider at exactly the
/// moment the bar is gone.
class RideDestination {
  const RideDestination({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  /// Position in the shell's `switch`, which differs between an ordinary ride
  /// and a simulation because Ride Lab is inserted at 1.
  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The destinations of an active ride, in bar order.
///
/// [simulation] inserts Ride Lab, which shifts everything after it — which is
/// why the index is carried rather than inferred by a caller counting.
List<RideDestination> rideDestinations({required bool simulation}) {
  var index = 0;
  RideDestination next(String label, IconData icon, IconData selectedIcon) =>
      RideDestination(
        index: index++,
        label: label,
        icon: icon,
        selectedIcon: selectedIcon,
      );
  return [
    next('Map', Icons.map_outlined, Icons.map),
    if (simulation) next('Ride Lab', Icons.science_outlined, Icons.science),
    next('Ride', Icons.two_wheeler_outlined, Icons.two_wheeler),
    next('Settings', Icons.settings_outlined, Icons.settings),
  ];
}

/// The destination a tapped push opens, as an index into [rideDestinations].
///
/// A leader's broadcast, a rider's alert (#881) or a safety push (#920) opens
/// the map, where it is shown. Safety used to open the index the old Safety tab
/// had, which became Settings when that tab went. Everything else, including a
/// category this build has never heard of, opens the Ride tab.
@visibleForTesting
int pushOpenDestinationIndex({
  required bool isSimulation,
  required PushOpenRequest request,
}) {
  final opensMap =
      request.isGroupInstruction || request.category == PushCategory.safety;
  final label = opensMap ? 'Map' : 'Ride';
  // Looked up by name: a hard-coded index is what outlived the Safety tab.
  return rideDestinations(
    simulation: isSimulation,
  ).firstWhere((destination) => destination.label == label).index;
}

enum _StartRideDecision { cancel, chooseRoute, start }

enum _MissingTecDecision { cancel, assignTec, startAnyway }

@visibleForTesting
enum RideExitDecision { cancel, leave, endForEveryone }

/// What a rider chose when riding on alone (#847).
enum RideOnAloneDecision { cancel, leave, endForEveryone }

@visibleForTesting
enum RideCompletionDecision { continueRide, endForEveryone }

@visibleForTesting
/// [isSolo] collapses the choice rather than rewording it. A rider alone has no
/// group to leave and nobody to end anything *for*: "leave only this phone" and
/// "end for everyone" are the same act, and offering both asked them to choose
/// between two descriptions of it while telling them they were about to affect
/// people who were not there (#362).
///
/// [isSimulation] collapses it further. A simulated group is nobody at all, so
/// there is one action, and nothing to say about other phones or location.
Future<RideExitDecision?> showRideExitDialog(
  BuildContext context, {
  required bool isLeader,
  bool isSolo = false,
  bool isSimulation = false,
}) => showDialog<RideExitDecision>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(
      isSimulation
          ? 'Leave this simulation?'
          : isSolo
          ? 'End this ride?'
          : isLeader
          ? 'Leave or end this ride?'
          : 'Leave this ride?',
    ),
    content: Text(
      isSimulation
          ? leaveSimulationConsequence
          : isSolo
          ? 'Your ride ends and location sharing stops on this phone.'
          : isLeader
          ? 'Leave only this phone, or end the group ride for everyone.'
          : 'Your location sharing will stop on this phone. The group ride '
                'will continue for everyone else.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext, RideExitDecision.cancel),
        child: const Text('Cancel'),
      ),
      if (isSimulation)
        FilledButton(
          key: const Key('leave-simulation'),
          onPressed: () => Navigator.pop(dialogContext, RideExitDecision.leave),
          child: const Text('Leave simulation'),
        )
      else if (!isSolo)
        TextButton(
          key: const Key('leave-only-this-phone'),
          onPressed: () => Navigator.pop(dialogContext, RideExitDecision.leave),
          child: Text(isLeader ? 'Leave only' : 'Leave ride'),
        ),
      if (isLeader && !isSimulation)
        FilledButton(
          key: const Key('end-ride-for-everyone'),
          onPressed: () =>
              Navigator.pop(dialogContext, RideExitDecision.endForEveryone),
          child: Text(isSolo ? 'End ride' : 'End for everyone'),
        ),
    ],
  ),
);

@visibleForTesting
Future<RideCompletionDecision?> showRideCompletionDialog(
  BuildContext context, {
  required RideCompletionAssessment assessment,
  required bool relayCanCarryReopen,
}) => showDialog<RideCompletionDecision>(
  context: context,
  barrierDismissible: false,
  builder: (dialogContext) => AlertDialog(
    key: const Key('ride-completion-suggestion'),
    icon: const Icon(Icons.flag_circle_outlined),
    title: const Text('Has everyone finished?'),
    content: Text(
      '${assessment.arrivedRiderCount} of ${assessment.riderCount} riders have '
      'fresh positions within ${assessment.destinationRadiusMeters.round()} m '
      'of the destination, and '
      '${(assessment.routeProgressFraction * 100).clamp(0, 100).round()}% of '
      'the route has been completed.\n\n'
      '${relayCanCarryReopen ? 'If this is wrong, the leader can resume this ride within 24 hours without changing its code.' : 'This relay cannot resume an ended ride on the other phones. Only end when the whole group is definitely finished.'}',
    ),
    actions: [
      TextButton(
        key: const Key('continue-completed-ride'),
        onPressed: () =>
            Navigator.pop(dialogContext, RideCompletionDecision.continueRide),
        child: const Text('Continue ride'),
      ),
      FilledButton(
        key: const Key('confirm-completed-ride'),
        onPressed: () =>
            Navigator.pop(dialogContext, RideCompletionDecision.endForEveryone),
        child: const Text('End for everyone'),
      ),
    ],
  ),
);

class _ActiveRideShellState extends State<ActiveRideShell>
    with WidgetsBindingObserver {
  final _mapPosition = ValueNotifier<route_domain.GeoPoint?>(null);
  final _mapNavigationPosition = ValueNotifier<MapNavigationPosition?>(null);
  final _mapOverlays = ValueNotifier<List<MapOverlayMarker>>(const []);
  final _riderTrails = ValueNotifier<List<MapOverlayTrace>>(const []);
  final _carPlayRouteProgressTracker = RouteProgressTracker();
  final _carPlayRejoinProgressTracker = RouteProgressTracker();
  final _carPlayJourneyProgressTracker = RouteJourneyProgressTracker();
  final _trailSimplifier = const TrailDisplaySimplifier();
  final _leaderStatus = ValueNotifier<LeaderRideStatus?>(null);

  /// Which way the gap to the TEC is going (#181). Owned here because a trend
  /// needs history, and this is where each leader status is computed.
  final _tecGapTrendTracker = TecGapTrendTracker();
  final _tecGapTrend = ValueNotifier<TecGapTrend>(TecGapTrend.unknown);
  String? _trendedTecRiderId;
  final _junctionMarkerOverlay = ValueNotifier<MapJunctionMarkerOverlay?>(null);
  final _enforcementAlert = ValueNotifier<EnforcementAlert?>(null);

  /// The arrival being offered to the rider, or null when there is nothing to
  /// offer. Replaces the modal that used to cover the map at the one moment a
  /// rider still needed it (#380).
  final _rideCompletionSuggestion = ValueNotifier<RideCompletionAssessment?>(
    null,
  );

  /// Quick messages the ride map should be presenting, most urgent first (#151).
  ///
  /// Already filtered to what this rider still has to act on: another rider's
  /// message drops out the moment this phone acknowledges it, and this rider's
  /// own message only appears once somebody has acknowledged it, as a receipt.
  final _quickMessageAlerts = ValueNotifier<List<RideQuickMessageAlert>>(
    const [],
  );
  final _dismissedQuickMessageInterruptIds = <String>{};
  final _dismissedQuickMessageReceiptIds = <String>{};

  // The active-ride tabs are a `switch` on the selected index, not an
  // IndexedStack, so moving to Ride details and back disposes and rebuilds the
  // map. Anything the rider has decided that lives in the map's own State is
  // therefore undone by a tab change - which is what a tester hit: cleared
  // enforcement alerts coming back, and an accepted route-start leg having to be
  // accepted again (#282). These live here because this shell outlives the tabs.
  String? _dismissedEnforcementAlertId;
  route_domain.ImportedRoute? _routeStartConnector;

  /// The voice for turn prompts.
  ///
  /// This was declared and never assigned, so it was null for the whole life of
  /// every ride and `_speakGuidance` returned at its first guard: a rider who
  /// turned spoken guidance on got silence, with the setting saved and read and
  /// nothing behind it (#361).
  ///
  /// Built eagerly now, and safely: `SpokenGuidanceSpeaker` does not touch the
  /// engine until something is actually spoken, and it checks `enabled` first,
  /// so a rider who leaves the option off still never has a speech engine
  /// initialised behind their back.
  SpokenGuidanceSpeaker? _spokenGuidance;

  /// Every staged prompt already spoken, so a stage is not repeated on each fix
  /// and the early one does not suppress the ones after it (#410).
  final _spokenGuidanceKeys = <String>{};

  /// The manoeuvre the rider was last being guided towards, and where it was.
  ///
  /// Kept so "am I clear of the junction I just went through" can be answered
  /// without new progress plumbing: it is the straight-line distance from here to
  /// there, which is what #429's clearance rule needs.
  NavigationGuidance? _currentGuidanceForSpeech;
  String? _guidanceManeuverIdentity;
  route_domain.GeoPoint? _passedManeuverPosition;
  route_domain.GeoPoint? _lastGuidanceManeuverPosition;

  /// Null unless an instrumented build has recording switched on (#419).
  ///
  /// Held rather than consulted through the controller on every fix so the
  /// hot paths below are one null check, not a preference read: the recorder
  /// must not change the timing it exists to measure.
  RideDiagnosticsRecorder? _diagnostics;

  /// Keeps the stored copy of [_diagnostics] in step (#456).
  ///
  /// Built lazily rather than in `initState` because it is keyed on the ride id,
  /// and a shell can exist before its session does.
  RideDiagnosticsLogWriter? _diagnosticsWriter;

  /// Completes once the stored log for this ride has been read back and folded
  /// into [_diagnostics] (#855). The writer waits for it: a recorder that has not
  /// yet seen the earlier log would replace the whole file with the few entries it
  /// has.
  Future<void>? _diagnosticsReady;

  /// Which route delivered each update from the other riders (#855), for the
  /// roster, the Bluetooth card, the ended-ride verdict and the diagnostics log.
  /// Null in a solo ride, which has no other riders to hear from.
  TransportEvidenceLedger? _transportEvidence;
  final _trailRecorder = RiderTrailRecorder();
  final _riderTravelDirections = <String, RiderTravelDirection>{};
  final _publishedEventIds = <String>{};
  final _warnings = <String>{};
  static const _backgroundLocationWarning =
      'Background GPS is limited. In iPhone Settings, allow Location → Always '
      'before using another navigation app; otherwise your group position and '
      'recorded trail may pause.';
  final _rideCompletionDetector = RideCompletionDetector();
  bool _completionPromptedForArrival = false;

  /// Progress along the active route, used only to arm the automatic ride end.
  ///
  /// Deliberately the shell's own tracker rather than the map's: completion has
  /// to work when the map is not the visible tab, and the map's tracker is tied
  /// to that widget's lifecycle. Both are monotonic and fed the same fixes, so
  /// they agree.
  final _completionProgressTracker = RouteProgressTracker();
  late final ManagedRouteRejoinPlanner _managedRejoinPlanner;
  late final RouteRejoinPlanner _rejoinPlanner;
  Future<void> _rejoinChain = Future.value();
  String? _rejoinGuidance;
  bool _rejoinRecalculationAnnounced = false;
  final _rejoinNavigationRoute = ValueNotifier<route_domain.ImportedRoute?>(
    null,
  );

  /// Recorded travelled trails and, separately, the local rider's advisory
  /// rejoin breadcrumb (#102). They share the map's one trail channel so the
  /// rejoin route inherits the same palette table and layer ordering, but they
  /// are composed apart because a rejoin route is not recorded history: it must
  /// survive a trail refresh and be dropped the moment the rider is back on
  /// route.
  List<MapOverlayTrace> _recordedTrailTraces = const [];
  MapOverlayTrace? _rejoinTrace;

  /// Issue #128 part 2. Other riders' rejoin breadcrumbs, which only ever reach
  /// the leader's own map: they are relayed addressed to the leader, and the
  /// reducer drops anything this phone is not the recipient of. Held apart from
  /// [_recordedTrailTraces] for the same reason the local rejoin route is —
  /// they are intent, not recorded history.
  List<MapOverlayTrace> _sharedRejoinTraces = const [];

  /// Directions the rider asked for from "Catch up to group". They stand in for
  /// the automatic rejoin route until the rider gets there or stops them.
  route_domain.ImportedRoute? _catchupLeg;
  RouteRejoinPlan? _lastRejoinPlan;
  bool _catchupRouting = false;
  BikeFuelRangeProfile? _fuelRange;
  bool _localReadyToRoll = false;
  List<LiveRiderPresence> _latestLivePresence = const [];
  final Set<String> _readinessTrackedRiderIds = {};

  /// Tracks parked state and live ready-to-roll check-ins across the group.
  final _readiness = GroupReadinessTracker();

  /// Here because the map goes with its tab, and the rain does not.
  final _rainLock = RainLockController();
  HandlebarControllerPreferences? _savedHandlebarPreferences;
  CrashDetectionPreferences? _savedCrashDetection;
  RideCrashMonitor? _crashMonitor;

  /// The tab the preferences were last read for. Null before the first.
  int? _riderPreferencesReadFor;
  SpokenAudioMode? _modeBeforeMute;
  final _leaderTecAudio = LeaderTecAudioAlertPolicy();

  final _autoDayNight = AutoDayNightEvaluator();

  /// What the sun, and the light where there is a sensor, last said. Null until
  /// there is a position to work it out for.
  bool? _autoDark;

  /// Bounds how often the local rider's rejoin plan is relayed, independently of
  /// how often #102 recomputes it locally.
  final _rejoinRelayGate = RejoinRouteRelayGate();

  /// TEC requests this phone has already put in front of the rider, so an
  /// unanswered request does not reopen its dialog on every rebuild.
  final _promptedTecRequestIds = <String>{};
  bool _tecRequestPromptOpen = false;

  SituationalAwarenessController? _awarenessController;

  /// The bundled fixed-camera layer, read once and kept for the life of the
  /// shell. A missing or unreadable asset leaves this an empty catalogue rather
  /// than failing the ride: no camera warnings is a degraded ride, no ride is
  /// not.
  FixedSpeedCameraCatalogue? _fixedSpeedCameras;
  RoadJurisdictionCatalogue _roadJurisdictions =
      RoadJurisdictionCatalogue.empty;
  bool _roadJurisdictionsReady = false;
  final _cockpit = RideMapCockpitBridge();
  CarPlayBridge? _carPlayBridge;
  String? _carPlayMapStyleJson;
  late final http.Client _carPlayRoutingClient;
  late final DestinationRoutePlanner _carPlayDestinationPlanner;
  final _carPlayRoutePreview = CarPlayRoutePreviewTransaction();
  ForegroundLocationController? _locationController;
  MarkerAssistanceController? _markerAssistanceController;
  NearbyRelayController? _relayController;
  InternetRelayController? _internetRelayController;
  ObserverAccessController? _observerAccessController;
  RidePushNotificationController? _pushNotificationController;
  PreStartPresenceController? _preStartPresenceController;
  SharedPreferencesInternetCursorStore? _internetCursorStore;
  RideSimulationController? _simulationController;
  RelayTrafficRerouteProvider? _trafficRerouteProvider;
  SharedPreferences? _trafficReroutePreferences;
  InMemoryRouteStore? _simulationRouteStore;
  RouteStore? _rideRouteStore;
  StreamSubscription<RideEvent>? _receivedEventSubscription;
  StreamSubscription<RideEvent>? _internetReceivedEventSubscription;
  StreamSubscription<PushOpenRequest>? _pushOpenSubscription;
  Timer? _stalenessTimer;
  Timer? _externalHazardTimer;
  Timer? _simulationAwarenessTimer;
  Timer? _markerExitChromeTimer;
  int _observedNearbyPublishEventCount = -1;
  bool _nearbyPublishWorkPending = true;
  bool _nearbyPublishInFlight = false;
  String? _routeFingerprint;
  String? _trailLifecycleFingerprint;
  String? _appliedAuthoritativeRouteRevision;
  String? _simulationRouteFingerprint;
  route_domain.ImportedRoute? _activeRoute;
  NavigationGuidance? _latestNavigationGuidance;
  bool _carPlayGuidanceSuppressed = false;
  TrafficRerouteSuppression? _trafficRerouteSuppression;
  String? _lastTrafficOfferFingerprint;
  String? _trafficRerouteError;
  int _routeGeneration = 0;
  int _selectedIndex = 0;
  Object? _changeRouteRequestToken;
  Object? _editRouteRequestToken;
  PickedGpxFile? _pendingSharedGpxFile;
  PendingInAppRoute? _pendingInAppRoute;
  int _handledAutomaticMarkerActivation = 0;
  int _handledAutomaticMarkerRideOffActivation = 0;
  DateTime? _lastSimulationNavigationUpdateAt;
  DateTime? _lastSimulationOverlayUpdateAt;
  LocationSample? _latestObserverLocationSample;

  /// Decides which device fixes become durable position reports (#166).
  ///
  /// It gates the journal only. The observer snapshot and the ephemeral presence
  /// channel above it see every fix, so a rider stays continuously visible while
  /// the expensive half of reporting follows distance travelled.
  final PositionReportGate _positionReportGate = PositionReportGate();
  bool _loading = true;
  bool _relayConfigured = false;
  bool _publishingRouteChange = false;
  bool _rideEndHandled = false;
  bool _holdingNavigationChromeForMarkerExit = false;
  bool _autoEndingRide = false;
  bool _simulationPausedByRide = false;
  bool _trafficRerouting = false;
  bool _observedRideStarted = false;
  bool _localRideStartInProgress = false;
  bool _rideStartFlowInProgress = false;
  RideRole? _lastPushRole;
  RideLocationLifecycleController? _rideLocationLifecycle;

  /// Stops this phone sharing the rider's position once the group has plainly
  /// finished with them and nobody ended the ride (#859). Null for a solo ride,
  /// Ride Lab and the headless surfaces, none of which share with a group.
  LocationSharingCoordinator? _sharing;

  bool get _isSimulation => widget.rideController.session?.isSimulation == true;

  /// The bundled route this simulation rides (#934): the rider's last choice.
  DemoRoute get _demoRoute =>
      widget.demoRouteChoice?.current ?? DemoRoutes.fallback;

  /// The ride this shell was opened for. The app keys each shell by ride.
  String? _rideId;

  @override
  void initState() {
    super.initState();
    _rideId = widget.rideController.session?.rideId;
    WidgetsBinding.instance.addObserver(this);
    // Headless and test surfaces have no audio to speak through, and must not
    // construct a platform speech engine.
    if (rideDiagnosticsTransition(
          switchedOn: widget.rideDiagnostics?.isOn ?? false,
          hasRecorder: false,
          isRecording: false,
          rideEnded: widget.rideController.rideEnded,
        ) ==
        RideDiagnosticsTransition.start) {
      _startDiagnostics(rideDiagnosticsStartedNote);
    }
    // Read on every change, not once here: the switch used to be sampled in
    // `initState` alone, so turning recording on mid-ride — through the ride
    // menu, the door closest to hand while riding — showed it on and recorded
    // nothing (#457).
    widget.rideDiagnostics?.addListener(_onRideDiagnosticsChanged);
    if (widget.enableNativeServices && widget.spokenGuidance != null) {
      _spokenGuidance = SpokenGuidanceSpeaker(
        widget.spokenGuidance!.createEngine(
          onOutput: _recordSpeechOutput,
          onLifecycle: _recordSpeechLifecycle,
        ),
      );
      widget.spokenGuidance!.addListener(_onSpokenGuidanceChanged);
    }
    _observedRideStarted =
        widget.rideController.rideStarted && !widget.rideController.rideEnded;
    if (_observedRideStarted) unawaited(_prepareSpokenGuidanceIfNeeded());
    // Issue #102: advisory off-route rejoin routing. Uses the same documented
    // OSRM configuration as the rest of the app; when it is unreachable the
    // planner degrades to the plain "you are off route by X" message.
    _managedRejoinPlanner = ManagedRouteRejoinPlanner.osrm(
      routingBaseUrl: RoutingConfiguration.fromEnvironment().routingBaseUrl,
      distanceUnit: widget.distanceUnits.value,
    );
    _rejoinPlanner = _managedRejoinPlanner.planner;
    final carPlayRouting = RoutingConfiguration.fromEnvironment();
    _carPlayRoutingClient = http.Client();
    _carPlayDestinationPlanner = DestinationRoutePlanner(
      loadBikeProfile: BikeProfileStore.load,
      searchService: buildDestinationSearchService(
        client: _carPlayRoutingClient,
        configuration: carPlayRouting,
      ),
      routingService: buildPlanningRoutingService(
        client: _carPlayRoutingClient,
        configuration: carPlayRouting,
      ),
    );
    widget.rideController.addListener(_onRideControllerChanged);
    _mapNavigationPosition.addListener(_onRiderMoved);
    widget.ambientLux?.addListener(_refreshAutoDark);
    if (widget.accelerationG case final acceleration?) {
      _crashMonitor = RideCrashMonitor(
        accelerationG: acceleration,
        isEnabled: () =>
            (widget.crashDetection ?? _savedCrashDetection)?.enabled ?? false,
        isRiding: () =>
            !_isSimulation &&
            widget.rideController.rideStarted &&
            !widget.rideController.rideEnded,
        onCountdown: () => unawaited(_askAfterCrash()),
        onEscalated: () => unawaited(_sendCrashSos()),
      );
      widget.crashDetection?.addListener(_crashMonitor!.update);
      _crashMonitor!.update();
    }
    unawaited(_loadRiderPreferences());
    widget.sharedRoutes.addListener(_onSharedRoutesChanged);
    _capturePlannerLinkError();
    if (widget.sharedRoutes.pending case final file?) {
      if (widget.rideController.isLocalRideLeader) {
        _selectedIndex = 0;
        _changeRouteRequestToken = Object();
        _pendingSharedGpxFile = file;
      } else {
        _warnings.add(RouteAuthority.groupRouteRefusal);
      }
      _clearSharedRoutePending();
    } else if (widget.sharedRoutes.pendingInAppRoute case final route?) {
      if (widget.rideController.isLocalRideLeader) {
        _selectedIndex = 0;
        _changeRouteRequestToken = Object();
        _pendingInAppRoute = route;
      } else {
        _warnings.add(RouteAuthority.groupRouteRefusal);
      }
      _clearSharedRoutePending();
    }
    unawaited(_loadRoadJurisdictions());
    unawaited(_initialize());
    _cockpit.addListener(_publishCockpit);
    _carPlayBridge = CarPlayBridge(
      onSkipNextStopRequested: _cockpit.skipNextStop,
      onRejoinRouteRequested: _cockpit.rejoinRoute,
      onEmergencyTriggered: _sendEmergencyMapAlert,
      onLeaveRequested: _leaveRide,
      onHazardReported: _reportHazardFromMap,
      onTecRoleAnswered: _answerTecRoleRequestFromCarPlay,
      onRideStartRequested: _startPreparedRideFromCarPlay,
      onDestinationSearch: _searchCarPlayDestinations,
      onDestinationSelected: _planCarPlayDestination,
      onDestinationPreviewRequested: _previewCarPlayDestination,
      onDestinationPreviewCommitted: _commitCarPlayDestinationPreview,
      onDestinationPreviewCancelled: _cancelCarPlayDestinationPreview,
      onNavigationCancelRequested: _cancelNavigationFromCarPlay,
      onAndroidAutoNavigationHostEvent: _handleAndroidAutoNavigationHostEvent,
      onStateRequested: () async {
        if (!mounted) return;
        _updateMapOverlays(updateDerivedState: false);
      },
    );
  }

  Future<void> _loadRoadJurisdictions() async {
    final catalogue = await bundledRoadJurisdictions();
    if (!mounted) return;
    _roadJurisdictions = catalogue;
    _roadJurisdictionsReady = catalogue.jurisdictions.isNotEmpty;
    if (_roadJurisdictionsReady) {
      _awarenessController?.updateRoadJurisdictions(catalogue);
    }
    _schedulePublish();
    setState(() {});
  }

  void _observeAutomaticRoadUnits(route_domain.GeoPoint? position) {
    if (position == null ||
        widget.distanceUnits.roadJurisdiction?.contains(
              latitude: position.latitude,
              longitude: position.longitude,
            ) ==
            true) {
      return;
    }
    unawaited(
      widget.distanceUnits.observeRoadPosition(
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
  }

  /// A GPX file can arrive (via the platform's "Open in..." delivery) while
  /// this ride is already on screen - e.g. resuming from background. Reuses
  /// the same request path as the Ride page's "Change route", just with the
  /// file already in hand instead of asking the map to show its picker.
  void _onSharedRoutesChanged() {
    if (!mounted) return;
    final warningAdded = _capturePlannerLinkError();
    final file = widget.sharedRoutes.pending;
    final inAppRoute = widget.sharedRoutes.pendingInAppRoute;
    if (file == null && inAppRoute == null) {
      if (warningAdded) setState(() {});
      return;
    }
    if (!widget.rideController.isLocalRideLeader) {
      _warnings.add(RouteAuthority.groupRouteRefusal);
      _clearSharedRoutePending();
      setState(() {});
      return;
    }
    setState(() {
      _selectedIndex = 0;
      _changeRouteRequestToken = Object();
      _pendingSharedGpxFile = file;
      _pendingInAppRoute = inAppRoute;
    });
    _clearSharedRoutePending();
  }

  bool _capturePlannerLinkError() {
    if (widget.sharedRoutes.plannerLinkStatus != PlannerLinkStatus.error) {
      return false;
    }
    final message = widget.sharedRoutes.plannerLinkMessage;
    if (message == null) return false;
    final code = widget.sharedRoutes.plannerLinkCode;
    return _warnings.add(
      'Shared route link: $message'
      '${code == null ? '' : ' You can still enter code $code from Replace route → Load a planned route.'}',
    );
  }

  /// Deferred a frame so this never calls notifyListeners() back into
  /// SharedRouteController from inside its own listener dispatch (this method
  /// runs either from that listener, or from initState before the first
  /// frame - neither is a safe place to notify synchronously).
  void _clearSharedRoutePending() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.sharedRoutes.clearPending();
    });
  }

  Future<void> _initialize() async {
    route_domain.ImportedRoute? route;
    var publishStoredLeaderRoute = false;
    if (_isSimulation) {
      try {
        route = await BundledDemoRouteLoader(_demoRoute).load();
        _simulationRouteStore = InMemoryRouteStore(route);
        _warnings.add(
          'Ride Lab is isolated: device GPS, internet relay and nearby radios '
          'are disabled.',
        );
      } on Object catch (error) {
        _warnings.add('The simulation route could not be loaded: $error');
      }
    } else if (widget.enableNativeServices) {
      try {
        final session = widget.rideController.session;
        if (session != null) {
          _rideRouteStore = await JsonFileRouteStore.openForRide(
            session.rideId,
          ).timeout(_localRouteRestoreTimeout);
          route = await _rideRouteStore!.loadActiveRoute().timeout(
            _localRouteRestoreTimeout,
          );
          final authoritative = widget.rideController.authoritativeRouteState;
          _appliedAuthoritativeRouteRevision = authoritative.revisionId;
          if (authoritative.hasDecision) {
            route = authoritative.route;
            if (route == null) {
              await _rideRouteStore!.clearActiveRoute();
            } else {
              await _rideRouteStore!.saveActiveRoute(route);
            }
          } else if (session.role != RideRole.lead) {
            route = null;
            await _rideRouteStore!.clearActiveRoute();
          } else {
            publishStoredLeaderRoute = route != null;
          }
        }
      } on Object catch (error) {
        // Never fall back to the legacy app-wide route file. A failed
        // ride-scoped store should leave this ride empty instead of reviving
        // a route chosen for an earlier ride.
        _rideRouteStore = InMemoryRouteStore();
        _warnings.add('Route storage could not be opened: $error');
        final authoritative = widget.rideController.authoritativeRouteState;
        _appliedAuthoritativeRouteRevision = authoritative.revisionId;
        if (authoritative.hasDecision) route = authoritative.route;
      }
    }

    _activeRoute = route;
    if (!mounted) return;

    // The map depends only on its ride-scoped route store. It must not leave a
    // full-screen spinner up while GPS, push, internet presence or nearby
    // transport start in the background. This frame is the escape hatch for a
    // transport plugin that never returns on a particular Android phone
    // (#209).
    setState(() => _loading = false);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    try {
      await _initializeTrafficRerouting();
    } on Object catch (error) {
      _warnings.add('Traffic preferences could not be restored: $error');
    }
    try {
      await _replaceAwarenessController(route);
    } on Object catch (error) {
      _warnings.add('Ride map history could not be restored: $error');
    }
    if (_isSimulation) {
      try {
        await _replaceSimulationController(route);
      } on Object catch (error) {
        _warnings.add('Ride Lab could not be restored: $error');
      }
    }
    if (publishStoredLeaderRoute && route != null) {
      try {
        await widget.rideController.publishRoute(route);
        _appliedAuthoritativeRouteRevision =
            widget.rideController.authoritativeRouteState.revisionId;
      } on Object catch (error) {
        _warnings.add('The stored group route could not be published: $error');
      }
    }
    if (!mounted) return;

    if (widget.enableNativeServices && !_isSimulation) {
      final session = widget.rideController.session;
      final groupRide = widget.rideController.coordinationMode.isGroup;
      if (groupRide && session?.role == RideRole.lead) {
        try {
          await widget.rideController.publishRideCode();
        } on RideCodeDirectoryException catch (error) {
          _warnings.add('Ride code is not ready yet: ${error.message}');
        }
      }
      _stalenessTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        widget.rideController.refreshMembershipFreshness();
        final awareness = _awarenessController;
        if (awareness != null) unawaited(awareness.refreshStaleness());
        _recordTransportSummaryIfDue();
        // A parked bike sends no fixes, and the sun sets all the same.
        _refreshAutoDark();
      });
      _externalHazardTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        final awareness = _awarenessController;
        if (awareness != null) {
          unawaited(awareness.refreshExternalHazards());
        }
      });
      // GPS can be ready before push registration and the presence transport.
      RiderLocation? pendingFix;
      final locationController = ForegroundLocationController(
        DeviceLocationSource(),
        (sample) async {
          _crashMonitor?.observeFix(
            speedMetersPerSecond: sample.speedMetersPerSecond,
          );
          _latestObserverLocationSample = sample;
          _publishObserverSnapshot();
          // Every fix is shown to the sharing guard, paused or not, because that
          // is how it knows whether the rider is still moving. What a paused
          // guard refuses is publishing: nothing below leaves the phone (#859).
          _sharing?.observeFix(sample);
          if (_sharing?.isPaused ?? false) return;
          // One decision, taken once, for both halves of reporting: distance
          // travelled, a turn, or the keep-alive timer (#166).
          final reported = _positionReportGate.consider(sample);
          // Every fix goes to the ephemeral presence channel, in both phases,
          // so this rider stays continuously visible to the group. The durable
          // journal still only receives post-start fixes.
          final currentSession = widget.rideController.session;
          if (currentSession != null && groupRide) {
            final fix = RiderLocation(
              riderId: currentSession.localRiderId,
              displayName: currentSession.displayName,
              role: currentSession.role,
              sample: sample,
              receivedAt: DateTime.now(),
              motorcycleStyle: currentSession.motorcycleStyle,
              riderSymbol: currentSession.riderSymbol,
              riderColor: currentSession.riderColor,
            );
            final presence = _preStartPresenceController;
            if (presence == null) {
              pendingFix = fix;
            } else {
              // A withheld fix still goes out on the next keep-alive.
              presence.updateLocalPosition(
                fix,
                publishImmediately: reported != null,
              );
            }
          }
          final startedAt = widget.rideController.rideStartedAt;
          if (startedAt == null || sample.recordedAt.isBefore(startedAt)) {
            return;
          }
          // A withheld fix is not a lost fix: the presence channel above has it,
          // so the only thing not happening here is a journal event nobody
          // needed.
          if (reported == null) return;
          final awareness = _awarenessController;
          if (awareness != null) {
            await awareness.recordLocalLocation(sample);
          }
        },
        onSampleError: (error, stackTrace) {
          if (kDebugMode) {
            debugPrint(
              'Could not persist a location update; continuing: '
              '$error\n$stackTrace',
            );
          }
          final added = _warnings.add(
            'A location update could not be saved. Live GPS is continuing.',
          );
          if (added && mounted) setState(() {});
        },
      );
      _locationController = locationController;
      _rideLocationLifecycle = RideLocationLifecycleController(
        locationController.stop,
        locationController.refreshIfAuthorized,
        locationController.restartAfterForegroundResume,
      );
      if (groupRide) _startLocationSharing();
      locationController.addListener(_onDeviceLocationChanged);
      try {
        await locationController.initialize();
      } on Object catch (error) {
        _warnings.add('Location capability check failed: $error');
      }
      if (widget.rideController.rideStarted &&
          !widget.rideController.rideEnded) {
        await _resumeLocationForActiveRide();
      } else {
        await _refreshLocationForPreStartMap();
      }

      if (session != null) {
        final cursorStore = SharedPreferencesInternetCursorStore();
        _internetCursorStore = cursorStore;
        // Only where there are other riders to hear from (#855). Built before
        // either route so that both report into the same one.
        final evidence = groupRide
            ? TransportEvidenceLedger(localRiderId: session.localRiderId)
            : null;
        _transportEvidence = evidence;
        final internetRelayController = InternetRelayController(
          InternetRelayWorker(
            api: HttpInternetRelayClient(
              configuration: InternetRelayConfiguration.fromEnvironment(),
              client: http.Client(),
            ),
            eventStore: widget.eventStore,
            cursorStore: cursorStore,
            evidence: evidence,
          ),
        );
        _internetRelayController = internetRelayController;
        internetRelayController.addListener(_onInternetStatusChanged);
        _internetReceivedEventSubscription = internetRelayController
            .receivedEvents
            .listen(
              (event) =>
                  _onReceivedEvent(event, RideTransportEvidence.internetRelay),
            );
        await internetRelayController.start(session);
        final observerConfiguration =
            ObserverAccessConfiguration.fromEnvironment();
        if (observerConfiguration.configurationError == null) {
          _observerAccessController = ObserverAccessController(
            HttpObserverAccessClient(
              configuration: observerConfiguration,
              client: http.Client(),
            ),
            const SecureObserverGrantStore(),
          );
          await _observerAccessController!.attach(session);
          if (_observerAccessController!.hasActiveGrants) {
            await locationController.resumeIfAuthorized();
            _publishObserverSnapshot();
          }
        }
        if (groupRide) {
          final pushNotificationController = RidePushNotificationController(
            tokenSource:
                widget.pushTokenSource ??
                NativePushTokenSource(
                  NativePushConfiguration.fromEnvironment(),
                ),
            registrationApi:
                widget.pushRegistrationApi ??
                HttpPushRegistrationClient(
                  configuration: InternetRelayConfiguration.fromEnvironment(),
                  client: http.Client(),
                ),
            preferencesStore: await SharedPreferences.getInstance(),
          );
          _pushNotificationController = pushNotificationController;
          pushNotificationController.addListener(
            _onPushNotificationStatusChanged,
          );
          _pushOpenSubscription = pushNotificationController.openedNotifications
              .listen(_onPushNotificationOpened);
          await pushNotificationController.start(session);
          _lastPushRole = session.role;
          await _startGroupPresence(
            session,
            widget.preStartPresenceApi ??
                HttpPreStartPresenceClient(
                  configuration: InternetRelayConfiguration.fromEnvironment(),
                  client: http.Client(),
                ),
            evidence: evidence,
            initialPosition: (_sharing?.isPaused ?? false) ? null : pendingFix,
          );
          pendingFix = null;
        }
      }
      if (groupRide && session != null && session.inviteSecret.length >= 16) {
        final relayController = NearbyRelayController(
          RelayEngine(
            transport: NativeNearbyTransport(),
            eventStore: widget.eventStore,
            queue: SqliteRelayQueue(),
            evidence: _transportEvidence,
          ),
        );
        _relayController = relayController;
        relayController.addListener(_onNearbyStatusChanged);
        _receivedEventSubscription = relayController.receivedEvents.listen(
          (event) => _onReceivedEvent(event, RideTransportEvidence.nearbyRelay),
        );
        try {
          await relayController.start(session);
          _relayConfigured = true;
          await _preStartPresenceController?.attachNearby(relayController);
        } on Object catch (error) {
          _warnings.add('Nearby relay could not start: $error');
        }
      }
    } else if (!_isSimulation &&
        widget.preStartPresenceApi != null &&
        widget.rideController.coordinationMode.isGroup &&
        widget.rideController.session != null) {
      final session = widget.rideController.session!;
      await _startGroupPresence(
        session,
        widget.preStartPresenceApi!,
        initialPosition: _awarenessController?.localLocation,
      );
    }

    if (!mounted) return;
    if (widget.rideController.rideEnded) {
      await _handleRideEnded();
    }
    _schedulePublish();
  }

  /// Route storage is local and normally opens in milliseconds. If the
  /// platform file-service call itself wedges, fall back to an empty in-memory
  /// store so the rider gets controls rather than an indefinite map spinner.
  static const _localRouteRestoreTimeout = Duration(seconds: 2);

  Future<void> _initializeTrafficRerouting() async {
    if (_isSimulation || !widget.enableNativeServices) return;
    _trafficRerouteProvider = RelayTrafficRerouteProvider(
      configuration: InternetRelayConfiguration.fromEnvironment(),
    );
    final preferences = await SharedPreferences.getInstance();
    _trafficReroutePreferences = preferences;
    final value = preferences.getString(_trafficRerouteSuppressionKey);
    if (value == null) return;
    final suppression = TrafficRerouteSuppression.tryDecode(value);
    if (suppression == null || !suppression.until.isAfter(DateTime.now())) {
      await preferences.remove(_trafficRerouteSuppressionKey);
      return;
    }
    _trafficRerouteSuppression = suppression;
  }

  String get _trafficRerouteSuppressionKey =>
      'traffic-reroute-suppression:'
      '${widget.rideController.session?.rideId ?? 'none'}';

  /// Publishes a rider's own alert to the group (#849).
  ///
  /// Reported as [HazardSeverity.serious] so it reaches the same advance
  /// warning the provider feed drives; the shorter enforcement expiry in
  /// [HazardExpiryPolicy] keeps a moved-on van from warning riders all day.
  Future<void> _reportHazardFromMap(HazardType type) async {
    final awareness = _awarenessController;
    if (awareness == null) {
      throw const FormatException('This ride is not tracking hazards yet.');
    }
    await awareness.reportHazard(type: type, severity: HazardSeverity.serious);
  }

  bool get _enforcementReportsAllowed {
    if (!_roadJurisdictionsReady) return false;
    final position = _mapPosition.value;
    if (position != null) {
      final code = _roadJurisdictions
          .resolve(latitude: position.latitude, longitude: position.longitude)
          ?.countryCode;
      return enforcementPolicyForCountry(code) ==
          EnforcementAlertPolicy.allowed;
    }
    return !(_activeRoute?.allPoints.any((point) {
          final code = _roadJurisdictions
              .resolve(latitude: point.latitude, longitude: point.longitude)
              ?.countryCode;
          return enforcementPolicyForCountry(code) !=
              EnforcementAlertPolicy.allowed;
        }) ??
        false);
  }

  List<HazardReport> get _trafficRerouteHazards {
    if (!widget.rideController.isLocalRideLeader ||
        !widget.rideController.rideStarted ||
        _activeRoute == null) {
      return const [];
    }
    final now = DateTime.now();
    final hazards =
        _awarenessController?.activeHazards
            .where(
              (hazard) =>
                  hazard.source == HazardSource.externalProvider &&
                  hazard.providerId == 'tomtom-traffic' &&
                  // Enforcement is warned about, never routed around: a camera
                  // is not an obstruction and the group's route is not the
                  // place to act on one.
                  !enforcementHazardTypes.contains(hazard.type) &&
                  hazard.severity.index >= HazardSeverity.serious.index,
            )
            .take(10)
            .toList(growable: false) ??
        const <HazardReport>[];
    if (hazards.isEmpty) return hazards;
    if (_trafficRerouteSuppression?.suppresses(hazards, now) == true) {
      return const [];
    }
    return hazards;
  }

  Future<void> _dismissTrafficAlternative() async {
    final hazards = _trafficRerouteHazards;
    if (hazards.isEmpty) return;
    await _suppressTrafficIncidents(hazards);
    if (mounted) {
      setState(() {
        _trafficRerouteError = null;
        _lastTrafficOfferFingerprint = null;
      });
    }
  }

  Future<void> _suppressTrafficIncidents(List<HazardReport> hazards) async {
    if (hazards.isEmpty) return;
    final suppression = TrafficRerouteSuppression.forHazards(hazards);
    _trafficRerouteSuppression = suppression;
    await _trafficReroutePreferences?.setString(
      _trafficRerouteSuppressionKey,
      suppression.encode(),
    );
  }

  Future<void> _reviewTrafficAlternative() async {
    if (_trafficRerouting) return;
    final provider = _trafficRerouteProvider;
    final route = _activeRoute;
    final hazards = _trafficRerouteHazards;
    if (provider == null || route == null || hazards.isEmpty) return;
    setState(() {
      _trafficRerouting = true;
      _trafficRerouteError = null;
    });
    try {
      final preview = await provider.preview(
        route: route,
        currentPosition: _mapPosition.value,
        hazards: hazards,
      );
      if (!mounted) return;
      final formatter = MeasurementFormatter(widget.distanceUnits.value);
      final distanceDelta = preview.distanceDeltaMeters;
      final durationDelta = preview.durationDelta;
      final comparison =
          '${distanceDelta >= 0 ? '+' : '−'}'
          '${formatter.distance(distanceDelta.abs())}; '
          '${durationDelta.isNegative ? 'saves' : 'adds'} '
          '${_trafficDurationLabel(durationDelta.abs())}.';
      final action = await RouteReviewScreen.show(
        context,
        route: preview.route,
        distanceUnit: widget.distanceUnits.value,
        basemapConfiguration: BasemapConfiguration.fromEnvironment()
            .forBrightness(
              dark: _resolveDarkMap(),
              restrainedLightStyle:
                  widget.mapStyleMode.dayStyle == DayMapStyle.restrained,
            ),
        distanceMeters: preview.alternativeDistanceMeters,
        duration: preview.alternativeDuration,
        previousRoute: route,
        warnings: [
          hazards.first.details ??
              '${hazards.first.type.label} may affect the current route.',
          'TomTom traffic alternative: $comparison',
          if (preview.trafficDelaySaved > Duration.zero)
            'Estimated live-traffic delay avoided: '
                '${_trafficDurationLabel(preview.trafficDelaySaved)}.',
          'The current group route remains authoritative until you confirm.',
        ],
      );
      if (action != RouteReviewAction.confirm || !mounted) return;
      final previousRevision =
          widget.rideController.authoritativeRouteState.revisionNumber;
      await _handleRouteChanged(preview.route);
      final published = widget.rideController.authoritativeRouteState;
      if (published.revisionNumber <= previousRevision ||
          published.route?.id != preview.route.id) {
        _activeRoute = route;
        await _replaceAwarenessController(route);
        await _rideRouteStore?.saveActiveRoute(route);
        throw const FormatException(
          'The traffic alternative could not be published. '
          'The current route has been restored.',
        );
      }
      await _suppressTrafficIncidents(hazards);
      if (mounted) {
        setState(() {
          _lastTrafficOfferFingerprint = null;
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _trafficRerouteError = error.message);
    } on Object {
      if (mounted) {
        setState(() {
          _trafficRerouteError =
              'The traffic alternative could not be calculated. '
              'The current route has not changed.';
        });
      }
    } finally {
      if (mounted) setState(() => _trafficRerouting = false);
    }
  }

  Future<void> _replaceAwarenessController(
    route_domain.ImportedRoute? route, {
    bool notify = true,
  }) async {
    final fingerprint = route == null
        ? 'none'
        : '${route.id}:${route.importedAt.toUtc().toIso8601String()}:'
              // The marker review decides which decision points the live
              // detector may suggest, so rejecting one has to rebuild it (#179).
              '${route.pathPointCount}:${route.markerReview.signature}';
    final lifecycleFingerprint =
        widget.rideController.rideStartedAt?.toUtc().toIso8601String() ??
        'open';
    final effectiveFingerprint =
        '$fingerprint:$lifecycleFingerprint:'
        '${widget.rideController.coordinationMode.name}';
    if (_awarenessController != null &&
        effectiveFingerprint == _routeFingerprint) {
      return;
    }
    final generation = ++_routeGeneration;
    final session = widget.rideController.session;
    if (session == null) return;

    final routeSegments =
        route?.paths
            .where((path) => path.points.length >= 2)
            .map(
              (path) => path.points
                  .map(
                    (point) => awareness_geo.GeoPoint(
                      latitude: point.latitude,
                      longitude: point.longitude,
                    ),
                  )
                  .toList(growable: false),
            )
            .toList(growable: false) ??
        const <List<awareness_geo.GeoPoint>>[];
    // Synthetic position updates are intentionally ephemeral. Writing five
    // riders to SQLite throughout a Ride Lab run makes the durable event
    // history grow quickly, which in turn slows down the phone.
    final awarenessEventStore = _isSimulation
        ? InMemoryEventStore()
        : widget.eventStore;
    // Waze is deliberately absent. #111 closed it as ineligible for the partner
    // feed with no other read API, so its card could never become available and
    // a tester reported the permanently-unavailable row as a fault (#175). The
    // adapter itself stays in the repository, where a closed investigation
    // belongs, and is exercised by its own test.
    final externalProviders = <ExternalHazardProvider>[
      if (session.role == RideRole.lead && !_isSimulation)
        RelayTrafficHazardProvider(
          configuration: InternetRelayConfiguration.fromEnvironment(),
        ),
      // Lead-gated for the same reason the relay feed is: a provider hazard
      // becomes a ride event that reaches the whole group, and every rider
      // deriving the same cameras from the same bundled asset would write the
      // same event once each. The ids are derived from the OpenStreetMap node
      // so they merge into one hazard either way, but there is no reason to
      // pay for it six times over.
      // Fixed cameras come from a bundled OpenStreetMap extract, so unlike the
      // relay feed they cost nothing to consult and work with no signal.
      //
      // Lead-gated for the same reason the relay feed is: a provider hazard
      // becomes a ride event that reaches the whole group, and every rider
      // deriving the same cameras from the same bundled asset would write the
      // same event once each. The ids are derived from the OpenStreetMap node
      // so they merge into one hazard either way, but there is no reason to pay
      // for it six times over.
      if (session.role == RideRole.lead)
        FixedSpeedCameraProvider(readCatalogue: _loadFixedSpeedCameras),
    ];
    final controller = SituationalAwarenessController(
      awarenessEventStore,
      session,
      route: routeSegments.expand((segment) => segment).toList(growable: false),
      routeSegments: routeSegments,
      externalProviders: externalProviders,
      roadJurisdictions: _roadJurisdictions,
      roadJurisdictionsReady: _roadJurisdictionsReady,
      rideStarted: widget.rideController.rideStarted,
      rideStartedAt: widget.rideController.rideStartedAt,
      onEventStored: widget.rideController.ingestStoredEvent,
    );
    await controller.initialize(restoredEvents: widget.rideController.events);
    if (!mounted || generation != _routeGeneration) {
      controller.dispose();
      return;
    }
    // Publish only after the generation check: a controller built for a
    // superseded route is disposed above, and driving a disposed controller is
    // exactly the stale-reference bug TestControlRegistry exists to avoid.
    widget.testControlRegistry?.publish(controller);

    MarkerAssistanceController? markerController;
    if (widget.rideController.coordinationMode.usesSecondBikeDropOff) {
      final markerRoute = _markerRouteFor(route);
      final markerReview =
          route?.markerReview ?? route_domain.MarkerPlanReview.empty;
      final decisionPoints = const RouteDecisionPointExtractor().extract(
        route: markerRoute,
        explicitPoints:
            route?.waypoints
                .map(
                  (waypoint) => ExplicitDecisionPoint(
                    position: awareness_geo.GeoPoint(
                      latitude: waypoint.point.latitude,
                      longitude: waypoint.point.longitude,
                    ),
                    label: waypoint.name,
                  ),
                )
                .toList(growable: false) ??
            const [],
        rejectedPositions: markerReview.rejected
            .map(
              (point) => awareness_geo.GeoPoint(
                latitude: point.position.latitude,
                longitude: point.position.longitude,
              ),
            )
            .toList(growable: false),
        addedPositions: markerReview.added
            .map(
              (point) => ExplicitDecisionPoint(
                position: awareness_geo.GeoPoint(
                  latitude: point.position.latitude,
                  longitude: point.position.longitude,
                ),
                label: point.label,
              ),
            )
            .toList(growable: false),
      );
      markerController = MarkerAssistanceController(
        widget.rideController,
        controller,
        route: markerRoute,
        decisionPoints: decisionPoints,
      )..initialize();
    }

    final previous = _awarenessController;
    final previousMarker = _markerAssistanceController;
    previous?.removeListener(_onAwarenessChanged);
    previousMarker?.dispose();
    _awarenessController = controller;
    if (_roadJurisdictionsReady) {
      controller.updateRoadJurisdictions(_roadJurisdictions);
    }
    _markerAssistanceController = markerController;
    _routeFingerprint = effectiveFingerprint;
    // Replacing the awareness controller usually only means the route changed -
    // a leader reroute, say - and travelled history must survive that with no
    // gap or restart. Only a new ride lifecycle discards it, which is also what
    // keeps the pre-start no-trace rule intact (#35/#51).
    if (lifecycleFingerprint != _trailLifecycleFingerprint) {
      _trailLifecycleFingerprint = lifecycleFingerprint;
      _trailRecorder.clear();
      _riderTravelDirections.clear();
      _recordedTrailTraces = const [];
    }
    // Issue #102: unlike travelled history, a rejoin plan is only valid for the
    // route it was computed against, so a route change always discards it along
    // with the last-matched progress behind it.
    _rejoinTrace = null;
    _rejoinGuidance = null;
    _lastRejoinPlan = null;
    if (_catchupLeg != null) {
      _catchupLeg = null;
      _rejoinNavigationRoute.value = null;
    }
    _rejoinPlanner.reset();
    // Issue #128: the relayed copy is discarded on the same trigger. A share
    // already on the leader's map is retired by its own route revision no longer
    // matching, so nothing is left drawn against a route it was not computed for.
    _rejoinRelayGate.reset();
    _sharedRejoinTraces = const [];
    _pushRiderTrails();
    controller.addListener(_onAwarenessChanged);
    if (session.role == RideRole.lead &&
        !_isSimulation &&
        widget.enableNativeServices) {
      unawaited(controller.refreshExternalHazards());
    }
    previous?.dispose();
    _updateMapOverlays();
    if (notify) setState(() {});
  }

  void _onRouteChanged(route_domain.ImportedRoute? route) {
    unawaited(_handleRouteChanged(route));
  }

  Future<void> _handleRouteChanged(route_domain.ImportedRoute? route) async {
    if (!_isSimulation && !widget.rideController.isLocalRideLeader) {
      _warnings.add('A rider cannot replace the leader’s group route.');
      await _applyAuthoritativeRouteDecision();
      if (mounted) setState(() {});
      return;
    }
    _publishingRouteChange = true;
    if (route != null) {
      _carPlayGuidanceSuppressed = false;
      _spokenGuidance?.resumeNavigation();
    }
    _activeRoute = route;
    try {
      await _replaceAwarenessController(route);
      if (_isSimulation) {
        await _replaceSimulationController(route);
        return;
      }
      if (route == null) {
        await widget.rideController.clearRoute();
      } else {
        await widget.rideController.publishRoute(route);
      }
      _appliedAuthoritativeRouteRevision =
          widget.rideController.authoritativeRouteState.revisionId;
      final store = _rideRouteStore;
      if (store != null) {
        if (route == null) {
          await store.clearActiveRoute();
        } else {
          await store.saveActiveRoute(route);
        }
      }
    } finally {
      _publishingRouteChange = false;
    }
  }

  Future<void> _applyAuthoritativeRouteDecision() async {
    if (_isSimulation || _publishingRouteChange) return;
    final state = widget.rideController.authoritativeRouteState;
    if (!state.hasDecision ||
        state.revisionId == _appliedAuthoritativeRouteRevision) {
      return;
    }
    _appliedAuthoritativeRouteRevision = state.revisionId;
    final route = state.route;
    final store = _rideRouteStore;
    if (store != null) {
      if (route == null) {
        await store.clearActiveRoute();
      } else {
        await store.saveActiveRoute(route);
      }
    }
    _activeRoute = route;
    // A leader's relayed route update is not this rider explicitly reclaiming
    // navigation from another projected app. Keep host suppression in force;
    // a local route/start action goes through `_handleRouteChanged` above.
    await _replaceAwarenessController(route);
    if (mounted) setState(() {});
  }

  Future<void> _replaceSimulationController(
    route_domain.ImportedRoute? route, {
    bool notify = true,
  }) async {
    final fingerprint = route == null
        ? 'none'
        : '${route.id}:${route.importedAt.toUtc().toIso8601String()}:'
              // The marker review decides which decision points the live
              // detector may suggest, so rejecting one has to rebuild it (#179).
              '${route.pathPointCount}:${route.markerReview.signature}';
    final lifecycleFingerprint =
        widget.rideController.rideStartedAt?.toUtc().toIso8601String() ??
        'open';
    final effectiveFingerprint = '$fingerprint:$lifecycleFingerprint';
    if (_simulationController != null &&
        effectiveFingerprint == _simulationRouteFingerprint) {
      return;
    }
    final previous = _simulationController;
    _simulationController = null;
    _simulationRouteFingerprint = effectiveFingerprint;
    _handledAutomaticMarkerActivation = 0;
    _handledAutomaticMarkerRideOffActivation = 0;
    _junctionMarkerOverlay.value = null;
    _lastSimulationNavigationUpdateAt = null;
    previous?.removeListener(_onSimulationVisualChanged);
    previous?.dispose();

    final awareness = _awarenessController;
    final session = widget.rideController.session;
    final simulationRoute = _markerRouteFor(route);
    if (awareness == null ||
        session == null ||
        !session.isSimulation ||
        simulationRoute.length < 2) {
      if (notify && mounted) setState(() {});
      return;
    }
    final markerJunctions = await _simulationJunctions(route);
    final derivedJunctions = const RouteDecisionPointExtractor()
        .extract(route: simulationRoute)
        .map((point) => point.position)
        .toList(growable: false);

    final controller = RideSimulationController(
      awareness,
      session: session,
      route: simulationRoute,
      markerJunctions: markerJunctions,
      fallbackJunctions: derivedJunctions,
      riderCount: session.simulationRiderCount,
      rideStarted: widget.rideController.rideStarted,
    );
    _simulationController = controller;
    controller.addListener(_onSimulationVisualChanged);
    await controller.initialize();
    if (!mounted || _simulationController != controller) {
      controller.dispose();
      return;
    }
    if (widget.rideController.rideStarted &&
        !widget.rideController.ridePaused &&
        !widget.rideController.rideEnded) {
      controller.start();
    }
    _onSimulationVisualChanged();
    if (notify) setState(() {});
  }

  Future<List<awareness_geo.GeoPoint>> _simulationJunctions(
    route_domain.ImportedRoute? route,
  ) async =>
      await bundledDemoJunctions(route) ??
      route?.waypoints
          .map(
            (waypoint) => awareness_geo.GeoPoint(
              latitude: waypoint.point.latitude,
              longitude: waypoint.point.longitude,
            ),
          )
          .toList(growable: false) ??
      const <awareness_geo.GeoPoint>[];

  void _onSimulationVisualChanged() {
    if (!mounted || !_isSimulation) return;
    final controller = _simulationController;
    if (controller != null) _updateJunctionMarkerOverlay(controller);
    if (controller != null &&
        controller.automaticMarkerActivation >
            _handledAutomaticMarkerActivation) {
      _handledAutomaticMarkerActivation = controller.automaticMarkerActivation;
      unawaited(_startAutomaticSimulationMarker(controller));
    }
    if (controller != null &&
        controller.automaticMarkerRideOffActivation >
            _handledAutomaticMarkerRideOffActivation) {
      _handledAutomaticMarkerRideOffActivation =
          controller.automaticMarkerRideOffActivation;
      unawaited(_finishAutomaticSimulationMarker(controller));
    }
    final now = DateTime.now();
    final updateNavigationPosition =
        _lastSimulationNavigationUpdateAt == null ||
        now.difference(_lastSimulationNavigationUpdateAt!) >=
            const Duration(milliseconds: 200);
    if (updateNavigationPosition) {
      _lastSimulationNavigationUpdateAt = now;
    }
    final updateOverlayMarkers =
        _lastSimulationOverlayUpdateAt == null ||
        now.difference(_lastSimulationOverlayUpdateAt!) >=
            const Duration(milliseconds: 250);
    if (updateOverlayMarkers) _lastSimulationOverlayUpdateAt = now;
    _updateMapOverlays(
      // The map status card is derived from the same authenticated synthetic
      // fixes as the overlays. Without this, a restarted leader view could
      // keep saying that Charlie's location was unavailable.
      updateDerivedState: updateOverlayMarkers,
      updateOverlayMarkers: updateOverlayMarkers,
      updateNavigationPosition: updateNavigationPosition,
    );
  }

  void _updateJunctionMarkerOverlay(RideSimulationController controller) {
    final hadOverlay = _junctionMarkerOverlay.value != null;
    // Junction guidance is an instruction for the rider holding the turn. The
    // rest of the group keeps their normal navigation view and never receives
    // the stationary marker camera transition.
    if (!controller.automaticMarkerActive ||
        !controller.automaticMarkerIsLocal) {
      if (hadOverlay) {
        _holdNavigationChromeAfterMarkerExit();
        _junctionMarkerOverlay.value = null;
        setState(() {});
      }
      return;
    }
    final marker = controller.riders
        .where((rider) => rider.role == RideRole.marker)
        .firstOrNull;
    if (marker == null) return;
    final stage = switch (controller.markerPhase) {
      SimulationMarkerPhase.tecApproaching =>
        MapJunctionMarkerStage.tecApproaching,
      SimulationMarkerPhase.readyToRideOff =>
        MapJunctionMarkerStage.readyToRideOff,
      _ => MapJunctionMarkerStage.waitingForRiders,
    };
    _junctionMarkerOverlay.value = MapJunctionMarkerOverlay(
      markerPoint: route_domain.GeoPoint(
        latitude: marker.position.latitude,
        longitude: marker.position.longitude,
      ),
      markerRiderName: controller.automaticMarkerIsLocal
          ? 'You'
          : (controller.automaticMarkerRiderName ?? 'Second bike'),
      isLocalMarker: controller.automaticMarkerIsLocal,
      ridersPassed: controller.ridersPassedMarker,
      ridersExpected: controller.ridersExpectedToPass,
      tecDistanceMeters: controller.tecDistanceToMarkerMeters,
      instruction: controller.markerInstruction,
      stage: stage,
    );
    if (!hadOverlay) setState(() {});
  }

  void _holdNavigationChromeAfterMarkerExit() {
    _markerExitChromeTimer?.cancel();
    _holdingNavigationChromeForMarkerExit = true;
    _markerExitChromeTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _holdingNavigationChromeForMarkerExit = false);
    });
  }

  void _onAwarenessChanged() {
    if (_isSimulation) {
      _scheduleSimulationAwarenessUpdate();
      return;
    }
    _updateMapOverlays();
    _refreshTrafficOfferState();
    _schedulePublish();
  }

  void _refreshTrafficOfferState() {
    final fingerprint = trafficIncidentFingerprint(_trafficRerouteHazards);
    if (fingerprint == _lastTrafficOfferFingerprint) return;
    _lastTrafficOfferFingerprint = fingerprint;
    if (mounted) setState(() {});
  }

  void _scheduleSimulationAwarenessUpdate() {
    if (_simulationAwarenessTimer != null) return;
    _simulationAwarenessTimer = Timer(const Duration(milliseconds: 250), () {
      _simulationAwarenessTimer = null;
      if (!mounted) return;
      // Simulation awareness maintains its own in-memory location evidence.
      // Local marker actions update RideController directly, so reloading and
      // decoding the entire durable ride history here is unnecessary.
      _updateMapOverlays(
        updateDerivedState: true,
        updateNavigationPosition: false,
      );
    });
  }

  void _updateMapOverlays({
    bool updateDerivedState = true,
    bool updateOverlayMarkers = true,
    bool updateNavigationPosition = true,
  }) {
    final awareness = _awarenessController;
    if (awareness == null) return;
    // One reconciled model for both ride phases and both transports, so nobody
    // disappears at the `rideStarted` transition, a late joiner appears at once,
    // and the count can never disagree with the drawn markers (#132).
    final livePresence = _isSimulation
        ? const <LiveRiderPresence>[]
        : _reconciledLivePresence();
    if (!_isSimulation) _publishLivePresence(livePresence);
    final liveView = widget.rideController.liveView;
    final participants = {
      for (final participant in liveView.participants)
        participant.riderId: participant,
    };
    final freshnessByRider = {
      for (final presence in livePresence) presence.riderId: presence,
    };
    final visibleRiderLocations = _isSimulation
        // Ride Lab has an authenticated in-memory roster rather than relay
        // participants. Filtering its fixes through the empty real roster
        // made every virtual rider disappear from TEC and CarPlay status.
        ? List<RiderLocation>.unmodifiable(awareness.riderLocations)
        : liveView.renderedPositions;
    final activeRiderIds = _isSimulation
        ? visibleRiderLocations.map((location) => location.riderId).toSet()
        : participants.values
              .where((participant) => participant.isEligibleForRouteAlerts)
              .map((participant) => participant.riderId)
              .toSet();
    final localLocation = visibleRiderLocations
        .where(
          (location) =>
              location.riderId == widget.rideController.session?.localRiderId,
        )
        .firstOrNull;
    final simulatedRiders = _isSimulation
        ? _simulationController?.riders
        : null;
    final simulatedLocal = simulatedRiders
        ?.where((rider) => rider.isLocal)
        .firstOrNull;
    // The authoritative post-start location journal must not ingest a fix
    // captured before the leader started the ride. The map can still retain
    // that foreground-only fix while it waits for the first post-start
    // movement sample, otherwise a stationary rider disappears and Follow me
    // incorrectly looks like a permission failure.
    final activeDeviceSample = _isSimulation
        ? null
        : _locationController?.activeSample;
    final localMapSample = _newestLocationSample(
      localLocation?.sample,
      activeDeviceSample,
    );
    final mapPoint = simulatedLocal != null
        ? route_domain.GeoPoint(
            latitude: simulatedLocal.position.latitude,
            longitude: simulatedLocal.position.longitude,
          )
        : localMapSample == null
        ? null
        : route_domain.GeoPoint(
            latitude: localMapSample.position.latitude,
            longitude: localMapSample.position.longitude,
            recordedAt: localMapSample.recordedAt,
          );
    _observeAutomaticRoadUnits(mapPoint);
    final navigationRecordedAt = simulatedLocal == null
        ? localMapSample?.recordedAt
        : DateTime.now();
    if (updateNavigationPosition) {
      // #419's pairing compares the app's bearings against the rider's own
      // track, so it needs this phone's fixes — and only this phone's. Other
      // riders' positions are someone else's data and are never recorded.
      if (mapPoint != null) {
        _diagnostics?.observePosition(
          point: awareness_geo.GeoPoint(
            latitude: mapPoint.latitude,
            longitude: mapPoint.longitude,
          ),
          headingDegrees:
              simulatedLocal?.headingDegrees ?? localMapSample?.headingDegrees,
          recordedAt: navigationRecordedAt,
          speedMetersPerSecond:
              simulatedLocal?.speedMetersPerSecond ??
              localMapSample?.speedMetersPerSecond,
          accuracyMeters: localMapSample?.accuracyMeters,
        );
      }
      _mapNavigationPosition.value = mapPoint == null
          ? null
          : MapNavigationPosition(
              point: mapPoint,
              recordedAt: navigationRecordedAt!,
              speedMetersPerSecond:
                  simulatedLocal?.speedMetersPerSecond ??
                  localMapSample!.speedMetersPerSecond,
              headingDegrees:
                  simulatedLocal?.headingDegrees ??
                  localMapSample!.headingDegrees,
              accuracyMeters: localMapSample?.accuracyMeters,
            );
      _mapPosition.value = mapPoint;
    }

    // A simulation can finish between throttled overlay frames. Completion
    // needs to inspect the final GPS fixes even when no later overlay frame is
    // scheduled to arrive.
    unawaited(_maybeAutomaticallyEndRide(awareness, mapPoint));
    if (!updateOverlayMarkers) return;
    if (_isSimulation) {
      _updateSimulationRiderTrails(simulatedRiders ?? const []);
    } else if (updateDerivedState) {
      _updateRiderTrails(awareness);
    }

    // Issue #151. Resolved before the markers are built, because the rider who
    // raised something is the rider whose marker has to say so.
    final quickMessagesBySender = _refreshQuickMessageAlerts(
      localLocation: localLocation,
      visibleRiderLocations: visibleRiderLocations,
      route: awareness.route,
    );
    // Issue #135. Judged once, here, so the MapLibre renderer and the
    // flutter_map fallback are handed the same decision rather than each
    // deciding for itself what is ahead and what a camera looks like (#141).
    final now = DateTime.now();
    final hazardJudgements = const HazardMapRelevance().judgeAll(
      reports: awareness.activeHazards,
      riderPosition: localLocation?.sample.position,
      headingDegrees: localLocation?.sample.headingDegrees,
      route: awareness.route,
      now: now,
    );
    final overlays = <MapOverlayMarker>[
      for (final judgement in hazardJudgements)
        if (judgement.isVisible) _hazardOverlayMarker(judgement.report, now),
      ...(simulatedRiders == null
              ? visibleRiderLocations
                    .where(
                      (location) => location.riderId != localLocation?.riderId,
                    )
                    .map(
                      (location) => (
                        riderId: location.riderId,
                        headingDegrees: location.sample.headingDegrees,
                        speedMetersPerSecond:
                            location.sample.speedMetersPerSecond,
                        displayName: location.displayName,
                        role: location.role,
                        motorcycleStyle: location.motorcycleStyle,
                        riderSymbol: location.riderSymbol,
                        riderColor: location.riderColor,
                        point: route_domain.GeoPoint(
                          latitude: location.sample.position.latitude,
                          longitude: location.sample.position.longitude,
                          recordedAt: location.sample.recordedAt,
                        ),
                      ),
                    )
              : simulatedRiders
                    .where((rider) => !rider.isLocal)
                    .map(
                      (rider) => (
                        riderId: rider.id,
                        headingDegrees: rider.headingDegrees,
                        speedMetersPerSecond: rider.speedMetersPerSecond,
                        displayName: rider.displayName,
                        role: rider.role,
                        motorcycleStyle: rider.motorcycleStyle,
                        riderSymbol: rider.riderSymbol,
                        riderColor: rider.riderColor,
                        point: route_domain.GeoPoint(
                          latitude: rider.position.latitude,
                          longitude: rider.position.longitude,
                        ),
                      ),
                    ))
          .map((location) {
            final alert = awareness.alertFor(location.riderId);
            final needsAttention =
                alert != null &&
                alert.assessment.alertLevel.index >=
                    RouteAlertLevel.urgent.index;
            final isTec = _effectiveTecRiderIds.contains(location.riderId);
            final isLead = location.role == RideRole.lead;
            // A position past its freshness threshold is demoted explicitly in
            // the label. The identity fill remains stable across surfaces.
            final freshness =
                freshnessByRider[location.riderId]?.freshness ??
                PresenceFreshness.live;
            final ageSuffix = switch (freshness) {
              PresenceFreshness.live => null,
              PresenceFreshness.none => PresenceFreshness.none.label,
              _ =>
                freshnessByRider[location.riderId]?.freshnessLabel ??
                    freshness.label,
            };
            // Issue #151's map companion, kept deliberately minimal: the rider
            // who raised something already has a marker, so it says what they
            // raised rather than inventing a second symbol beside it.
            final raised = quickMessagesBySender[location.riderId];
            final roleSuffix = raised != null
                ? raised.label
                : needsAttention
                ? 'check route'
                : isTec
                ? 'TEC'
                : isLead
                ? 'Lead'
                : null;
            final label = [
              location.displayName,
              ?roleSuffix,
              ?ageSuffix,
            ].join(' · ');
            // The roster, both maps and trails share this one identity colour.
            // Role and alerts are already named in [label]; changing the fill
            // made one rider look like different people across surfaces (#250).
            final baseColor = location.riderColor.color;
            final direction = _riderTravelDirections.putIfAbsent(
              location.riderId,
              RiderTravelDirection.new,
            );
            direction.update(
              point: location.point,
              at: location.point.recordedAt ?? now,
              headingDegrees: location.headingDegrees,
              speedMetersPerSecond: location.speedMetersPerSecond,
            );
            return MapOverlayMarker(
              id: 'rider-${location.riderId}',
              point: location.point,
              label: label,
              motorcycleStyle: location.motorcycleStyle,
              riderSymbol: location.riderSymbol,
              riderDisplayName: location.displayName,
              color: baseColor,
              positionFreshness: freshness,
              headingDegrees: direction.headingAt(
                now,
                fresh: freshness == PresenceFreshness.live,
              ),
              // The leader and the one resolved Tail End Charlie are stars on
              // every map (#845). A rider's own claim to the role is not enough:
              // two can hold it in the journal while the group has one back.
              outline: riderMarkerOutlineFor(
                role: location.role,
                isEffectiveTec: isTec,
              ),
            );
          }),
    ];
    _mapOverlays.value = List.unmodifiable(overlays);
    final previousEnforcementAlert = _enforcementAlert.value;
    _enforcementAlert.value = const EnforcementAlertDetector().detect(
      position: localLocation?.sample.position,
      headingDegrees: localLocation?.sample.headingDegrees,
      speedMetersPerSecond: localLocation?.sample.speedMetersPerSecond,
      activeHazardId: previousEnforcementAlert?.hazard.id,
      route: awareness.route,
      hazards: awareness.activeHazards,
      now: now,
    );
    // #418 asks whether the warning clears itself on passing. That is a
    // transition, not a state, so both edges are recorded.
    _recordEnforcementTransition(
      previous: previousEnforcementAlert,
      current: _enforcementAlert.value,
    );
    if (_enforcementAlert.value == null) {
      // Dismissal is scoped to one continuous approach. If the detector clears,
      // a later approach to the same fixed-camera ID is a new warning and must
      // show as well as speak.
      _dismissedEnforcementAlertId = null;
    }
    _speakEnforcementWarning(previousEnforcementAlert, _enforcementAlert.value);
    if (updateDerivedState && widget.rideController.rideStarted) {
      final session = widget.rideController.session;
      _leaderStatus.value = session == null
          ? null
          : const LeaderRideStatusCalculator().calculate(
              localRole: session.role,
              localRiderId: session.localRiderId,
              localLocation: localLocation,
              riderLocations: visibleRiderLocations,
              routeAlerts: awareness.routeAlerts
                  .where((alert) => activeRiderIds.contains(alert.riderId))
                  .toList(growable: false),
              route: awareness.route,
              // Issue #102: a rider inside the leader's own track corridor is
              // following the leader, not off course, and must not be counted.
              leaderTrail: awareness.leaderTrail,
              registeredTecRiderIds: _effectiveTecRiderIds,
              // Issue #128: two riders can hold the role at once - one
              // self-selected, one asked - and the group needs one answer, so
              // the leader's own accepted request breaks the tie.
              assignedTecRiderId: _assignedTecRiderId,
            );
      _updateTecGapTrend(awareness);
    } else if (!widget.rideController.rideStarted) {
      _leaderStatus.value = null;
      _tecGapTrendTracker.reset();
      _tecGapTrend.value = TecGapTrend.unknown;
    }
    // Published after the leader status and the gap trend, not before: a
    // snapshot built first would carry the previous frame's back-marker, so
    // the head unit would always be one update behind the phone about the one
    // thing the app is named after.
    _publishCarPlaySnapshot(
      awareness: awareness,
      visibleRiderLocations: visibleRiderLocations,
      activeRiderIds: activeRiderIds,
    );
    _updateSharedRejoinTraces();
  }

  /// Projects the ride onto CarPlay, including the back-marker.
  ///
  /// The TEC is resolved through [LeaderRideStatusCalculator.resolveTecTarget]
  /// rather than read off the rider list, for the same reason every other
  /// surface does: "nobody is TEC", "registered but never reported" and "last
  /// fix too old to trust" are three different answers and a car screen must
  /// not blur them into a missing row. [_leaderStatus] then adds the gap and
  /// the trend, and is null for everyone who is not the leader — that means
  /// this device has no gap to show, never that there is no TEC.
  /// Reads the bundled fixed-camera layer.
  ///
  /// Never throws at the caller. A build with the asset stripped, or a file
  /// that fails to parse, yields an empty catalogue: the provider then reports
  /// itself unavailable and the ride carries on with rider sightings alone.
  Future<FixedSpeedCameraCatalogue> _loadFixedSpeedCameras() async {
    final cached = _fixedSpeedCameras;
    if (cached != null) return cached;
    try {
      return _fixedSpeedCameras = await FixedSpeedCameraCatalogue.load();
    } on Object catch (error, stackTrace) {
      debugPrint('Fixed camera catalogue unavailable: $error');
      debugPrintStack(stackTrace: stackTrace);
      return _fixedSpeedCameras = FixedSpeedCameraCatalogue.empty;
    }
  }

  void _publishCockpit() {
    if (mounted) _updateMapOverlays(updateDerivedState: false);
  }

  void _publishCarPlaySnapshot({
    required SituationalAwarenessController awareness,
    required List<RiderLocation> visibleRiderLocations,
    required Set<String> activeRiderIds,
  }) {
    final bridge = _carPlayBridge;
    if (bridge == null) return;
    final session = widget.rideController.session;
    final effectiveTecRiderIds = _effectiveTecRiderIds;
    // Ride Lab drives a virtual roster and has no relayed requests to answer.
    final pendingTecRequest = _isSimulation
        ? null
        : widget.rideController.pendingTecRoleRequestForLocalRider;
    final tec = session == null
        ? CarPlayTecStatus.absent
        : CarPlayTecStatus.from(
            target: const LeaderRideStatusCalculator().resolveTecTarget(
              localRiderId: session.localRiderId,
              riderLocations: visibleRiderLocations,
              registeredTecRiderIds: effectiveTecRiderIds,
              assignedTecRiderId: _assignedTecRiderId,
              now: DateTime.now(),
            ),
            leaderStatus: _leaderStatus.value,
            trend: _tecGapTrend.value,
            distanceUnit: widget.distanceUnits.value,
            now: DateTime.now(),
          );
    final personalRoute = _cockpit.route ?? _activeRoute;
    final connector = _rejoinNavigationRoute.value ?? _routeStartConnector;
    final navigationRoute = connector ?? personalRoute;
    final routeProgress = _carPlayRouteProgressTracker.update(
      personalRoute,
      _mapPosition.value,
      recordedAt: _mapNavigationPosition.value?.recordedAt,
      accuracyMeters: _mapNavigationPosition.value?.accuracyMeters,
    );
    final rejoinProgress = _carPlayRejoinProgressTracker.update(
      connector,
      _mapPosition.value,
    );
    final selectedBasemap = BasemapConfiguration.fromEnvironment()
        .forBrightness(
          dark: _resolveDarkMap(),
          restrainedLightStyle:
              widget.mapStyleMode.dayStyle == DayMapStyle.restrained,
        );
    final markerOverlay = _junctionMarkerOverlay.value;
    final navigationPosition = _mapNavigationPosition.value;
    final localSpeedIsAgeing =
        navigationPosition != null &&
        DateTime.now().difference(navigationPosition.recordedAt) >=
            const Duration(seconds: 3);
    final journeyProgress = widget.routeProgressDisplay?.enabled == false
        ? null
        : _carPlayJourneyProgressTracker.update(
            route: personalRoute,
            rejoinRoute: connector,
            rejoinGeometry: rejoinProgress,
            durationFactor: personalRoute == null
                ? 1
                : EtaCalibrationScope.read(context)?.factorFor(personalRoute) ??
                      1,
            geometry: routeProgress,
            speedMetersPerSecond: localSpeedIsAgeing
                ? null
                : navigationPosition?.speedMetersPerSecond,
            now: DateTime.now(),
          );
    final marker = markerOverlay == null
        ? null
        : CarPlayMarkerStatus(
            stage: markerOverlay.stage.name,
            title: switch (markerOverlay.stage) {
              MapJunctionMarkerStage.waitingForRiders => 'Hold this junction',
              MapJunctionMarkerStage.tecApproaching => 'TEC approaching',
              MapJunctionMarkerStage.readyToRideOff => 'Ride off now',
            },
            detail: [
              '${markerOverlay.ridersPassed}/${markerOverlay.ridersExpected} riders passed',
              if (markerOverlay.tecDistanceMeters case final distance?)
                'TEC ${MeasurementFormatter(widget.distanceUnits.value).distance(distance)} away',
            ].join(' · '),
            ridersPassed: markerOverlay.ridersPassed,
            ridersExpected: markerOverlay.ridersExpected,
            tecDistanceMeters: markerOverlay.tecDistanceMeters,
          );
    unawaited(
      bridge.publish(
        canSkipNextStop: _cockpit.value.canSkipNextStop,
        nextStopName: _cockpit.value.nextStopName,
        offRoute: _cockpit.value.offRoute,
        canRejoinRoute: _cockpit.value.canRejoinRoute,
        session: session,
        riderLocations: visibleRiderLocations,
        routeAlerts: awareness.routeAlerts
            .where((alert) => activeRiderIds.contains(alert.riderId))
            .toList(growable: false),
        activeHazards: awareness.activeHazards,
        route: navigationRoute,
        routeName: navigationRoute?.name,
        rideState: _projectedRideState,
        followRider:
            widget.rideController.rideStarted &&
            !widget.rideController.rideEnded,
        navigationEnabled: !_carPlayGuidanceSuppressed,
        navigationPaused: widget.rideController.ridePaused,
        guidanceTitle: _carPlayGuidanceSuppressed
            ? null
            : _projectedGuidanceTitle,
        guidanceDetail: _carPlayGuidanceSuppressed
            ? null
            : _projectedGuidanceDetail,
        guidanceRoadName: _carPlayGuidanceSuppressed
            ? null
            : _latestNavigationGuidance?.roadLabel,
        guidanceDistanceMeters: _carPlayGuidanceSuppressed
            ? null
            : _latestNavigationGuidance?.distanceMeters,
        navigationGuidance: _carPlayGuidanceSuppressed
            ? null
            : _latestNavigationGuidance,
        distanceUnit: widget.distanceUnits.value,
        localeIdentifier: Localizations.localeOf(context).toLanguageTag(),
        groupStatus: '${visibleRiderLocations.length} riders visible',
        markerStatus: markerOverlay?.instruction,
        marker: marker,
        tec: tec,
        effectiveTecRiderIds: effectiveTecRiderIds,
        rideStart: _carPlayRideStart,
        surfaceMode: widget.rideController.rideEnded
            ? CarPlaySurfaceMode.endedRide
            : widget.rideController.rideStarted
            ? CarPlaySurfaceMode.activeRide
            : CarPlaySurfaceMode.preRide,
        canPlanRoute:
            widget.rideController.isLocalRideLeader &&
            !widget.rideController.rideStarted &&
            !widget.rideController.rideEnded &&
            !widget.rideController.busy &&
            (_isSimulation ||
                !widget.enableNativeServices ||
                (_locationController?.status.canSample ?? false)),
        basemap: selectedBasemap,
        mapStyleJson: _carPlayMapStyleJson,
        localMarkerOutline: _localMarkerOutline,
        localPosition: _mapPosition.value,
        localHeadingDegrees: navigationPosition?.headingDegrees,
        localSpeedMetersPerSecond: navigationPosition?.speedMetersPerSecond,
        localSpeedIsAgeing: localSpeedIsAgeing,
        speedLimitEnabled:
            widget.rideController.rideStarted &&
            !widget.rideController.rideEnded &&
            widget.speedLimitDisplay.enabled,
        speedLimitStatus: widget.speedLimitDisplay.status.name,
        speedLimitValue: widget.speedLimitDisplay.limit?.signValue,
        speedLimitUnit:
            widget.speedLimitDisplay.limit?.speedUnitLabel ??
            ((widget.distanceUnits.roadJurisdiction?.distanceUnit ??
                        widget.distanceUnits.value) ==
                    DistanceUnit.kilometres
                ? 'km/h'
                : 'mph'),
        speedLimitUnlimited: widget.speedLimitDisplay.limit?.unlimited ?? false,
        enforcementReportsAllowed: _enforcementReportsAllowed,
        routeProgress: routeProgress,
        journeyProgress: journeyProgress,
        tecRequest: pendingTecRequest == null
            ? null
            : CarPlayTecRequest(
                requestId: pendingTecRequest.requestId,
                leaderName: widget.rideController
                    .participantFor(pendingTecRequest.leaderRiderId)
                    ?.displayName,
              ),
      ),
    );
  }

  /// Answers a leader's TEC request from the head unit (#128).
  ///
  /// The same call the phone's roster sheet makes, so the journal cannot tell
  /// the two apart: accepting records the answer *and* this rider's own
  /// `roleChanged`, and the reducer still admits an answer only from the rider
  /// the request named. A stale alert — the request expired, was superseded, or
  /// was already answered on the phone — is rejected there rather than here,
  /// which is why this passes the request id straight through.
  Future<void> _answerTecRoleRequestFromCarPlay(
    String requestId,
    bool accepted,
  ) async {
    if (_isSimulation) return;
    await widget.rideController.respondToTecRoleRequest(
      requestId: requestId,
      accepted: accepted,
    );
    if (!mounted) return;
    _updateMapOverlays(updateNavigationPosition: false);
  }

  Future<List<CarPlayDestination>> _searchCarPlayDestinations(
    String query,
  ) async {
    final controller = widget.rideController;
    if (!controller.isLocalRideLeader ||
        controller.rideStarted ||
        controller.rideEnded ||
        controller.busy) {
      throw const FormatException(
        'Only the ride leader can plan a route before the ride starts.',
      );
    }
    return [
      for (final match in await _carPlayDestinationPlanner.searchService.search(
        query,
      ))
        CarPlayDestination(label: match.label, point: match.point),
    ];
  }

  Future<void> _planCarPlayDestination(
    CarPlayDestination destination,
    bool? groupRide,
  ) async {
    final controller = widget.rideController;
    if (!controller.isLocalRideLeader ||
        controller.rideStarted ||
        controller.rideEnded ||
        controller.busy) {
      throw const FormatException(
        'Only the ride leader can plan a route before the ride starts.',
      );
    }
    final origin = _mapPosition.value ?? await _acquireCurrentPosition();
    if (origin == null) {
      throw const FormatException(
        'Location is not ready. Route planning is unavailable.',
      );
    }
    final plan = await _carPlayDestinationPlanner.planForReview(
      origin: origin,
      query: destination.label,
      selectedDestination: DestinationMatch(
        label: destination.label,
        point: destination.point,
      ),
      distanceUnit: widget.distanceUnits.value,
    );
    await _handleRouteChanged(plan.route);
    if (mounted) _updateMapOverlays(updateDerivedState: false);
  }

  Future<CarPlayTripPreview> _previewCarPlayDestination(
    CarPlayDestination destination,
  ) async {
    final controller = widget.rideController;
    if (!controller.isLocalRideLeader ||
        controller.rideStarted ||
        controller.rideEnded ||
        controller.busy) {
      throw const FormatException(
        'Only the ride leader can plan a route before the ride starts.',
      );
    }
    final origin = _mapPosition.value ?? await _acquireCurrentPosition();
    if (origin == null) {
      throw const FormatException(
        'Location is not ready. Route planning is unavailable.',
      );
    }
    final plan = await _carPlayDestinationPlanner.planForReview(
      origin: origin,
      query: destination.label,
      selectedDestination: DestinationMatch(
        label: destination.label,
        point: destination.point,
      ),
      distanceUnit: widget.distanceUnits.value,
    );
    final preview = CarPlayTripPreview.single(
      destinationLabel: destination.label,
      plan: plan,
    );
    _carPlayRoutePreview.replace(preview);
    return preview;
  }

  Future<void> _commitCarPlayDestinationPreview(
    String previewId,
    String routeChoiceId,
  ) async {
    final controller = widget.rideController;
    if (!controller.isLocalRideLeader ||
        controller.rideStarted ||
        controller.rideEnded ||
        controller.busy) {
      throw const FormatException(
        'Only the ride leader can plan a route before the ride starts.',
      );
    }
    final selected = _carPlayRoutePreview.commit(
      previewId: previewId,
      routeChoiceId: routeChoiceId,
    );
    await _handleRouteChanged(selected.route);
    if (mounted) _updateMapOverlays(updateDerivedState: false);
  }

  Future<void> _cancelCarPlayDestinationPreview(String previewId) async {
    _carPlayRoutePreview.cancel(previewId);
  }

  Future<void> _cancelNavigationFromCarPlay() async {
    final newlySuppressed = !_carPlayGuidanceSuppressed;
    if (newlySuppressed) {
      _carPlayGuidanceSuppressed = true;
      _latestNavigationGuidance = null;
    }
    await _spokenGuidance?.suspendNavigation();
    _diagnostics?.recordNote(
      'projected navigation ownership lost; queued speech cancelled',
    );
    // Deliberately do not clear the authoritative route or touch RideController:
    // ending vehicle guidance must not leave/end the ride or interrupt its
    // durable location journal.
    if (newlySuppressed && mounted) {
      _updateMapOverlays(updateDerivedState: false);
    }
  }

  Future<void> _handleAndroidAutoNavigationHostEvent(
    AndroidAutoNavigationHostEvent event,
  ) async {
    switch (event.type) {
      case AndroidAutoNavigationHostEventType.stopped:
        await _cancelNavigationFromCarPlay();
        return;
      case AndroidAutoNavigationHostEventType.started:
      case AndroidAutoNavigationHostEventType.externalDestination:
      case AndroidAutoNavigationHostEventType.autoDriveEnabled:
      case AndroidAutoNavigationHostEventType.rerouteRequested:
      case AndroidAutoNavigationHostEventType.arrived:
      case AndroidAutoNavigationHostEventType.restorationAcknowledged:
      case AndroidAutoNavigationHostEventType.skipNextStopRequested:
      case AndroidAutoNavigationHostEventType.rejoinRouteRequested:
        // These acknowledgements are consumed by the later intent/test-drive and reroute
        // tickets. They must not mutate ride recording or group membership here.
        return;
    }
  }

  /// Publishes the quick messages the ride map has to present, and returns the
  /// most urgent one per sender so their marker can say what they raised.
  ///
  /// The reducer decides what is admissible; this decides what is still *this
  /// rider's* to act on, and works out where each sender is. Two position
  /// sources, in that order:
  ///
  /// * the sender's live fix, when they are still reporting one — where they are
  ///   now is what a leader turning round needs;
  /// * otherwise the fix relayed with the message, which is where they were when
  ///   they raised it. A rider stopped for fuel is not moving, and their location
  ///   events age out of the 30-minute band long before the message does.
  Map<String, ReceivedQuickMessage> _refreshQuickMessageAlerts({
    required RiderLocation? localLocation,
    required List<RiderLocation> visibleRiderLocations,
    required List<awareness_geo.GeoPoint> route,
  }) {
    final localRiderId = widget.rideController.session?.localRiderId;
    if (localRiderId == null) {
      _quickMessageAlerts.value = const [];
      return const {};
    }
    final presented = presentableQuickMessageAlerts(
      messages: widget.rideController.quickMessages,
      localRiderId: localRiderId,
      readerPosition: localLocation?.sample.position,
      livePositions: {
        for (final location in visibleRiderLocations)
          location.riderId: location.sample.position,
      },
      route: route,
    );
    _quickMessageAlerts.value = presented.alerts;
    _speakLeaderBroadcasts(presented.alerts);
    return presented.bySender;
  }

  /// Says the leader's broadcasts aloud, once each (#854).
  ///
  /// The banner is the persistent half; this is the half for a rider looking at the
  /// road. Spoken as [SpokenAudioClass.safety], so alerts-only mode keeps it when
  /// turn-by-turn goes quiet, and a rider who chose silence stays silent. Said once
  /// per journal event, however many times this runs and however many transports
  /// delivered it: [SpokenGuidanceController.speakAlert] remembers the key, and
  /// [leaderBroadcastSpeech] declines anything old enough that a restart rebuilding
  /// it from the journal would be saying it a second time.
  ///
  /// Allowed while the ride is paused, unlike a turn: "regroup at the next stop" is
  /// most useful when the group has stopped.
  void _speakLeaderBroadcasts(List<RideQuickMessageAlert> alerts) {
    final speaker = _spokenGuidance;
    if (speaker == null || alerts.isEmpty) return;
    final controller = widget.rideController;
    for (final broadcast in leaderBroadcastsToSpeak(
      alerts: alerts,
      now: DateTime.now(),
    )) {
      unawaited(
        speaker.speakAlert(
          key: broadcast.key,
          phrase: broadcast.phrase,
          enabled: spokenAudioAllows(_spokenAudioMode, SpokenAudioClass.safety),
          rideActive: controller.rideStarted && !controller.rideEnded,
        ),
      );
    }
  }

  /// Acknowledges the presented message *and* every repeat it stands for, so a
  /// rider who cancels a `Stopped` is not asked again about the two identical
  /// ones behind it (#178).
  Future<void> _acknowledgeQuickMessage(ReceivedQuickMessage message) async {
    final alert = _quickMessageAlerts.value
        .where((candidate) => candidate.message.eventId == message.eventId)
        .firstOrNull;
    for (final outstanding in alert?.acknowledgeable ?? [message]) {
      await widget.rideController.acknowledgeQuickMessage(outstanding);
    }
    _updateMapOverlays(updateNavigationPosition: false);
  }

  Set<String> get _registeredTecRiderIds => registeredTecRiderIds(
    simulatedRiders: _isSimulation ? _simulationController?.riders : null,
    liveParticipants: widget.rideController.liveParticipants,
  );

  /// The rider the leader's most recently accepted TEC request names, if any.
  /// Ride Lab drives its own virtual roster and has no relayed requests.
  String? get _assignedTecRiderId => _isSimulation
      ? null
      : widget.rideController.tecRoleAssignments.acceptedTecRiderId;

  /// One effective back-marker. A leader-requested TEC wins over an older
  /// self-selection, so the roster, map, gap, rejoin and contact targets do not
  /// simultaneously treat two riders as the back of one group (#128).
  Set<String> get _effectiveTecRiderIds {
    final registered = _registeredTecRiderIds;
    final assigned = _assignedTecRiderId;
    final assignedParticipant = assigned == null
        ? null
        : widget.rideController.participantFor(assigned);
    if (assignedParticipant?.isIncludedInLiveCount == true) return {assigned!};
    return registered;
  }

  Future<void> _maybeAutomaticallyEndRide(
    SituationalAwarenessController awareness,
    route_domain.GeoPoint? localPosition,
  ) async {
    if (_autoEndingRide ||
        !widget.rideController.rideStarted ||
        widget.rideController.rideEnded ||
        widget.rideController.ridePaused ||
        widget.rideController.markerActive) {
      return;
    }
    final session = widget.rideController.session;
    // A real ride remains leader-owned. Ride Lab drives the entire virtual
    // group locally, so completion must work from its leader, follower and TEC
    // perspectives alike.
    if (session == null || (!_isSimulation && session.role != RideRole.lead)) {
      return;
    }
    final route = _activeRoute;
    final destination = _routeDestination(route);
    if (destination == null) return;
    // Monotonic progress along the plan, not proximity to its last point. On a
    // loop the two are the same thing at the start line (#206).
    final progress = _completionProgressTracker.update(route, localPosition);
    final assessment = _rideCompletionDetector.assess(
      destination: awareness_geo.GeoPoint(
        latitude: destination.latitude,
        longitude: destination.longitude,
      ),
      riderLocations: awareness.riderLocations,
      now: DateTime.now(),
      routeProgressFraction: progress.totalMeters <= 0
          ? 0
          : progress.progressMeters / progress.totalMeters,
    );
    if (!assessment.ready) {
      _completionPromptedForArrival = false;
      _rideCompletionSuggestion.value = null;
      return;
    }
    // A dismissed suggestion stays dismissed while the group remains inside
    // the destination radius. Leaving and returning arms a fresh suggestion.
    if (_completionPromptedForArrival) return;
    _completionPromptedForArrival = true;
    // Offered, not imposed: the rider keeps the map and the guidance, and acts
    // on this when they are ready. Nothing is awaited here, so arrival no
    // longer holds the ride open behind a barrier.
    _rideCompletionSuggestion.value = assessment;
  }

  /// The rider waved the suggestion away.
  ///
  /// It stays away while the group remains inside the destination radius, which
  /// `_completionPromptedForArrival` already tracks; leaving and returning arms
  /// a fresh one, exactly as the modal behaved.
  void _dismissRideCompletionSuggestion() =>
      _rideCompletionSuggestion.value = null;

  /// The rider chose to end it for the group.
  ///
  /// Ending for everyone is irreversible for the group, so the confirmation
  /// carrying `endRideConsequence` stays. #380 was about the suggestion not
  /// blocking, not about removing the consequence.
  Future<void> _endRideFromCompletionSuggestion() async {
    if (_autoEndingRide) return;
    _autoEndingRide = true;
    try {
      if (!mounted) return;
      // Nobody else is in a simulation to end it for.
      if (_isSimulation) {
        await _confirmLeaveRideFromMap();
        return;
      }
      final decision = await showRideCompletionDialog(
        context,
        assessment: _rideCompletionSuggestion.value ?? _emptyAssessment,
        relayCanCarryReopen: _relayCanCarryReopen,
      );
      if (decision == RideCompletionDecision.endForEveryone) {
        _rideCompletionSuggestion.value = null;
        await widget.rideController.endRide();
      }
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Could not end the completed ride: $error\n$stackTrace');
      }
    } finally {
      _autoEndingRide = false;
    }
  }

  static const _emptyAssessment = RideCompletionAssessment(
    routeProgressFraction: 0,
    minimumRouteProgressFraction: 0,
    destinationRadiusMeters: 0,
    riderCount: 0,
    freshRiderCount: 0,
    arrivedRiderCount: 0,
  );

  static route_domain.GeoPoint? _routeDestination(
    route_domain.ImportedRoute? route,
  ) {
    if (route == null) return null;
    for (final path in route.paths.reversed) {
      if (path.points.isNotEmpty) return path.points.last;
    }
    return route.waypoints.isEmpty ? null : route.waypoints.last.point;
  }

  /// Ride Lab drives the same trail model as a real ride, so the simulator can
  /// no longer show a leader track the live path never builds (#100).
  void _updateSimulationRiderTrails(List<SimulatedRiderSnapshot> riders) =>
      _publishRiderTrails([
        for (final rider in riders)
          RiderTrail(
            riderId: rider.id,
            displayName: rider.displayName,
            kind: RiderTrailRecorder.kindFor(
              isLeader: rider.role == RideRole.lead,
              isOffRoute: rider.isOffRoute,
            ),
            // Ride Lab maintains its own ephemeral history; the same per-rider
            // cap is applied here so the simulator and a real ride agree.
            points: _trailRecorder.boundedTrail(
              _routePoints(rider.travelTrail),
            ),
          ),
      ]);

  /// Records and publishes every eligible rider's travelled trail from position
  /// history alone.
  ///
  /// Route matching decides route progress and alerts; it never decides whether
  /// a trail is drawn. The leader's trail also draws on the awareness
  /// controller's leader history, which is rebuilt from the durable journal on
  /// restart, so it survives an app restart mid-ride as far as the journal
  /// allows.
  void _updateRiderTrails(SituationalAwarenessController awareness) {
    if (!widget.rideController.rideStarted) {
      _trailRecorder.clear();
      _riderTravelDirections.clear();
      _publishRiderTrails(const []);
      return;
    }
    final alerts = {
      for (final alert in awareness.routeAlerts) alert.riderId: alert,
    };
    _publishRiderTrails(
      _trailRecorder.update([
        for (final location in awareness.riderLocations)
          RiderTrailUpdate(
            riderId: location.riderId,
            displayName: location.displayName,
            position: route_domain.GeoPoint(
              latitude: location.sample.position.latitude,
              longitude: location.sample.position.longitude,
              recordedAt: location.sample.recordedAt,
            ),
            isLeader: location.role == RideRole.lead,
            isOffRoute: _isOffRouteState(
              alerts[location.riderId]?.assessment.state,
            ),
            isEligible:
                widget.rideController
                    .participantFor(location.riderId)
                    ?.isEligibleForLivePosition ==
                true,
            journalTrail: location.role == RideRole.lead
                ? [
                    for (final sample in awareness.leaderTrailSamples)
                      route_domain.GeoPoint(
                        latitude: sample.position.latitude,
                        longitude: sample.position.longitude,
                        recordedAt: sample.recordedAt,
                      ),
                  ]
                : null,
          ),
      ]),
    );
    unawaited(_updateRejoinRoute(awareness));
  }

  /// Issue #102: keeps the local rider's advisory rejoin breadcrumb current.
  ///
  /// Only the local rider is planned for. The breadcrumb belongs to whoever is
  /// off route and nothing here is relayed, so no other rider's rejoin route can
  /// reach this map. Recompute frequency is bounded inside [RouteRejoinPlanner];
  /// this only serialises the calls so a burst of location events cannot overlap
  /// them.
  Future<void> _updateRejoinRoute(SituationalAwarenessController awareness) {
    _rejoinChain = _rejoinChain.then((_) async {
      // Ride Lab drives a virtual group and the headless mode has no map, so
      // neither may reach a real routing provider.
      if (!mounted || _isSimulation || !widget.enableNativeServices) return;
      final session = widget.rideController.session;
      final local = awareness.localLocation;
      final alert = session == null
          ? null
          : awareness.alertFor(session.localRiderId);
      if (session == null || local == null || alert == null) {
        _setRejoinPlan(null);
        return;
      }
      // The TEC is resolved through the one availability model (#113) rather
      // than a null check, so "nobody is TEC", "registered but never reported"
      // and "last fix too old to trust" all fall back to the leader.
      final tec = const LeaderRideStatusCalculator().resolveTecTarget(
        localRiderId: session.localRiderId,
        riderLocations: awareness.riderLocations,
        registeredTecRiderIds: _effectiveTecRiderIds,
        now: DateTime.now(),
      );
      final leader = _newestLocationFor(awareness, RideRole.lead);
      _speakRejoinRecalculation(alert.assessment);
      final plan = await _rejoinPlanner.update(
        riderId: session.localRiderId,
        sample: local.sample,
        assessment: alert.assessment,
        plannedRoute: awareness.route,
        followingLeaderTrack: awareness.isFollowingLeaderTrack(
          session.localRiderId,
        ),
        leaderPosition: leader?.sample.position,
        tecAvailability: tec.availability,
        tecPosition: tec.navigableLocation?.sample.position,
      );
      if (!mounted) return;
      final presentedPlan = plan.severity == RouteRejoinSeverity.onRoute
          ? null
          : plan;
      if (!_shouldDeferRejoinNavigation(presentedPlan, local.sample.position)) {
        _setRejoinPlan(presentedPlan);
      }
      await _relayRejoinPlanToLeader(plan, session);
    });
    return _rejoinChain;
  }

  bool _shouldDeferRejoinNavigation(
    RouteRejoinPlan? plan,
    awareness_geo.GeoPoint riderPosition,
  ) {
    final passed = _passedManeuverPosition;
    final metersSincePrevious = passed == null
        ? null
        : GeoCalculations.distanceMeters(
            riderPosition,
            awareness_geo.GeoPoint(
              latitude: passed.latitude,
              longitude: passed.longitude,
            ),
          );
    return shouldDeferRejoinNavigation(
      hasRoutedPlan: plan?.hasBreadcrumb ?? false,
      distanceToCurrentManeuverMeters:
          _latestNavigationGuidance?.distanceMeters,
      metersSincePreviousManeuver: metersSincePrevious,
    );
  }

  /// Feeds the current gap into the trend tracker.
  ///
  /// The history is dropped when the role moves to a different rider: the
  /// previous TEC's gap says nothing about the new one's, and carrying it over
  /// would report a trend for a rider who has only just been asked.
  void _updateTecGapTrend(SituationalAwarenessController awareness) {
    final status = _leaderStatus.value;
    if (status == null) {
      _tecGapTrendTracker.reset();
      _tecGapTrend.value = TecGapTrend.unknown;
      return;
    }
    if (status.tecRiderId != _trendedTecRiderId) {
      _trendedTecRiderId = status.tecRiderId;
      _tecGapTrendTracker.reset();
    }
    final tecPosition = status.tecRiderId == null
        ? null
        : awareness.riderLocations
              .where((rider) => rider.riderId == status.tecRiderId)
              .map((rider) => rider.sample.position)
              .firstOrNull;
    _tecGapTrend.value = _tecGapTrendTracker.update(
      availability: status.tecAvailability,
      gapMeters: status.distanceToTecMeters,
      tecPosition: tecPosition,
      now: DateTime.now(),
    );
    _speakStretchedGroup(status);
  }

  /// Tells a leader who is riding away from the back marker, in one sentence.
  ///
  /// A safety prompt like the camera's (#430): alerts-only keeps it and silent
  /// does not. How far and how often is [LeaderTecAudioAlertPolicy]'s.
  void _speakStretchedGroup(LeaderRideStatus status) {
    final speaker = _spokenGuidance;
    if (speaker == null) return;
    final controller = widget.rideController;
    final active =
        controller.rideStarted &&
        !controller.rideEnded &&
        !controller.ridePaused;
    final allowed = spokenAudioAllows(
      _spokenAudioMode,
      SpokenAudioClass.safety,
    );
    final now = DateTime.now();
    final phrase = _leaderTecAudio.maybePrompt(
      isLeader: controller.isLocalRideLeader,
      tecGapTrend: _tecGapTrend.value,
      moving: _mapNavigationPosition.value?.isMoving ?? false,
      muted: !allowed || !active,
      gapMeters: status.distanceToTecMeters,
      gapSeconds: status.estimatedTimeToTec?.inSeconds.toDouble(),
      now: now,
    );
    if (phrase == null) return;
    unawaited(
      speaker.speakAlert(
        // The speaker says a key once a ride, and this can be true again later.
        key: 'tec-gap:${now.millisecondsSinceEpoch}',
        phrase: phrase,
        enabled: allowed,
        rideActive: active,
      ),
    );
  }

  /// Issue #128 part 2: relays the local rider's rejoin plan to the leader, and
  /// to nobody else.
  ///
  /// The bound is [RejoinRouteRelayGate]'s, not #102's: one share per 120 s,
  /// with a clear exempt so an expiry is prompt. The leader already learns that
  /// this rider is off course, and how badly, from the unthrottled deviation
  /// alert; this carries only the geometry.
  Future<void> _relayRejoinPlanToLeader(
    RouteRejoinPlan? plan,
    RideSession session,
  ) async {
    if (_isSimulation) return;
    final controller = widget.rideController;
    // Nothing to address a leader-only event to, and a leader has their own plan
    // already: in both cases the gate is still evaluated so a share already sent
    // is cleared rather than left on the leader's map.
    final hasLeaderRecipient =
        controller.leaderRiderId != null &&
        controller.leaderRiderId != session.localRiderId;
    final decision = _rejoinRelayGate.evaluate(
      plan: hasLeaderRecipient ? plan : null,
      displayName: session.displayName,
      routeRevisionNumber: controller.authoritativeRouteState.revisionNumber,
      now: DateTime.now(),
      rideEnded: controller.rideEnded,
    );
    final share = decision.share;
    if (share == null) return;
    final relayCanCarry =
        _internetRelayController?.supportsCapability(
          RelayProtocolCapabilities.rejoinRouteSharing,
        ) ??
        true;
    final sent = await controller.shareRejoinRoute(
      share,
      relayCanCarryShare: relayCanCarry,
    );
    if (sent || !mounted) return;
    // Only ever raised for a share, never for a clear: a clear that cannot be
    // sent is covered by the share's own TTL expiring on the leader's phone.
    if (decision.action == RejoinRouteRelayAction.share && !relayCanCarry) {
      _rejoinRelayGate.reset();
      if (_warnings.add(
        PresenceLimitation.rejoinSharingUnsupportedByService.message,
      )) {
        setState(() {});
      }
    }
  }

  void _setRejoinPlan(RouteRejoinPlan? plan) {
    if (plan == null) _rejoinRecalculationAnnounced = false;
    _lastRejoinPlan = plan;
    final leg = _catchupLeg;
    final guidance = plan?.guidance;
    final trace = leg != null
        ? MapOverlayTrace(
            id: 'catchup',
            points: leg.paths.single.points,
            label: 'Catch-up directions',
            kind: RiderTrailKind.rejoin,
          )
        : plan?.hasBreadcrumb ?? false
        ? MapOverlayTrace(
            id: 'rejoin-${plan!.riderId}',
            points: _routePoints(plan.breadcrumb),
            label: 'Advisory rejoin route',
            kind: RiderTrailKind.rejoin,
          )
        : null;
    if (trace != _rejoinTrace) {
      _rejoinTrace = trace;
      _pushRiderTrails();
    }
    final navigationRoute = leg ?? rejoinNavigationRoute(plan);
    if (_rejoinNavigationRoute.value?.id != navigationRoute?.id) {
      _rejoinNavigationRoute.value = navigationRoute;
      // Only on a change, so a rider circling off route does not fill the log
      // with the same line (#414). The bound in #128's relay gate exists for the
      // same reason.
      _diagnostics?.recordReroute(
        reason: 'rejoin plan changed',
        succeeded: navigationRoute != null,
      );
    }
    if (guidance != _rejoinGuidance) {
      setState(() => _rejoinGuidance = guidance);
    }
  }

  /// Announces the state transition once, before the network route returns.
  ///
  /// A moving rider otherwise hears silence while the original turn prompts are
  /// suppressed, which made the first eventual reroute instruction feel both
  /// late and unexplained (#444).
  void _speakRejoinRecalculation(RouteDeviationAssessment assessment) {
    if (_rejoinRecalculationAnnounced ||
        assessment.state != RouteTrackingState.offRoute) {
      return;
    }
    _rejoinRecalculationAnnounced = true;
    final speaker = _spokenGuidance;
    final controller = widget.rideController;
    if (speaker == null) return;
    final episode =
        assessment.offRouteSince?.microsecondsSinceEpoch ??
        assessment.evaluatedAt.microsecondsSinceEpoch;
    unawaited(
      speaker.speakAlert(
        key:
            'rejoin-recalculating:${controller.session?.localRiderId}:$episode',
        phrase: 'Off route. Recalculating directions.',
        enabled: spokenAudioAllows(
          widget.spokenGuidance?.mode ?? SpokenAudioMode.silent,
          SpokenAudioClass.navigation,
        ),
        rideActive:
            controller.rideStarted &&
            !controller.rideEnded &&
            !controller.ridePaused,
      ),
    );
  }

  static RiderLocation? _newestLocationFor(
    SituationalAwarenessController awareness,
    RideRole role,
  ) {
    RiderLocation? newest;
    for (final location in awareness.riderLocations) {
      if (location.role != role) continue;
      if (newest == null ||
          location.sample.recordedAt.isAfter(newest.sample.recordedAt)) {
        newest = location;
      }
    }
    return newest;
  }

  static List<route_domain.GeoPoint> _routePoints(
    List<awareness_geo.GeoPoint> points,
  ) => [
    for (final point in points)
      route_domain.GeoPoint(
        latitude: point.latitude,
        longitude: point.longitude,
      ),
  ];

  void _publishRiderTrails(List<RiderTrail> trails) {
    _recordedTrailTraces = List.unmodifiable([
      for (final trail in trails.where((trail) => trail.isRenderable))
        for (final (index, points)
            in _trailRecorder
                .continuousSegments(trail.points)
                .where((segment) => segment.length >= 2)
                .indexed)
          MapOverlayTrace(
            id: index == 0
                ? 'trail-${trail.riderId}'
                : 'trail-${trail.riderId}-$index',
            points: points,
            label: switch (trail.kind) {
              RiderTrailKind.leader => '${trail.displayName} leader trail',
              RiderTrailKind.offRoute => '${trail.displayName} off-route trace',
              RiderTrailKind.rider => '${trail.displayName} trail',
              // RiderTrailRecorder only records where riders have been, so it
              // never produces a rejoin route.
              RiderTrailKind.rejoin => '${trail.displayName} rejoin route',
            },
            kind: trail.kind,
          ),
    ]);
    _pushRiderTrails();
  }

  /// The rejoin breadcrumbs are appended last so they draw above the trails in
  /// the flutter_map fallback, matching the MapLibre layer order. Shared
  /// breadcrumbs from other riders sit under the local rider's own, which is the
  /// only one that is guidance for this phone.
  /// Every trace is simplified for display here, once per change, rather than
  /// in a renderer or on every frame: this is the single point both map
  /// implementations read from, so the bound cannot apply to only one of them
  /// (#165).
  void _pushRiderTrails() {
    _riderTrails.value = List.unmodifiable([
      for (final trace in [
        ..._recordedTrailTraces,
        ..._sharedRejoinTraces,
        ?_rejoinTrace,
      ])
        _simplifiedForDisplay(trace),
    ]);
  }

  MapOverlayTrace _simplifiedForDisplay(MapOverlayTrace trace) {
    final simplified = _trailSimplifier.simplify(trace.points);
    if (simplified.length == trace.points.length) return trace;
    return MapOverlayTrace(
      id: trace.id,
      points: simplified,
      label: trace.label,
      kind: trace.kind,
    );
  }

  /// Issue #128 part 2: refreshes the rejoin breadcrumbs other riders have
  /// shared with this phone.
  ///
  /// Every gate lives in [SharedRejoinRouteReducer] — addressed to this rider,
  /// authored by the rider it describes, matching the current route revision,
  /// inside its own TTL, not cleared, not from someone who has left — so a share
  /// vanishing on rejoin, on a route change and at ride end all fall out of one
  /// rule set rather than three UI checks. Ride Lab has no relay, so it has
  /// nothing to show.
  void _updateSharedRejoinTraces() {
    final shares = _isSimulation
        ? const <String, SharedRejoinRoute>{}
        : widget.rideController.sharedRejoinRoutes;
    final traces = <MapOverlayTrace>[
      for (final share in shares.values)
        MapOverlayTrace(
          id: 'shared-rejoin-${share.riderId}',
          points: _routePoints(share.breadcrumb),
          label: share.mapLabel,
          kind: RiderTrailKind.rejoin,
        ),
    ]..sort((left, right) => left.id.compareTo(right.id));
    if (_sameTraces(_sharedRejoinTraces, traces)) return;
    _sharedRejoinTraces = List.unmodifiable(traces);
    _pushRiderTrails();
  }

  static bool _sameTraces(
    List<MapOverlayTrace> current,
    List<MapOverlayTrace> next,
  ) {
    if (current.length != next.length) return false;
    for (var index = 0; index < current.length; index += 1) {
      if (current[index].id != next[index].id ||
          current[index].label != next[index].label ||
          current[index].points.length != next[index].points.length) {
        return false;
      }
    }
    return true;
  }

  static bool _isOffRouteState(RouteTrackingState? state) =>
      state == RouteTrackingState.suspectedOffRoute ||
      state == RouteTrackingState.offRoute ||
      state == RouteTrackingState.recovering;

  /// One reported hazard as a map marker (#135).
  ///
  /// The symbol - shape, glyph, fill, freshness - is resolved here and travels
  /// on the marker, so both renderers draw the same thing and the tap text is
  /// the same sentence in both.
  static MapOverlayMarker _hazardOverlayMarker(
    HazardReport report,
    DateTime now,
  ) {
    final symbol = HazardMapSymbols.forReport(report, now: now);
    return MapOverlayMarker(
      id: 'hazard-${report.id}',
      point: route_domain.GeoPoint(
        latitude: report.position.latitude,
        longitude: report.position.longitude,
      ),
      label: HazardMapSymbols.describe(report, now: now),
      color: symbol.fill,
      hazardSymbol: symbol,
    );
  }

  static List<awareness_geo.GeoPoint> _markerRouteFor(
    route_domain.ImportedRoute? route,
  ) {
    if (route == null || route.paths.isEmpty) return const [];
    final longestPath = route.paths.reduce(
      (current, candidate) =>
          candidate.points.length > current.points.length ? candidate : current,
    );
    return longestPath.points
        .map(
          (point) => awareness_geo.GeoPoint(
            latitude: point.latitude,
            longitude: point.longitude,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _onReceivedEvent(
    RideEvent event,
    RideTransportEvidence transport,
  ) async {
    widget.rideController.noteTransportObservation(event.id, transport);
    if (_isSituationalEvent(event.type)) {
      final awareness = _awarenessController;
      if (awareness == null) {
        widget.rideController.ingestStoredEvent(event);
        return;
      }
      try {
        await awareness.ingestRemoteEvent(event);
      } on Object catch (error, stackTrace) {
        if (kDebugMode) {
          debugPrint(
            'Rejected received situational event: $error\n$stackTrace',
          );
        }
      }
    } else {
      widget.rideController.ingestStoredEvent(event);
    }
  }

  static bool _isSituationalEvent(RideEventType type) => switch (type) {
    RideEventType.riderLocationUpdated ||
    RideEventType.hazardReported ||
    RideEventType.hazardCleared ||
    RideEventType.routeDeviationChanged ||
    RideEventType.routeAlertAcknowledged => true,
    _ => false,
  };

  void _onRideControllerChanged() {
    final session = widget.rideController.session;
    // Riding with others replaces this ride with a new one (#847). The app
    // gives the new ride its own shell; until it does, this one must not try
    // to adopt a session that is not its own.
    if (session != null && session.rideId != _rideId) return;
    final rideStarted =
        widget.rideController.rideStarted && !widget.rideController.rideEnded;
    final rideJustStarted = rideStarted && !_observedRideStarted;
    _observedRideStarted = rideStarted;
    _crashMonitor?.update();
    // The journal only accepts fixes from the start onwards, so the first fix
    // after the start has nothing to be measured against and must report
    // whatever the rider has or has not moved since.
    if (rideJustStarted) _positionReportGate.reset();
    if (rideJustStarted) unawaited(_prepareSpokenGuidanceIfNeeded());
    if (session != null) {
      _awarenessController?.updateLocalSession(session);
      _observerAccessController?.updateSession(session);
      _updateMapOverlays();
      unawaited(_synchroniseRideControllers());
      if (rideJustStarted && !_localRideStartInProgress) {
        unawaited(_resumeLocationForActiveRide());
      }
      if (_lastPushRole != session.role) {
        _lastPushRole = session.role;
        unawaited(_pushNotificationController?.refreshRegistration());
      }
      _publishObserverSnapshot();
      _updateSharedRejoinTraces();
      unawaited(_promptPendingTecRequest());
    }
    if (widget.rideController.rideEnded && !_rideEndHandled) {
      unawaited(_handleRideEnded());
    }
    _schedulePublish();
  }

  /// Gets one location for the map before the ride starts, so a rider can see
  /// themselves while the group is still gathering (#300).
  ///
  /// Location used to start only once the ride had, which left the pre-start map
  /// with no own position and no way to get one - reported as "before I started
  /// a ride I couldn't see my own position and there was no way to get it".
  /// Gathering is exactly when a group is checking who has arrived and where
  /// they are.
  ///
  /// **Getting this fix does not start recording.** It reaches the map through
  /// `_onDeviceLocationChanged`, which only redraws overlays;
  /// `SituationalAwarenessController.recordLocalLocation` refuses every sample
  /// until `rideStarted`. The current fix may be shared through ephemeral
  /// presence so the gathering map can show who has arrived, but it never
  /// becomes a pre-start trail or durable location event.
  ///
  /// This must remain a one-shot request. The ride-grade stream enables iOS
  /// background location and Android's foreground service plus wake lock; merely
  /// preparing a ride must not keep those running indefinitely (#763). A failure
  /// here is silent rather than a warning banner - #262 asks for a calmer
  /// pre-start screen, and Follow me still surfaces a genuine permission problem
  /// when the rider asks for it.
  Future<void> _refreshLocationForPreStartMap() async {
    final locationController = _locationController;
    final locationLifecycle = _rideLocationLifecycle;
    if (locationController == null ||
        locationLifecycle == null ||
        widget.rideController.rideStarted ||
        widget.rideController.rideEnded) {
      return;
    }
    try {
      await locationLifecycle.prepareWaitingRideMap();
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Could not start GPS before the ride: $error\n$stackTrace');
      }
    }
  }

  Future<void> _resumeLocationForActiveRide() async {
    final locationController = _locationController;
    if (locationController == null ||
        !widget.rideController.rideStarted ||
        widget.rideController.rideEnded) {
      return;
    }
    // The gap since the last report is not travel, so the next fix reports
    // unconditionally rather than being measured against wherever this rider was
    // when sharing last stopped.
    _positionReportGate.reset();
    try {
      await locationController.resumeIfAuthorized();
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Could not resume live GPS: $error\n$stackTrace');
      }
      final added = _warnings.add(
        'Live GPS could not resume automatically. Use Follow me or Safety '
        'to try again.',
      );
      if (added && mounted) setState(() {});
    }
  }

  // ---------------------------------------------------------------------------
  // Location sharing that ends with the group (#859)
  //
  // Nothing in a ride ends sharing by itself: a started ride that nobody ends keeps
  // publishing this rider's position until the app is killed. The coordinator
  // notices that the group has finished with the rider, asks, and if nobody answers
  // stops. This is the shell's half: what it can read of the ride, and the two
  // switches it can press.
  // ---------------------------------------------------------------------------

  void _startLocationSharing() {
    final session = widget.rideController.session;
    if (session == null || _sharing != null) return;
    final controller = widget.rideController;
    final coordinator = LocationSharingCoordinator(
      rideName: session.rideName,
      hooks: LocationSharingHooks(
        rideRunning: () =>
            mounted && controller.rideStarted && !controller.rideEnded,
        isGroupRide: () => controller.coordinationMode.isGroup,
        // The one reconciled model the map draws from, so the rule and the
        // markers a rider sees cannot disagree about who is where.
        reconciledPresence: _reconciledLivePresence,
        liveRiderIds: () => {
          for (final participant in controller.liveParticipants)
            participant.riderId,
        },
        // "I can see nobody" says something about the ride only while this phone
        // can see the ride at all.
        peersObservable: () =>
            _preStartPresenceController?.availability ==
            PresenceAvailability.live,
        activeRoute: () => _activeRoute,
        activeMarker: () =>
            controller.markerActive ? controller.currentMarkerSession : null,
        ridePausedAt: () => controller.ridePausedAt,
        watchersActive: () =>
            _observerAccessController?.hasActiveGrants ?? false,
        suspendPublishing: () async {
          await _preStartPresenceController?.suspendLocalSharing();
        },
        resumePublishing: () =>
            _preStartPresenceController?.resumeLocalSharing(),
        stopLocation: () async {
          await _locationController?.stop();
        },
        startLocation: _restartLocationForSharing,
        // In the ride log, so a ride that was asked or stopped can be read back
        // afterwards (#456).
        note: (line) => _diagnostics?.recordNote(line),
      ),
    );
    coordinator.addListener(_onSharingChanged);
    coordinator.start();
    _sharing = coordinator;
  }

  /// For ride end, leaving and disposal alike: the ride is over for this phone,
  /// so there is nothing left to ask or to stop, and no notification to leave
  /// behind.
  void _stopLocationSharing() {
    final coordinator = _sharing;
    _sharing = null;
    coordinator?.removeListener(_onSharingChanged);
    coordinator?.dispose();
  }

  void _onSharingChanged() {
    if (mounted) setState(() {});
  }

  /// Whether this ride has a sharing surface at all, known from the first frame
  /// rather than from whether the coordinator has been created yet, so the tree
  /// does not change shape when it is.
  bool get _sharingSurfaceExpected =>
      widget.enableNativeServices &&
      !_isSimulation &&
      widget.rideController.coordinationMode.isGroup;

  /// Starts the stream again for "resume sharing". Only true when it really
  /// started: a rider told "sharing" while nothing is flowing has been misled.
  Future<bool> _restartLocationForSharing() async {
    final locationController = _locationController;
    if (locationController == null) return false;
    try {
      await locationController.requestAndStart();
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Could not resume location sharing: $error\n$stackTrace');
      }
    }
    if (!locationController.status.canSample) {
      final added = _warnings.add(
        'Location sharing could not restart. Check that Location Services are '
        'on and that Tail End Charlie is allowed to use them.',
      );
      if (added && mounted) setState(() {});
      return false;
    }
    // The gap since the last report is not travel.
    _positionReportGate.reset();
    return true;
  }

  /// The bar that asks the question, and then says sharing is off. Null while
  /// sharing is on and there is nothing to ask.
  Widget? _buildSharingBar({required bool handleBottomInset}) {
    final sharing = _sharing;
    if (sharing == null || sharing.phase == SharingGuardPhase.sharing) {
      return null;
    }
    return SafeArea(
      top: false,
      bottom: handleBottomInset,
      child: LocationSharingBar(
        phase: sharing.phase,
        copy: sharing.copy,
        pauseReason: sharing.pauseReason,
        awayFor: sharing.awayFor,
        riding: sharing.movedRecently,
        resuming: sharing.resuming,
        onKeepSharing: sharing.keepSharing,
        onStopSharing: () => unawaited(sharing.stopByRider()),
        onResume: () => unawaited(sharing.resumeByRider()),
      ),
    );
  }

  Widget? _buildSharingCard() {
    final sharing = _sharing;
    if (sharing == null) return null;
    return LocationSharingCard(
      phase: sharing.phase,
      copy: sharing.copy,
      pauseReason: sharing.pauseReason,
      busy: sharing.resuming,
      onStopSharing: () => unawaited(sharing.stopByRider()),
      onResume: () => unawaited(sharing.resumeByRider()),
    );
  }

  Future<void> _synchroniseRideControllers() async {
    await _replaceAwarenessController(_activeRoute);
    if (!mounted) return;
    if (_isSimulation) {
      await _replaceSimulationController(_activeRoute);
    } else {
      await _applyAuthoritativeRouteDecision();
    }
    _applyRidePauseState();
  }

  void _applyRidePauseState() {
    if (!_isSimulation) return;
    final simulation = _simulationController;
    if (simulation == null) return;
    final rideStarted =
        widget.rideController.rideStarted && !widget.rideController.rideEnded;
    final simulationHadStarted = simulation.rideStarted;
    simulation.setRideStarted(rideStarted);
    if (!rideStarted) {
      _simulationPausedByRide = false;
      return;
    }
    if (widget.rideController.ridePaused) {
      if (simulation.isRunning) {
        simulation.pause();
        _simulationPausedByRide = true;
      }
      return;
    }
    if (!simulationHadStarted || _simulationPausedByRide) {
      _simulationPausedByRide = false;
      simulation.start();
    }
  }

  Future<void> _handleRideEnded() async {
    if (_rideEndHandled) return;
    _rideEndHandled = true;
    _rainLock.handleRideEnded();
    _catchupLeg = null;
    _localReadyToRoll = false;
    _latestLivePresence = const [];
    _readinessTrackedRiderIds.clear();
    _readiness.reset();
    _diagnostics?.recordNote('ride completed');
    _recordTransportVerdict();
    await _diagnosticsWriter?.flush();
    _stalenessTimer?.cancel();
    _externalHazardTimer?.cancel();
    _simulationAwarenessTimer?.cancel();
    _stalenessTimer = null;
    _externalHazardTimer = null;
    _stopLocationSharing();
    await _preStartPresenceController?.stop();
    await _pushNotificationController?.stop();
    await _locationController?.stop();
  }

  Future<void> _startGroupPresence(
    RideSession session,
    PreStartPresenceApi api, {
    TransportEvidenceLedger? evidence,
    RiderLocation? initialPosition,
  }) async {
    final controller = PreStartPresenceController(
      api,
      evidence: evidence,
      localFuelRangeKm: () => _fuelRange?.typicalRangeKm,
      localReadyToRoll: () => _localReadyToRoll,
    );
    _preStartPresenceController = controller;
    controller.addListener(_onPreStartPresenceChanged);
    if (!widget.rideController.rideEnded) {
      await controller.start(session, initialPosition: initialPosition);
    }
  }

  bool get _livePresenceConnected =>
      _preStartPresenceController?.telemetryPublished ?? false;

  void _syncGroupReadinessFromPresence(List<LiveRiderPresence> presence) {
    final session = widget.rideController.session;
    if (session == null) return;
    final now = DateTime.now();
    final seenIds = <String>{session.localRiderId};
    final localMoving = _mapNavigationPosition.value?.isMoving ?? false;
    if (localMoving) _localReadyToRoll = false;
    _readiness.updateRider(
      riderId: session.localRiderId,
      riderName: session.displayName,
      isStationary: !localMoving,
      now: now,
      markedReady: !localMoving && _localReadyToRoll,
    );
    if (!localMoving && !_localReadyToRoll) {
      _readiness.clearReady(session.localRiderId, now: now);
    }
    for (final rider in presence) {
      if (rider.riderId == session.localRiderId) continue;
      seenIds.add(rider.riderId);
      final speed = rider.location?.sample.speedMetersPerSecond;
      final moving = speed != null && speed >= 1.5;
      final stationary = !moving;
      final ready = stationary && rider.readyToRoll == true;
      _readiness.updateRider(
        riderId: rider.riderId,
        riderName: rider.displayName,
        isStationary: stationary,
        now: now,
        markedReady: ready,
      );
      if (stationary && !ready) {
        _readiness.clearReady(rider.riderId, now: now);
      }
    }
    for (final staleId in _readinessTrackedRiderIds.difference(seenIds)) {
      _readiness.removeRider(staleId);
    }
    _readinessTrackedRiderIds
      ..clear()
      ..addAll(seenIds);
  }

  /// Hands the reconciled presence to the one model every surface reads, along
  /// with whether this device can receive positions at all — so a missing marker
  /// is attributed to the transport rather than silently to the rider.
  void _publishLivePresence(List<LiveRiderPresence> presence) {
    _latestLivePresence = presence;
    _syncGroupReadinessFromPresence(presence);
    widget.rideController.observeLivePresence(
      presence,
      // The roster still names the riders who have left, which is how their
      // record survives a departure even if their membership events never
      // reached this phone's journal (#144). It adds nobody to the live count.
      roster: _preStartPresenceController?.roster ?? const [],
      positionChannelUnavailable:
          _preStartPresenceController?.unavailableReason != null,
    );
  }

  void _onPreStartPresenceChanged() {
    if (!mounted) return;
    // Presence is the channel that does not depend on the bulk event batch, so
    // it is what tells the roster a rider has joined.
    _publishLivePresence(_reconciledLivePresence());
    // A capability refusal, a rejected credential or an older peer used to turn
    // live positions off with no visible reason at all.
    for (final limitation
        in _preStartPresenceController?.limitations ?? const []) {
      _warnings.add(limitation.message);
    }
    _updateMapOverlays();
    if (mounted) setState(() {});
  }

  /// One reconciled live-position model: the durable journal, the internet
  /// presence channel, the nearby presence channel and the relay's
  /// cursor-independent roster, merged newest-sample-wins.
  List<LiveRiderPresence> _reconciledLivePresence() {
    final session = widget.rideController.session;
    if (session == null || _isSimulation) return const [];
    final presence = _preStartPresenceController;
    return const LivePresenceReconciler().reconcile(
      now: DateTime.now(),
      localRiderId: session.localRiderId,
      journal: _awarenessController?.riderLocations ?? const [],
      internetPresence: presence?.internetLocations ?? const [],
      internetPresencePositions: presence?.livePositions ?? const [],
      nearbyPresence: presence?.nearbyLocations ?? const [],
      roster: presence?.roster ?? const [],
      // A peer's position is aged on the relay's clock, not this phone's.
      relayClockOffset: presence?.relayClockOffset ?? Duration.zero,
    );
  }

  void _onDeviceLocationChanged() {
    if (!mounted) return;
    final status = _locationController?.status;
    final warningChanged =
        status != null && status.canSample && !status.backgroundCapable
        ? _warnings.add(_backgroundLocationWarning)
        : _warnings.remove(_backgroundLocationWarning);
    // The foreground map follows the newest device fix even if writing that
    // sample to the durable ride journal is briefly delayed or fails. Only
    // the journal feeds trails, summaries and GPX recording.
    _updateMapOverlays(updateDerivedState: false, updateOverlayMarkers: false);
    if (warningChanged) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _sharing?.onLifecycleChanged(state);
    if (state != AppLifecycleState.resumed) {
      // Leaving the foreground is the last certain moment before the process may
      // be reclaimed, so the log is written out here rather than trusted to a
      // tidy end-of-ride that may never arrive (#456).
      unawaited(_diagnosticsWriter?.flush());
    }
    // Follow me can start a foreground stream while the group is gathering.
    // The lifecycle controller stops that optional map aid before it can
    // promote itself into background GPS, but preserves a started ride's
    // navigation and group tracking (#763).
    unawaited(
      _rideLocationLifecycle?.transition(
        state,
        rideStarted: widget.rideController.rideStarted,
        rideEnded: widget.rideController.rideEnded,
      ),
    );
  }

  void _schedulePublish() {
    final eventCount = widget.rideController.eventCount;
    if (eventCount != _observedNearbyPublishEventCount) {
      _observedNearbyPublishEventCount = eventCount;
      _nearbyPublishWorkPending = true;
    }
    if (!_nearbyPublishWorkPending || _nearbyPublishInFlight) return;
    _nearbyPublishWorkPending = false;
    _nearbyPublishInFlight = true;
    unawaited(() async {
      var retryNeeded = false;
      try {
        retryNeeded = await _publishPendingEvents();
      } finally {
        _nearbyPublishInFlight = false;
        if (retryNeeded) {
          // A later controller or transport notification retries it. Do not
          // spin immediately against an unavailable radio.
          _nearbyPublishWorkPending = true;
        } else if (_nearbyPublishWorkPending) {
          // An event arrived while the scan was running.
          _schedulePublish();
        }
      }
    }());
  }

  /// Returns true when at least one event could not be handed to Nearby.
  Future<bool> _publishPendingEvents() async {
    _internetRelayController?.wake();
    final relay = _relayController;
    final session = widget.rideController.session;
    if (!_relayConfigured || relay == null || session == null) return false;
    var retryNeeded = false;
    // RideController is updated one event at a time as the shared store is
    // written. Walking that in-memory view avoids querying and JSON-decoding
    // the complete SQLite ride on every new position (#165).
    for (final event in widget.rideController.events) {
      if (_publishedEventIds.contains(event.id)) continue;
      try {
        // Bounded, because this is an await on a transport from a chain that a
        // rejoin and a cold start both walk over the whole eligible backlog. A
        // publish that never returns would stall every later event behind it for
        // as long as the app is running, and a phone in that state is
        // indistinguishable from a hung app (#209).
        await relay
            .publish(event)
            .timeout(
              _nearbyPublishTimeout,
              onTimeout: () {
                throw TimeoutException('nearby publish', _nearbyPublishTimeout);
              },
            );
        _publishedEventIds.add(event.id);
      } on Object catch (error) {
        retryNeeded = true;
        if (kDebugMode) {
          debugPrint('Could not queue ${event.id} for nearby relay: $error');
        }
      }
    }
    return retryNeeded;
  }

  /// One nearby publish is a local hand-off to the transport, not a round trip,
  /// so seconds are already generous. The number exists to make "never" and
  /// "slow" different outcomes.
  static const _nearbyPublishTimeout = Duration(seconds: 5);

  @override
  Widget build(BuildContext context) {
    if (widget.rideController.rideEnded) {
      return EndedRideScreen(
        controller: widget.rideController,
        distanceUnits: widget.distanceUnits,
        nearbyRelayController: _relayController,
        internetRelayController: _internetRelayController,
        transportEvidence: _transportEvidence,
        onRemoveRide: _removeEndedRide,
        roadRatings: widget.roadRatings,
        completedRideStore: widget.completedRideStore,
        globalRideHeatmap: widget.globalRideHeatmap,
        relayCanCarryReopen: _relayCanCarryReopen,
        // The share on this screen omitted the recorded log entirely, so a rider
        // who ended the ride and pressed the obvious button lost it (#456).
        diagnostics: _endedRideDiagnostics,
      );
    }
    // Leaving the map tab takes its map with it, and the next one starts blank.
    if (_selectedIndex != 0) {
      _mapShowsRideMenu = false;
    }
    // Every tab but Settings acts on what Settings changed, so each arrival
    // reads it again: the Ride tab says how far the tank goes.
    if (_selectedIndex != _riderPreferencesReadFor) {
      _riderPreferencesReadFor = _selectedIndex;
      if (_selectedIndex != _rideDestinations.length - 1) {
        unawaited(_loadRiderPreferences());
      }
    }
    final selectedBody = _isSimulation
        ? switch (_selectedIndex) {
            0 => _buildMap(),
            1 => _buildSimulation(),
            2 => _buildDetails(),
            _ => _buildSettings(),
          }
        : switch (_selectedIndex) {
            0 => _buildMap(),
            1 => _buildDetails(),
            _ => _buildSettings(),
          };
    final session = widget.rideController.session!;
    // Leave and Start belong with the map and the riders. Settings is about the
    // app, and gets the whole height.
    final onSettings = _selectedIndex == _rideDestinations.length - 1;
    final body = widget.rideController.rideStarted || onSettings
        ? selectedBody
        : Column(
            children: [
              // The panel below owns the bottom inset, so what is above it must
              // not add it again.
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: selectedBody,
                ),
              ),
              _PreStartRidePanel(
                rideCode: session.rideCode,
                // Who is here, not who has been here: the waiting-to-start
                // lobby is a live list, and a rider who has left keeps their
                // record in the ride roster instead (#144).
                participants: widget.rideController.liveParticipants,
                coordinationMode: widget.rideController.coordinationMode,
                isLeader: session.role == RideRole.lead,
                busy: widget.rideController.busy || _loading,
                routeName: _activeRoute?.name,
                onStartRide: _confirmStartRide,
                // "Change" reopens the route it names; with none yet, the
                // sources to choose one from (#847).
                onChooseRoute: _hasRoute
                    ? _requestRouteEdit
                    : _requestRouteChange,
                onJoinGroup: widget.onJoinGroupRequested == null
                    ? null
                    : _joinGroupBeforeStart,
                onOpenRoster: _openRoster,
                onLeave: _confirmLeaveRideFromMap,
                isSimulation: _isSimulation,
              ),
            ],
          );

    return ValueListenableBuilder<MapNavigationPosition?>(
      valueListenable: _mapNavigationPosition,
      builder: (context, navigationPosition, _) {
        final landscape =
            MediaQuery.orientationOf(context) == Orientation.landscape;
        // The native map flashes when a bottom bar is repeatedly inserted as
        // GPS speed dips at lights. Once there is a navigation fix, preserve
        // the map viewport until the rider deliberately leaves the map tab.
        // Not route-gated, like the map's own chrome (#124): a group riding
        // with no route needs the space just as much.
        final hideWhileMoving =
            widget.rideController.rideStarted &&
            _selectedIndex == 0 &&
            (navigationPosition != null ||
                _junctionMarkerOverlay.value != null ||
                _holdingNavigationChromeForMarkerExit);
        // Null unless this is a group ride this phone is sharing in (#859).
        final sharingPhase = _sharing?.phase;
        final destinations = [
          for (final destination in _rideDestinations)
            NavigationDestination(
              icon: _withSharingBadge(
                destination,
                Icon(destination.icon),
                sharingPhase,
              ),
              selectedIcon: _withSharingBadge(
                destination,
                Icon(destination.selectedIcon),
                sharingPhase,
              ),
              label: destination.label,
            ),
        ];
        // Whatever hides the navigation also has to offer the way back, and it
        // has to be this shell that does: the map cannot be relied on for it.
        // It renders a spinner until its style loads, and a rider whose bar is
        // already gone would have nothing at all until that finished — which is
        // exactly the state a widget test lands in, and the state a slow phone
        // lands in on a cold start.
        final ridingBody = hideWhileMoving
            ? Stack(
                children: [
                  Positioned.fill(child: body),
                  // The map's dock carries the menu. This is what stands in for
                  // it until the map says the dock is up: a map still loading,
                  // or one that failed to, cannot be what a rider depends on to
                  // leave it (#404).
                  if (!_mapShowsRideMenu)
                    Positioned(
                      left: 12,
                      top: MediaQuery.paddingOf(context).top + 12,
                      child: _withSharingStatusDot(
                        sharingPhase,
                        FloatingActionButton.extended(
                          key: const Key('ride-menu-button'),
                          heroTag: 'ride-relay-shell-menu',
                          tooltip: 'Ride actions',
                          onPressed: _openRideMenu,
                          icon: const Icon(Icons.menu_rounded),
                          label: const Text('Menu'),
                        ),
                      ),
                    ),
                ],
              )
            : body;
        // The sharing question (#859) sits at the foot of whatever is on screen,
        // above the navigation bar when there is one. The map keeps everything
        // above it and the controls it already has. With no bar of its own below
        // it, the question owns the bottom inset and the map must not add it
        // again.
        //
        // The wrapper is there for the whole of a group ride, not only while the
        // question is up, so the map under it is never re-parented.
        final footerOwnsInset = hideWhileMoving || landscape;
        final sharingBar = _buildSharingBar(handleBottomInset: footerOwnsInset);
        Widget withSharingBar(Widget content) => !_sharingSurfaceExpected
            ? content
            : LocationSharingFooter(
                bar: sharingBar,
                ownsBottomInset: footerOwnsInset,
                child: content,
              );
        if (landscape && !hideWhileMoving) {
          return Scaffold(
            body: Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    key: const Key('landscape-navigation-rail'),
                    // Wider than the 56 it was, to carry the words. Same
                    // reasoning as the portrait bar: this rail is hidden while
                    // the rider is moving, so its cost is paid only at a
                    // standstill, and four unlabelled icons are what #306 is
                    // about.
                    minWidth: 72,
                    groupAlignment: -0.7,
                    labelType: NavigationRailLabelType.all,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    destinations: [
                      for (final destination in destinations)
                        NavigationRailDestination(
                          icon: destination.icon,
                          selectedIcon: destination.selectedIcon,
                          label: Text(destination.label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: withSharingBar(body)),
              ],
            ),
          );
        }
        return Scaffold(
          // Both orientations arrive here when the chrome is hidden: the
          // landscape rail above is only taken while it is showing.
          body: withSharingBar(ridingBody),
          bottomNavigationBar: hideWhileMoving
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // In the lobby the panel above is the bar's own colour, and
                    // the two ran together.
                    if (!widget.rideController.rideStarted)
                      const Divider(
                        key: Key('lobby-navigation-divider'),
                        height: 1,
                        thickness: 1,
                        color: TecColors.hairline,
                      ),
                    NavigationBar(
                      height: landscape ? 60 : 68,
                      // Named, not four bare icons.
                      //
                      // #306: "no feature reachable only through an unlabelled
                      // icon", after a shipped feature was concluded missing
                      // because its only affordance was one. This bar is the app's
                      // primary navigation and it was hiding what its four
                      // destinations are.
                      //
                      // It costs nothing where it matters: the whole bar is already
                      // hidden while the rider is moving (`hideWhileMoving`), so
                      // labels only ever appear at a standstill, which is exactly
                      // the surface that can afford words.
                      labelBehavior:
                          NavigationDestinationLabelBehavior.alwaysShow,
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) =>
                          setState(() => _selectedIndex = index),
                      destinations: destinations,
                    ),
                  ],
                ),
        );
      },
    );
  }

  /// The Ride tab carries the sharing dot because it is where the words that go
  /// with it are read (#859).
  Widget _withSharingBadge(
    RideDestination destination,
    Widget icon,
    SharingGuardPhase? phase,
  ) => phase == null || destination.label != 'Ride'
      ? icon
      : LocationSharingBadge(phase: phase, child: icon);

  /// Whether the map is drawing the way to the ride menu right now, and which
  /// map said so.
  bool _mapShowsRideMenu = false;
  String? _rideMenuMapKey;

  Widget _withSharingStatusDot(SharingGuardPhase? phase, Widget child) =>
      phase == null ? child : LocationSharingBadge(phase: phase, child: child);

  Widget _buildMap() {
    if (!widget.enableNativeServices && !_isSimulation) {
      return Scaffold(
        appBar: AppBar(title: const Text('Navigation')),
        body: const Center(child: Text('Navigation map')),
      );
    }
    final routeStore = activeRideMapStoreWhenReady(
      initializing: _loading,
      isSimulation: _isSimulation,
      rideRouteStore: _rideRouteStore,
      simulationRouteStore: _simulationRouteStore,
    );
    if (routeStore == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final mapKey =
        'ride-map:${_appliedAuthoritativeRouteRevision ?? 'local'}:'
        '${_activeRoute?.id ?? 'none'}';
    // A new map has not drawn anything yet, whatever the last one said.
    if (mapKey != _rideMenuMapKey) {
      _rideMenuMapKey = mapKey;
      _mapShowsRideMenu = false;
    }
    return RideMapFeature.fromEnvironment(
      cockpitBridge: _cockpit,
      key: ValueKey(mapKey),
      demoRouteChoice: widget.demoRouteChoice,
      currentPosition: _mapPosition,
      completedRideStore: widget.completedRideStore,
      globalRideHeatmap: widget.globalRideHeatmap,
      navigationPosition: _mapNavigationPosition,
      overlayMarkers: _mapOverlays,
      riderTrails: _riderTrails,
      rejoinNavigationRoute: _rejoinNavigationRoute,
      leaderStatus: _leaderStatus,
      tecGapTrend: _tecGapTrend,
      groupRiderCount: widget.rideController.liveParticipants.length,
      onOpenRoster: _openRoster,
      // The dock carries the way to the other tabs, and this shell keeps its own
      // until the map says the dock is up - see _openRideMenu and #404.
      onOpenRideMenu: _openRideMenu,
      onRideMenuShown: (shown) {
        if (!mounted || shown == _mapShowsRideMenu) return;
        setState(() => _mapShowsRideMenu = shown);
      },
      // The dot is the persistent sign that this phone is sharing the rider's
      // position (#859): small enough to cost the road ahead nothing.
      rideMenuDecorator: (child) =>
          _withSharingStatusDot(_sharing?.phase, child),
      rainLockController: _rainLock,
      handlebarPreferences:
          widget.handlebarPreferences ?? _savedHandlebarPreferences,
      onToggleMute: widget.spokenGuidance == null ? null : _toggleMute,
      junctionMarkerOverlay: _junctionMarkerOverlay,
      enforcementAlert: _enforcementAlert,
      rideCompletionSuggestion: _rideCompletionSuggestion,
      onEndRideForEveryone: _endRideFromCompletionSuggestion,
      onDismissRideCompletion: _dismissRideCompletionSuggestion,
      quickMessageAlerts: _quickMessageAlerts,
      onAcknowledgeQuickMessage: _acknowledgeQuickMessage,
      dismissedQuickMessageInterruptIds: _dismissedQuickMessageInterruptIds,
      dismissedQuickMessageReceiptIds: _dismissedQuickMessageReceiptIds,
      onDismissQuickMessageInterrupt: _dismissedQuickMessageInterruptIds.add,
      onDismissQuickMessageReceipt: _dismissedQuickMessageReceiptIds.add,
      dismissedEnforcementAlertId: _dismissedEnforcementAlertId,
      onDismissEnforcementAlert: (id) => _dismissedEnforcementAlertId = id,
      initialRouteStartConnector: _routeStartConnector,
      onRouteStartConnectorChanged: (connector) =>
          _routeStartConnector = connector,
      onReportHazard:
          _awarenessController == null || !_enforcementReportsAllowed
          ? null
          : _reportHazardFromMap,
      // The leader's one-tap broadcasts (#854), on the leader's phone only.
      onLeaderBroadcast:
          leaderBroadcastsAvailable(
            isLocalRideLeader: widget.rideController.isLocalRideLeader,
            rideStarted: widget.rideController.rideStarted,
            rideEnded: widget.rideController.rideEnded,
            coordinationMode: widget.rideController.coordinationMode,
          )
          ? _sendLeaderBroadcast
          : null,
      emergencyContacts: _emergencyContacts,
      onEmergencyAlert: _sendEmergencyMapAlert,
      onEmergencyIssue: _sendEmergencyMapIssue,
      onEmergencyContactUsed: _onEmergencyContactUsed,
      ridePaused: widget.rideController.ridePaused,
      rideHasNoLeader: widget.rideController.rideHasNoLeader,
      rideStarted: widget.rideController.rideStarted,
      suppressEmptyRoutePrompt: true,
      markerFeaturesEnabled:
          widget.rideController.coordinationMode.usesSecondBikeDropOff,
      // Before the start the panel under the map has it.
      onLeaveRide: widget.rideController.rideStarted
          ? _confirmLeaveRideFromMap
          : null,
      onRouteCommitted: _onRouteChanged,
      onNavigationGuidanceChanged: _onNavigationGuidanceChanged,
      onNavigationViewportChanged: (viewport) {
        final bridge = _carPlayBridge;
        if (bridge != null) unawaited(bridge.publishViewport(viewport));
      },
      onMapStyleResolved: (styleJson) {
        if (!mounted) return;
        _carPlayMapStyleJson = styleJson;
        final bridge = _carPlayBridge;
        if (bridge == null) return;
        final basemap = BasemapConfiguration.fromEnvironment().forBrightness(
          dark: _resolveDarkMap(),
          restrainedLightStyle:
              widget.mapStyleMode.dayStyle == DayMapStyle.restrained,
        );
        unawaited(
          bridge.publishMapStyle(
            styleJson: styleJson,
            fallbackStyleUrl: basemap.styleUrl,
            dark: basemap.dark,
          ),
        );
      },
      changeRouteRequestToken: _changeRouteRequestToken,
      editRouteRequestToken: _editRouteRequestToken,
      onEditRouteRequestHandled: () {
        if (_editRouteRequestToken != null) {
          setState(() => _editRouteRequestToken = null);
        }
      },
      onChangeRouteRequestHandled: _clearChangeRouteRequest,
      pendingSharedGpxFile: _pendingSharedGpxFile,
      pendingInAppRoute: _pendingInAppRoute,
      acquireCurrentPosition: _isSimulation
          ? () async => _mapPosition.value
          : _acquireCurrentPosition,
      routeStore: routeStore,
      // A real ride, so the leadership rule genuinely applies here — unlike
      // free roam, which has no group and no leader (#576).
      routeAuthority: RouteAuthority.forRide(
        isSimulation: _isSimulation,
        isLocalRideLeader: widget.rideController.isLocalRideLeader,
      ),
      distanceUnit: widget.distanceUnits.value,
      speedLimitDisplay: widget.speedLimitDisplay,
      speedAdaptiveZoom: widget.speedAdaptiveZoom,
      showRouteProgress: widget.routeProgressDisplay?.enabled ?? true,
      showGroupMiniMap: widget.miniMapDisplay?.visibleFor(_miniMapRole) ?? true,
      groupMiniMapPinned: widget.miniMapDisplay?.explicitChoice ?? false,
      ridingDisplaySize: widget.mapStyleMode.ridingDisplaySize,
      darkMapStyle: _resolveDarkMap(),
      restrainedLightMapStyle:
          widget.mapStyleMode.dayStyle == DayMapStyle.restrained,
      localMotorcycleStyle:
          widget.rideController.session?.motorcycleStyle ??
          motorcycleIconStyleDefault,
      localRiderSymbol:
          widget.rideController.session?.riderSymbol ?? riderSymbolDefault,
      localDisplayName: widget.rideController.session?.displayName ?? 'You',
      localBadgeColor: _localBadgeColor,
      localMarkerOutline: _localMarkerOutline,
    );
  }

  /// Whether the map is drawn dark.
  ///
  /// The sun-based style follows the rider rather than the last place the phone
  /// remembered, and does not flicker at the moment of sunset. Every other style
  /// is the rider's word and is left alone.
  bool _resolveDarkMap() {
    final auto = _autoDark;
    return widget.mapStyleMode.value == MapStyleMode.sunriseSunset &&
            auto != null
        ? auto
        : widget.mapStyleMode.resolveDark(
            MediaQuery.platformBrightnessOf(context),
          );
  }

  void _refreshAutoDark() {
    final position = _mapPosition.value ?? _mapNavigationPosition.value?.point;
    if (!mounted || position == null) return;
    final dark =
        _autoDayNight.evaluate(
          position: _awarenessPoint(position),
          utc: DateTime.now().toUtc(),
          ambientLux: widget.ambientLux?.value,
        ) ==
        MapBrightnessPreference.night;
    if (dark == _autoDark) return;
    _autoDark = dark;
    if (widget.mapStyleMode.value == MapStyleMode.sunriseSunset) {
      setState(() {});
    }
  }

  /// What follows from this phone having moved, whichever tab is up.
  void _onRiderMoved() {
    if (!mounted) return;
    _refreshAutoDark();
    final position = _mapNavigationPosition.value;
    final riderId = widget.rideController.session?.localRiderId;
    if (position == null || riderId == null) return;
    if (position.isMoving && _isReadyToRoll) {
      // Setting off is what ready was for.
      _localReadyToRoll = false;
      _readiness.removeRider(riderId);
      _preStartPresenceController?.wake();
      setState(() {});
    }
    final end = _catchupLeg?.paths.single.points.last;
    if (end != null &&
        GeoCalculations.distanceMeters(
              _awarenessPoint(position.point),
              _awarenessPoint(end),
            ) <=
            80) {
      _stopCatchup();
      _showRideSnackBar('Catch-up directions finished.');
    }
  }

  /// The choices made in Settings that the ride screen acts on. Read again after
  /// Settings has been open, because it keeps copies of its own.
  Future<void> _loadRiderPreferences() async {
    try {
      final handlebar = widget.handlebarPreferences == null
          ? await HandlebarControllerPreferences.load()
          : null;
      final crash = _crashMonitor != null && widget.crashDetection == null
          ? await CrashDetectionPreferences.load()
          : null;
      final fuel = await BikeFuelRangeProfile.load();
      if (!mounted) {
        handlebar?.dispose();
        crash?.dispose();
        return;
      }
      final fuelChanged = fuel != _fuelRange;
      final changed =
          fuelChanged ||
          handlebar?.preset != _savedHandlebarPreferences?.preset;
      _fuelRange = fuel;
      _savedHandlebarPreferences?.dispose();
      _savedHandlebarPreferences = handlebar;
      _savedCrashDetection?.dispose();
      _savedCrashDetection = crash;
      _crashMonitor?.update();
      if (fuelChanged) _preStartPresenceController?.wake();
      if (changed) setState(() {});
    } on Object catch (error) {
      // The standard layout, no tank and no crash detection: what a rider who
      // never opened Settings has.
      if (kDebugMode) debugPrint('Could not read rider preferences: $error');
    }
  }

  void _toggleMute() {
    final guidance = widget.spokenGuidance;
    if (guidance == null) return;
    final SpokenAudioMode next;
    if (guidance.mode == SpokenAudioMode.silent) {
      next = _modeBeforeMute ?? SpokenAudioMode.everything;
    } else {
      _modeBeforeMute = guidance.mode;
      next = SpokenAudioMode.silent;
    }
    unawaited(guidance.setMode(next));
    _showRideSnackBar(spokenAudioModeLabel(next));
  }

  bool get _isReadyToRoll {
    final riderId = widget.rideController.session?.localRiderId;
    return _localReadyToRoll ||
        (riderId != null &&
            _readiness.readinessOf(riderId, now: DateTime.now()) ==
                RiderReadiness.ready);
  }

  void _toggleReadyToRoll() {
    final session = widget.rideController.session;
    if (session == null) return;
    final now = DateTime.now();
    final nextReady = !_isReadyToRoll;
    setState(() {
      _localReadyToRoll = nextReady;
      _readiness.updateRider(
        riderId: session.localRiderId,
        riderName: session.displayName,
        isStationary: true,
        now: now,
        markedReady: nextReady,
      );
      if (!nextReady) _readiness.clearReady(session.localRiderId, now: now);
    });
    _preStartPresenceController?.wake();
  }

  String _readyToRollSubtitle({required bool moving, required bool ready}) {
    if (moving) return 'For when you are parked';
    if (!_livePresenceConnected) {
      return ready
          ? 'Ticked on this phone until you set off. The group does not see it.'
          : 'Tick when you are fuelled and ready to leave. Kept on this phone: '
                'the group does not see it.';
    }
    final session = widget.rideController.session;
    final summary = _readiness.summary(now: DateTime.now());
    final remotePeers = _latestLivePresence
        .where((rider) => rider.riderId != session?.localRiderId)
        .toList(growable: false);
    final missingCheckIns = remotePeers
        .where((rider) => rider.readyToRoll == null)
        .toList(growable: false);
    if (summary.totalCount > 1) {
      final base = summary.allReady
          ? '${summary.readyCount}/${summary.totalCount} ready to roll · '
                'Everyone ready'
          : '${summary.readyCount}/${summary.totalCount} ready to roll · '
                'Waiting on ${summary.waitingOnNames.join(', ')}';
      if (missingCheckIns.isEmpty) return base;
      final peerNote = missingCheckIns.length == 1
          ? '${missingCheckIns.first.displayName} has no live check-in.'
          : '${missingCheckIns.length} riders have no live check-in.';
      return '$base\n$peerNote';
    }
    return ready
        ? 'Ready to roll · Synced live with the group until you set off.'
        : 'Tick when you are fuelled and ready to leave · Synced live with the group.';
  }

  List<Widget> _buildGroupActions() {
    if (!widget.rideController.coordinationMode.isGroup) return const [];
    final ready = _isReadyToRoll;
    final moving = _mapNavigationPosition.value?.isMoving ?? false;
    final leading = widget.rideController.isLocalRideLeader;
    final started = widget.rideController.rideStarted;
    final tankLine = _tankLine;
    return [
      ListTile(
        key: const Key('ride-ready-checkin-button'),
        leading: Icon(
          ready ? Icons.check_circle_rounded : Icons.check_circle_outline,
          color: ready ? TecColors.ok : null,
        ),
        title: const Text('Ready to roll'),
        subtitle: Text(_readyToRollSubtitle(moving: moving, ready: ready)),
        enabled: !moving,
        selected: ready,
        selectedColor: TecColors.text,
        onTap: _toggleReadyToRoll,
      ),
      if (!leading && started)
        ListTile(
          key: const Key('ride-catchup-button'),
          leading: const Icon(Icons.group_add_outlined),
          title: const Text('Catch up to group'),
          subtitle: Text(
            _catchupRouting
                ? 'Finding a way…'
                : _catchupLeg != null
                ? 'Directions are on the map'
                : 'To the leader, the next stop or the route',
          ),
          trailing: const Icon(Icons.chevron_right),
          enabled: !_catchupRouting,
          onTap: () => unawaited(_openCatchup()),
        ),
      ListTile(
        key: const Key('ride-low-fuel-button'),
        leading: const Icon(Icons.local_gas_station_outlined),
        title: const Text('Low on fuel'),
        subtitle: tankLine == null
            ? const Text('Sends an alert to the group')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Sends an alert to the group'),
                  Text(tankLine, key: const Key('ride-group-tank-range')),
                ],
              ),
        enabled: started,
        onTap: () => unawaited(_reportLowFuel()),
      ),
    ];
  }

  /// Live group tank-range summary across all riders sharing their tank range,
  /// with an honest local-only fallback when offline or riding alone.
  String? get _tankLine {
    final session = widget.rideController.session;
    final localRange = _fuelRange;
    final ranges = <RiderFuelRange>[];
    var remoteSharingCount = 0;
    if (localRange != null) {
      ranges.add(
        RiderFuelRange(
          riderName: 'you',
          typicalRangeKm: localRange.typicalRangeKm,
        ),
      );
    }
    for (final rider in _latestLivePresence) {
      if (rider.riderId == session?.localRiderId) continue;
      final km = rider.fuelRangeKm;
      if (km != null && km.isFinite && km > 0) {
        remoteSharingCount += 1;
        ranges.add(
          RiderFuelRange(riderName: rider.displayName, typicalRangeKm: km),
        );
      }
    }
    if (ranges.isEmpty) return null;
    final line = _primaryRouteLine(_activeRoute);
    var meters = 0.0;
    for (var index = 1; index < line.length; index += 1) {
      meters += GeoCalculations.distanceMeters(line[index - 1], line[index]);
    }
    final unit = widget.distanceUnits.value;
    final summary = GroupTankRangeSummary.compute(
      ranges,
      routeDistanceKm: meters / 1000,
    );
    // The planner never asks for stops closer than 80 km. Further than a small
    // tank goes is not advice to pass on.
    if (summary == null ||
        summary.safeStopSpacingKm >= summary.limitingRangeKm) {
      return null;
    }
    if (remoteSharingCount > 0) {
      final limiting = unit == DistanceUnit.miles
          ? '${(summary.limitingRangeKm / 1.609344).round()} mi'
          : '${summary.limitingRangeKm.round()} km';
      final spacing = unit == DistanceUnit.miles
          ? '${(summary.safeStopSpacingKm / 1.609344).round()} mi'
          : '${summary.safeStopSpacingKm.round()} km';
      final bikeWord = summary.sharingRiderCount == 1 ? 'bike' : 'bikes';
      return 'Group limited by ${summary.limitingRiderName} — $limiting · '
          'Plan fuel every ~$spacing (${summary.sharingRiderCount} $bikeWord live)';
    }
    if (_livePresenceConnected) {
      return '${summary.formatCopy(unit)} · Synced live with the group';
    }
    return '${summary.formatCopy(unit)}. Only your tank is known here, and the '
        'group does not see it.';
  }

  Future<void> _openCatchup() async {
    final awareness = _awarenessController;
    final mapPosition = _mapPosition.value;
    final position =
        _localQuickMessagePosition ??
        (mapPosition == null ? null : _awarenessPoint(mapPosition));
    if (awareness == null || position == null) {
      _showRideSnackBar('Your position is not known yet.');
      return;
    }
    final leader = _newestLocationFor(awareness, RideRole.lead);
    final plan = groupCatchupPlan(
      riderPosition: position,
      riderProgressMeters: _carPlayRouteProgressTracker
          .update(_activeRoute, _mapPosition.value)
          .progressMeters,
      route: _activeRoute,
      leaderPosition: leader?.sample.position,
      leaderFixAge: leader == null
          ? null
          : DateTime.now().difference(leader.sample.recordedAt),
      distanceUnit: widget.distanceUnits.value,
    );
    final choice = await showModalBottomSheet<GroupCatchupChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _GroupCatchupSheet(
        plan: plan,
        tankLine: _tankLine,
        directionsRunning: _catchupLeg != null,
        onStopDirections: _stopCatchup,
        onLowFuel: () => unawaited(_reportLowFuel()),
      ),
    );
    final target = choice?.target;
    if (!mounted || target == null) return;
    await _startCatchup(position, target);
  }

  Future<void> _startCatchup(
    awareness_geo.GeoPoint from,
    awareness_geo.GeoPoint target,
  ) async {
    // Ride Lab's riders are not on any road, and its map must reach nobody.
    final routing = _isSimulation
        ? null
        : widget.catchupRoutingService ??
              (widget.enableNativeServices
                  ? _rejoinPlanner.routingService
                  : null);
    if (routing == null) {
      _showRideSnackBar('Catch-up directions are not available here.');
      return;
    }
    setState(() => _catchupRouting = true);
    route_domain.ImportedRoute? leg;
    try {
      final result = await routing.routeThrough([
        for (final point in [from, target])
          route_domain.GeoPoint(
            latitude: point.latitude,
            longitude: point.longitude,
          ),
      ]);
      if (result.points.length >= 2) {
        final now = DateTime.now();
        leg = route_domain.ImportedRoute(
          id: 'catchup-${now.microsecondsSinceEpoch}',
          name: 'Catch-up directions',
          importedAt: now.toUtc(),
          sourceFileName: 'catchup',
          paths: [
            route_domain.RoutePath(
              kind: route_domain.RoutePathKind.route,
              points: result.points,
            ),
          ],
          waypoints: const [],
          maneuvers: result.maneuvers,
          plannedDuration: result.duration,
        );
      }
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Could not route a catch-up: $error');
    }
    if (!mounted) return;
    setState(() => _catchupRouting = false);
    if (widget.rideController.rideEnded) return;
    if (leg == null) {
      _showRideSnackBar(
        'Could not get directions. They need signal, so try again when you '
        'have some.',
      );
      return;
    }
    _catchupLeg = leg;
    _setRejoinPlan(_lastRejoinPlan);
    setState(() => _selectedIndex = 0);
  }

  void _stopCatchup() {
    if (_catchupLeg == null) return;
    _catchupLeg = null;
    _setRejoinPlan(_lastRejoinPlan);
    if (mounted) setState(() {});
  }

  Future<void> _reportLowFuel() async {
    final sent = await _recordsQuickMessage(
      QuickMessage.fuel,
      () => _sendLocalQuickMessage(QuickMessage.fuel),
    );
    if (!mounted) return;
    _showRideSnackBar(
      sent
          ? 'The group has been told you need fuel.'
          : 'Not sent. Try again in a moment.',
    );
  }

  /// Whether [send] left [message] in this ride's journal.
  ///
  /// The controller drops a message while it is busy with something else and
  /// keeps a failure to itself, so having been called is not having been sent.
  Future<bool> _recordsQuickMessage(
    QuickMessage message,
    Future<void> Function() send,
  ) async {
    final controller = widget.rideController;
    final riderId = controller.session?.localRiderId;
    final before = {for (final event in controller.events) event.id};
    await send();
    return controller.events.any(
      (event) =>
          !before.contains(event.id) &&
          event.type == RideEventType.statusMessage &&
          event.payload['message'] == message.name &&
          event.deviceId == riderId,
    );
  }

  /// True only when [_autoShareIceWithLeaderIfEnabled] will send something.
  bool get _sosSharesIce {
    final leaderId = _currentLeaderRiderId;
    return widget.riderProfile.shareIceWithLeaderByDefault &&
        widget.riderProfile.hasEmergencyInfo &&
        leaderId != null &&
        leaderId != widget.rideController.session?.localRiderId;
  }

  Future<void> _askAfterCrash() async {
    final engine = _crashMonitor?.engine;
    if (!mounted || engine == null) return;
    final state = engine.state;
    final sharesIce = _sosSharesIce;
    final localRiderId = widget.rideController.session?.localRiderId;
    await CrashCountdownDialog.show(
      context,
      countdownSeconds: state is CrashCountdownActive
          ? state.remainingSeconds
          : engine.config.countdown.inSeconds,
      sharesIceDetails: sharesIce,
      recipients: [
        for (final contact in _emergencyContacts)
          if (contact.riderId != localRiderId)
            // The emergency details go to the leader and to nobody else.
            sharesIce && contact.role != RideRole.lead
                ? '${contact.roleQualifiedName} (location only)'
                : contact.roleQualifiedName,
      ],
      onCancel: engine.cancel,
      onEscalate: engine.escalate,
    );
  }

  /// The same SOS the dock sends, for a rider who may not be able to press it.
  Future<void> _sendCrashSos() async {
    for (var attempt = 0; attempt < 5; attempt += 1) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 2));
      for (var wait = 0; wait < 20 && widget.rideController.busy; wait += 1) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!mounted) return;
      try {
        if (await _recordsQuickMessage(
          QuickMessage.emergencyStop,
          _sendEmergencyMapAlert,
        )) {
          if (mounted) _showRideSnackBar('SOS sent.');
          return;
        }
      } on Object catch (error) {
        if (kDebugMode) debugPrint('Crash SOS attempt failed: $error');
      }
    }
    if (mounted) {
      _showRideSnackBar('SOS was not sent. Press SOS, or call for help.');
    }
  }

  void _onNavigationGuidanceChanged(NavigationGuidance? guidance) {
    if (_carPlayGuidanceSuppressed) {
      _latestNavigationGuidance = null;
      _updateMapOverlays(updateDerivedState: false);
      return;
    }
    _latestNavigationGuidance = guidance;
    _recordManoeuvreDiagnostics(guidance);
    _speakGuidance(guidance);
    _updateMapOverlays(updateDerivedState: false);
  }

  /// Writes the turn detail down as the rider rides towards it (#419).
  ///
  /// The report is the one `maneuverDiagnosticsReport` renders for the #302
  /// sheet, not a second derivation: a roundabout's heading change is read
  /// across two merged steps rather than from the entry manoeuvre's own
  /// `bearingAfter` (#360), and an instrument that disagrees with the app it
  /// measures is worse than none.
  /// Records an enforcement warning appearing or going away (#418).
  ///
  /// The report the ride was filed against says the warning "requires touching
  /// the screen to cancel", so what has to be distinguishable in the log is a
  /// warning the rider dismissed from one that cleared itself on passing. The
  /// clearing edge does not know which happened, so it says only that it
  /// cleared and leaves the distinction to the timing beside it.
  void _recordEnforcementTransition({
    required EnforcementAlert? previous,
    required EnforcementAlert? current,
  }) {
    final diagnostics = _diagnostics;
    if (diagnostics == null) return;
    if (previous?.hazard.id == current?.hazard.id) return;
    if (previous != null) {
      diagnostics.recordEnforcementWarning(
        hazardType: previous.hazard.type.name,
        distanceMeters: previous.distanceMeters,
        armed: false,
        clearedBy: _dismissedEnforcementAlertId == previous.hazard.id
            ? 'rider tap'
            : 'no longer detected',
      );
    }
    if (current != null) {
      diagnostics.recordEnforcementWarning(
        hazardType: current.hazard.type.name,
        distanceMeters: current.distanceMeters,
        armed: true,
        clearedBy: null,
      );
    }
  }

  /// Says a camera or police warning out loud (#430).
  ///
  /// It was never wired: `_speakGuidance` was the only path to the speech engine
  /// and it speaks turns. A rider looking at the road ahead — which is the point
  /// of the warning — got nothing.
  ///
  /// Spoken as `SpokenAudioClass.safety`, so #415's alerts-only mode keeps it when
  /// turn-by-turn goes quiet. Once, on the arming edge: the warning holds from a
  /// mile out and repeating it for a mile would be worse than silence.
  void _speakEnforcementWarning(
    EnforcementAlert? previous,
    EnforcementAlert? current,
  ) {
    final speaker = _spokenGuidance;
    if (speaker == null || current == null) return;
    if (previous?.hazard.id == current.hazard.id) return;
    final controller = widget.rideController;
    final kind = EnforcementAlertKind.forHazard(current.hazard.type);
    final distance = MeasurementFormatter(
      widget.distanceUnits.value,
    ).distance(current.distanceMeters);
    // The enforced limit where the catalogue tags one, in the same words the
    // panel shows (#418) — a rider should not hear one number and read another.
    final limit = enforcementLimitLabel(current.hazard.details);
    unawaited(
      speaker.speakAlert(
        key: 'enforcement:${current.hazard.id}',
        phrase: enforcementSpokenPhrase(
          kind: kind,
          distance: distance,
          limit: limit,
        ),
        enabled: spokenAudioAllows(_spokenAudioMode, SpokenAudioClass.safety),
        rideActive:
            controller.rideStarted &&
            !controller.rideEnded &&
            !controller.ridePaused,
      ),
    );
  }

  /// The audio mode in force: what the rider chose, quietened while off route.
  ///
  /// Off route, turn-by-turn names junctions that are not coming, so it drops to
  /// alerts only — but a rider who chose silence stays silent, because an
  /// explicit choice outranks an automatic one (#415).
  SpokenAudioMode get _spokenAudioMode {
    final chosen = widget.spokenGuidance?.mode ?? SpokenAudioMode.silent;
    return spokenAudioModeForRejoin(
      chosen: chosen,
      hasOffRouteGuidance: _rejoinGuidance != null,
      hasRoutedRejoin: _rejoinNavigationRoute.value != null,
    );
  }

  void _onSpokenGuidanceChanged() {
    unawaited(_prepareSpokenGuidanceIfNeeded());
  }

  /// Prepares speech before the rider can lock the phone (#726).
  ///
  /// For a natural voice this also pulls the expensive model load out of the
  /// first camera or turn prompt. For the system voice it activates the iOS
  /// playback session while the app is still foregrounded. Silent audio and a
  /// ride that has not started remain zero-work paths.
  Future<void> _prepareSpokenGuidanceIfNeeded() async {
    final controller = widget.spokenGuidance;
    final speaker = _spokenGuidance;
    if (controller == null || speaker == null) return;
    final rideActive =
        widget.rideController.rideStarted && !widget.rideController.rideEnded;
    try {
      await speaker.warmUp(enabled: rideActive && controller.enabled);
    } on Object catch (error, stackTrace) {
      // OS speech remains configured as the fail-safe. A model-load problem is
      // useful in diagnostics but must never block or end a ride.
      _diagnostics?.recordNote('Spoken guidance preparation failed: $error');
      if (kDebugMode) {
        debugPrint('Spoken guidance preparation failed: $error\n$stackTrace');
      }
    }
  }

  void _recordSpeechOutput(String phrase, SpokenGuidanceOutput output) {
    _diagnostics?.recordSpeechDelivery(phrase: phrase, output: output);
  }

  void _recordSpeechLifecycle(
    String phrase,
    SpokenGuidanceLifecycleEvent event,
  ) {
    _diagnostics?.recordSpeechLifecycle(phrase: phrase, event: event);
  }

  void _recordManoeuvreDiagnostics(NavigationGuidance? guidance) {
    final diagnostics = _diagnostics;
    if (diagnostics == null || guidance == null) return;
    final instruction = guidance.instruction;
    diagnostics.recordManoeuvre(
      // The manoeuvre's identity, matching the key `_speakGuidance` uses, so
      // re-deriving the same turn on every fix does not write it down again.
      key: instruction.maneuver.identity,
      position: awareness_geo.GeoPoint(
        latitude: instruction.maneuver.position.latitude,
        longitude: instruction.maneuver.position.longitude,
      ),
      shownAs: instruction.direction.label,
      diagnostics: maneuverDiagnosticsReport(instruction),
    );
  }

  /// Speaks the instruction the phone banner and the car rows are already showing
  /// (#286).
  ///
  /// Deliberately driven from here rather than from its own timer or a second
  /// derivation of the route. This is the one place the current instruction
  /// changes, so audio cannot disagree with the screen - and a rider who hears
  /// one thing and sees another will trust neither.
  ///
  /// [ManeuverInstruction.standaloneText] is the wording, for the reason it
  /// already exists: it is what surfaces with no symbol beside them use, which is
  /// exactly what audio is. A roundabout says so out loud, where the banner can
  /// leave it to the drawn glyph.
  void _speakGuidance(NavigationGuidance? guidance) {
    _currentGuidanceForSpeech = guidance;
    if (guidance == null) return;
    final controller = widget.rideController;
    final identity = guidance.instruction.maneuver.identity;

    // The instruction has moved on, so the one before it is now behind the rider
    // and its position is what the clearance rule measures against (#429).
    if (identity != _guidanceManeuverIdentity) {
      if (_guidanceManeuverIdentity != null) {
        _passedManeuverPosition = _lastGuidanceManeuverPosition;
      }
      _guidanceManeuverIdentity = identity;
    }
    _lastGuidanceManeuverPosition = guidance.instruction.maneuver.position;

    final speaker = _spokenGuidance;
    if (speaker == null) return;

    final navigation = _mapNavigationPosition.value;
    final passed = _passedManeuverPosition;
    final rider = navigation?.point;
    final metersSincePrevious = passed == null || rider == null
        ? null
        : GeoCalculations.distanceMeters(
            awareness_geo.GeoPoint(
              latitude: rider.latitude,
              longitude: rider.longitude,
            ),
            awareness_geo.GeoPoint(
              latitude: passed.latitude,
              longitude: passed.longitude,
            ),
          );

    // What to say and when, decided apart from the saying so the timing can be
    // driven by a synthetic approach in a test (#409, #410, #429).
    final announcement = nextGuidanceAnnouncement(
      maneuverIdentity: identity,
      instructionText: guidance.instruction.standaloneText,
      distanceToManeuverMeters: guidance.distanceMeters,
      speedMetersPerSecond: navigation?.speedMetersPerSecond,
      alreadySpokenKeys: _spokenGuidanceKeys,
      metersSincePreviousManeuver: metersSincePrevious,
      distanceFormatter: MeasurementFormatter(
        widget.distanceUnits.value,
      ).spokenDistance,
      // The pair the banner is already showing (#163). Speech was given this and
      // ignored it, which is why a junction close behind another was only ever
      // announced at the junction itself (#460).
      followingInstructionText: guidance.followingInstruction?.standaloneText,
    );
    if (announcement == null || speaker.isSpeaking) return;

    // The tracked delivery marks the stage provisionally before its first
    // await, then removes it if focus or playback is refused. That prevents both
    // concurrent duplicates and a locked phone consuming a prompt as silence.
    // #409 is about *when* this is said, so the distance to the junction at the
    // moment it left the speaker is the measurement.
    _diagnostics?.recordSpokenPrompt(
      phrase: announcement.phrase,
      distanceToManoeuvreMeters: guidance.distanceMeters,
    );
    unawaited(
      speaker.speakTrackedManoeuvre(
        deliveredKeys: _spokenGuidanceKeys,
        // Per stage, not per manoeuvre: keyed on the manoeuvre alone, the early
        // prompt would suppress the two after it.
        key: announcement.key,
        phrase: announcement.phrase,
        currentPhrase: () {
          if (!mounted ||
              !(controller.rideStarted &&
                  !controller.rideEnded &&
                  !controller.ridePaused &&
                  spokenAudioAllows(
                    _spokenAudioMode,
                    SpokenAudioClass.navigation,
                  ))) {
            return null;
          }
          final current = _currentGuidanceForSpeech;
          if (current == null ||
              current.instruction.maneuver.identity != identity) {
            return null;
          }
          final refreshed = nextGuidanceAnnouncement(
            maneuverIdentity: identity,
            instructionText: current.instruction.standaloneText,
            distanceToManeuverMeters: current.distanceMeters,
            speedMetersPerSecond:
                _mapNavigationPosition.value?.speedMetersPerSecond,
            alreadySpokenKeys: {..._spokenGuidanceKeys}
              ..remove(announcement.key),
            metersSincePreviousManeuver: metersSincePrevious,
            distanceFormatter: MeasurementFormatter(
              widget.distanceUnits.value,
            ).spokenDistance,
            followingInstructionText:
                current.followingInstruction?.standaloneText,
          );
          // Which of the two to say, and whether to say anything, is decided
          // by the schedule: the distance in a prompt moves while a natural
          // voice renders it, and that alone must not discard the render.
          return currentGuidancePhrase(
            issued: announcement,
            issuedDistanceMeters: guidance.distanceMeters,
            refreshed: refreshed,
            currentDistanceMeters: current.distanceMeters,
          );
        },
        // Navigation, so alerts-only silences this and keeps the warnings.
        enabled: spokenAudioAllows(
          _spokenAudioMode,
          SpokenAudioClass.navigation,
        ),
        rideActive:
            controller.rideStarted &&
            !controller.rideEnded &&
            !controller.ridePaused,
      ),
    );
  }

  String get _projectedRideState {
    if (widget.rideController.rideEnded) return 'Ride ended';
    if (widget.rideController.ridePaused) return 'Ride paused';
    if (widget.rideController.rideStarted) return 'Ride in progress';
    return 'Waiting for the ride leader to start';
  }

  /// Offers only the final pre-departure decision on CarPlay. Ride creation,
  /// joining and route selection remain phone setup; this projection exists
  /// only after that work is complete and only for the local leader.
  CarPlayRideStart? get _carPlayRideStart {
    final controller = widget.rideController;
    final locationReady =
        _isSimulation ||
        !widget.enableNativeServices ||
        (_locationController?.status.canSample ?? false);
    return CarPlayRideStart.project(
      hasSession: controller.session != null,
      isLeader: controller.isLocalRideLeader,
      rideStarted: controller.rideStarted,
      rideEnded: controller.rideEnded,
      busy: controller.busy,
      locationReady: locationReady,
      isGroup: controller.coordinationMode.isGroup,
      hasTec: _effectiveTecRiderIds.isNotEmpty,
      routeName: _activeRoute?.name,
    );
  }

  /// Handles the confirmed native action. The snapshot that drew the button
  /// may be stale, so leader, lifecycle, busy and location state are checked
  /// again before the durable start event is recorded.
  Future<void> _startPreparedRideFromCarPlay() async {
    if (!mounted) {
      throw const FormatException('This ride is no longer available.');
    }
    final controller = widget.rideController;
    if (controller.session == null ||
        !controller.isLocalRideLeader ||
        controller.rideStarted ||
        controller.rideEnded ||
        controller.busy ||
        _rideStartFlowInProgress) {
      _updateMapOverlays(updateDerivedState: false);
      throw const FormatException('This ride is no longer ready to start.');
    }
    _rideStartFlowInProgress = true;
    try {
      final locationController = _locationController;
      if (!_isSimulation &&
          widget.enableNativeServices &&
          (locationController == null ||
              !locationController.status.canSample)) {
        final message = 'Location is not ready. This ride cannot start yet.';
        final added = _warnings.add(message);
        _updateMapOverlays(updateDerivedState: false);
        if (added && mounted) setState(() {});
        throw FormatException(message);
      }

      _diagnostics?.recordNote('start ride accepted from CarPlay');
      if (!await _commitRideStart(source: 'CarPlay')) {
        throw const FormatException(
          'This ride could not be started. Try again.',
        );
      }
      await _resumeLocationForActiveRide();
    } finally {
      _rideStartFlowInProgress = false;
      if (mounted) _updateMapOverlays(updateDerivedState: false);
    }
  }

  /// Records the one durable start transition for either surface and contains
  /// storage/authentication failures. An uncaught Future error from a button
  /// callback used to escape Flutter's UI path; CarPlay already caught its copy,
  /// so the two surfaces behaved differently under the same failure.
  Future<bool> _commitRideStart({required String source}) async {
    _localRideStartInProgress = true;
    try {
      await widget.rideController.startRide();
      return true;
    } on Object catch (error, stackTrace) {
      _diagnostics?.recordNote(
        'start ride failed from $source: ${error.runtimeType}: $error',
      );
      if (kDebugMode) {
        debugPrint(
          'Could not start the ride from $source: $error\n$stackTrace',
        );
      }
      final message = source == 'CarPlay'
          ? 'The ride could not start from CarPlay. Try again when safely stopped.'
          : 'The ride could not start. Please try again.';
      final added = _warnings.add(message);
      if (added && mounted) setState(() {});
      if (source != 'CarPlay' && mounted) _showRideSnackBar(message);
      return false;
    } finally {
      _localRideStartInProgress = false;
    }
  }

  /// Next instruction for the projected car surfaces.
  ///
  /// This is the same collapsed instruction the phone banner shows, so a
  /// roundabout is announced once, with its exit and direction, rather than as
  /// the engine's separate entry and exit steps. The car rows are plain text
  /// with no symbol beside them, so they name the junction.
  String? get _projectedGuidanceTitle =>
      _latestNavigationGuidance?.instruction.standaloneText;

  String? get _projectedGuidanceDetail {
    final guidance = _latestNavigationGuidance;
    if (guidance == null) return null;
    final distance = MeasurementFormatter(
      widget.distanceUnits.value,
    ).distance(guidance.distanceMeters);
    final road = guidance.roadLabel;
    return road.isEmpty ? distance : '$distance · $road';
  }

  Color get _localBadgeColor {
    final session = widget.rideController.session;
    if (session == null) return riderColorDefault.color;
    return session.riderColor.color;
  }

  /// The shape of this phone's own marker: a star while the rider is the
  /// group's leader or its resolved Tail End Charlie (#845).
  ///
  /// Read in `build`, so a handover or a leader's accepted TEC request changes
  /// the marker as it happens.
  RiderMarkerOutline get _localMarkerOutline {
    final session = widget.rideController.session;
    return localRiderMarkerOutline(
      role: session?.role,
      localRiderId: session?.localRiderId,
      effectiveTecRiderIds: _effectiveTecRiderIds,
      coordinationMode: widget.rideController.coordinationMode,
    );
  }

  /// The leader and TEC, with a phone number attached only where that rider has
  /// explicitly shared their own (#188).
  ///
  /// The number comes from `receivedRiderContacts` and nowhere else. It is never
  /// taken from an ICE share — that is the rider's next of kin — and never from
  /// the roster, a location event or the device. A role with nothing attached is
  /// still listed: the emergency sheet says so plainly rather than hiding it.
  List<MapEmergencyContact> get _emergencyContacts {
    final contacts = <String, MapEmergencyContact>{};
    final sharedNumbers = widget.rideController.receivedRiderContacts;
    final session = widget.rideController.session;
    if (session != null &&
        (session.role == RideRole.lead ||
            session.role == RideRole.tailEndCharlie)) {
      contacts[session.localRiderId] = MapEmergencyContact(
        riderId: session.localRiderId,
        displayName: session.displayName,
        role: session.role,
      );
    }
    for (final rider in _awarenessController?.riderLocations ?? const []) {
      if (rider.role != RideRole.lead &&
          rider.role != RideRole.tailEndCharlie) {
        continue;
      }
      final shared = sharedNumbers[rider.riderId];
      contacts[rider.riderId] = MapEmergencyContact(
        riderId: rider.riderId,
        displayName: rider.displayName,
        role: rider.role,
        phoneNumber: shared?.phoneNumber,
        contactShareEventId: shared?.eventId,
      );
    }
    return contacts.values.toList(growable: false);
  }

  /// A dialled number is a used share, so it survives the ride-end purge for the
  /// same reason a called ICE contact does: a rider who has just phoned somebody
  /// may need to phone them again.
  void _onEmergencyContactUsed(MapEmergencyContact contact) {
    final eventId = contact.contactShareEventId;
    if (eventId != null) widget.rideController.markRiderContactUsed(eventId);
  }

  Future<void> _sendEmergencyMapAlert() async {
    await _sendEmergencyQuickMessage(QuickMessage.emergencyStop);
    await _autoShareIceWithLeaderIfEnabled();
  }

  Future<void> _sendEmergencyMapIssue(QuickMessage message) =>
      _sendEmergencyQuickMessage(message);

  Future<void> _sendEmergencyQuickMessage(QuickMessage message) async {
    // A rider raising an alert wants to be found.
    _sharing?.resumeForSafety();
    final session = widget.rideController.session;
    final recipients = _emergencyContacts
        .where((contact) => contact.riderId != session?.localRiderId)
        .map((contact) => contact.riderId)
        .toList(growable: false);
    await widget.rideController.sendQuickMessage(
      message,
      recipientRiderIds: recipients,
      // Where the rider is standing, relayed with the message: "Bill needs fuel"
      // is not actionable without "1.2 miles back" (#151).
      position: _localQuickMessagePosition,
    );
    await _recordLocalObserverQuickMessage(message);
  }

  /// Sends one of the leader's broadcasts to the whole group (#854).
  ///
  /// Anything short of sent is thrown as a sentence the map shows, so the leader is
  /// never left believing the group was told. A bounce - the same tap twice - is
  /// not a failure: the group already has it.
  Future<void> _sendLeaderBroadcast(QuickMessage message) async {
    final outcome = await widget.rideController.sendLeaderBroadcast(
      message,
      position: _localQuickMessagePosition,
    );
    final failure = outcome.failureSentence;
    if (failure != null) throw FormatException(failure);
  }

  Future<void> _sendLocalQuickMessage(QuickMessage message) async {
    if (message == QuickMessage.assistance ||
        message == QuickMessage.emergencyStop) {
      _sharing?.resumeForSafety();
    }
    await widget.rideController.sendQuickMessage(
      message,
      position: _localQuickMessagePosition,
    );
    await _recordLocalObserverQuickMessage(message);
  }

  /// The best fix this phone has for itself, journal-first and falling back to
  /// the foreground sample a pre-movement rider has but has not yet recorded.
  awareness_geo.GeoPoint? get _localQuickMessagePosition =>
      _awarenessController?.localLocation?.sample.position ??
      _locationController?.activeSample?.position;

  Future<void> _recordLocalObserverQuickMessage(QuickMessage message) async {
    if (message == QuickMessage.assistance ||
        message == QuickMessage.emergencyStop ||
        message == QuickMessage.resolved) {
      await _observerAccessController?.recordLocalAssistance(
        message == QuickMessage.resolved ? null : message.name,
      );
      if (mounted) setState(() {});
      _publishObserverSnapshot();
    }
  }

  /// The opt-in "share with the leader by default" setting, fired alongside
  /// the emergency-stop alert so it still happens if the rider can't take a
  /// further step. A no-op if the setting is off, there's nothing to share,
  /// or the local rider is themselves the leader.
  Future<void> _autoShareIceWithLeaderIfEnabled() async {
    if (!widget.riderProfile.shareIceWithLeaderByDefault ||
        !widget.riderProfile.hasEmergencyInfo) {
      return;
    }
    final session = widget.rideController.session;
    final leaderId = _currentLeaderRiderId;
    if (session == null ||
        leaderId == null ||
        leaderId == session.localRiderId) {
      return;
    }
    await widget.rideController.shareEmergencyInfo(
      contactName: widget.riderProfile.emergencyContactName,
      contactPhone: widget.riderProfile.emergencyContactPhone,
      medicalNotes: widget.riderProfile.medicalNotes,
      recipientRiderIds: [leaderId],
    );
  }

  /// An explicit rider action: shares ICE info with everyone in the ride,
  /// including the phone number, regardless of the default-share setting.
  Future<void> _shareIceInfoWithGroup() async {
    await widget.rideController.shareEmergencyInfo(
      contactName: widget.riderProfile.emergencyContactName,
      contactPhone: widget.riderProfile.emergencyContactPhone,
      medicalNotes: widget.riderProfile.medicalNotes,
      recipientRiderIds: const [],
    );
    if (!mounted) return;
    _showRideSnackBar('Emergency contact shared with the group.');
  }

  Future<void> _openIceShareInbox() =>
      IceShareInboxSheet.show(context, widget.rideController);

  /// Who this rider's own number would go to if they shared it now (#188).
  ///
  /// An ordinary rider addresses it to the leader and the TEC and to nobody
  /// else. A rider who holds either role is sharing so the riders they are
  /// leading can reach them, which is the case in the request, so theirs goes to
  /// the ride. Reversing that is a one-line change in
  /// [RiderContactRecipients.resolve].
  RiderContactRecipients get _ownContactRecipients {
    final session = widget.rideController.session;
    if (session == null) return const RiderContactRecipients.addressed([]);
    final leaderId = _currentLeaderRiderId;
    return RiderContactRecipients.resolve(
      localRole: session.role,
      leaderRiderId: leaderId == session.localRiderId ? null : leaderId,
      tecRiderIds: _effectiveTecRiderIds.where(
        (riderId) => riderId != session.localRiderId,
      ),
    );
  }

  /// Shares this rider's own number. An explicit action, never automatic: there
  /// is no path that shares a number as a side effect of anything else, and a
  /// rider who shares nothing keeps a fully working app.
  Future<void> _shareOwnPhoneNumber() async {
    if (!widget.riderProfile.hasOwnPhoneNumber) {
      await EmergencyInfoSheet.show(context, widget.riderProfile);
      return;
    }
    // A new event type is rejected outright by an older build, so an older relay
    // that will not carry it has to be named rather than allowed to look like a
    // successful share.
    final relayCanCarry =
        _internetRelayController?.supportsCapability(
          RelayProtocolCapabilities.riderContactSharing,
        ) ??
        true;
    if (!relayCanCarry) {
      _showRideSnackBar(
        PresenceLimitation.riderContactSharingUnsupportedByService.message,
      );
      return;
    }
    final recipients = _ownContactRecipients;
    if (recipients.isEmpty) {
      _showRideSnackBar(
        'Nobody is holding the leader or Tail End Charlie role yet, so there '
        'is nobody to give your number to. Nothing has been shared.',
      );
      return;
    }
    final shared = await widget.rideController.shareOwnContactNumber(
      phoneNumber: widget.riderProfile.ownPhoneNumber,
      recipients: recipients,
    );
    if (!mounted) return;
    _showRideSnackBar(
      shared
          ? (recipients.toRideGroup
                ? 'Your number is now available to this ride, for this ride '
                      'only.'
                : 'Your number has gone to the leader and Tail End Charlie, and '
                      'to nobody else.')
          : 'Your number was not shared. '
                    '${widget.rideController.errorMessage ?? ''}'
                .trim(),
    );
  }

  /// Says something in passing, clear of the riding targets when they are up.
  void _showRideSnackBar(String message) {
    final onDock = _selectedIndex == 0 && _mapShowsRideMenu;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        hudMessage(
          message,
          margin: hudMessageMargin(
            landscape:
                onDock &&
                MediaQuery.orientationOf(context) == Orientation.landscape,
            below: onDock ? rideDockRidingHeight : 0,
            leaveShown: true,
          ),
        ),
      );
  }

  void _onPushNotificationStatusChanged() {
    if (mounted) setState(() {});
  }

  void _onPushNotificationOpened(PushOpenRequest request) {
    final session = widget.rideController.session;
    if (!mounted || session == null || request.rideId != session.rideId) {
      return;
    }
    _internetRelayController?.wake();
    setState(
      () => _selectedIndex = pushOpenDestinationIndex(
        isSimulation: _isSimulation,
        request: request,
      ),
    );
    _showRideSnackBar('Opened the authenticated ride alert.');
  }

  Future<void> _openNotificationPreferences() async {
    final controller = _pushNotificationController;
    if (controller == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification settings are still loading.'),
        ),
      );
      return;
    }
    await NotificationPreferencesSheet.show(context, controller);
  }

  String? get _currentLeaderRiderId {
    final session = widget.rideController.session;
    if (session?.role == RideRole.lead) return session!.localRiderId;
    for (final rider in _awarenessController?.riderLocations ?? const []) {
      if (rider.role == RideRole.lead) return rider.riderId;
    }
    return null;
  }

  Future<void> _toggleRidePause() async {
    if (widget.rideController.ridePaused) {
      await widget.rideController.resumeRide();
    } else {
      await widget.rideController.pauseRide();
    }
  }

  Future<void> _confirmStartRide() async {
    // Recorded before the gate, not after (#441). The report is that this
    // control "does nothing" with CarPlay connected, and no path in this file
    // treats a CarPlay session differently — so the first thing to establish is
    // whether the tap arrives at all, and if it does, which of the two early
    // returns swallows it. An entry here and no `start decision` after it means
    // the gate; no entry at all means the tap never reached Dart.
    final controller = widget.rideController;
    _diagnostics?.recordNote(
      'start ride tapped on the phone: '
      'role=${controller.session?.role.name ?? 'none'} '
      'started=${controller.rideStarted} '
      'busy=${controller.busy} '
      'route=${_activeRoute == null ? 'none' : 'selected'}',
    );
    if (_rideStartFlowInProgress) {
      _diagnostics?.recordNote(
        'start ride refused before the dialog: another start flow is active',
      );
      return;
    }
    _rideStartFlowInProgress = true;
    try {
      if (controller.session?.role != RideRole.lead || controller.rideStarted) {
        _diagnostics?.recordNote(
          'start ride refused before the dialog: not the leader, or already '
          'started',
        );
        return;
      }
      final route = _activeRoute;
      final decision = await showDialog<_StartRideDecision>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Start this ride?'),
          content: Text(
            route == null
                ? 'No route is selected. You can choose one now, or start '
                      'without navigation. Live location sharing and ride '
                      'recording begin only after you start.'
                : 'Route: ${route.name}\n\nLive location sharing, route '
                      'progress, off-course alerts and ride recording will '
                      'begin for the group.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, _StartRideDecision.cancel),
              child: const Text('Cancel'),
            ),
            if (route == null) ...[
              TextButton(
                key: const Key('start-without-route-button'),
                onPressed: () =>
                    Navigator.pop(dialogContext, _StartRideDecision.start),
                child: const Text('Start without route'),
              ),
              FilledButton.icon(
                key: const Key('choose-route-before-start-button'),
                onPressed: () => Navigator.pop(
                  dialogContext,
                  _StartRideDecision.chooseRoute,
                ),
                icon: const Icon(Icons.route_outlined),
                label: const Text('Choose route'),
              ),
            ] else
              FilledButton.icon(
                key: const Key('confirm-start-ride-button'),
                onPressed: () =>
                    Navigator.pop(dialogContext, _StartRideDecision.start),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start ride'),
              ),
          ],
        ),
      );
      _diagnostics?.recordNote(
        'start ride decision: ${decision?.name ?? 'dismissed'}',
      );
      if (decision == _StartRideDecision.chooseRoute) {
        _requestRouteChange();
        return;
      }
      if (decision == _StartRideDecision.start) {
        if (!await _confirmStartWithoutTec()) return;
        if (await _commitRideStart(source: 'phone')) {
          try {
            // The confirmation is an explicit user action and promises that
            // live sharing begins now, so it is the correct place to request
            // permission when the leader has not granted it yet.
            await _locationController?.requestAndStart();
          } on Object catch (error, stackTrace) {
            if (kDebugMode) {
              debugPrint('Could not start live GPS: $error\n$stackTrace');
            }
            final added = _warnings.add(
              'The ride started, but live GPS could not start. Use Follow me '
              'or Safety to try again.',
            );
            if (added && mounted) setState(() {});
          }
        }
      }
    } finally {
      _rideStartFlowInProgress = false;
      if (mounted) _updateMapOverlays(updateDerivedState: false);
    }
  }

  /// Warns the leader once, before the ride starts, that nobody is Tail End
  /// Charlie, and returns whether they chose to ride anyway.
  ///
  /// This is deliberately a warning and not a block: a two-rider ride or a
  /// solo scouting ride is legitimate. It only ever runs inside the start
  /// confirmation, so it cannot nag during the ride.
  Future<bool> _confirmStartWithoutTec() async {
    if (widget.rideController.coordinationMode == RideCoordinationMode.solo) {
      return true;
    }
    if (_effectiveTecRiderIds.isNotEmpty) return true;
    final decision = await showDialog<_MissingTecDecision>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('no-tec-warning'),
        icon: const Icon(Icons.warning_amber_rounded, color: Color(0xFFFFC857)),
        title: const Text('No Tail End Charlie'),
        content: const Text(
          'Nobody in this ride holds the Tail End Charlie role, so starting '
          'now means:\n\n'
          '· no back-marker to confirm the group is complete\n'
          '· no distance to the back of the group for you\n'
          '· no TEC for a rider who falls a long way behind to aim for\n\n'
          'A rider takes the role from their own Ride tab. Fine for a small '
          'or solo ride — worth fixing for a group.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, _MissingTecDecision.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('assign-tec-button'),
            onPressed: () =>
                Navigator.pop(dialogContext, _MissingTecDecision.assignTec),
            child: const Text('Assign a TEC'),
          ),
          FilledButton(
            key: const Key('start-without-tec-button'),
            onPressed: () =>
                Navigator.pop(dialogContext, _MissingTecDecision.startAnyway),
            child: const Text('Start anyway'),
          ),
        ],
      ),
    );
    if (decision == _MissingTecDecision.assignTec && mounted) _openRoster();
    return decision == _MissingTecDecision.startAnyway;
  }

  Future<void> _confirmLeaveRideFromMap() async {
    final isLeader = canEndRideForEveryone(widget.rideController);
    final decision = await showRideExitDialog(
      context,
      isLeader: isLeader,
      isSolo: !widget.rideController.coordinationMode.isGroup,
      isSimulation: _isSimulation,
    );
    switch (decision) {
      case RideExitDecision.leave:
        await _leaveRide();
        return;
      case RideExitDecision.endForEveryone:
        await _confirmEndRide();
        return;
      case RideExitDecision.cancel:
      case null:
        return;
    }
  }

  Future<void> _confirmEndRide() async {
    // One shared dialog, so the words a leader reads do not depend on whether
    // they came from the Ride page or the map's Leave control (#306).
    await confirmEndRide(
      context,
      controller: widget.rideController,
      relayCanCarryReopen: _relayCanCarryReopen,
      onShareSummary: _shareCurrentRideSummary,
    );
  }

  Widget _buildRideActions() => _RideActionsPanel(
    isSimulation: _isSimulation,
    coordinationMode: widget.rideController.coordinationMode,
    rideName: widget.rideController.session?.rideName,
    onRenameRide: () => unawaited(_renameRide()),
    groupActions: _buildGroupActions(),
    canChangeRoute: _isSimulation || widget.rideController.isLocalRideLeader,
    canEditRoute:
        (_isSimulation || widget.rideController.isLocalRideLeader) && _hasRoute,
    onEditRoute: _requestRouteEdit,
    onAlertsAndReports: _openAlertsAndReports,
    onShareSummary: _shareCurrentRideSummary,
    onOpenRoster: _openRoster,
    onShareRoster: _shareRoster,
    onChangeRoute: _requestRouteChange,
    maneuverCount: const NavigationGuidancePlanner()
        .instructions(_activeRoute)
        .length,
    onShowManeuvers: _openManeuverList,
    onEmergencyInfo: () =>
        EmergencyInfoSheet.show(context, widget.riderProfile),
    onNotifications: _openNotificationPreferences,
    canManageObserverAccess: _observerAccessController != null,
    onObserverAccess: _openObserverAccess,
    canShareIceInfo: widget.riderProfile.hasEmergencyInfo,
    onShareIceInfo: _shareIceInfoWithGroup,
    receivedIceShareCount: widget.rideController.receivedIceShares.length,
    onViewIceShares: _openIceShareInbox,
    hasOwnPhoneNumber: widget.riderProfile.hasOwnPhoneNumber,
    ownPhoneNumberShared: widget.rideController.hasSharedOwnContactNumber,
    ownPhoneNumberRecipientLabel: _ownContactRecipients.toRideGroup
        ? 'this ride'
        : 'the leader and Tail End Charlie',
    onShareOwnPhoneNumber: () => unawaited(_shareOwnPhoneNumber()),
    ridePaused: widget.rideController.ridePaused,
    canToggleRidePause:
        !_isSimulation &&
        widget.rideController.rideStarted &&
        widget.rideController.session?.role == RideRole.lead,
    onToggleRidePause: _toggleRidePause,
    onLeaveOrEndRide: _confirmLeaveRideFromMap,
    onRideWithOthers:
        _isSimulation || widget.rideController.coordinationMode.isGroup
        ? null
        : () => unawaited(_rideWithOthers()),
    onRideOnAlone:
        _isSimulation || !widget.rideController.coordinationMode.isGroup
        ? null
        : () => unawaited(_rideOnAlone()),
  );

  /// Renames the ride after it was created (#894). The name now defaults to
  /// the route's, and a route edited along the way can leave it saying
  /// somewhere the ride no longer goes.
  Future<void> _renameRide() async {
    final controller = widget.rideController;
    final name = await showDialog<String>(
      context: context,
      builder: (_) =>
          RenameRideDialog(initialName: controller.session?.rideName ?? ''),
    );
    if (name == null || !mounted) return;
    await controller.renameRide(name);
    if (!mounted) return;
    setState(() {});
  }

  void _openAlertsAndReports() {
    unawaited(
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => _buildAwareness())),
    );
  }

  Future<void> _shareCurrentRideSummary() async {
    final session = widget.rideController.session;
    if (session == null) return;
    try {
      final renderObject = context.findRenderObject();
      final origin = renderObject is RenderBox && renderObject.hasSize
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;
      await const SystemRideSummarySharer().share(
        session,
        widget.rideController.events,
        distanceUnit: widget.distanceUnits.value,
        sharePositionOrigin: origin,
        // Attached only when an instrumented build was recording, and only ever
        // to a recipient the rider picks in the share sheet (#419).
        diagnostics: _renderedDiagnostics,
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share ride summary: $error')),
      );
    }
  }

  /// The same identity the relay receives, so a report can be tied to the build
  /// that produced it.
  static String get _diagnosticsBuildLabel {
    final descriptor = RelayClientDescriptor.current();
    return '${descriptor.appVersion}+${descriptor.appBuild}';
  }

  /// The recorded log as it would be shared, or null when nothing was recorded.
  ///
  /// One rendering, used by both the share sheet and the stored copy, so a log on
  /// disk cannot differ from the one that was handed over (#456).
  String? get _renderedDiagnostics {
    final recorder = _diagnostics;
    final session = widget.rideController.session;
    if (recorder == null || session == null || recorder.isEmpty) return null;
    return recorder.render(
      rideCode: session.rideCode,
      appBuild: _diagnosticsBuildLabel,
    );
  }

  void _startDiagnostics(String note) {
    final recorder = RideDiagnosticsRecorder(
      // Each entry keeps the stored log in step, so a force-quit costs nothing
      // (#456). Coalesced inside the writer, not written once per entry.
      onEntry: _markDiagnosticsDirty,
      privateTerms: _diagnosticsPrivateTerms,
    );
    _diagnostics = recorder;
    // This shell is rebuilt when a rider steps away from a running ride and comes
    // back, and when the phone relaunches mid-ride, and the log is stored whole
    // under the ride id. Without reading the earlier log back first, the new
    // recorder's first write replaced the whole record of the ride so far with
    // its own few entries, so a long group ride with a café stop in it kept only
    // the last stretch (#855). The writer waits for this before it writes.
    _diagnosticsReady = continueRecordingFromStore(
      recorder: recorder,
      store: widget.rideDiagnostics?.logStore,
      rideId: widget.rideController.session?.rideId,
      isStillCurrent: () => identical(recorder, _diagnostics),
    );
    recorder.recordNote(note);
    // Where the links stand now, so a log switched on mid-ride opens with it.
    _observeTransportsForDiagnostics();
  }

  /// Names that must not reach the log: this rider's and everyone else's.
  Iterable<String> _diagnosticsPrivateTerms() sync* {
    final session = widget.rideController.session;
    if (session != null) yield session.displayName;
    for (final participant in widget.rideController.participants) {
      yield participant.displayName;
    }
  }

  /// The direct link changed. Both controllers notify far more often than
  /// anything changes (every exchange refreshes a counter), so the recorder
  /// writes only the transitions (#855).
  void _onNearbyStatusChanged() {
    final status = _relayController?.status;
    if (status == null) return;
    _transportEvidence?.observeBluetoothPeers(status.peerIds.length);
    _diagnostics?.observeNearbyStatus(status);
  }

  /// The ride service's phase moved (#855).
  void _onInternetStatusChanged() {
    final status = _internetRelayController?.status;
    if (status == null) return;
    _diagnostics?.observeInternetRelay(status.phase);
  }

  void _observeTransportsForDiagnostics() {
    _onNearbyStatusChanged();
    _onInternetStatusChanged();
  }

  /// A tally of what each route has delivered, about once a minute (#855). Ticked
  /// from the existing staleness timer; the recorder decides when a minute is up.
  void _recordTransportSummaryIfDue() {
    final ledger = _transportEvidence;
    if (ledger == null) return;
    _diagnostics?.recordTransportSummaryIfDue(ledger.summary);
  }

  /// Closes the log with the final tally and the plain-language verdict on
  /// phone-to-phone sharing, in the words the ended-ride screen shows (#855).
  void _recordTransportVerdict() {
    final ledger = _transportEvidence;
    final recorder = _diagnostics;
    if (ledger == null || recorder == null) return;
    recorder.recordTransportSummary(ledger.summary());
    recorder.recordTransportVerdict(
      transportVerdictLogText(
        ledger.verdict(),
        status: _relayController?.status,
        rideStartedAt: widget.rideController.rideStartedAt,
      ),
    );
  }

  /// The switch moved. Recording follows it, whenever it happens (#457).
  void _onRideDiagnosticsChanged() {
    final recorder = _diagnostics;
    switch (rideDiagnosticsTransition(
      switchedOn: widget.rideDiagnostics?.isOn ?? false,
      hasRecorder: recorder != null,
      isRecording: recorder?.isRecording ?? false,
      rideEnded: widget.rideController.rideEnded,
    )) {
      case RideDiagnosticsTransition.start:
        _startDiagnostics(rideDiagnosticsStartedMidRideNote);
      case RideDiagnosticsTransition.resume:
        recorder!.resumeRecording();
      case RideDiagnosticsTransition.stop:
        recorder!.stopRecording();
        // Written out now: a rider who switches off has usually just captured the
        // thing they were after, and the next thing they do may be to quit.
        unawaited(_diagnosticsWriter?.flush());
      case RideDiagnosticsTransition.nothing:
        break;
    }
  }

  /// Keeps the stored log in step, building the writer the first time there is
  /// both something to write and a ride to key it on.
  void _markDiagnosticsDirty() {
    (_diagnosticsWriter ??= _buildDiagnosticsWriter())?.markDirty();
  }

  RideDiagnosticsLogWriter? _buildDiagnosticsWriter() {
    final store = widget.rideDiagnostics?.logStore;
    final recorder = _diagnostics;
    final session = widget.rideController.session;
    // Returning null leaves the field null, so this is retried on the next entry
    // rather than deciding once — a shell can record its first note before its
    // session exists.
    if (store == null || recorder == null || session == null) return null;
    return RideDiagnosticsLogWriter(
      store: store,
      rideId: session.rideId,
      // Nothing is written until the earlier log for this ride has been folded
      // in, or the first write would replace it (#855).
      ready: _diagnosticsReady,
      render: () => recorder.render(
        rideCode: session.rideCode,
        appBuild: _diagnosticsBuildLabel,
      ),
    );
  }

  /// The log for the ride just ended, for the share on the summary screen.
  ///
  /// Falls back to the stored copy: the recorder is still in memory here, but the
  /// same screen is reached from a restored ride whose recording happened in a
  /// previous run of the app.
  Future<String?> _endedRideDiagnostics() async {
    final inMemory = _renderedDiagnostics;
    if (inMemory != null) return inMemory;
    final store = widget.rideDiagnostics?.logStore;
    final session = widget.rideController.session;
    if (store == null || session == null) return null;
    return store.read(session.rideId);
  }

  bool get _relayCanCarryReopen =>
      _internetRelayController?.supportsCapability(
        RelayProtocolCapabilities.rideReopen,
      ) ??
      true;

  List<RideDestination> get _rideDestinations =>
      rideDestinations(simulation: _isSimulation);

  /// The way off the map while the navigation bar is hidden.
  ///
  /// #404: once a ride is under way on the map tab, with a navigation fix,
  /// `hideWhileMoving` removes the whole bar — and the
  /// condition includes `_selectedIndex == 0`, so hiding the only control that
  /// can change the index kept it hidden for the rest of the ride. Ride and
  /// Settings became unreachable, and the map's own corner menu could not
  /// help because [RideMapFeature.onOpenRideMenu] was never supplied here: the
  /// button #133 added rendered in widget tests and never in the app.
  ///
  /// A sheet rather than restoring the bar, because the bar is hidden for a
  /// real reason — it flashed the native map as it was inserted and removed
  /// while GPS speed dipped at lights. This appears only when the rider asks
  /// for it.
  Future<void> _openRideMenu() async {
    final destinations = _rideDestinations;
    final listenables = <Listenable>[
      ?widget.spokenGuidance,
      ?_sharing,
      _rainLock,
    ];
    final isSimulation = widget.rideController.session?.isSimulation ?? false;
    await showMapMenuSheet(
      context,
      listenable: Listenable.merge(listenables),
      sectionsBuilder: () => [
        (
          'Live controls',
          [
            // #415's control: one tap inside Menu cycles spoken audio in place
            // without reflowing the fixed-size riding dock targets (#133, #142).
            if (widget.spokenGuidance case final guidance?)
              MapMenuEntry(
                key: const Key('ride-menu-voice'),
                icon: switch (guidance.mode) {
                  SpokenAudioMode.everything => Icons.volume_up_rounded,
                  SpokenAudioMode.alertsOnly =>
                    Icons.notifications_active_rounded,
                  SpokenAudioMode.silent => Icons.volume_off_rounded,
                },
                label: spokenAudioModeLabel(guidance.mode),
                subtitle:
                    'Tap for ${spokenAudioModeLabel(guidance.nextMode).toLowerCase()}',
                keepOpen: true,
                onSelected: () => unawaited(guidance.cycleMode()),
              ),
            // Whether the group can see this phone, in words, and the way to
            // change it (#859).
            if (_sharing case final sharing?)
              MapMenuEntry(
                key: const Key('ride-menu-sharing'),
                icon: sharing.isPaused
                    ? Icons.location_off_outlined
                    : Icons.my_location_rounded,
                iconColor: sharingStatusColor(sharing.phase),
                label: sharing.copy.menuTitle(paused: sharing.isPaused),
                subtitle: sharing.copy.menuSubtitle(paused: sharing.isPaused),
                onSelected: () => unawaited(
                  sharing.isPaused
                      ? sharing.resumeByRider()
                      : sharing.stopByRider(),
                ),
              ),
            // Closes the menu: the lock and the way out of it are on the map.
            MapMenuEntry(
              key: const Key('ride-menu-rain-lock'),
              icon: Icons.water_drop_outlined,
              label: 'Rain lock',
              subtitle: 'Ignores taps from rain. SOS still works.',
              checked: _rainLock.locked,
              onSelected: _rainLock.toggle,
            ),
            MapMenuEntry(
              key: const Key('ride-menu-layers'),
              icon: Icons.layers_outlined,
              label: 'Map layers',
              onSelected: () {
                if (!mounted) return;
                unawaited(DiscoveryLayersScreen.show(context));
              },
            ),
          ],
        ),
        (
          'Go to',
          [
            for (final destination in destinations)
              if (destination.index != _selectedIndex)
                MapMenuEntry(
                  key: Key('ride-menu-destination-${destination.index}'),
                  icon: destination.icon,
                  label: destination.label,
                  onSelected: () {
                    if (!mounted) return;
                    setState(() => _selectedIndex = destination.index);
                  },
                ),
          ],
        ),
        (
          null,
          [
            MapMenuEntry(
              key: const Key('ride-menu-leave'),
              icon: Icons.logout_rounded,
              iconColor: TecColors.dangerText,
              labelColor: TecColors.dangerText,
              label: isSimulation ? 'Leave simulation' : 'Leave ride',
              onSelected: () {
                if (!mounted) return;
                unawaited(_confirmLeaveRideFromMap());
              },
            ),
          ],
        ),
      ],
    );
  }

  void _openRoster() {
    unawaited(
      RideRosterSheet.show(
        context,
        widget.rideController,
        relayCanCarryTecRequest:
            _internetRelayController?.supportsCapability(
              RelayProtocolCapabilities.tecRoleAssignment,
            ) ??
            true,
        legacyPeerRiderIds: _legacyPeerRiderIds,
        transportEvidence: _transportEvidence,
        nearbyRelayController: _relayController,
      ),
    );
  }

  /// Riders the live presence channel has already identified as running an
  /// older build. Such a build predates the TEC-request event entirely, so it
  /// will skip it — which is why the leader is told by name before asking rather
  /// than watching the request sit unanswered.
  Set<String> get _legacyPeerRiderIds => {
    for (final limitation
        in _preStartPresenceController?.limitations ?? const [])
      if (limitation.kind == PresenceLimitationKind.peerAppOlder &&
          limitation.riderId != null)
        limitation.riderId!,
  };

  /// Issue #128 part 1: puts an unanswered TEC request in front of the rider it
  /// names, once.
  ///
  /// The whole point of a request rather than a silent assignment is that the
  /// rider knows. A request the rider never sees would be worse than no TEC,
  /// because the leader would believe the back was covered.
  Future<void> _promptPendingTecRequest() async {
    if (_isSimulation || _tecRequestPromptOpen || !mounted) return;
    final request = widget.rideController.pendingTecRoleRequestForLocalRider;
    if (request == null) return;
    if (!_promptedTecRequestIds.add(request.requestId)) return;
    _tecRequestPromptOpen = true;
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('tec-role-request'),
          icon: const Icon(
            Icons.shield_moon_outlined,
            color: Color(0xFFB58CFF),
          ),
          title: const Text('Be Tail End Charlie?'),
          content: const Text(
            'The ride leader has asked you to ride at the back as Tail End '
            'Charlie.\n\n'
            'It means you are the back-marker: the group is complete when you '
            'are there, the leader sees the distance back to you, and a rider '
            'who falls a long way behind is routed to you.\n\n'
            'Nobody covers the back until you accept.',
          ),
          actions: [
            TextButton(
              key: const Key('decline-tec-role-button'),
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not me'),
            ),
            FilledButton(
              key: const Key('accept-tec-role-button'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('I will take it'),
            ),
          ],
        ),
      );
      if (accepted == null) {
        // Dismissed without answering: the request is still open, so let it be
        // offered again rather than silently swallowing it.
        _promptedTecRequestIds.remove(request.requestId);
        return;
      }
      await widget.rideController.respondToTecRoleRequest(
        requestId: request.requestId,
        accepted: accepted,
      );
    } finally {
      _tecRequestPromptOpen = false;
    }
  }

  /// Opens the route's manoeuvre list while the map is in navigation mode and
  /// its own menu is hidden. It reads persisted route data only.
  void _openManeuverList() {
    unawaited(
      ManeuverListScreen.show(
        context,
        route: _activeRoute,
        distanceUnit: widget.distanceUnits.value,
        riderPosition: _mapPosition.value,
      ),
    );
  }

  Future<void> _openObserverAccess() async {
    final controller = _observerAccessController;
    if (controller == null) return;
    await ObserverAccessSheet.show(
      context,
      controller,
      canShareGroup:
          widget.rideController.coordinationMode.isGroup &&
          widget.rideController.isLocalRideLeader,
    );
    if (!mounted || !controller.hasActiveGrants) return;
    await _locationController?.requestAndStart();
    _publishObserverSnapshot();
  }

  void _publishObserverSnapshot() {
    final controller = _observerAccessController;
    final session = widget.rideController.session;
    if (controller == null || session == null || !controller.hasActiveGrants) {
      return;
    }
    final sample = _latestObserverLocationSample;
    final generatedAt = controller.nextSnapshotGeneratedAt();
    final rideStatus = widget.rideController.rideEnded
        ? 'ended'
        : widget.rideController.ridePaused
        ? 'paused'
        : widget.rideController.rideStarted
        ? 'active'
        : 'waiting';
    final statusUpdatedAt = _observerStatusUpdatedAt();
    final assistanceUpdatedAt = controller.localAssistanceUpdatedAt;
    final liveView = widget.rideController.liveView;
    controller.publishSnapshots(
      rider: buildLocalObserverSnapshot(
        session: session,
        snapshotGeneratedAt: generatedAt,
        rideStatus: rideStatus,
        statusUpdatedAt: statusUpdatedAt,
        assistanceUpdatedAt: assistanceUpdatedAt,
        localLocation: sample,
        assistance: controller.localAssistance,
      ),
      group:
          widget.rideController.coordinationMode.isGroup &&
              widget.rideController.isLocalRideLeader
          ? buildGroupObserverSnapshot(
              session: session,
              snapshotGeneratedAt: generatedAt,
              rideStatus: rideStatus,
              statusUpdatedAt: statusUpdatedAt,
              assistanceUpdatedAt: assistanceUpdatedAt,
              liveParticipants: liveView.liveParticipants,
              renderedPositions: liveView.renderedPositions,
              localLocation: sample,
              route: _activeRoute,
            )
          : null,
    );
  }

  DateTime _observerStatusUpdatedAt() {
    for (final event in widget.rideController.events.reversed) {
      if (event.type == RideEventType.rideStarted ||
          event.type == RideEventType.ridePaused ||
          event.type == RideEventType.rideResumed ||
          event.type == RideEventType.rideEnded) {
        return event.createdAt;
      }
    }
    return widget.rideController.session?.joinedAt ?? DateTime.now();
  }

  /// Switches to the map tab and asks it to open its route picker. The route
  /// picker itself lives entirely in [RideMapScreen] (it alone owns the
  /// on-disk route file), so this only ever hands it a fresh token to react
  /// to - never duplicates its import/demo-route/destination logic here.
  /// Explicitly clears any pending shared file: without that, a stale one
  /// from an earlier "Open in..." delivery would silently skip the picker
  /// this menu action is supposed to show.
  /// Whether this ride has a route to edit: the one on the map, or the group's
  /// published one while the map's own store is still opening.
  bool get _hasRoute =>
      _activeRoute != null || widget.rideController.authoritativeRoute != null;

  /// Switches to the map and asks it to reopen its route on the plan surface
  /// (#847). The map owns the route and the surface; the shell only asks, as
  /// it does for a route change.
  void _requestRouteEdit() {
    setState(() {
      _selectedIndex = 0;
      _editRouteRequestToken = Object();
    });
  }

  void _requestRouteChange() {
    setState(() {
      _selectedIndex = 0;
      _changeRouteRequestToken = Object();
      _pendingSharedGpxFile = null;
      _pendingInAppRoute = null;
    });
  }

  /// The map screen is rebuilt from scratch every time the tab switch leaves
  /// and returns to it (no keep-alive), so it cannot remember "already
  /// handled" across that round trip. Only this State survives, so it alone
  /// can safely null the token back out once the request has been actioned.
  void _clearChangeRouteRequest() {
    if (_changeRouteRequestToken != null) {
      setState(() {
        _changeRouteRequestToken = null;
        _pendingSharedGpxFile = null;
        _pendingInAppRoute = null;
      });
    }
  }

  /// The app deliberately never collects phone numbers (anonymous ride
  /// codes, no accounts), so it can't create a WhatsApp/Signal/iMessage
  /// group directly. This gives the leader a ready-to-paste roster for
  /// whichever group they create themselves.
  void _shareRoster() {
    final session = widget.rideController.session;
    if (session == null) return;
    final riders = <String>[];
    String labelFor(String name, RideRole role) => switch (role) {
      RideRole.lead => '$name (Lead)',
      RideRole.tailEndCharlie => '$name (Tail End Charlie)',
      _ => name,
    };
    riders.add(labelFor(session.displayName, session.role));
    if (_isSimulation) {
      for (final rider in _simulationController?.riders ?? const []) {
        if (!rider.isLocal) riders.add(labelFor(rider.displayName, rider.role));
      }
    } else {
      for (final rider in _awarenessController?.riderLocations ?? const []) {
        if (rider.riderId != session.localRiderId) {
          riders.add(labelFor(rider.displayName, rider.role));
        }
      }
    }
    final title = session.rideName ?? 'Tail End Charlie ride';
    final text = [
      title,
      'Ride code: ${session.rideCode}',
      '',
      ...riders,
    ].join('\n');
    unawaited(
      SharePlus.instance.share(
        ShareParams(text: text, subject: 'Riders on $title'),
      ),
    );
  }

  Widget _buildSimulation() {
    final controller = _simulationController;
    if (_loading || controller == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return RideSimulationScreen(
      controller: controller,
      distanceUnit: widget.distanceUnits.value,
      onRestart: _restartSimulation,
      onExit: _leaveRide,
      onRoleChanged: _setSimulationRole,
      onToggleMarker: _toggleSimulationMarker,
      onRideOff: _rideOffSimulationMarker,
      onRiderCountChanged: _restartSimulationWithRiderCount,
      demoRouteTitle: _demoRoute.title,
      onChooseDemoRoute: widget.demoRouteChoice == null
          ? null
          : _chooseSimulationRoute,
      markerPassCount: widget.rideController.markerPassCount,
      tecPassedMarker: widget.rideController.tecPassedCurrentMarker,
    );
  }

  Future<void> _setSimulationRole(RideRole role) async {
    final controller = _simulationController;
    if (controller == null || controller.markerMode) return;
    controller.setLocalRole(role);
    await widget.rideController.setRole(role);
  }

  Future<void> _toggleSimulationMarker() async {
    final controller = _simulationController;
    if (controller == null || controller.automaticMarkerActive) return;
    if (controller.markerMode) {
      await widget.rideController.endMarker();
      controller.setMarkerMode(false);
      final restoredRole = widget.rideController.session?.role;
      if (restoredRole != null && restoredRole != RideRole.marker) {
        controller.setLocalRole(restoredRole);
      }
      return;
    }
    await widget.rideController.startMarker(mode: 'simulation');
    controller.setMarkerMode(true);
  }

  Future<void> _startAutomaticSimulationMarker(
    RideSimulationController controller,
  ) async {
    if (!mounted ||
        _simulationController != controller ||
        !controller.automaticMarkerActive) {
      return;
    }
    if (controller.automaticMarkerIsLocal &&
        !widget.rideController.markerActive) {
      await widget.rideController.startMarker(mode: 'simulation-auto-junction');
      if (mounted &&
          _simulationController == controller &&
          !controller.markerMode &&
          widget.rideController.markerActive) {
        await widget.rideController.endMarker();
      }
    }
  }

  Future<void> _finishAutomaticSimulationMarker(
    RideSimulationController controller,
  ) async {
    if (!mounted || _simulationController != controller) return;
    if (controller.lastAutomaticMarkerRideOffWasLocal &&
        widget.rideController.markerActive) {
      await widget.rideController.endMarker();
    }
  }

  Future<void> _rideOffSimulationMarker() async {
    final controller = _simulationController;
    if (controller == null || !controller.canRideOff) return;
    if (controller.automaticMarkerIsLocal &&
        widget.rideController.markerActive) {
      await widget.rideController.endMarker();
    }
    controller.rideOff();
    if (mounted) setState(() => _selectedIndex = 0);
  }

  Future<void> _restartSimulation() async {
    _simulationController?.pause();
    await widget.rideController.restartSimulationRide();
  }

  /// Offers the bundled routes and, on a different pick, starts a clean
  /// simulation on it (#934). The shell is rebuilt for the new ride, which is
  /// what loads the route; nothing here swaps a route under a running one.
  Future<void> _chooseSimulationRoute() async {
    final choice = widget.demoRouteChoice;
    if (choice == null) return;
    final picked = await showDemoRoutePicker(context, current: choice.current);
    if (picked == null || picked.id == choice.current.id || !mounted) return;
    await choice.choose(picked);
    _simulationController?.pause();
    await widget.rideController.restartSimulationRide();
  }

  Future<void> _restartSimulationWithRiderCount(int riderCount) async {
    final simulation = _simulationController;
    if (simulation == null || riderCount == simulation.riderCount) return;
    simulation.pause();
    await widget.rideController.restartSimulationRide(riderCount: riderCount);
  }

  Widget _buildDetails() => RideDashboard(
    controller: widget.rideController,
    distanceUnits: widget.distanceUnits,
    rideActions: _buildRideActions(),
    relayController: _relayController,
    transportEvidence: _transportEvidence,
    markerAssistanceController: _markerAssistanceController,
    internetRelayController: _internetRelayController,
    onSendQuickMessage: _sendLocalQuickMessage,
    localObserverAssistanceActive:
        _observerAccessController?.localAssistance != null,
    serviceWarning: _warnings.isEmpty ? null : _warnings.join('\n'),
    connectivity: _connectivitySummary,
    sharingStatus: _buildSharingCard(),
  );

  /// The role the group mini-map's default is decided by (#850): the one the
  /// rider holds now, so the default follows a handover as it happens. A leader
  /// holding a junction as a marker reads as a marker for this, and the overview
  /// is the junction's own overview then anyway.
  RideRole? get _miniMapRole => widget.rideController.session?.role;

  Widget _buildSettings() => SafeArea(
    child: UnitSettingsSheet(
      controller: widget.distanceUnits,
      mapStyleMode: widget.mapStyleMode,
      riderProfile: widget.riderProfile,
      speedLimitDisplay: widget.speedLimitDisplay,
      routeProgressDisplay: widget.routeProgressDisplay,
      miniMapDisplay: widget.miniMapDisplay,
      speedAdaptiveZoom: widget.speedAdaptiveZoom,
      miniMapRole: _miniMapRole,
      currentRideActive: true,
      lastRelaySync: _internetRelayController?.status.lastSuccessfulSync,
      testControl: widget.testControl,
      spokenGuidance: widget.spokenGuidance,
      rideDiagnostics: widget.rideDiagnostics,
      globalRideHeatmap: widget.globalRideHeatmap,
      completedRideStore: widget.completedRideStore,
      embedded: true,
    ),
  );

  /// The one connectivity answer, built here because this is the only place that
  /// sees both channels: the event batch's own status and the presence channel's
  /// verdict on live positions (#174).
  RideConnectivitySummary? get _connectivitySummary {
    final internet = _internetRelayController;
    if (internet == null) return null;
    final status = internet.status;
    return RideConnectivitySummary.from(
      transportActive:
          status.phase != InternetRelayPhase.unconfigured &&
          status.phase != InternetRelayPhase.stopped,
      positionsPaused: widget.rideController.positionChannelUnavailable,
      queuedEventCount: status.pendingEventCount,
      lastSuccessfulSync: status.lastSuccessfulSync,
      now: DateTime.now(),
    );
  }

  Future<route_domain.GeoPoint?> _acquireCurrentPosition() async {
    final existing = _mapPosition.value;
    if (existing != null) return existing;
    final locationController = _locationController;
    if (locationController == null) return null;

    final completer = Completer<route_domain.GeoPoint?>();
    void onPosition() {
      final position = _mapPosition.value;
      if (position != null && !completer.isCompleted) {
        completer.complete(position);
      }
    }

    _mapPosition.addListener(onPosition);
    try {
      await locationController.requestAndStart();
      // requestAndStart can resume an already-active iOS stream whose latest
      // fix has not changed far enough to trigger the 10 m distance filter.
      // Rebuild the map from that retained fix instead of waiting for movement.
      _updateMapOverlays();
      onPosition();
      if (!locationController.status.canSample && !completer.isCompleted) {
        return null;
      }
      return await completer.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () => _mapPosition.value,
      );
    } finally {
      _mapPosition.removeListener(onPosition);
    }
  }

  Widget _buildAwareness() {
    final awareness = _awarenessController;
    if (_loading || awareness == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return SituationalAwarenessScreen(
      controller: awareness,
      rideStarted: widget.rideController.rideStarted,
      locationController: widget.enableNativeServices && !_isSimulation
          ? _locationController
          : null,
      onLocationStopped: _clearPreStartPresence,
      trafficRerouteHazards: _trafficRerouteHazards,
      trafficRerouting: _trafficRerouting,
      trafficRerouteError: _trafficRerouteError,
      onReviewTrafficAlternative: _trafficRerouteHazards.isEmpty
          ? null
          : _reviewTrafficAlternative,
      onDismissTrafficAlternative: _trafficRerouteHazards.isEmpty
          ? null
          : _dismissTrafficAlternative,
      // Issue #102: the affected rider's own rejoin guidance, including the
      // honest "routing is unavailable" case.
      rejoinGuidance: _rejoinGuidance,
    );
  }

  Future<void> _clearPreStartPresence() async {
    if (!widget.rideController.rideStarted) {
      await _preStartPresenceController?.clearLocalPosition();
    }
  }

  Future<void> _removeEndedRide() async {
    final rideId = widget.rideController.session?.rideId;
    if (rideId != null) await _internetCursorStore?.clear(rideId);
    await widget.rideController.clearEndedRide();
  }

  Future<void> _leaveRide() async {
    _simulationController?.pause();
    _stopLocationSharing();
    await _locationController?.stop();
    await _preStartPresenceController?.stop();
    await _pushNotificationController?.stop();
    final rideId = widget.rideController.session?.rideId;
    if (rideId != null) await _internetCursorStore?.clear(rideId);
    await widget.rideController.leaveRide(
      publishDeparture: (departure) async {
        await _relayController?.publish(departure);
        await _internetRelayController?.synchronizeNow();
      },
    );
  }

  /// The route this ride is following: the map's, or the group's published
  /// one while the map's own store is still opening.
  route_domain.ImportedRoute? get _currentRoute =>
      _activeRoute ?? widget.rideController.authoritativeRoute;

  /// Solo to group (#847). The solo ride is filed and a group ride takes its
  /// place with the same route, started at once if the solo ride was under
  /// way, so navigation never stops. No new kind of event reaches the relay.
  Future<void> _rideWithOthers() async {
    final controller = widget.rideController;
    await RideWithOthersSheet.show(
      context,
      controller: controller,
      riderProfile: widget.riderProfile,
      route: _currentRoute,
      startNow: controller.rideStarted && !controller.rideEnded,
    );
  }

  /// Group to solo (#847): leave the group, or end it for everyone as its
  /// leader, and keep navigating the same route in free roam.
  ///
  /// The route is handed to free roam before the ride goes, so the map that
  /// replaces this one is already navigating it. Leaving publishes the
  /// departure as any leave does; ending is the leader's ordinary end, synced
  /// before the ended ride is set aside so the group hears it.
  Future<void> _rideOnAlone() async {
    final controller = widget.rideController;
    final isLeader = canEndRideForEveryone(controller);
    final decision = await showDialog<RideOnAloneDecision>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ride on alone?'),
        content: Text(
          isLeader
              ? 'You keep navigating this route on your own. Leave the group '
                    'to the others, or end the ride for everyone.'
              : 'You leave the group and keep navigating this route on your '
                    'own. The group ride carries on for everyone else.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, RideOnAloneDecision.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('ride-on-alone-leave'),
            onPressed: () =>
                Navigator.pop(dialogContext, RideOnAloneDecision.leave),
            child: Text(isLeader ? 'Leave the group' : 'Ride on alone'),
          ),
          if (isLeader)
            FilledButton(
              key: const Key('ride-on-alone-end'),
              onPressed: () => Navigator.pop(
                dialogContext,
                RideOnAloneDecision.endForEveryone,
              ),
              child: const Text('End for everyone'),
            ),
        ],
      ),
    );
    if (!mounted ||
        decision == null ||
        decision == RideOnAloneDecision.cancel) {
      return;
    }
    final route = _currentRoute;
    final sharedRoutes = widget.sharedRoutes;
    // With this ride's id, so riding on alone files as one ride with it (#896).
    if (route != null) {
      sharedRoutes.stageFreeRoamRoute(
        route,
        continuesRideId: controller.session?.rideId,
      );
    }
    switch (decision) {
      case RideOnAloneDecision.leave:
        await _leaveRide();
      case RideOnAloneDecision.endForEveryone:
        await controller.endRide();
        if (controller.rideEnded) {
          try {
            await _internetRelayController?.synchronizeNow();
          } on Object {
            // Queued: the ended ride keeps its journal and syncs when opened.
          }
          controller.setEndedRideAside();
        }
      case RideOnAloneDecision.cancel:
        return;
    }
    // Still in the ride: nothing happened, so nothing is handed over.
    if (controller.hasActiveRide && !controller.rideSetAside) {
      sharedRoutes.takeFreeRoamRoute();
    }
  }

  Future<void> _joinGroupBeforeStart() async {
    final onRequested = widget.onJoinGroupRequested;
    final controller = widget.rideController;
    if (onRequested == null ||
        controller.rideStarted ||
        controller.busy ||
        controller.coordinationMode != RideCoordinationMode.solo ||
        controller.session?.role != RideRole.lead) {
      return;
    }
    await _leaveRide();
    // Leaving rebuilds the app without this ride-scoped shell. The callback is
    // captured first so it remains safe to invoke after that disposal.
    onRequested();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Setting an ended ride aside tears this shell down, and with it the only
    // copy of the log that was ever in memory (#456).
    unawaited(_diagnosticsWriter?.flush());
    widget.rideDiagnostics?.removeListener(_onRideDiagnosticsChanged);
    widget.spokenGuidance?.removeListener(_onSpokenGuidanceChanged);
    widget.rideController.removeListener(_onRideControllerChanged);
    _mapNavigationPosition.removeListener(_onRiderMoved);
    widget.ambientLux?.removeListener(_refreshAutoDark);
    if (_crashMonitor case final monitor?) {
      widget.crashDetection?.removeListener(monitor.update);
      monitor.dispose();
    }
    _savedCrashDetection?.dispose();
    _savedHandlebarPreferences?.dispose();
    _rainLock.dispose();
    widget.sharedRoutes.removeListener(_onSharedRoutesChanged);
    _simulationController?.removeListener(_onSimulationVisualChanged);
    _simulationController?.dispose();
    _preStartPresenceController?.removeListener(_onPreStartPresenceChanged);
    unawaited(_spokenGuidance?.stop());
    _awarenessController?.removeListener(_onAwarenessChanged);
    _markerAssistanceController?.dispose();
    if (_awarenessController case final awareness?) {
      widget.testControlRegistry?.withdraw(awareness);
    }
    _awarenessController?.dispose();
    unawaited(_receivedEventSubscription?.cancel());
    unawaited(_internetReceivedEventSubscription?.cancel());
    unawaited(_pushOpenSubscription?.cancel());
    _stalenessTimer?.cancel();
    _externalHazardTimer?.cancel();
    _markerExitChromeTimer?.cancel();
    _stopLocationSharing();
    _locationController?.removeListener(_onDeviceLocationChanged);
    _locationController?.dispose();
    _relayController?.removeListener(_onNearbyStatusChanged);
    _internetRelayController?.removeListener(_onInternetStatusChanged);
    unawaited(_relayController?.close());
    unawaited(_internetRelayController?.close());
    unawaited(_preStartPresenceController?.close());
    _pushNotificationController?.removeListener(
      _onPushNotificationStatusChanged,
    );
    unawaited(_pushNotificationController?.close());
    _observerAccessController?.dispose();
    _mapPosition.dispose();
    _mapNavigationPosition.dispose();
    _rejoinNavigationRoute.dispose();
    _managedRejoinPlanner.dispose();
    _mapOverlays.dispose();
    _riderTrails.dispose();
    _quickMessageAlerts.dispose();
    _leaderStatus.dispose();
    _tecGapTrend.dispose();
    _junctionMarkerOverlay.dispose();
    _enforcementAlert.dispose();
    _rideCompletionSuggestion.dispose();
    _cockpit.dispose();
    unawaited(_carPlayBridge?.dispose());
    _carPlayRoutingClient.close();
    super.dispose();
  }
}

LocationSample? _newestLocationSample(
  LocationSample? journalSample,
  LocationSample? deviceSample,
) {
  if (journalSample == null) return deviceSample;
  if (deviceSample == null) return journalSample;
  return deviceSample.recordedAt.isAfter(journalSample.recordedAt)
      ? deviceSample
      : journalSample;
}

String _trafficDurationLabel(Duration duration) {
  final minutes = (duration.inSeconds / 60).round();
  if (minutes < 1) return '${duration.inSeconds} sec';
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}
