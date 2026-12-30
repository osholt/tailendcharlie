import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/demo_route_choice_controller.dart';
import '../../controllers/foreground_location_controller.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../controllers/map_style_mode_controller.dart';
import '../../controllers/ride_diagnostics_controller.dart';
import '../../data/ride_diagnostics_log_store.dart';
import '../../controllers/shared_route_controller.dart' show PendingInAppRoute;
import '../../controllers/speed_adaptive_zoom_controller.dart';
import '../../controllers/speed_limit_display_controller.dart';
import '../../controllers/spoken_guidance_controller.dart';
import '../../domain/completed_ride.dart';
import '../../domain/recorded_route_store.dart';
import '../../services/completed_ride_filing.dart';
import '../../domain/distance_unit.dart';
import '../../domain/completed_ride_store.dart';
import '../../domain/geo_point.dart' as awareness_geo;
import '../../domain/imported_route.dart' as route_domain;
import '../../domain/map_style_mode.dart';
import '../../domain/rider_location.dart';
import '../../domain/route_authority.dart';
import '../../internet/internet_relay_client.dart';
import '../../services/auto_ride_recorder_policy.dart';
import '../../services/device_location_source.dart';
import '../../services/free_roam_ride_recorder.dart';
import '../../services/geo_calculations.dart';
import '../../services/measurement_formatter.dart';
import '../../services/navigation_guidance.dart';
import '../../services/road_routing.dart' show RoutingConfiguration;
import '../../services/ride_diagnostics_log_writer.dart';
import '../../services/ride_diagnostics_recorder.dart';
import '../../services/solo_navigation_reroute.dart';
import '../../services/spoken_audio_mode.dart';
import '../../services/spoken_guidance.dart';
import '../../services/spoken_guidance_schedule.dart';
import '../../app/tec_theme.dart';
import '../map/host_map_bar.dart';
import '../map/maneuver_diagnostics.dart';
import '../map/map_menu_sheet.dart';
import '../map/ride_map_feature.dart';

/// The live map the app opens on (#405).
///
/// The app used to open on a form, so the one surface that is useful before any
/// decision has been made — where am I, what is this road — was behind the
/// decision. This puts the map underneath the home actions instead.
///
/// **It never asks for location on open.** A rider who has already granted
/// access sees themselves immediately; a rider who has not sees the map with no
/// position and a labelled control that asks. Opening an app straight into a
/// permission prompt, before it has shown what it is for, is the thing this
/// deliberately does not do — and the ride flows that genuinely need location
/// still ask at the point they need it.
class HomeMapBackdrop extends StatefulWidget {
  const HomeMapBackdrop({
    super.key,
    required this.mapStyleMode,
    required this.speedLimitDisplay,
    this.speedAdaptiveZoom,
    required this.distanceUnit,
    this.spokenGuidance,
    this.rideDiagnostics,
    this.enableNativeServices = true,
    this.demoRouteChoice,
    this.locationController,
    this.bottomInset = 0,
    this.position,
    this.completedRideStore,
    this.recordedRouteStore,
    this.globalRideHeatmap,
    this.onMapStyleResolved,
    this.hostChrome,
    this.pendingInAppRoute,
    this.changeRouteRequestToken,
    this.onChangeRouteRequestHandled,
    this.circularRideRequestToken,
    this.onCircularRideRequestHandled,
    this.editRouteRequestToken,
    this.fuelStopRequestToken,
    this.onFuelStopRequestHandled,
    this.onEditRouteRequestHandled,
    this.cockpitBridge,
    this.onRouteChanged,
    this.onPersonalNavigationChanged,
    this.localDisplayName = 'Rider',
    this.onNavigationArchived,
    this.navigating = false,
    this.soloReroute,
  });

  /// Height kept clear at the bottom for whatever stands on the map.
  ///
  /// Usually zero on Home. Kept as an embedding contract so a host that adds
  /// bottom chrome can keep the map's location control above it.
  final double bottomInset;

  /// Where the rider is, published for the screen above to use.
  ///
  /// Supplied by [HomeScreen] so a searched destination can be routed from *here*
  /// without this widget owning a position nothing else can reach (#431). When
  /// absent it keeps its own, as it did before there was anything to tell.
  final ValueNotifier<route_domain.GeoPoint?>? position;

