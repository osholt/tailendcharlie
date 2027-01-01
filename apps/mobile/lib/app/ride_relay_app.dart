import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controllers/app_update_gate_controller.dart';
import '../controllers/distance_unit_controller.dart';
import '../controllers/global_ride_heatmap_controller.dart';
import '../controllers/completed_rides_controller.dart';
import '../controllers/map_style_mode_controller.dart';
import '../controllers/ride_code_preference_controller.dart';
import '../controllers/ride_controller.dart';
import '../controllers/ride_invitation_link_controller.dart';
import '../controllers/demo_route_choice_controller.dart';
import '../controllers/mini_map_display_controller.dart';
import '../controllers/speed_adaptive_zoom_controller.dart';
import '../controllers/route_progress_display_controller.dart';
import '../controllers/rider_profile_controller.dart';
import '../controllers/road_rating_controller.dart';
import '../controllers/shared_route_controller.dart';
import '../controllers/ride_diagnostics_controller.dart';
import '../controllers/speed_limit_display_controller.dart';
import '../controllers/spoken_guidance_controller.dart';
import '../controllers/test_control_controller.dart';
import '../domain/recorded_route_store.dart';
import '../features/home/home_screen.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import 'ride_invitation_link_gate.dart';
import 'tec_theme.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/ride/active_ride_shell.dart';
import '../internet/plan_directory.dart';
import '../services/app_locale_service.dart';
import '../services/navigation_language.dart';
import '../services/ride_screen_awake.dart';
import '../services/test_control_registry.dart';

class RideRelayApp extends StatelessWidget {
  const RideRelayApp({
    super.key,
    required this.controller,
    required this.distanceUnits,
    required this.mapStyleMode,
    required this.rideCodePreference,
    required this.riderProfile,
    required this.sharedRoutes,
    required this.speedLimitDisplay,
    this.routeProgressDisplay,
    this.miniMapDisplay,
    this.demoRouteChoice,
    this.speedAdaptiveZoom,
    required this.recordedRoutes,
    required this.completedRides,
    this.globalRideHeatmap,
    this.rideInvitationLinks,
    this.planDirectory,
    this.roadRatings,
    this.testControl,
    this.testControlRegistry,
    this.spokenGuidance,
    this.rideDiagnostics,
    this.updateGate,
    this.localeService,
    this.screenWakeLock = const WakelockPlusScreenWakeLock(),
    this.screenWakeReassertInterval = const Duration(seconds: 15),
    this.enableNativeServices = true,
    this.initializeController,
    this.startupFallbackAfter = const Duration(seconds: 2),
  });

  final RideController controller;
  final DistanceUnitController distanceUnits;
  final MapStyleModeController mapStyleMode;
  final RideCodePreferenceController rideCodePreference;
  final RiderProfileController riderProfile;
  final SharedRouteController sharedRoutes;
  final SpeedLimitDisplayController speedLimitDisplay;
  final RouteProgressDisplayController? routeProgressDisplay;
  final MiniMapDisplayController? miniMapDisplay;

  /// Which bundled demo route a demo ride and the map's demo action use (#934).
  final DemoRouteChoiceController? demoRouteChoice;
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final RecordedRouteStore recordedRoutes;
  final CompletedRidesController completedRides;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final RideInvitationLinkController? rideInvitationLinks;
  final PlanDirectory? planDirectory;

  /// Drives the end-of-ride catalogued-road rating card (#159).
  final RoadRatingController? roadRatings;

  /// Both null unless this build carries the test-control define. The settings
  /// row and the registry hand-off are the only two places they are used.
  final TestControlController? testControl;
  final TestControlRegistry? testControlRegistry;

  /// Whether turn instructions are spoken (#286). Off by default.
  final SpokenGuidanceController? spokenGuidance;

  /// Records what the app said beside what the bike did, when an instrumented
  /// build has it switched on (#419). Null in an ordinary build.
  final RideDiagnosticsController? rideDiagnostics;

  /// Asks the ride service whether this build is still supported (#37). Null in
  /// tests that do not exercise it; null never means "supported".
  final AppUpdateGateController? updateGate;

