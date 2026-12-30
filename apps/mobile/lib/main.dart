import 'controllers/app_update_gate_controller.dart';
import 'controllers/eta_calibration_controller.dart';
import 'services/eta_population_client.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'app/ride_relay_app.dart';
import 'controllers/distance_unit_controller.dart';
import 'controllers/global_ride_heatmap_controller.dart';
import 'controllers/completed_rides_controller.dart';
import 'controllers/map_style_mode_controller.dart';
import 'controllers/ride_code_preference_controller.dart';
import 'controllers/ride_diagnostics_controller.dart';
import 'controllers/ride_controller.dart';
import 'controllers/ride_invitation_link_controller.dart';
import 'controllers/demo_route_choice_controller.dart';
import 'controllers/mini_map_display_controller.dart';
import 'controllers/route_progress_display_controller.dart';
import 'controllers/speed_adaptive_zoom_controller.dart';
import 'controllers/rider_profile_controller.dart';
import 'controllers/road_rating_controller.dart';
import 'controllers/shared_route_controller.dart';
import 'controllers/speed_limit_display_controller.dart';
import 'controllers/spoken_guidance_controller.dart';
import 'controllers/test_control_controller.dart';
import 'data/json_file_recorded_route_store.dart';
import 'data/json_file_completed_ride_store.dart';
import 'data/shared_preferences_session_store.dart';
import 'data/sqlite_event_store.dart';
import 'services/app_locale_service.dart';
import 'services/nearby_bridge.dart';
import 'services/navigation_language.dart';
import 'services/global_ride_heatmap.dart';
import 'internet/internet_relay_client.dart';
import 'services/routing_service_endpoints.dart';
import 'services/test_control_registry.dart';
import 'services/test_control_session.dart';
import 'services/test_control_server.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // maplibre_gl's compiled default is false, contrary to its own dartdoc, and
  // only takes effect if set before the first MapLibreMap is created. Without
  // it Android platform views (the full map plus the landscape mini-map) can
  // render blank or drift out of sync with Flutter's compositor; iOS has no
  // equivalent composition mode and is unaffected either way.
  MapLibreMap.useHybridComposition = true;

  // Nothing here paints until every one of these has finished, so the launch
  // sequence is exactly as slow as their sum and hangs if any one of them hangs.
  // A tester's phone came back up after a crash and stopped at a spinner (#209),
  // and a serial chain of nine disk and preference reads is the shape of startup
  // that produces that. Only the genuine dependencies stay ordered.
  final (
    (
      riderProfile,
      distanceUnits,
      mapStyleMode,
      rideCodePreference,
      sharedRoutes,
      speedLimitDisplay,
      recordedRoutes,
      // Null unless this build has a discovery catalogue endpoint compiled in, so
      // the rating card never appears where an answer could not be delivered
      // (#159).
      roadRatings,
      completedRideStore,
    ),
    // Returns immediately without touching storage in a build that has no
    // test-control define, so it costs an ordinary build nothing. Nested
    // because Dart's parallel-wait extension stops at nine futures, and this
    // must not become a tenth serial await - see the #209 note above.
    testControl,
    spokenGuidance,
    rideInvitationLinks,
    routeProgressDisplay,
    miniMapDisplay,
    demoRouteChoice,
    speedAdaptiveZoom,
    // Where routing and geocoding live, as the relay last said (#917). Before
    // the first frame, so the first search already goes to the right service.
    _,
  ) = await (
    (
      RiderProfileController.load(),
      DistanceUnitController.load(
        locale: WidgetsBinding.instance.platformDispatcher.locale,
      ),
      MapStyleModeController.load(),
      RideCodePreferenceController.load(),
      SharedRouteController.load(),
      SpeedLimitDisplayController.load(),
      JsonFileRecordedRouteStore.openDefault(),
      RoadRatingController.openDefault(),
      JsonFileCompletedRideStore.openDefault(),
    ).wait,
    TestControlController.load(),
    SpokenGuidanceController.load(),
    RideInvitationLinkController.load(),
    RouteProgressDisplayController.load(),
    MiniMapDisplayController.load(),
    DemoRouteChoiceController.load(),
    SpeedAdaptiveZoomController.load(),
    RoutingServices.restore(),
  ).wait;

  final completedRides = await CompletedRidesController.load(
    completedRideStore,
  );
  final globalRideHeatmap = await GlobalRideHeatmapController.load(
    client: GlobalHeatmapClient(
      baseUri: InternetRelayConfiguration.fromEnvironment().baseUri,
    ),
  );
  // Loaded after the parallel batch rather than inside it, for the same reason
  // the #209 note gives for test control: the batch is already at its limit, and
  // this returns without touching storage in a build with no diagnostics define,
  // so it costs an ordinary build nothing.
  final rideDiagnostics = await RideDiagnosticsController.load();
  final controller = RideController(
    SqliteEventStore(),
    SharedPreferencesSessionStore(),
    const NearbyBridge(),
    installationId: riderProfile.installationId,
    completedRideStore: completedRides,
    recordedRouteStore: recordedRoutes,
  );

  // The registry is created unconditionally - it is one nullable field - but the
  // server only binds a port when the define is present and the in-app switch is
  // on. Kept here rather than inside the widget tree so the port's lifetime is
  // the process's, not a widget's.
  final testControlRegistry = TestControlRegistry();
  final testControlServer = TestControlServer(
    testControl,
    controller,
    testControlRegistry,
  );
  // Owns the port's lifetime, the screen wake lock while the surface is on, and
  // the idle clock across suspension. See TestControlSession for why the last two
  // are not optional for a multi-device run.
  TestControlSession(testControl, testControlServer).start();

  final eta = await EtaCalibrationController.load(
    rides: completedRides,
    client: EtaPopulationClient(
      baseUri: InternetRelayConfiguration.fromEnvironment().baseUri,
    ),
  );
  unawaited(eta.refresh());
  // Told early, so a build the ride service has retired says so before the first
  // join or sync fails. It only informs; see AppUpdateGateController. The same
  // compatibility answer also says where routing and geocoding live (#917):
  // RoutingServices adopts every one, so this launch check moves them too.
  final updateGate = AppUpdateGateController.fromEnvironment();
  unawaited(updateGate.check());
  await AppLocaleService.hydrateShared();
  NavigationLanguage.currentLocale = AppLocaleService.shared.resolve(
    WidgetsBinding.instance.platformDispatcher.locale,
  );
  runApp(
    EtaCalibrationScope(
      controller: eta,
      child: RideRelayApp(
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
        rideInvitationLinks: rideInvitationLinks,
        roadRatings: roadRatings,
        testControl: testControl,
        testControlRegistry: testControlRegistry,
        spokenGuidance: spokenGuidance,
        rideDiagnostics: rideDiagnostics,
        updateGate: updateGate,
        initializeController: controller.initialize,
      ),
    ),
  );
}