  final MapStyleModeController mapStyleMode;
  final SpeedLimitDisplayController speedLimitDisplay;
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final SpokenGuidanceController? spokenGuidance;
  final RideDiagnosticsController? rideDiagnostics;
  final DistanceUnit distanceUnit;
  final CompletedRideStore? completedRideStore;
  final RecordedRouteStore? recordedRouteStore;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final ValueChanged<String>? onMapStyleResolved;

  /// The home screen's own top-band chrome, handed to the map to draw rather
  /// than painted over it. See [HostMapChrome] — this is what stopped the
  /// discovery-layer menu being buried under the settings button (#572, #573).
  final HostMapChrome? hostChrome;

  /// A route the home screen has planned, for the map to review and follow.
  ///
  /// Free roam plans its own destinations now rather than creating a ride to
  /// hold one (#600). The route arrives by the same handoff a shared GPX uses,
  /// so it lands in the same review the ride map gives an imported route
  /// instead of a second, free-roam-shaped one.
  final PendingInAppRoute? pendingInAppRoute;

  /// Changes when [pendingInAppRoute] is a new request. The map ignores a
  /// route it has already taken, so this is what says "again".
  final Object? changeRouteRequestToken;
  final VoidCallback? onChangeRouteRequestHandled;

  /// Requests the map's existing circular-route planner from Home's search
  /// sheet. A token is consumed once, like the route-change handoff above.
  final Object? circularRideRequestToken;
  final VoidCallback? onCircularRideRequestHandled;

  /// Asks the map to reopen its route on the plan surface (#847).
  final Object? editRouteRequestToken;

  /// Bumped to find a fuel stop or charger on this map (#951).
  final Object? fuelStopRequestToken;
  final VoidCallback? onFuelStopRequestHandled;
  final VoidCallback? onEditRouteRequestHandled;

  /// Fires with the route the map is following, or null when there is none —
  /// including the one restored from the last session.
  final RideMapCockpitBridge? cockpitBridge;
  final ValueChanged<route_domain.ImportedRoute?>? onRouteChanged;

  /// The local identity stored beside personal navigation history.
  final String localDisplayName;

  /// Fires after a Where To session has been saved into My rides.
  final ValueChanged<CompletedRide>? onNavigationArchived;

  /// Fires with the id of the navigation being recorded, or null when it
  /// ends, so a conversion to a group ride can carry on from it (#896).
  final ValueChanged<String?>? onPersonalNavigationChanged;

  /// Whether this map is following a route.
  ///
  /// Free roam has no ride to start, so the guidance chrome cannot key off one
  /// (#600). The home screen answers from what the map reports through
  /// [onRouteChanged], which is the only thing out here that means "under way".
  final bool navigating;

  /// False in widget tests and on any build without the platform plugins, where
  /// the map would be a spinner and the location plugin is not answering.
  final bool enableNativeServices;

  /// Which bundled demo route the map's "Load demo route" offers (#934).
  final DemoRouteChoiceController? demoRouteChoice;

  /// Off-route rerouting for this rider's own navigation (#940). Supplied by
  /// tests with a fake routing service; production builds one over the
  /// documented OSRM service, and a build without native services has none.
  final SoloNavigationReroute Function()? soloReroute;

  /// Supplied by tests. Production builds their own over [DeviceLocationSource].
  final ForegroundLocationController? locationController;

  @override
  State<HomeMapBackdrop> createState() => _HomeMapBackdropState();
}