  /// Controls the active UI and navigation language. Defaults to
  /// [AppLocaleService.shared] so Settings changes take effect live.
  final AppLocaleService? localeService;

  final bool enableNativeServices;

  /// Production starts restoration after the first frame instead of holding the
  /// native launch screen until the ride journal has loaded (#209).
  ///
  /// Tests and embedders that provide an already-initialized controller leave
  /// this null and retain the existing immediate behavior.
  final Future<void> Function()? initializeController;

  /// How long the dedicated restore screen may own the app before the normal
  /// home screen is exposed with the persisted ride named there.
  final Duration startupFallbackAfter;

  /// Holds the display awake for as long as the app is in the foreground.
  ///
  /// This used to live in the active-ride shell, so the screen stayed on inside
  /// a started ride and nowhere else — not on the home map, not in the pre-ride
  /// shell, and not in free roam, which since #600 is a full navigation surface
  /// with no ride behind it at all. A rider following a route out here watched
  /// the display time out (#607).
  ///
  /// One owner, deliberately. With a coordinator here *and* one in the shell,
  /// the shell's `stop()` on dispose would call `setEnabled(false)` and put the
  /// app-wide lock out every time a rider ended a ride.
  final ScreenWakeLock screenWakeLock;

  /// How often the lock is re-asserted. Both platforms drop a previously
  /// acquired lock across lifecycle and window changes.
  final Duration screenWakeReassertInterval;

  @override
  Widget build(BuildContext context) => _RideRestoreGate(app: this);