class _HomeMapBackdropState extends State<HomeMapBackdrop>
    with WidgetsBindingObserver {
  /// The caller's notifier when it supplied one, otherwise this widget's own.
  late final ValueNotifier<route_domain.GeoPoint?> _position =
      widget.position ?? ValueNotifier<route_domain.GeoPoint?>(null);
  late final bool _ownsPosition = widget.position == null;
  final ValueNotifier<MapNavigationPosition?> _navigationPosition =
      ValueNotifier<MapNavigationPosition?>(null);
  late final FreeRoamRideRecorder _freeRoamRideRecorder;
  SpokenGuidanceSpeaker? _spokenGuidance;
  final _spokenGuidanceKeys = <String>{};
  NavigationGuidance? _currentGuidanceForSpeech;
  String? _guidanceManeuverIdentity;
  route_domain.GeoPoint? _passedManeuverPosition;
  route_domain.GeoPoint? _lastGuidanceManeuverPosition;
  RideDiagnosticsRecorder? _diagnostics;
  RideDiagnosticsLogWriter? _diagnosticsWriter;
  String? _diagnosticsRideId;
  Future<void> _navigationSaveChain = Future<void>.value();
  ForegroundLocationController? _location;
  bool _ownsLocationController = false;
  bool _requesting = false;
  bool _checkpointedForBackground = false;
  SoloNavigationReroute? _reroute;

  @override
  void initState() {
    super.initState();
    _reroute =
        widget.soloReroute?.call() ??
        (widget.enableNativeServices
            ? SoloNavigationReroute.osrm(
                routingBaseUrl: () =>
                    RoutingConfiguration.fromEnvironment().routingBaseUrl,
                distanceUnit: widget.distanceUnit,
              )
            : null);
    // Free roam had no lifecycle observer at all, so the recovery that exists
    // inside a ride did not exist outside one (#577).
    WidgetsBinding.instance.addObserver(this);
    _freeRoamRideRecorder = FreeRoamRideRecorder(
      localDisplayName: widget.localDisplayName,
    );
    // The recovery control is offered on whether this map can show the rider,
    // so it has to rebuild when that changes.
    _position.addListener(_handleLocationChanged);
    _location = widget.locationController;
    if (_location == null && widget.enableNativeServices) {
      _ownsLocationController = true;
      _location = ForegroundLocationController(
        DeviceLocationSource(),
        (sample) async => _acceptLocationSample(sample),
      );
    }
    if (widget.enableNativeServices && widget.spokenGuidance != null) {
      _spokenGuidance = SpokenGuidanceSpeaker(
        widget.spokenGuidance!.createEngine(
          onOutput: _recordSpeechOutput,
          onLifecycle: _recordSpeechLifecycle,
        ),
      );
      widget.spokenGuidance!.addListener(_onSpokenGuidanceChanged);
      unawaited(_prepareSpokenGuidanceIfNeeded());
    }
    widget.rideDiagnostics?.addListener(_onRideDiagnosticsChanged);
    final location = _location;
    if (location != null) {
      location.addListener(_handleLocationChanged);
      // Browsing the home screen needs one current point, not the ride-grade
      // Android foreground service and wake lock. Continuous background fixes
      // are resumed only when navigation is active.
      if (widget.navigating) {
        location.resumeIfAuthorized();
      } else {
        location.refreshIfAuthorized();
        unawaited(_resumeLocationIfAutoRecordEnabled());
      }
    }
  }

  /// Auto-recording unplanned rides requires live GPS updates while browsing.
  Future<void> _resumeLocationIfAutoRecordEnabled() async {
    try {
      final prefs = await AutoRideRecorderPreferences.load();
      if (!mounted || widget.navigating || !prefs.read().enabled) return;
      await _location?.resumeIfAuthorized();
    } on Object {
      // Keep one-off browsing behaviour if preferences are unavailable.
    }
  }

  static const _minimumStandaloneArchiveMeters = 50.0;

  static bool _shouldArchiveFinishedNavigation(CompletedRide completed) =>
      completed.continuesRideId != null ||
      completed.totalDistanceMeters >= _minimumStandaloneArchiveMeters;

  void _handleLocationChanged() {
    final sample = _location?.latestSample;
    if (sample != null &&
        _navigationPosition.value?.recordedAt != sample.recordedAt) {
      _acceptLocationSample(sample);
    }
    if (mounted) setState(() {});
  }

  /// Keeps the complete foreground fix for navigation while publishing the
  /// plain point Home uses for destination planning.
  ///
  /// Free roam used to discard speed, heading and accuracy here. The map could
  /// still place the bike, but every navigation instrument then saw no fix at
  /// all: live speed stayed at a dash, the posted limit could not move to the
  /// next road, and the marker stayed on its initial bearing (#655).
  void _acceptLocationSample(LocationSample sample) {
    final point = route_domain.GeoPoint(
      latitude: sample.position.latitude,
      longitude: sample.position.longitude,
      recordedAt: sample.recordedAt,
    );
    _navigationPosition.value = MapNavigationPosition(
      point: point,
      recordedAt: sample.recordedAt,
      speedMetersPerSecond: sample.speedMetersPerSecond,
      headingDegrees: sample.headingDegrees,
      accuracyMeters: sample.accuracyMeters,
    );
    _freeRoamRideRecorder.record(point);
    _diagnostics?.observePosition(
      point: awareness_geo.GeoPoint(
        latitude: point.latitude,
        longitude: point.longitude,
      ),
      headingDegrees: sample.headingDegrees,
      recordedAt: sample.recordedAt,
      speedMetersPerSecond: sample.speedMetersPerSecond,
      accuracyMeters: sample.accuracyMeters,
    );
    // Published second: `_position` also drives this State's listener, which
    // must see the matching navigation fix already installed rather than
    // recursively accepting the same native sample.
    _position.value = point;
    if (widget.navigating) unawaited(_updateReroute(sample));
  }

  /// Off route, says so once and finds a way back (#940). Where To had none of
  /// this: the group shell's reroute never reached the home map.
  Future<void> _updateReroute(LocationSample sample) async {
    final reroute = _reroute;
    if (reroute == null) return;
    final guidance = _currentGuidanceForSpeech;
    final passed = _passedManeuverPosition;
    final update = await reroute.update(
      sample,
      distanceToCurrentManeuverMeters: guidance?.distanceMeters,
      metersSincePreviousManeuver: passed == null
          ? null
          : GeoCalculations.distanceMeters(
              sample.position,
              awareness_geo.GeoPoint(
                latitude: passed.latitude,
                longitude: passed.longitude,
              ),
            ),
    );
    if (!mounted) return;
    final distance = update.distanceFromRouteMeters;
    if (update.leftRoute) {
      _diagnostics?.recordNote(
        'off the planned route'
        '${distance == null ? '' : ' by ${distance.round()} m'}: '
        'recalculating',
      );
      _speakRecalculating(update.offRouteSince);
    }
    final attempt = update.attempt;
    if (attempt != null) {
      _diagnostics?.recordReroute(
        reason:
            'rejoin ${attempt.status.name}'
            '${attempt.distanceMeters == null ? '' : ', ${attempt.distanceMeters!.round()} m back to the route'}',
        succeeded: attempt.hasBreadcrumb,
      );
    }
    final after = update.backOnRouteAfter;
    if (after != null) {
      _diagnostics?.recordNote(
        'back on the planned route after ${after.inSeconds} s',
      );
    }
  }

  void _speakRecalculating(DateTime? episode) {
    final speaker = _spokenGuidance;
    final controller = widget.spokenGuidance;
    if (speaker == null || controller == null) return;
    unawaited(
      speaker.speakAlert(
        key:
            'solo-reroute:'
            '${(episode ?? DateTime.now()).microsecondsSinceEpoch}',
        phrase: 'Off route. Recalculating directions.',
        enabled: spokenAudioAllows(
          controller.mode,
          SpokenAudioClass.navigation,
        ),
        rideActive: widget.navigating,
      ),
    );
  }

  void _onRouteChanged(route_domain.ImportedRoute? route) {
    _reroute?.setRoute(route);
    if (route != null) {
      final starting = !_freeRoamRideRecorder.active;
      final pending = widget.pendingInAppRoute;
      _freeRoamRideRecorder.start(
        route,
        initialPosition: _position.value,
        // A route ridden on from a group ride is filed with it (#896).
        continuesRideId: pending?.route.id == route.id
            ? pending?.continuesRideId
            : null,
      );
      if (starting) {
        widget.onPersonalNavigationChanged?.call(
          _freeRoamRideRecorder.activeRideId,
        );
      }
      if (starting) {
        _startDiagnostics(late: false);
      } else {
        _diagnostics?.recordNote('personal navigation route updated');
      }
      widget.onRouteChanged?.call(route);
      return;
    }
    _diagnostics?.recordNote('personal navigation completed');
    final diagnosticsWriter = _diagnosticsWriter;
    _diagnostics = null;
    _diagnosticsWriter = null;
    _diagnosticsRideId = null;
    final completed = _freeRoamRideRecorder.finish();
    widget.onPersonalNavigationChanged?.call(null);
    widget.onRouteChanged?.call(null);
    if (completed != null && _shouldArchiveFinishedNavigation(completed)) {
      _queueCompletedNavigation(
        completed,
        diagnosticsWriter: diagnosticsWriter,
      );
    } else {
      unawaited(diagnosticsWriter?.flush());
    }
  }

  /// Serialises checkpoints and the final save for one personal navigation.
  ///
  /// They deliberately share a ride id, so the final, longer track replaces
  /// its background checkpoint. Without ordering, a slower old checkpoint can
  /// finish last and overwrite the complete ride with its shorter snapshot.
  void _queueCompletedNavigation(
    CompletedRide completed, {
    RideDiagnosticsLogWriter? diagnosticsWriter,
    bool announce = true,
    bool reportFailure = true,
  }) {
    _navigationSaveChain = _navigationSaveChain.then(
      (_) => _saveCompletedNavigation(
        completed,
        diagnosticsWriter: diagnosticsWriter,
        announce: announce,
        reportFailure: reportFailure,
      ),
    );
  }

  Future<void> _saveCompletedNavigation(
    CompletedRide completed, {
    RideDiagnosticsLogWriter? diagnosticsWriter,
    bool announce = true,
    bool reportFailure = true,
  }) async {
    try {
      await diagnosticsWriter?.flush();
    } on Object catch (error) {
      // A diagnostics write must never make the ride itself disposable.
      assert(() {
        debugPrint('Could not flush navigation diagnostics: $error');
        return true;
      }());
    }
    final store = widget.completedRideStore;
    if (store == null) return;
    try {
      // One ride with any group ride it carried on from (#896).
      final linked = await fileCompletedRide(
        store,
        completed,
        library: widget.recordedRouteStore,
      );
      if (announce && mounted) widget.onNavigationArchived?.call(linked);
    } on Object {
      if (!reportFailure || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This navigation could not be saved to My rides.'),
        ),
      );
    }
  }

  void _checkpointFreeRoamNavigation() {
    final completed = _freeRoamRideRecorder.checkpoint();
    if (completed == null) {
      unawaited(_diagnosticsWriter?.flush());
      return;
    }
    _queueCompletedNavigation(
      completed,
      diagnosticsWriter: _diagnosticsWriter,
      announce: false,
      reportFailure: false,
    );
  }

  void _onSpokenGuidanceChanged() {
    unawaited(_prepareSpokenGuidanceIfNeeded());
  }

  /// Configures the selected audio path before a rider can lock the phone.
  ///
  /// This is intentionally not limited to the natural voice. Initialising a new
  /// iOS playback session only after the app is already backgrounded made the
  /// first junction depend on a race with suspension (#726).
  Future<void> _prepareSpokenGuidanceIfNeeded() async {
    final controller = widget.spokenGuidance;
    final speaker = _spokenGuidance;
    if (controller == null || speaker == null) return;
    try {
      await speaker.warmUp(enabled: widget.navigating && controller.enabled);
    } on Object catch (error, stackTrace) {
      _diagnostics?.recordNote('Spoken guidance preparation failed: $error');
      assert(() {
        debugPrint(
          'Spoken guidance preparation failed in free roam: '
          '$error\n$stackTrace',
        );
        return true;
      }());
    }
  }

  void _onNavigationGuidanceChanged(NavigationGuidance? guidance) {
    _currentGuidanceForSpeech = guidance;
    if (guidance == null || !widget.navigating) return;
    _recordManoeuvreDiagnostics(guidance);
    // Tracked whether or not anything is spoken: the reroute also needs to know
    // when the rider is still inside the junction just passed (#940).
    final identity = guidance.instruction.maneuver.identity;
    if (identity != _guidanceManeuverIdentity) {
      if (_guidanceManeuverIdentity != null) {
        _passedManeuverPosition = _lastGuidanceManeuverPosition;
      }
      _guidanceManeuverIdentity = identity;
    }
    _lastGuidanceManeuverPosition = guidance.instruction.maneuver.position;
    final speaker = _spokenGuidance;
    final controller = widget.spokenGuidance;
    if (speaker == null || controller == null) return;
    if (!spokenAudioAllows(controller.mode, SpokenAudioClass.navigation)) {
      return;
    }

    final passed = _passedManeuverPosition;
    final rider = _navigationPosition.value?.point;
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
    final announcement = nextGuidanceAnnouncement(
      maneuverIdentity: identity,
      instructionText: guidance.instruction.standaloneText,
      distanceToManeuverMeters: guidance.distanceMeters,
      speedMetersPerSecond: _navigationPosition.value?.speedMetersPerSecond,
      alreadySpokenKeys: _spokenGuidanceKeys,
      metersSincePreviousManeuver: metersSincePrevious,
      distanceFormatter: MeasurementFormatter(
        widget.distanceUnit,
      ).spokenDistance,
      followingInstructionText: guidance.followingInstruction?.standaloneText,
    );
    if (announcement == null || speaker.isSpeaking) return;
    _diagnostics?.recordSpokenPrompt(
      phrase: announcement.phrase,
      distanceToManoeuvreMeters: guidance.distanceMeters,
    );
    unawaited(
      speaker.speakTrackedManoeuvre(
        deliveredKeys: _spokenGuidanceKeys,
        key: announcement.key,
        phrase: announcement.phrase,
        currentPhrase: () {
          if (!mounted ||
              !(widget.navigating &&
                  spokenAudioAllows(
                    controller.mode,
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
                _navigationPosition.value?.speedMetersPerSecond,
            alreadySpokenKeys: {..._spokenGuidanceKeys}
              ..remove(announcement.key),
            metersSincePreviousManeuver: metersSincePrevious,
            distanceFormatter: MeasurementFormatter(
              widget.distanceUnit,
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
        enabled: true,
        rideActive: widget.navigating,
      ),
    );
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

  void _recordManoeuvreDiagnostics(NavigationGuidance guidance) {
    final recorder = _diagnostics;
    if (recorder == null) return;
    final instruction = guidance.instruction;
    recorder.recordManoeuvre(
      key: instruction.maneuver.identity,
      position: awareness_geo.GeoPoint(
        latitude: instruction.maneuver.position.latitude,
        longitude: instruction.maneuver.position.longitude,
      ),
      shownAs: instruction.direction.label,
      diagnostics: maneuverDiagnosticsReport(instruction),
    );
  }

  void _onRideDiagnosticsChanged() {
    final recorder = _diagnostics;
    if (widget.rideDiagnostics?.isOn == true) {
      if (recorder == null && _freeRoamRideRecorder.active) {
        _startDiagnostics(late: true);
      } else if (recorder != null && !recorder.isRecording) {
        recorder.resumeRecording();
      }
      return;
    }
    if (recorder?.isRecording == true) {
      recorder!.stopRecording();
      unawaited(_diagnosticsWriter?.flush());
    }
  }

  void _startDiagnostics({required bool late}) {
    if (widget.rideDiagnostics?.isOn != true) return;
    final rideId = _freeRoamRideRecorder.activeRideId;
    if (rideId == null) return;
    _diagnosticsRideId = rideId;
    _diagnostics = RideDiagnosticsRecorder(onEntry: _markDiagnosticsDirty);
    _diagnostics!.recordNote(
      late
          ? 'recording started during an active personal navigation'
          : 'personal navigation started',
    );
  }

  void _markDiagnosticsDirty() {
    (_diagnosticsWriter ??= _buildDiagnosticsWriter())?.markDirty();
  }

  RideDiagnosticsLogWriter? _buildDiagnosticsWriter() {
    final store = widget.rideDiagnostics?.logStore;
    final recorder = _diagnostics;
    final rideId = _diagnosticsRideId;
    if (store == null || recorder == null || rideId == null) return null;
    return RideDiagnosticsLogWriter(
      store: store,
      rideId: rideId,
      render: () => recorder.render(
        rideCode: RideDiagnosticsLog.personalNavigationRideCode,
        appBuild: _diagnosticsBuildLabel,
      ),
    );
  }

  static String get _diagnosticsBuildLabel {
    final descriptor = RelayClientDescriptor.current();
    return '${descriptor.appVersion}+${descriptor.appBuild}';
  }

  Future<void> _requestLocation() async {
    final location = _location;
    if (location == null || _requesting) return;
    setState(() => _requesting = true);
    try {
      if (widget.navigating) {
        await location.requestAndStart();
      } else {
        await location.requestOneShot();
      }
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  /// Restarts the sampler the way `ActiveRideShell` already does.
  ///
  /// iOS stops delivering foreground fixes across a background trip and does
  /// not say so; the subscription survives while the fixes do not. The ride
  /// shell has called this since #205. Free roam never did, which is why a
  /// rider who had been in and out of the app for a while came back to a map
  /// that no longer knew where they were (#577).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _checkpointedForBackground = false;
      if (widget.navigating) {
        unawaited(_location?.restartAfterForegroundResume());
      } else {
        unawaited(_location?.refreshIfAuthorized());
        unawaited(_resumeLocationIfAutoRecordEnabled());
      }
      return;
    }

    // iOS reports inactive -> hidden -> paused for one trip to the background.
    // A checkpoint contains the complete planned route and is flushed to disk,
    // so treating those as three departures needlessly serializes and fsyncs a
    // long GPX three times during the short suspension window (#732).
    if (_checkpointedForBackground) return;
    _checkpointedForBackground = true;
    _checkpointFreeRoamNavigation();
  }

  @override
  void didUpdateWidget(covariant HomeMapBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.navigating && widget.navigating) {
      unawaited(_location?.requestAndStart());
      unawaited(_prepareSpokenGuidanceIfNeeded());
    } else if (oldWidget.navigating && !widget.navigating) {
      unawaited(_location?.stop());
      _spokenGuidanceKeys.clear();
      _guidanceManeuverIdentity = null;
      _passedManeuverPosition = null;
      _lastGuidanceManeuverPosition = null;
      _spokenGuidance?.reset();
      unawaited(_spokenGuidance?.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position.removeListener(_handleLocationChanged);
    _location?.removeListener(_handleLocationChanged);
    widget.spokenGuidance?.removeListener(_onSpokenGuidanceChanged);
    widget.rideDiagnostics?.removeListener(_onRideDiagnosticsChanged);
    unawaited(_spokenGuidance?.stop());
    final completed = _freeRoamRideRecorder.finish();
    if (completed == null || !_shouldArchiveFinishedNavigation(completed)) {
      unawaited(_diagnosticsWriter?.flush());
    } else {
      _queueCompletedNavigation(
        completed,
        diagnosticsWriter: _diagnosticsWriter,
        announce: false,
        reportFailure: false,
      );
    }
    if (_ownsLocationController) _location?.dispose();
    _reroute?.dispose();
    _navigationPosition.dispose();
    // Not ours to dispose when the screen above owns it.
    if (_ownsPosition) _position.dispose();
    super.dispose();
  }

  /// Whether to offer the rider a way to be found.
  ///
  /// It used to be `!_sharing` alone, which asks whether sampling was
  /// *requested* rather than whether it produced anything. A sampler that is
  /// running but has delivered no fix leaves the map with no rider on it and
  /// destination search refusing to start — and the one control that would
  /// have fixed it hidden, because `sharing` was true. Quitting and reopening
  /// the app was the only way back (#577).
  ///
  /// Deliberately *not* a staleness rule. The platform stream carries a 10 m
  /// distance filter, so a parked bike and a dead receiver produce the same
  /// silence — `device_location_source.dart` says so where the filter is set.
  /// Judging on whether there is a position to show needs no such guess: if
  /// the rider is on the map they are found, and if they are not they are
  /// offered the way to be.
  bool get _offerLocation => _position.value == null;

  @override
  Widget build(BuildContext context) {
    final chrome = widget.hostChrome;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.enableNativeServices)
          RideMapFeature.fromEnvironment(
            cockpitBridge: widget.cockpitBridge,
            key: const Key('home-map'),
            currentPosition: _position,
            navigationPosition: _navigationPosition,
            completedRideStore: widget.completedRideStore,
            globalRideHeatmap: widget.globalRideHeatmap,
            ridingDisplaySize: widget.mapStyleMode.ridingDisplaySize,
            darkMapStyle: widget.mapStyleMode.resolveDark(
              MediaQuery.platformBrightnessOf(context),
            ),
            restrainedLightMapStyle:
                widget.mapStyleMode.dayStyle == DayMapStyle.restrained,
            speedLimitDisplay: widget.speedLimitDisplay,
            speedAdaptiveZoom: widget.speedAdaptiveZoom,
            distanceUnit: widget.distanceUnit,
            onMapStyleResolved: widget.onMapStyleResolved,
            hostChrome: chrome,
            demoRouteChoice: widget.demoRouteChoice,
            // No ride, so no group route and no leader to defer to: a route
            // built here is this rider's own. This used to pass
            // `canEditRoute: false`, borrowing the flag that means "not the
            // leader", which refused a rider their own café stop in the name
            // of a group that did not exist (#576).
            routeAuthority: RouteAuthority.personal,
            pendingInAppRoute: widget.pendingInAppRoute,
            changeRouteRequestToken: widget.changeRouteRequestToken,
            onChangeRouteRequestHandled: widget.onChangeRouteRequestHandled,
            circularRideRequestToken: widget.circularRideRequestToken,
            onCircularRideRequestHandled: widget.onCircularRideRequestHandled,
            editRouteRequestToken: widget.editRouteRequestToken,
            fuelStopRequestToken: widget.fuelStopRequestToken,
            onFuelStopRequestHandled: widget.onFuelStopRequestHandled,
            onEditRouteRequestHandled: widget.onEditRouteRequestHandled,
            onRouteChanged: _onRouteChanged,
            rejoinNavigationRoute: _reroute?.route,
            onNavigationGuidanceChanged: _onNavigationGuidanceChanged,
            navigating: widget.navigating,
            markerFeaturesEnabled: false,
          )
        else
          // Widget tests and plugin-less builds. Named so a test can assert the
          // home screen is map-first without standing up a platform map.
          //
          // The bar is drawn here too: a build with no platform map must not
          // therefore lose its search field and its way into Settings.
          Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(
                  key: Key('home-map-unavailable'),
                  color: TecColors.background,
                ),
                if (chrome != null)
                  Positioned(
                    left: hostMapBarMargin,
                    right: hostMapBarMargin,
                    bottom: hostMapBarMargin,
                    child: SafeArea(
                      top: false,
                      child: HostMapBar(
                        menuKey: const Key('home-more-actions'),
                        search: chrome.title,
                        actions: chrome.actions,
                        onMenu: () => unawaited(
                          showMapMenuSheet(
                            context,
                            sections: [
                              (
                                'Route',
                                [
                                  for (final action in chrome.menuActions)
                                    if (action.group == HostMapMenuGroup.route)
                                      MapMenuEntry(
                                        key: Key(action.id),
                                        icon: action.icon,
                                        label: action.label,
                                        onSelected: action.onSelected,
                                      ),
                                ],
                              ),
                              (
                                'Plan & places',
                                [
                                  for (final action in chrome.menuActions)
                                    if (action.group == HostMapMenuGroup.plan)
                                      MapMenuEntry(
                                        key: Key(action.id),
                                        icon: action.icon,
                                        label: action.label,
                                        onSelected: action.onSelected,
                                      ),
                                  if (chrome.onOpenRideLibrary case final open?)
                                    MapMenuEntry(
                                      key: const Key('home-ride-library'),
                                      icon: Icons.collections_bookmark_outlined,
                                      label: 'Ride library',
                                      onSelected: open,
                                    ),
                                ],
                              ),
                              (
                                'App',
                                [
                                  for (final action in chrome.menuActions)
                                    if (action.group == HostMapMenuGroup.app)
                                      MapMenuEntry(
                                        key: Key(action.id),
                                        icon: action.icon,
                                        label: action.label,
                                        onSelected: action.onSelected,
                                      ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (_offerLocation)
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hostMapBarMargin,
                  hostMapBarMargin,
                  hostMapBarMargin,
                  widget.bottomInset +
                      hostMapBarMargin +
                      (chrome == null || widget.navigating
                          ? 0
                          : hostMapBarHeight + TecSize.gap),
                ),
                child: Align(
                  // Above the bar while the map is being browsed. Following a
                  // route there is a dock of unknown height down there instead,
                  // and a turn card at the top, so it takes the middle.
                  alignment: widget.navigating
                      ? Alignment.centerRight
                      : Alignment.bottomRight,
                  child: FloatingActionButton.extended(
                    key: const Key('home-show-my-location'),
                    heroTag: 'home-show-my-location',
                    onPressed: _location == null || _requesting
                        ? null
                        : _requestLocation,
                    icon: const Icon(Icons.my_location),
                    // Words, not a bare icon (#306).
                    label: const Text('Show my location'),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