  Widget _buildApp({
    required bool restorationComplete,
    required bool showRestorationFallback,
    required Object? restorationError,
    required VoidCallback retryRestoration,
    required bool openJoinGroup,
    required VoidCallback requestJoinGroup,
    required VoidCallback consumeJoinGroupRequest,
    required bool showRecoveredRideChoice,
    required VoidCallback rejoinRecoveredRide,
    required VoidCallback setRecoveredRideAside,
    required Future<void> Function() endRecoveredRide,
  }) {
    final rideSurface = AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        distanceUnits,
        mapStyleMode,
        completedRides,
        sharedRoutes,
        riderProfile,
        speedLimitDisplay,
        ?routeProgressDisplay,
        ?miniMapDisplay,
        ?speedAdaptiveZoom,
      ]),
      builder: (context, _) {
        if (!restorationComplete && !showRestorationFallback) {
          return const _RideRestoreScreen();
        }
        if (!restorationComplete) {
          return HomeScreen(
            controller: controller,
            distanceUnits: distanceUnits,
            mapStyleMode: mapStyleMode,
            rideCodePreference: rideCodePreference,
            riderProfile: riderProfile,
            sharedRoutes: sharedRoutes,
            speedLimitDisplay: speedLimitDisplay,
            routeProgressDisplay: routeProgressDisplay,
            miniMapDisplay: miniMapDisplay,
            demoRouteChoice: demoRouteChoice,
            speedAdaptiveZoom: speedAdaptiveZoom,
            recordedRoutes: recordedRoutes,
            completedRides: completedRides,
            globalRideHeatmap: globalRideHeatmap,
            planDirectory: planDirectory,
            testControl: testControl,
            spokenGuidance: spokenGuidance,
            rideDiagnostics: rideDiagnostics,
            updateGate: updateGate,
            restoringRideCode: controller.session?.rideCode,
            restorationError: restorationError,
            onRetryRestoration: retryRestoration,
            openJoinGroup: openJoinGroup,
            onJoinGroupOpened: consumeJoinGroupRequest,
            enableNativeServices: enableNativeServices,
          );
        }
        if (showRecoveredRideChoice) {
          return _RecoveredRideChoiceScreen(
            rideName: controller.session?.rideName,
            rideCode: controller.session?.rideCode,
            onRejoin: rejoinRecoveredRide,
            onSetAside: setRecoveredRideAside,
            onEnd: endRecoveredRide,
          );
        }
        // An ended ride the rider has stepped away from stays on the phone and
        // stays archived; it just stops owning the whole screen (#207).
        // `rideSetAside`, not `endedRideSetAside`: since #594 a rider can step
        // away from a ride that is still *running*, and the narrower flag is
        // false for those, so they were sent straight back into the shell they
        // had just left. Identical for the ended case it replaces.
        if (controller.hasActiveRide && !controller.rideSetAside) {
          return ActiveRideShell(
            key: ValueKey(controller.session!.rideId),
            rideController: controller,
            distanceUnits: distanceUnits,
            mapStyleMode: mapStyleMode,
            eventStore: controller.eventStore,
            enableNativeServices: enableNativeServices,
            riderProfile: riderProfile,
            sharedRoutes: sharedRoutes,
            speedLimitDisplay: speedLimitDisplay,
            routeProgressDisplay: routeProgressDisplay,
            miniMapDisplay: miniMapDisplay,
            demoRouteChoice: demoRouteChoice,
            speedAdaptiveZoom: speedAdaptiveZoom,
            completedRideStore: completedRides,
            globalRideHeatmap: globalRideHeatmap,
            roadRatings: roadRatings,
            testControl: testControl,
            testControlRegistry: testControlRegistry,
            spokenGuidance: spokenGuidance,
            rideDiagnostics: rideDiagnostics,
            onJoinGroupRequested: requestJoinGroup,
          );
        }
        if (riderProfile.needsOnboarding) {
          return OnboardingScreen(
            riderProfile: riderProfile,
            globalRideHeatmap: globalRideHeatmap,
          );
        }
        return HomeScreen(
          controller: controller,
          distanceUnits: distanceUnits,
          mapStyleMode: mapStyleMode,
          rideCodePreference: rideCodePreference,
          riderProfile: riderProfile,
          sharedRoutes: sharedRoutes,
          speedLimitDisplay: speedLimitDisplay,
          routeProgressDisplay: routeProgressDisplay,
          miniMapDisplay: miniMapDisplay,
          demoRouteChoice: demoRouteChoice,
          speedAdaptiveZoom: speedAdaptiveZoom,
          recordedRoutes: recordedRoutes,
          completedRides: completedRides,
          globalRideHeatmap: globalRideHeatmap,
          planDirectory: planDirectory,
          testControl: testControl,
          spokenGuidance: spokenGuidance,
          rideDiagnostics: rideDiagnostics,
          updateGate: updateGate,
          openJoinGroup: openJoinGroup,
          onJoinGroupOpened: consumeJoinGroupRequest,
          enableNativeServices: enableNativeServices,
        );
      },
    );
    final links = rideInvitationLinks;
    final activeLocaleService = localeService ?? AppLocaleService.shared;

    return AnimatedBuilder(
      animation: activeLocaleService,
      builder: (context, _) => MaterialApp(
        title: 'Tail End Charlie',
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: false,
        theme: tecTheme(),
        locale: activeLocaleService.overrideLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeResolutionCallback: (deviceLocale, _) {
          final resolved = activeLocaleService.resolve(
            deviceLocale ?? const Locale('en', 'GB'),
          );
          NavigationLanguage.currentLocale = resolved;
          return resolved;
        },
        home: links == null
            ? rideSurface
            : RideInvitationLinkGate(
                links: links,
                rideController: controller,
                rideCodePreference: rideCodePreference,
                riderProfile: riderProfile,
                ready: restorationComplete,
                child: rideSurface,
              ),
      ),
    );
  }
}

class _RideRestoreGate extends StatefulWidget {
  const _RideRestoreGate({required this.app});

  final RideRelayApp app;

  @override
  State<_RideRestoreGate> createState() => _RideRestoreGateState();
}

class _RideRestoreGateState extends State<_RideRestoreGate>
    with WidgetsBindingObserver {
  late final RideScreenAwakeCoordinator _screenAwake;
  Timer? _fallbackTimer;
  bool _restorationComplete = false;
  bool _showRestorationFallback = false;
  Object? _restorationError;
  int _attempt = 0;
  bool _openJoinGroup = false;
  bool _showRecoveredRideChoice = false;

  AppLocaleService get _localeService =>
      widget.app.localeService ?? AppLocaleService.shared;

  void _publishNavigationLocale(Locale locale) {
    NavigationLanguage.currentLocale = locale;
  }

  void _syncNavigationLocale() {
    _publishNavigationLocale(
      _localeService.resolve(WidgetsBinding.instance.platformDispatcher.locale),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _localeService.onResolvedLocaleChanged = _publishNavigationLocale;
    _syncNavigationLocale();
    // Started here rather than in the ride shell so the display stays on
    // wherever the app is: the home map, the pre-ride shell, free roam and the
    // sheets, not only inside a started ride (#607).
    _screenAwake = RideScreenAwakeCoordinator(
      wakeLock: widget.app.screenWakeLock,
      reassertInterval: widget.app.screenWakeReassertInterval,
      onError: (error, _) {
        if (kDebugMode) debugPrint('Could not hold the screen awake: $error');
      },
    )..start();
    _restorationComplete = widget.app.initializeController == null;
    if (!_restorationComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _beginRestoration();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _RideRestoreGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldService = oldWidget.app.localeService ?? AppLocaleService.shared;
    if (oldService != _localeService) {
      if (oldService.onResolvedLocaleChanged == _publishNavigationLocale) {
        oldService.onResolvedLocaleChanged = null;
      }
      _localeService.onResolvedLocaleChanged = _publishNavigationLocale;
      _syncNavigationLocale();
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    _syncNavigationLocale();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_localeService.onResolvedLocaleChanged == _publishNavigationLocale) {
      _localeService.onResolvedLocaleChanged = null;
    }
    _fallbackTimer?.cancel();
    unawaited(_screenAwake.stop());
    super.dispose();
  }

  void _beginRestoration() {
    final initialize = widget.app.initializeController;
    if (initialize == null) return;
    final attempt = ++_attempt;
    _fallbackTimer?.cancel();
    setState(() {
      _restorationComplete = false;
      _showRestorationFallback = false;
      _restorationError = null;
    });
    _fallbackTimer = Timer(widget.app.startupFallbackAfter, () {
      if (!mounted || attempt != _attempt) return;
      setState(() => _showRestorationFallback = true);
    });
    Future<void>.sync(initialize).then(
      (_) {
        if (!mounted || attempt != _attempt) return;
        _fallbackTimer?.cancel();
        final controller = widget.app.controller;
        final isSimulation = controller.session?.isSimulation ?? false;
        if (controller.hasActiveRide && isSimulation) {
          // A Ride Lab simulation should never reappear as a "recovered ride"
          // asking to save synthetic tracks into the rider's real library.
          unawaited(controller.leaveRide());
        }
        setState(() {
          _restorationComplete = true;
          _showRestorationFallback = false;
          _showRecoveredRideChoice =
              !isSimulation &&
              controller.hasActiveRide &&
              controller.rideStarted &&
              !controller.rideEnded;
        });
      },
      onError: (Object error, StackTrace _) {
        if (!mounted || attempt != _attempt) return;
        _fallbackTimer?.cancel();
        setState(() {
          _restorationError = error;
          _showRestorationFallback = true;
        });
      },
    );
  }

  void _requestJoinGroup() {
    if (mounted) setState(() => _openJoinGroup = true);
  }

  void _consumeJoinGroupRequest() {
    if (mounted && _openJoinGroup) setState(() => _openJoinGroup = false);
  }

  void _rejoinRecoveredRide() {
    if (mounted) setState(() => _showRecoveredRideChoice = false);
  }

  /// Steps away from a recovered ride without ending it (#594).
  void _setRecoveredRideAside() {
    widget.app.controller.setRunningRideAside();
    if (mounted) setState(() => _showRecoveredRideChoice = false);
  }

  Future<void> _endRecoveredRide() async {
    final controller = widget.app.controller;
    if (controller.isLocalRideLeader) {
      await controller.endRide();
    } else {
      await controller.leaveRide();
    }
    if (mounted) setState(() => _showRecoveredRideChoice = false);
  }

  @override
  Widget build(BuildContext context) => widget.app._buildApp(
    restorationComplete: _restorationComplete,
    showRestorationFallback: _showRestorationFallback,
    restorationError: _restorationError,
    retryRestoration: _beginRestoration,
    openJoinGroup: _openJoinGroup,
    requestJoinGroup: _requestJoinGroup,
    consumeJoinGroupRequest: _consumeJoinGroupRequest,
    showRecoveredRideChoice: _showRecoveredRideChoice,
    rejoinRecoveredRide: _rejoinRecoveredRide,
    setRecoveredRideAside: _setRecoveredRideAside,
    endRecoveredRide: _endRecoveredRide,
  );
}

class _RecoveredRideChoiceScreen extends StatefulWidget {
  const _RecoveredRideChoiceScreen({
    required this.rideName,
    required this.rideCode,
    required this.onRejoin,
    required this.onSetAside,
    required this.onEnd,
  });

  final String? rideName;
  final String? rideCode;
  final VoidCallback onRejoin;

  /// Steps away without ending it (#594).
  final VoidCallback onSetAside;
  final Future<void> Function() onEnd;

  @override
  State<_RecoveredRideChoiceScreen> createState() =>
      _RecoveredRideChoiceScreenState();
}

class _RecoveredRideChoiceScreenState
    extends State<_RecoveredRideChoiceScreen> {
  bool _ending = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.rideName?.trim();
    return Scaffold(
      body: SafeArea(
        // Top-aligned, not centred (#594). A panel floating in the middle of an
        // otherwise empty screen reads as a modal that has gone wrong, and it
        // put the two actions where a thumb is least likely to be. Scrollable
        // with it, so the actions stay reachable at large text sizes.
        // A vertical scroll view already starts at the top, so no Align is
        // needed for #594's top-alignment — and one here gave the column a
        // bounded height it then overflowed once a third action was added.
        child: SingleChildScrollView(
          // `heightFactor: 1` so this shrink-wraps its child instead of taking
          // the viewport height. Without it the column below is handed a
          // bounded height and overflows once a third action is added — which
          // is what #594 does.
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.restore,
                      size: 54,
                      color: Color(0xFFFF7A1A),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Ride recovered',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${title?.isNotEmpty == true ? title : 'Ride ${widget.rideCode ?? ''}'} was still running when the app closed. '
                      'Rejoin it, or end it and keep the recorded ride in your Ride Library.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: TecColors.textMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      key: const Key('rejoin-recovered-ride'),
                      onPressed: _ending ? null : widget.onRejoin,
                      icon: const Icon(Icons.navigation_outlined),
                      label: const Text('Rejoin ride'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('end-recovered-ride'),
                      onPressed: _ending
                          ? null
                          : () async {
                              setState(() => _ending = true);
                              try {
                                await widget.onEnd();
                              } finally {
                                if (mounted) setState(() => _ending = false);
                              }
                            },
                      icon: _ending
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.stop_circle_outlined),
                      label: const Text('End and save ride'),
                    ),
                    const SizedBox(height: 10),
                    // Fully clearable (#594). Neither rejoining nor ending is
                    // what a rider always wants on launch, and this panel used
                    // to insist on one of them. Stepping away keeps the ride
                    // and its journal exactly as they are and puts the rider on
                    // the map; nothing is relayed while it is set aside,
                    // because the ride shell is not on screen to relay it.
                    // More → "Rejoin ride" is the way back.
                    TextButton(
                      key: const Key('set-recovered-ride-aside'),
                      onPressed: _ending ? null : widget.onSetAside,
                      child: const Text('Not now — take me to the map'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RideRestoreScreen extends StatelessWidget {
  const _RideRestoreScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flag_outlined, size: 42, color: Color(0xFFFF7A1A)),
            SizedBox(height: 18),
            Text(
              'Restoring your ride…',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 18),
            CircularProgressIndicator(),
          ],
        ),
      ),
    ),
  );
}
