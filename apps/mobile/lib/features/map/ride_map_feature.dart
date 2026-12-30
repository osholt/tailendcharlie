import '../../controllers/demo_route_choice_controller.dart';
import '../../controllers/eta_calibration_controller.dart';
import 'heatmap_ramp.dart';
import 'ride_heatmap_layer.dart';
import 'ride_vector_tile_layer.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart' as vmt;

import '../../controllers/speed_adaptive_zoom_controller.dart';
import '../../controllers/speed_limit_display_controller.dart';
import '../../controllers/shared_route_controller.dart';
import '../../controllers/personal_ride_heatmap_controller.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../data/json_file_completed_ride_store.dart';
import '../../data/json_file_recorded_route_store.dart';
import '../../data/json_file_route_store.dart';
import '../../data/personal_poi_store.dart';
import '../../data/passport_store.dart';
import '../../domain/ride_passport.dart';
import '../passports/passport_catalogue.dart';
import '../passports/passport_screen.dart';
import '../passports/passport_suggestion.dart';
import '../passports/visit_editor.dart';
import '../../domain/completed_ride.dart';
import '../../domain/completed_ride_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/riding_display_size.dart';
import '../../domain/geo_point.dart' as geo;
import '../../domain/hazard.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_plan.dart';
import '../../domain/quick_message.dart';
import '../../domain/recorded_route_store.dart';
import '../../domain/ride_role.dart';
import '../../domain/rider_location.dart' show LocationSample;
import '../../domain/rider_marker_outline.dart';
import '../../domain/route_alert.dart';
import '../../domain/route_authority.dart';
import '../../domain/route_store.dart';
import '../../internet/plan_directory.dart';
import '../../relay/live_presence.dart';
import '../../services/basemap_configuration.dart';
import '../../services/flutter_vector_style.dart';
import '../../services/basemap_status.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/circular_ride_planner.dart';
import '../../services/ride_plan_remaining.dart';
import '../../services/ride_plan_router.dart';
import '../../services/route_preferences_memory.dart';
import '../simulation/demo_route_picker.dart';
import '../../services/demo_route_loader.dart';
import '../../services/discovery_layer_preferences.dart';
import '../../services/discovery_suggestion_queue.dart';
import '../../services/enforcement_alert_detector.dart';
import 'ride_clock.dart';
import 'host_map_bar.dart';
import 'map_menu_sheet.dart';
import 'hud_notice.dart';
import 'ride_dock.dart';
import '../../app/tec_theme.dart';
import '../../services/enforcement_alert_presentation.dart';
import '../../services/fixed_speed_camera_catalogue.dart';
import '../../services/ride_completion_detector.dart';
import '../../services/gpx_import_source.dart';
import '../../services/global_ride_heatmap.dart';
import '../../services/group_pip_bridge.dart';
import '../../services/auto_ride_recorder_policy.dart';
import '../../services/completed_ride_filing.dart';
import '../../services/handlebar_controller.dart';
import '../../services/imported_track_matcher.dart';
import '../../services/leader_ride_status.dart';
import '../../services/tec_gap_trend.dart';
import '../../services/map_geojson.dart';
import '../../services/map_style_repository.dart';
import '../../services/maplibre_offline_manager.dart';
import '../../services/flutter_vector_offline_manager.dart';
import '../../services/map_camera_command.dart';
import '../../services/measurement_formatter.dart';
import '../../services/navigation_guidance.dart';
import '../../services/stopped_speed_reading.dart';
import '../../services/motorcycle_discovery.dart';
import '../../services/discovery_marker_selection.dart';
import '../../services/navigation_export.dart';
import '../../services/navigation_camera.dart';
import '../../services/navigation_speed_zoom.dart';
import '../../services/navigation_heading.dart';
import '../../services/offline_tile_cache.dart';
import '../../services/entitlements/tec_entitlements.dart';
import '../pro/tec_pro_sheet.dart';
import '../../services/rain_lock_controller.dart';
import '../../services/received_quick_message.dart';
import '../../services/rider_trail_recorder.dart';
import '../../services/bike_profile_store.dart';
import '../../services/road_routing.dart';
import '../../services/route_geometry_enricher.dart';
import '../../services/route_importer.dart';
import '../../services/fuel_preference.dart';
import '../../services/fuel_prices.dart';
import '../../services/charging.dart';
import '../../services/charging_data.dart';
import '../../services/fuel_station_catalogue.dart';
import '../../services/fuel_stop_finder.dart';
import '../../services/geo_calculations.dart';
import '../../services/route_marker_plan.dart';
import '../../services/route_elevation_curvature.dart';
import '../../services/route_journey_progress.dart';
import '../../services/route_progress.dart';
import '../../services/route_rejoin_planner.dart'
    show RouteRejoinPlanner, RouteRejoinThresholds, rejoinNavigationRoute;
import '../../services/route_travel_alignment.dart';
import '../../services/route_weather_service.dart'
    show RainRadarLayerService, RainRadarTileConfig;
import '../../services/solar_times.dart';
import '../../services/rider_travel_direction.dart';
import '../../services/route_reshape_planner.dart';
import '../../services/route_waypoint_editor.dart';
import '../../services/route_verification.dart';
import '../../services/verified_road_routing.dart';
import '../../services/speed_limit.dart';
import '../../services/stored_route_library.dart';
import '../../services/trail_direction_arrows.dart';
import 'place_search_sheet.dart';
import 'circular_ride_sheet.dart';
import 'discovery_layer_toggles.dart'
    show
        ArchiveLayerToggle,
        LayerLoadFailureNotice,
        RainRadarLayerPreference,
        RainRadarLayerToggle,
        chargerLayerColour,
        fuelStationLayerColour;
import 'discovery_layer_visibility.dart';
import 'fuel_stop_flow.dart';
import 'fuel_stop_sheet.dart';
import 'discovery_road_sheet.dart';
import 'hazard_map_symbol.dart';
import 'leader_broadcast_sheet.dart';
import 'map_camera_guard.dart';
import 'maneuver_list_screen.dart';
import 'maneuver_symbol.dart';
import 'map_place_sheet.dart';
import 'group_mini_map_framing.dart';
import 'motorcycle_icon.dart';
import 'navigation_export_sheet.dart';
import 'place_editor_sheet.dart';
import 'rain_lock_overlay.dart';
import 'ride_chrome_mode.dart';
import 'ride_map_palette.dart';
import 'route_review_screen.dart';
import 'route_progress_panel.dart';
import 'route_trail_style.dart';
import 'smooth_countdown.dart';
import 'stored_route_picker.dart';

MapLibreOfflineManager _offlineManagerFor(BasemapConfiguration configuration) =>
    defaultTargetPlatform == TargetPlatform.iOS
    ? FlutterVectorOfflineManager(configuration: configuration)
    : MapLibreOfflineManager(configuration: configuration);

@visibleForTesting
bool mapLibreSourceUpdatesShouldPause(AppLifecycleState state) =>
    switch (state) {
      AppLifecycleState.resumed => false,
      AppLifecycleState.inactive ||
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => true,
    };

/// Bounds the route work retained for spoken guidance while the map is hidden.
///
/// Location recording and relay presence live above the map and continue at
/// their normal cadence. A suspended map only needs occasional route progress
/// for a timely spoken instruction; rebuilding presentation on every GPS fix
/// wastes background CPU and can trip iOS's resource watchdog.
@visibleForTesting
class BackgroundNavigationRefreshGate {
  BackgroundNavigationRefreshGate({
    this.minimumInterval = const Duration(seconds: 2),
  });

  final Duration minimumInterval;
  DateTime? _lastAcceptedAt;

  bool accept(DateTime at) {
    final previous = _lastAcceptedAt;
    if (previous != null &&
        !at.isBefore(previous) &&
        at.difference(previous) < minimumInterval) {
      return false;
    }
    _lastAcceptedAt = at;
    return true;
  }

  void reset() => _lastAcceptedAt = null;
}

/// Whether the live ride surface may use MapLibre's native platform view.
///
/// Replacing a GeoJSON source can still crash inside MapLibre's iOS Metal
/// renderer (upstream flutter-maplibre-gl #509). A selected route makes that
/// path unusually hot because progress rewrites both the travelled and
/// remaining route sources on every accepted fix. The existing Flutter vector
/// renderer draws the same route, rider, guidance and safety overlays without
/// a native platform view, so iOS uses it for the live ride surface. Android
/// keeps MapLibre, including its platform-specific composition setup.
@visibleForTesting
bool rideMapUsesMapLibreRenderer({
  required bool mapLibreConfigured,
  required TargetPlatform platform,
}) => mapLibreConfigured && platform != TargetPlatform.iOS;

@visibleForTesting
GroupMiniMapRenderer groupMiniMapRenderer({
  required bool mapLibreEnabled,
  required TargetPlatform platform,
}) {
  if (!mapLibreEnabled) return GroupMiniMapRenderer.local;
  return switch (platform) {
    TargetPlatform.android ||
    TargetPlatform.iOS => GroupMiniMapRenderer.flutterVector,
    _ => GroupMiniMapRenderer.mapLibre,
  };
}

@visibleForTesting
enum GroupMiniMapRenderer {
  /// Route and riders on the deliberately simple offline overview.
  local,

  /// The native MapLibre mini-map retained for non-mobile platforms.
  mapLibre,

  /// A Flutter-rendered copy of the configured vector style on mobile.
  ///
  /// Android cannot reliably composite two MapLibre platform views on one
  /// screen (#29). On iOS, a stalled source update on the second native view
  /// leaves its serial refresh queue permanently busy (#737). Rendering the
  /// same vector source through Flutter keeps the
  /// mini-map inside the Flutter layer tree instead of mounting a second native
  /// surface.
  flutterVector,
}

enum _ImportedTrackChoice { cancel, followOriginal, generateNavigable }

/// The first basemap road-geometry layer, used to keep heat colouring under
/// the roads rather than washing out a dark navigation map.
@visibleForTesting
String? heatmapRoadLayerId(String styleJson) {
  try {
    final style = jsonDecode(styleJson);
    if (style is! Map) return null;
    final layers = style['layers'];
    if (layers is! List) return null;
    for (final layer in layers) {
      if (layer is! Map) continue;
      final id = layer['id'];
      final type = layer['type'];
      if (id is! String || (type != 'line' && type != 'fill')) continue;
      final normalized = id.toLowerCase();
      if (normalized.startsWith('road_') ||
          normalized.startsWith('tunnel_') ||
          normalized.startsWith('bridge_') ||
          normalized.contains('highway') ||
          normalized.contains('motorway') ||
          normalized.contains('transportation')) {
        return id;
      }
    }
  } on FormatException {
    // Style validation owns malformed documents; layer placement can safely
    // fall back to the top when an injected test/embedder style is incomplete.
  }
  return null;
}

/// Whether to offer to turn an import into a navigable route.
///
/// This required **every** drawable path to be a track, so a file carrying a
/// `<trk>` alongside a `<rte>` was silently offered nothing at all — no dialog,
/// no explanation, just a raw line. That is the quiet half of #575, and #574
/// only fixed it for the one export whose duplicate `<rte>` is now dropped; a
/// file with a genuinely different route beside its track still hit it.
///
/// The matcher matches track paths and leaves the rest alone, so the honest
/// question is whether there is a track to match, not whether the file contains
/// nothing else.
///
/// Top-level so the decision can be asserted without standing up the map — the
/// widget-test route into this screen cannot reach the import dialog.
@visibleForTesting
bool canGenerateNavigableRoute(ImportedRoute route) =>
    route.maneuvers.isEmpty &&
    route.paths.any(
      (path) => path.kind == RoutePathKind.track && path.points.length >= 2,
    );

/// Global views suppress the layer; regional/local views use marker density.
@visibleForTesting
const motorcycleDiscoveryMinimumZoom = discoveryMinimumZoom;

@visibleForTesting
bool motorcycleDiscoveryVisibleAtZoom(double zoom) =>
    zoom >= motorcycleDiscoveryMinimumZoom;

/// Top-band chrome a host screen hands to the map instead of drawing itself.
///
/// The free-roam home screen used to paint its own search field and its own
/// action row *on top of* this map's `AppBar`, in the same corner of the same
/// safe area, from a different widget tree. Both were rendered and only the
/// later one could be tapped, so the discovery-layer menu sat under the
/// settings button and was reachable by an uncovered sliver or not at all
/// (#572), and the icons read as overlapping junk (#573).
///
/// Supplying them here gives the top band exactly one owner. Nothing about the
/// host's arrangement is inferred: it says what it wants shown, and the map
/// composes it with its own actions in one row.
/// Which unified menu card a host-supplied action belongs to.
enum HostMapMenuGroup { route, plan, app }

/// A direct action supplied by the map's owning screen. Keeping these in the
/// same menu removes the former More actions → second menu navigation.
class HostMapMenuAction {
  const HostMapMenuAction({
    required this.id,
    required this.label,
    required this.icon,
    required this.onSelected,
    this.group = HostMapMenuGroup.app,
  });
  final String id;
  final String label;
  final IconData icon;
  final VoidCallback? onSelected;
  final HostMapMenuGroup group;
}

class HostMapChrome {
  const HostMapChrome({
    required this.title,
    this.actions = const [],
    this.bottomInset = 0,
    this.onMore,
    this.onOpenRideLibrary,
    this.menuActions = const [],
  });

  /// Height the host's own chrome occupies at the bottom of this map.
  ///
  /// Home leaves this at zero. Other hosts can reserve space here so the map
  /// keeps its compass and controls clear of their bottom chrome.
  final double bottomInset;

  /// The search field that leads the bar. A host that supplies this is also
  /// supplying the rider's way to a destination, so the map's menu does not
  /// offer a second one.
  final Widget title;

  /// Tiles between the search field and Menu, in the order given.
  final List<Widget> actions;

  /// Opens host-owned secondary actions from the map's menu.
  final VoidCallback? onMore;

  /// Opens the Ride Library from the map's menu.
  final VoidCallback? onOpenRideLibrary;
  final List<HostMapMenuAction> menuActions;
}

/// Above this many waypoints on one route, they are the shape of the line
/// rather than a list of places somebody chose.
@visibleForTesting
const denseWaypointThreshold = 60;

/// How a route's waypoints are drawn, given how many of them there are.
///
/// A handful of chosen stops are places, and a place deserves a badge big
/// enough to read and to hit. Several hundred are geometry, and at badge size
/// they cover the very road they describe — which is how a 296 km import
/// became an unreadable carpet of yellow when zoomed out (#574).
///
/// This is the general case, and it holds for a file from any tool. The
/// specific fault behind that import — Garmin leg geometry read as waypoints —
/// is fixed in `GpxParser`; a file that genuinely carries hundreds of chosen
/// stops still has to stay legible, and this is what keeps it so.
@visibleForTesting
({double radius, double opacity}) waypointCircleStyle(int count) =>
    count > denseWaypointThreshold
    ? (radius: 3.5, opacity: 0.7)
    : (radius: 7, opacity: 1);

/// Hard ceiling on waypoints handed to either renderer in one frame.
///
/// Not a judgement about legibility — [waypointCircleStyle] makes that one —
/// but a bound on how much geometry a single frame pushes. It was already here
/// as a bare `.take(500)` in two places; naming it keeps the two renderers
/// agreeing about what they dropped.
const _renderedWaypointLimit = 500;

@visibleForTesting
Color groupMiniMapBackgroundColor(Brightness brightness) =>
    brightness == Brightness.dark
    ? const Color(0xFF151E28)
    : const Color(0xFFE9EEF3);

/// The portrait bottom-anchored chrome band, as one measurable subtree.
///
/// #105's camera bias consumes the height of this band as a fraction of the map
/// viewport, so the band is the thing a test has to measure. Exposed here so
/// that fraction is asserted against the real layout instead of a sum of assumed
/// overlay heights.
@visibleForTesting
const Key portraitBottomChromeKey = Key('map-portrait-bottom-chrome');

/// The largest system text scale the riding chrome follows.
///
/// The Riding display size (Small, Medium, Large) is the rider's control for a
/// bigger turn arrow, distance and ETA, and it multiplies the system text scale
/// rather than replacing it. Left uncapped, Large at a 2.0 system scale made the
/// whole band taller than the phone (#848) - there is no framing that keeps the
/// rider's marker visible under a band of that size. So the chrome honours
/// the system setting up to this value, which covers iOS Dynamic Type through
/// its non-accessibility range and Android's Large and Largest sizes, and holds
/// there; a rider who wants more asks the app for it by size.
@visibleForTesting
const double rideChromeMaximumTextScale = 1.3;

/// The largest text the riding chrome is ever drawn at, as a multiple of the
/// Small size: the Large riding display size on a phone with default text.
const double _rideChromeMaximumEffectiveScale = 1.65;

/// How far the system text size is followed at [size] (#848).
///
/// The size the rider chose is already the in-app answer to "make it bigger", so
/// the system setting is followed only as far as it leaves the combined scale at
/// or under [_rideChromeMaximumEffectiveScale] - and never past
/// [rideChromeMaximumTextScale]. Small and Medium keep 1.3; Large, which is the
/// biggest the chrome gets, holds the system scale at 1.0 rather than stacking a
/// second enlargement on the first.
@visibleForTesting
double rideChromeTextScaleCeiling(RidingDisplaySize size) => math.max(
  1.0,
  math.min(
    rideChromeMaximumTextScale,
    _rideChromeMaximumEffectiveScale / size.scale,
  ),
);

/// The fill of every panel over the map.
///
/// Opaque. A map showing through a panel is detail a rider has to look past.
@visibleForTesting
const Color rideMapPrimaryPanelFill = TecColors.surface1;

@visibleForTesting
Color groupMiniMapGridColor(Brightness brightness) =>
    brightness == Brightness.dark
    ? const Color(0xFF263443)
    : const Color(0xFFB8C4D0);

/// Self-contained production entry point for the map/GPX feature.
///
/// Route geometry is local and always renders without a network. Basemap tiles
/// are only enabled when [BasemapConfiguration] contains a provider URL and
/// attribution. Offline tile downloads additionally require explicit provider
/// cache permission.
class RideMapFeature extends StatefulWidget {
  const RideMapFeature({
    super.key,
    this.currentPosition,
    this.navigationPosition,
    this.overlayMarkers,
    this.riderTrails,
    this.rejoinNavigationRoute,
    this.leaderStatus,
    this.tecGapTrend,
    this.groupRiderCount,
    this.onOpenRoster,
    this.junctionMarkerOverlay,
    this.enforcementAlert,
    this.rideCompletionSuggestion,
    this.onEndRideForEveryone,
    this.onDismissRideCompletion,
    this.quickMessageAlerts,
    this.onAcknowledgeQuickMessage,
    this.dismissedQuickMessageInterruptIds = const {},
    this.dismissedQuickMessageReceiptIds = const {},
    this.onDismissQuickMessageInterrupt,
    this.onDismissQuickMessageReceipt,
    this.dismissedEnforcementAlertId,
    this.onDismissEnforcementAlert,
    this.initialRouteStartConnector,
    this.onRouteStartConnectorChanged,
    this.onReportHazard,
    this.onLeaderBroadcast,
    this.emergencyContacts = const [],
    this.onEmergencyAlert,
    this.onEmergencyIssue,
    this.onEmergencyContactUsed,
    this.ridePaused = false,
    this.rideHasNoLeader = false,
    this.rideStarted = false,
    this.suppressEmptyRoutePrompt = false,
    this.markerFeaturesEnabled = true,
    this.onLeaveRide,
    this.onOpenRideMenu,
    this.onRouteChanged,
    this.onRouteCommitted,
    this.onNavigationGuidanceChanged,
    this.onNavigationViewportChanged,
    this.onMapStyleResolved,
    this.changeRouteRequestToken,
    this.onChangeRouteRequestHandled,
    this.circularRideRequestToken,
    this.onCircularRideRequestHandled,
    this.editRouteRequestToken,
    this.onEditRouteRequestHandled,
    this.fuelStopRequestToken,
    this.onFuelStopRequestHandled,
    this.pendingSharedGpxFile,
    this.pendingInAppRoute,
    this.acquireCurrentPosition,
    this.navigationExportCoordinator,
    this.routeStore,
    this.routeAuthority = RouteAuthority.leader,
    this.navigating,
    this.hostChrome,
    this.demoRouteChoice,
    this.offlineTileCache,
    this.mapLibreOfflineManager,
    this.mapStyleString,
    this.completedRideStore,
    this.personalRideHeatmap,
    this.globalRideHeatmap,
    this.distanceUnit = DistanceUnit.kilometres,
    this.ridingDisplaySize = RidingDisplaySize.small,
    this.speedLimitDisplay,
    this.speedAdaptiveZoom,
    this.showRouteProgress = true,
    this.showGroupMiniMap = true,
    this.groupMiniMapPinned = false,
    this.rideMenuDecorator,
    this.rainLockController,
    this.handlebarPreferences,
    this.onToggleMute,
    this.cockpitBridge,
    this.rainRadarService,
    this.clock,
    this.onRideMenuShown,
    this.basemapConfiguration = const BasemapConfiguration(),
    this.localMotorcycleStyle = motorcycleIconStyleDefault,
    this.localRiderSymbol = riderSymbolDefault,
    this.localDisplayName = 'You',
    this.localBadgeColor = const Color(0xFF2F80ED),
    this.localMarkerOutline = RiderMarkerOutline.circle,
  });

  factory RideMapFeature.fromEnvironment({
    Key? key,
    ValueListenable<GeoPoint?>? currentPosition,
    ValueListenable<MapNavigationPosition?>? navigationPosition,
    ValueListenable<List<MapOverlayMarker>>? overlayMarkers,
    ValueListenable<List<MapOverlayTrace>>? riderTrails,
    ValueListenable<ImportedRoute?>? rejoinNavigationRoute,
    ValueListenable<LeaderRideStatus?>? leaderStatus,
    ValueListenable<TecGapTrend>? tecGapTrend,
    int? groupRiderCount,
    VoidCallback? onOpenRoster,
    ValueListenable<MapJunctionMarkerOverlay?>? junctionMarkerOverlay,
    ValueListenable<EnforcementAlert?>? enforcementAlert,
    ValueListenable<RideCompletionAssessment?>? rideCompletionSuggestion,
    VoidCallback? onEndRideForEveryone,
    VoidCallback? onDismissRideCompletion,
    ValueListenable<List<RideQuickMessageAlert>>? quickMessageAlerts,
    Future<void> Function(ReceivedQuickMessage message)?
    onAcknowledgeQuickMessage,
    Set<String> dismissedQuickMessageInterruptIds = const {},
    Set<String> dismissedQuickMessageReceiptIds = const {},
    ValueChanged<String>? onDismissQuickMessageInterrupt,
    ValueChanged<String>? onDismissQuickMessageReceipt,
    String? dismissedEnforcementAlertId,
    ValueChanged<String>? onDismissEnforcementAlert,
    ImportedRoute? initialRouteStartConnector,
    ValueChanged<ImportedRoute?>? onRouteStartConnectorChanged,
    Future<void> Function(HazardType type)? onReportHazard,
    Future<void> Function(QuickMessage message)? onLeaderBroadcast,
    List<MapEmergencyContact> emergencyContacts = const [],
    Future<void> Function()? onEmergencyAlert,
    Future<void> Function(QuickMessage message)? onEmergencyIssue,
    void Function(MapEmergencyContact contact)? onEmergencyContactUsed,
    bool ridePaused = false,
    bool rideHasNoLeader = false,
    bool rideStarted = false,
    bool suppressEmptyRoutePrompt = false,
    bool markerFeaturesEnabled = true,
    Future<void> Function()? onLeaveRide,
    Future<void> Function()? onOpenRideMenu,
    ValueChanged<ImportedRoute?>? onRouteChanged,
    ValueChanged<ImportedRoute?>? onRouteCommitted,
    ValueChanged<NavigationGuidance?>? onNavigationGuidanceChanged,
    ValueChanged<NavigationCameraViewport>? onNavigationViewportChanged,
    ValueChanged<String>? onMapStyleResolved,
    Object? changeRouteRequestToken,
    VoidCallback? onChangeRouteRequestHandled,
    Object? circularRideRequestToken,
    VoidCallback? onCircularRideRequestHandled,
    Object? editRouteRequestToken,
    VoidCallback? onEditRouteRequestHandled,
    Object? fuelStopRequestToken,
    VoidCallback? onFuelStopRequestHandled,
    PickedGpxFile? pendingSharedGpxFile,
    PendingInAppRoute? pendingInAppRoute,
    Future<GeoPoint?> Function()? acquireCurrentPosition,
    RouteStore? routeStore,
    CompletedRideStore? completedRideStore,
    PersonalRideHeatmapController? personalRideHeatmap,
    GlobalRideHeatmapController? globalRideHeatmap,
    RouteAuthority routeAuthority = RouteAuthority.leader,
    bool? navigating,
    HostMapChrome? hostChrome,
    DemoRouteChoiceController? demoRouteChoice,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    RidingDisplaySize ridingDisplaySize = RidingDisplaySize.small,
    SpeedLimitDisplayController? speedLimitDisplay,
    SpeedAdaptiveZoomController? speedAdaptiveZoom,
    bool showRouteProgress = true,
    bool showGroupMiniMap = true,
    bool groupMiniMapPinned = false,
    Widget Function(Widget child)? rideMenuDecorator,
    RainLockController? rainLockController,
    HandlebarControllerPreferences? handlebarPreferences,
    VoidCallback? onToggleMute,
    RideMapCockpitBridge? cockpitBridge,
    ValueChanged<bool>? onRideMenuShown,
    bool darkMapStyle = false,
    bool restrainedLightMapStyle = true,
    MotorcycleIconStyle localMotorcycleStyle = motorcycleIconStyleDefault,
    RiderSymbol localRiderSymbol = riderSymbolDefault,
    String localDisplayName = 'You',
    Color localBadgeColor = const Color(0xFF2F80ED),
    RiderMarkerOutline localMarkerOutline = RiderMarkerOutline.circle,
  }) => RideMapFeature(
    key: key,
    currentPosition: currentPosition,
    navigationPosition: navigationPosition,
    overlayMarkers: overlayMarkers,
    riderTrails: riderTrails,
    rejoinNavigationRoute: rejoinNavigationRoute,
    leaderStatus: leaderStatus,
    tecGapTrend: tecGapTrend,
    groupRiderCount: groupRiderCount,
    onOpenRoster: onOpenRoster,
    junctionMarkerOverlay: junctionMarkerOverlay,
    enforcementAlert: enforcementAlert,
    rideCompletionSuggestion: rideCompletionSuggestion,
    onEndRideForEveryone: onEndRideForEveryone,
    onDismissRideCompletion: onDismissRideCompletion,
    quickMessageAlerts: quickMessageAlerts,
    onAcknowledgeQuickMessage: onAcknowledgeQuickMessage,
    dismissedQuickMessageInterruptIds: dismissedQuickMessageInterruptIds,
    dismissedQuickMessageReceiptIds: dismissedQuickMessageReceiptIds,
    dismissedEnforcementAlertId: dismissedEnforcementAlertId,
    onDismissEnforcementAlert: onDismissEnforcementAlert,
    initialRouteStartConnector: initialRouteStartConnector,
    onRouteStartConnectorChanged: onRouteStartConnectorChanged,
    onDismissQuickMessageInterrupt: onDismissQuickMessageInterrupt,
    onDismissQuickMessageReceipt: onDismissQuickMessageReceipt,
    onReportHazard: onReportHazard,
    onLeaderBroadcast: onLeaderBroadcast,
    emergencyContacts: emergencyContacts,
    onEmergencyAlert: onEmergencyAlert,
    onEmergencyIssue: onEmergencyIssue,
    onEmergencyContactUsed: onEmergencyContactUsed,
    ridePaused: ridePaused,
    rideHasNoLeader: rideHasNoLeader,
    rideStarted: rideStarted,
    suppressEmptyRoutePrompt: suppressEmptyRoutePrompt,
    markerFeaturesEnabled: markerFeaturesEnabled,
    onLeaveRide: onLeaveRide,
    onOpenRideMenu: onOpenRideMenu,
    onRouteChanged: onRouteChanged,
    onRouteCommitted: onRouteCommitted,
    onNavigationGuidanceChanged: onNavigationGuidanceChanged,
    onNavigationViewportChanged: onNavigationViewportChanged,
    onMapStyleResolved: onMapStyleResolved,
    changeRouteRequestToken: changeRouteRequestToken,
    onChangeRouteRequestHandled: onChangeRouteRequestHandled,
    circularRideRequestToken: circularRideRequestToken,
    onCircularRideRequestHandled: onCircularRideRequestHandled,
    editRouteRequestToken: editRouteRequestToken,
    onEditRouteRequestHandled: onEditRouteRequestHandled,
    fuelStopRequestToken: fuelStopRequestToken,
    onFuelStopRequestHandled: onFuelStopRequestHandled,
    pendingSharedGpxFile: pendingSharedGpxFile,
    pendingInAppRoute: pendingInAppRoute,
    acquireCurrentPosition: acquireCurrentPosition,
    routeStore: routeStore,
    completedRideStore: completedRideStore,
    personalRideHeatmap: personalRideHeatmap,
    globalRideHeatmap: globalRideHeatmap,
    routeAuthority: routeAuthority,
    navigating: navigating,
    hostChrome: hostChrome,
    demoRouteChoice: demoRouteChoice,
    distanceUnit: distanceUnit,
    ridingDisplaySize: ridingDisplaySize,
    speedLimitDisplay: speedLimitDisplay,
    speedAdaptiveZoom: speedAdaptiveZoom,
    showRouteProgress: showRouteProgress,
    showGroupMiniMap: showGroupMiniMap,
    groupMiniMapPinned: groupMiniMapPinned,
    rideMenuDecorator: rideMenuDecorator,
    rainLockController: rainLockController,
    handlebarPreferences: handlebarPreferences,
    onToggleMute: onToggleMute,
    cockpitBridge: cockpitBridge,
    onRideMenuShown: onRideMenuShown,
    basemapConfiguration: BasemapConfiguration.fromEnvironment().forBrightness(
      dark: darkMapStyle,
      restrainedLightStyle: restrainedLightMapStyle,
    ),
    localMotorcycleStyle: localMotorcycleStyle,
    localRiderSymbol: localRiderSymbol,
    localDisplayName: localDisplayName,
    localBadgeColor: localBadgeColor,
    localMarkerOutline: localMarkerOutline,
  );

  final ValueListenable<GeoPoint?>? currentPosition;
  final ValueListenable<MapNavigationPosition?>? navigationPosition;
  final ValueListenable<List<MapOverlayMarker>>? overlayMarkers;
  final ValueListenable<List<MapOverlayTrace>>? riderTrails;
  final ValueListenable<ImportedRoute?>? rejoinNavigationRoute;
  final ValueListenable<LeaderRideStatus?>? leaderStatus;

  /// Which way the gap to the TEC is going (#181). Null where no trend is
  /// tracked, in which case the gap card shows the distance alone.
  final ValueListenable<TecGapTrend>? tecGapTrend;
  final int? groupRiderCount;
  final VoidCallback? onOpenRoster;
  final ValueListenable<MapJunctionMarkerOverlay?>? junctionMarkerOverlay;
  final ValueListenable<EnforcementAlert?>? enforcementAlert;

  /// The arrival the group has reached, offered rather than imposed (#380).
  ///
  /// Null whenever there is nothing to suggest, which includes a suggestion the
  /// rider has already waved away.
  final ValueListenable<RideCompletionAssessment?>? rideCompletionSuggestion;

  /// Ending for everyone is irreversible for the group, so this raises the
  /// confirmation carrying `endRideConsequence` rather than ending outright.
  final VoidCallback? onEndRideForEveryone;

  final VoidCallback? onDismissRideCompletion;

  /// Quick messages other riders have raised, most urgent first, together with
  /// where each sender is (#151). Null when the embedder has no ride behind it.
  final ValueListenable<List<RideQuickMessageAlert>>? quickMessageAlerts;

  /// Records that this rider has seen a quick message, so its sender is told.
  final Future<void> Function(ReceivedQuickMessage message)?
  onAcknowledgeQuickMessage;
  final Set<String> dismissedQuickMessageInterruptIds;
  final Set<String> dismissedQuickMessageReceiptIds;
  final ValueChanged<String>? onDismissQuickMessageInterrupt;
  final ValueChanged<String>? onDismissQuickMessageReceipt;

  /// Held by the ride shell, not by this widget, because the shell outlives a
  /// tab change and this widget does not (#282).
  ///
  /// The active-ride tabs are a `switch` on the selected index rather than an
  /// IndexedStack - deliberately, so a MapLibre view is not left composing
  /// behind another tab - so moving to Ride details and back **disposes and
  /// rebuilds this widget**. Anything a rider has decided that lives in local
  /// `State` is therefore silently undone by a tab change, which is what a
  /// tester hit: cleared alerts returning, and an accepted route-start leg
  /// having to be accepted again.
  final String? dismissedEnforcementAlertId;
  final ValueChanged<String>? onDismissEnforcementAlert;

  /// The routed "navigate to start" leg the rider has already accepted (#262),
  /// seeded from the shell so accepting it survives a tab change.
  final ImportedRoute? initialRouteStartConnector;
  final ValueChanged<ImportedRoute?>? onRouteStartConnectorChanged;
  final Future<void> Function(HazardType type)? onReportHazard;

  /// Sends one of the leader's broadcasts to the group (#854). Non-null only on the
  /// leader's phone, for a running group ride; the map offers the control exactly
  /// when this is there, and the shell decides that with
  /// `leaderBroadcastsAvailable`.
  final Future<void> Function(QuickMessage message)? onLeaderBroadcast;
  final List<MapEmergencyContact> emergencyContacts;
  final Future<void> Function()? onEmergencyAlert;
  final Future<void> Function(QuickMessage message)? onEmergencyIssue;

  /// Called when the rider dials or texts a shared number (#188).
  final void Function(MapEmergencyContact contact)? onEmergencyContactUsed;
  final bool ridePaused;
  final bool rideHasNoLeader;
  final bool rideStarted;
  final bool suppressEmptyRoutePrompt;
  final bool markerFeaturesEnabled;
  final Future<void> Function()? onLeaveRide;
  final Future<void> Function()? onOpenRideMenu;
  final ValueChanged<ImportedRoute?>? onRouteChanged;
  final ValueChanged<ImportedRoute?>? onRouteCommitted;
  final ValueChanged<NavigationGuidance?>? onNavigationGuidanceChanged;
  final ValueChanged<NavigationCameraViewport>? onNavigationViewportChanged;
  final ValueChanged<String>? onMapStyleResolved;
  final Object? changeRouteRequestToken;
  final VoidCallback? onChangeRouteRequestHandled;
  final Object? circularRideRequestToken;
  final VoidCallback? onCircularRideRequestHandled;

  /// Asks the map to reopen its route on the plan surface (#847). Consumed
  /// once per token, like the route-change and circular-ride requests.
  final Object? editRouteRequestToken;
  final VoidCallback? onEditRouteRequestHandled;

  /// Bumped by the host to find a fuel stop or charger (#951).
  final Object? fuelStopRequestToken;
  final VoidCallback? onFuelStopRequestHandled;
  final PickedGpxFile? pendingSharedGpxFile;
  final PendingInAppRoute? pendingInAppRoute;
  final Future<GeoPoint?> Function()? acquireCurrentPosition;
  final NavigationExportCoordinator? navigationExportCoordinator;
  final RouteStore? routeStore;

  /// Whose route this surface is showing. See [RouteAuthority] — free roam is
  /// [RouteAuthority.personal] and has no leader to defer to (#576).
  final RouteAuthority routeAuthority;

  /// Whether this surface may build or replace the route it shows.
  bool get canEditRoute => routeAuthority.canEditRoute;

  /// Whether the rider is following a route right now. See the field of the
  /// same name on [RideMapScreen] — null means "whatever the ride is doing".
  final bool? navigating;

  /// Top-band chrome the host draws through this map rather than over it.
  /// See [HostMapChrome] — null means the map owns its own title and actions.
  final HostMapChrome? hostChrome;

  /// Which bundled demo route "Load demo route" offers (#934).
  final DemoRouteChoiceController? demoRouteChoice;
  final OfflineTileCache? offlineTileCache;
  final MapLibreOfflineManager? mapLibreOfflineManager;
  final String? mapStyleString;
  final CompletedRideStore? completedRideStore;
  final PersonalRideHeatmapController? personalRideHeatmap;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final DistanceUnit distanceUnit;
  final RidingDisplaySize ridingDisplaySize;
  final SpeedLimitDisplayController? speedLimitDisplay;

  /// Whether the follow camera zooms with speed (#936). Null is on.
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final bool showRouteProgress;

  /// Whether the group overview may be drawn at all (#850).
  ///
  /// The shell resolves this from the rider's own choice and, failing that, their
  /// role. Even when true the overview still needs a group to show - a solo ride
  /// has nobody to draw - so this is permission, not a demand.
  final bool showGroupMiniMap;

  /// Whether the overview is on because the rider said so, rather than because
  /// their role does. Only their own choice keeps it up on the move (#850).
  final bool groupMiniMapPinned;

  /// Dresses the dock's menu tile, for the sharing dot (#859).
  final Widget Function(Widget child)? rideMenuDecorator;

  /// Whether wet-glove touches are being ignored. Owned by the host where it has
  /// to outlive a tab change; without one the map keeps its own.
  final RainLockController? rainLockController;

  /// What a handlebar controller's buttons do. Without one, the standard layout.
  final HandlebarControllerPreferences? handlebarPreferences;

  /// Silences or restores spoken guidance, for the handlebar's mute button.
  final VoidCallback? onToggleMute;

  /// Lets a projected screen offer Skip stop and Rejoin, and press them.
  final RideMapCockpitBridge? cockpitBridge;

  /// Supplied by tests. Asked for nothing until the rain radar is turned on.
  final RainRadarLayerService? rainRadarService;

  /// Supplied by tests, for what depends on the time of day.
  final DateTime Function()? clock;

  /// Told whether this map is currently drawing the way to the ride menu.
  ///
  /// The host keeps its own way there for as long as the answer is no: a map
  /// that is still loading, or failed to, cannot be what a rider depends on to
  /// leave it (#404).
  final ValueChanged<bool>? onRideMenuShown;
  final BasemapConfiguration basemapConfiguration;
  final MotorcycleIconStyle localMotorcycleStyle;
  final RiderSymbol localRiderSymbol;
  final String localDisplayName;
  final Color localBadgeColor;

  /// The shape of the local rider's own marker: a star while they are the
  /// leader or the Tail End Charlie, a circle otherwise (#845).
  final RiderMarkerOutline localMarkerOutline;

  @override
  State<RideMapFeature> createState() => _RideMapFeatureState();
}

class _RideMapFeatureState extends State<RideMapFeature> {
  late Future<_MapDependencies> _dependencies;

  @override
  void initState() {
    super.initState();
    _dependencies = _openDependencies();
  }

  @override
  void didUpdateWidget(RideMapFeature oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.basemapConfiguration.styleUrl !=
            widget.basemapConfiguration.styleUrl ||
        oldWidget.basemapConfiguration.restrainedLightStyle !=
            widget.basemapConfiguration.restrainedLightStyle ||
        !identical(oldWidget.routeStore, widget.routeStore) ||
        !identical(oldWidget.offlineTileCache, widget.offlineTileCache) ||
        oldWidget.mapStyleString != widget.mapStyleString ||
        !identical(
          oldWidget.mapLibreOfflineManager,
          widget.mapLibreOfflineManager,
        )) {
      setState(() {
        _dependencies = _openDependencies();
      });
    }
  }

  Future<_MapDependencies> _openDependencies() async {
    // Supplying all three map dependencies keeps integration tests and
    // embedders independent of platform storage while production continues to
    // use the default persistent stores below.
    final suppliedStore = widget.routeStore;
    final suppliedCache = widget.offlineTileCache;
    final suppliedStyle = widget.mapStyleString;
    if (suppliedStore != null &&
        suppliedCache != null &&
        suppliedStyle != null) {
      widget.onMapStyleResolved?.call(suppliedStyle);
      return _MapDependencies(
        store: suppliedStore,
        cache: suppliedCache,
        mapLibreOfflineManager:
            widget.mapLibreOfflineManager ??
            _offlineManagerFor(widget.basemapConfiguration),
        mapStyleString: suppliedStyle,
        // An embedder handing over a style vouches for it; there is no fetch
        // here whose outcome could be reported.
        mapStyleOutcome: MapStyleOutcome.live,
      );
    }
    final styleRepository = await MapStyleRepository.openDefault(
      widget.basemapConfiguration,
    );
    try {
      final resolution = suppliedStyle == null
          ? await styleRepository.resolve()
          : MapStyleResolution(suppliedStyle, MapStyleOutcome.live);
      widget.onMapStyleResolved?.call(resolution.style);
      return _MapDependencies(
        store: suppliedStore ?? await JsonFileRouteStore.openDefault(),
        cache:
            suppliedCache ??
            await OfflineTileCache.openDefault(widget.basemapConfiguration),
        mapLibreOfflineManager:
            widget.mapLibreOfflineManager ??
            _offlineManagerFor(widget.basemapConfiguration),
        mapStyleString: resolution.style,
        mapStyleOutcome: resolution.outcome,
      );
    } finally {
      styleRepository.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_MapDependencies>(
    future: _dependencies,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Route map')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not open route storage: ${snapshot.error}'),
            ),
          ),
        );
      }
      final dependencies = snapshot.data;
      if (dependencies == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return RideMapScreen(
        key: ObjectKey(dependencies),
        routeStore: dependencies.store,
        routeImporter: RouteImporter(source: const SystemGpxImportSource()),
        offlineTileCache: dependencies.cache,
        mapLibreOfflineManager: dependencies.mapLibreOfflineManager,
        prepareOfflineMaps: true,
        mapStyleString: dependencies.mapStyleString,
        mapStyleOutcome: dependencies.mapStyleOutcome,
        completedRideStore: widget.completedRideStore,
        personalRideHeatmap: widget.personalRideHeatmap,
        globalRideHeatmap: widget.globalRideHeatmap,
        disposeOfflineTileCache: widget.offlineTileCache == null,
        currentPosition: widget.currentPosition,
        navigationPosition: widget.navigationPosition,
        overlayMarkers: widget.overlayMarkers,
        riderTrails: widget.riderTrails,
        rejoinNavigationRoute: widget.rejoinNavigationRoute,
        leaderStatus: widget.leaderStatus,
        tecGapTrend: widget.tecGapTrend,
        groupRiderCount: widget.groupRiderCount,
        onOpenRoster: widget.onOpenRoster,
        junctionMarkerOverlay: widget.junctionMarkerOverlay,
        enforcementAlert: widget.enforcementAlert,
        rideCompletionSuggestion: widget.rideCompletionSuggestion,
        onEndRideForEveryone: widget.onEndRideForEveryone,
        onDismissRideCompletion: widget.onDismissRideCompletion,
        quickMessageAlerts: widget.quickMessageAlerts,
        onAcknowledgeQuickMessage: widget.onAcknowledgeQuickMessage,
        dismissedQuickMessageInterruptIds:
            widget.dismissedQuickMessageInterruptIds,
        dismissedQuickMessageReceiptIds: widget.dismissedQuickMessageReceiptIds,
        dismissedEnforcementAlertId: widget.dismissedEnforcementAlertId,
        onDismissEnforcementAlert: widget.onDismissEnforcementAlert,
        initialRouteStartConnector: widget.initialRouteStartConnector,
        onRouteStartConnectorChanged: widget.onRouteStartConnectorChanged,
        onDismissQuickMessageInterrupt: widget.onDismissQuickMessageInterrupt,
        onDismissQuickMessageReceipt: widget.onDismissQuickMessageReceipt,
        onReportHazard: widget.onReportHazard,
        onLeaderBroadcast: widget.onLeaderBroadcast,
        emergencyContacts: widget.emergencyContacts,
        onEmergencyAlert: widget.onEmergencyAlert,
        onEmergencyIssue: widget.onEmergencyIssue,
        onEmergencyContactUsed: widget.onEmergencyContactUsed,
        ridePaused: widget.ridePaused,
        rideHasNoLeader: widget.rideHasNoLeader,
        rideStarted: widget.rideStarted,
        markerFeaturesEnabled: widget.markerFeaturesEnabled,
        onLeaveRide: widget.onLeaveRide,
        suppressEmptyRoutePrompt: widget.suppressEmptyRoutePrompt,
        onOpenRideMenu: widget.onOpenRideMenu,
        routeAuthority: widget.routeAuthority,
        navigating: widget.navigating,
        hostChrome: widget.hostChrome,
        demoRouteChoice: widget.demoRouteChoice,
        onRouteChanged: widget.onRouteChanged,
        onRouteCommitted: widget.onRouteCommitted,
        onNavigationGuidanceChanged: widget.onNavigationGuidanceChanged,
        onNavigationViewportChanged: widget.onNavigationViewportChanged,
        changeRouteRequestToken: widget.changeRouteRequestToken,
        onChangeRouteRequestHandled: widget.onChangeRouteRequestHandled,
        circularRideRequestToken: widget.circularRideRequestToken,
        onCircularRideRequestHandled: widget.onCircularRideRequestHandled,
        editRouteRequestToken: widget.editRouteRequestToken,
        onEditRouteRequestHandled: widget.onEditRouteRequestHandled,
        fuelStopRequestToken: widget.fuelStopRequestToken,
        onFuelStopRequestHandled: widget.onFuelStopRequestHandled,
        pendingSharedGpxFile: widget.pendingSharedGpxFile,
        pendingInAppRoute: widget.pendingInAppRoute,
        acquireCurrentPosition: widget.acquireCurrentPosition,
        navigationExportCoordinator: widget.navigationExportCoordinator,
        distanceUnit: widget.distanceUnit,
        ridingDisplaySize: widget.ridingDisplaySize,
        speedLimitDisplay: widget.speedLimitDisplay,
        speedAdaptiveZoom: widget.speedAdaptiveZoom,
        showRouteProgress: widget.showRouteProgress,
        showGroupMiniMap: widget.showGroupMiniMap,
        groupMiniMapPinned: widget.groupMiniMapPinned,
        rideMenuDecorator: widget.rideMenuDecorator,
        rainLockController: widget.rainLockController,
        handlebarPreferences: widget.handlebarPreferences,
        onToggleMute: widget.onToggleMute,
        cockpitBridge: widget.cockpitBridge,
        rainRadarService: widget.rainRadarService,
        clock: widget.clock,
        onRideMenuShown: widget.onRideMenuShown,
        localMotorcycleStyle: widget.localMotorcycleStyle,
        localRiderSymbol: widget.localRiderSymbol,
        localDisplayName: widget.localDisplayName,
        localBadgeColor: widget.localBadgeColor,
        localMarkerOutline: widget.localMarkerOutline,
      );
    },
  );
}

class _MapDependencies {
  const _MapDependencies({
    required this.store,
    required this.cache,
    required this.mapLibreOfflineManager,
    required this.mapStyleString,
    required this.mapStyleOutcome,
  });

  final RouteStore store;
  final OfflineTileCache cache;
  final MapLibreOfflineManager mapLibreOfflineManager;
  final String mapStyleString;
  final MapStyleOutcome mapStyleOutcome;
}

/// Injectable map screen used by app integration and focused tests.
class RideMapScreen extends StatefulWidget {
  const RideMapScreen({
    super.key,
    required this.routeStore,
    required this.routeImporter,
    this.planDirectory,
    required this.offlineTileCache,
    this.mapLibreOfflineManager,
    this.prepareOfflineMaps = false,
    this.mapStyleString = MapStyleRepository.fallbackStyle,
    this.mapStyleOutcome = MapStyleOutcome.live,
    this.basemapTileProbe = const BasemapTileProbe(),
    this.currentPosition,
    this.navigationPosition,
    this.overlayMarkers,
    this.riderTrails,
    this.rejoinNavigationRoute,
    this.leaderStatus,
    this.tecGapTrend,
    this.groupRiderCount,
    this.onOpenRoster,
    this.junctionMarkerOverlay,
    this.enforcementAlert,
    this.rideCompletionSuggestion,
    this.onEndRideForEveryone,
    this.onDismissRideCompletion,
    this.quickMessageAlerts,
    this.onAcknowledgeQuickMessage,
    this.dismissedQuickMessageInterruptIds = const {},
    this.dismissedQuickMessageReceiptIds = const {},
    this.dismissedEnforcementAlertId,
    this.onDismissEnforcementAlert,
    this.initialRouteStartConnector,
    this.onRouteStartConnectorChanged,
    this.onDismissQuickMessageInterrupt,
    this.onDismissQuickMessageReceipt,
    this.onReportHazard,
    this.onLeaderBroadcast,
    this.emergencyContacts = const [],
    this.onEmergencyAlert,
    this.onEmergencyIssue,
    this.onEmergencyContactUsed,
    this.ridePaused = false,
    this.rideHasNoLeader = false,
    // This injectable screen represents an active map unless a focused test or
    // embedder says otherwise. RideMapFeature always passes the real lifecycle
    // value, including false during assembly.
    this.rideStarted = true,
    this.suppressEmptyRoutePrompt = false,
    this.markerFeaturesEnabled = true,
    this.onLeaveRide,
    this.onOpenRideMenu,
    this.routeAuthority = RouteAuthority.leader,
    this.navigating,
    this.hostChrome,
    this.onRouteChanged,
    this.onRouteCommitted,
    this.onNavigationGuidanceChanged,
    this.onNavigationViewportChanged,
    this.changeRouteRequestToken,
    this.onChangeRouteRequestHandled,
    this.circularRideRequestToken,
    this.onCircularRideRequestHandled,
    this.editRouteRequestToken,
    this.onEditRouteRequestHandled,
    this.fuelStopRequestToken,
    this.onFuelStopRequestHandled,
    this.pendingSharedGpxFile,
    this.pendingInAppRoute,
    this.acquireCurrentPosition,
    this.navigationExportCoordinator,
    this.destinationRoutePlanner,
    this.roadRoutingService,
    this.routeGeometryEnricher,
    this.importedTrackMatcher,
    this.demoRouteLoader,
    this.demoRouteChoice,
    this.recordedRouteStore,
    this.completedRideStore,
    this.personalRideHeatmap,
    this.globalRideHeatmap,
    this.storedRouteLibrary,
    this.discoveryCatalogueLoader,
    this.bikerPlaceCatalogueLoader,
    this.distanceUnit = DistanceUnit.kilometres,
    this.ridingDisplaySize = RidingDisplaySize.small,
    this.speedLimitDisplay,
    this.speedAdaptiveZoom,
    this.showRouteProgress = true,
    this.showGroupMiniMap = true,
    this.groupMiniMapPinned = false,
    this.rideMenuDecorator,
    this.rainLockController,
    this.handlebarPreferences,
    this.onToggleMute,
    this.cockpitBridge,
    this.rainRadarService,
    this.clock,
    this.onRideMenuShown,
    this.disposeOfflineTileCache = false,
    this.localMotorcycleStyle = motorcycleIconStyleDefault,
    this.localRiderSymbol = riderSymbolDefault,
    this.localDisplayName = 'You',
    this.localBadgeColor = const Color(0xFF2F80ED),
    this.localMarkerOutline = RiderMarkerOutline.circle,
  });

  final RouteStore routeStore;
  final RouteImporter routeImporter;
  final PlanDirectory? planDirectory;
  final OfflineTileCache offlineTileCache;
  final MapLibreOfflineManager? mapLibreOfflineManager;

  /// The production feature prepares maps; standalone map embedders opt in.
  final bool prepareOfflineMaps;
  final String mapStyleString;

  /// Where [mapStyleString] came from, so the map can tell a rider that its
  /// background is missing instead of presenting an empty one as the map
  /// (#281).
  final MapStyleOutcome mapStyleOutcome;

  /// Checks the tile endpoint once the view reports the style loaded, which is
  /// the only way this app learns that tiles are not arriving — the native
  /// engine fetches them and reports nothing back.
  final BasemapTileProbe basemapTileProbe;

  final ValueListenable<GeoPoint?>? currentPosition;
  final ValueListenable<MapNavigationPosition?>? navigationPosition;
  final ValueListenable<List<MapOverlayMarker>>? overlayMarkers;
  final ValueListenable<List<MapOverlayTrace>>? riderTrails;
  final ValueListenable<ImportedRoute?>? rejoinNavigationRoute;
  final ValueListenable<LeaderRideStatus?>? leaderStatus;

  /// Which way the gap to the TEC is going (#181). Null where no trend is
  /// tracked, in which case the gap card shows the distance alone.
  final ValueListenable<TecGapTrend>? tecGapTrend;
  final int? groupRiderCount;
  final VoidCallback? onOpenRoster;
  final ValueListenable<MapJunctionMarkerOverlay?>? junctionMarkerOverlay;
  final ValueListenable<EnforcementAlert?>? enforcementAlert;

  /// The arrival the group has reached, offered rather than imposed (#380).
  ///
  /// Null whenever there is nothing to suggest, which includes a suggestion the
  /// rider has already waved away.
  final ValueListenable<RideCompletionAssessment?>? rideCompletionSuggestion;

  /// Ending for everyone is irreversible for the group, so this raises the
  /// confirmation carrying `endRideConsequence` rather than ending outright.
  final VoidCallback? onEndRideForEveryone;

  final VoidCallback? onDismissRideCompletion;

  /// Quick messages other riders have raised, most urgent first, together with
  /// where each sender is (#151). Null when the embedder has no ride behind it.
  final ValueListenable<List<RideQuickMessageAlert>>? quickMessageAlerts;

  /// Records that this rider has seen a quick message, so its sender is told.
  final Future<void> Function(ReceivedQuickMessage message)?
  onAcknowledgeQuickMessage;
  final Set<String> dismissedQuickMessageInterruptIds;
  final Set<String> dismissedQuickMessageReceiptIds;

  /// Held by the ride shell rather than by this widget, because a tab change
  /// disposes this widget and the shell survives it (#282).
  final String? dismissedEnforcementAlertId;
  final ValueChanged<String>? onDismissEnforcementAlert;
  final ImportedRoute? initialRouteStartConnector;
  final ValueChanged<ImportedRoute?>? onRouteStartConnectorChanged;
  final ValueChanged<String>? onDismissQuickMessageInterrupt;
  final ValueChanged<String>? onDismissQuickMessageReceipt;
  final Future<void> Function(HazardType type)? onReportHazard;

  /// Sends one of the leader's broadcasts to the group (#854). Non-null only on the
  /// leader's phone, for a running group ride; the map offers the control exactly
  /// when this is there, and the shell decides that with
  /// `leaderBroadcastsAvailable`.
  final Future<void> Function(QuickMessage message)? onLeaderBroadcast;
  final List<MapEmergencyContact> emergencyContacts;
  final Future<void> Function()? onEmergencyAlert;
  final Future<void> Function(QuickMessage message)? onEmergencyIssue;

  /// Called when the rider dials or texts a shared number, so the embedder can
  /// mark that share as used and keep it past the ride-end purge (#188).
  final void Function(MapEmergencyContact contact)? onEmergencyContactUsed;
  final bool ridePaused;
  final bool rideHasNoLeader;
  final bool rideStarted;
  final bool suppressEmptyRoutePrompt;
  final bool markerFeaturesEnabled;
  final Future<void> Function()? onLeaveRide;
  final Future<void> Function()? onOpenRideMenu;

  /// Whose route this surface is showing. See [RouteAuthority].
  final RouteAuthority routeAuthority;

  /// Whether this surface may build or replace the route it shows.
  bool get canEditRoute => routeAuthority.canEditRoute;

  /// Whether the rider is following a route right now.
  ///
  /// **Distinct from [rideStarted], and that distinction is the point (#600).**
  /// The two were one flag, so everything a navigating rider needs — turn
  /// guidance, the follow camera, the posted speed limit, the clock, directions
  /// to a distant route start — was reachable only inside a ride. Free roam
  /// could hold a route and draw it, and do nothing else with it. That is why
  /// searching a destination had to create a ride first: the ride was carrying
  /// the navigation, not the route.
  ///
  /// What stays on [rideStarted] is what genuinely needs a group: SOS and
  /// hazard reporting both relay to other riders, and mean nothing alone.
  ///
  /// Null means "whatever the ride is doing", which is what every caller meant
  /// before free roam could navigate at all — so this changes nothing until a
  /// surface opts in.
  final bool? navigating;

  /// Resolved: following a route, whether or not a ride is running.
  bool get isNavigating => navigating ?? rideStarted;

  /// Top-band chrome the host draws through this map. See [HostMapChrome].
  final HostMapChrome? hostChrome;
  final ValueChanged<ImportedRoute?>? onRouteChanged;
  final ValueChanged<ImportedRoute?>? onRouteCommitted;
  final ValueChanged<NavigationGuidance?>? onNavigationGuidanceChanged;
  final ValueChanged<NavigationCameraViewport>? onNavigationViewportChanged;
  final Object? changeRouteRequestToken;
  final VoidCallback? onChangeRouteRequestHandled;
  final Object? circularRideRequestToken;
  final VoidCallback? onCircularRideRequestHandled;

  /// Asks the map to reopen its route on the plan surface (#847). Consumed
  /// once per token, like the route-change and circular-ride requests.
  final Object? editRouteRequestToken;
  final VoidCallback? onEditRouteRequestHandled;

  /// Bumped by the host to find a fuel stop or charger (#951).
  final Object? fuelStopRequestToken;
  final VoidCallback? onFuelStopRequestHandled;
  final PickedGpxFile? pendingSharedGpxFile;
  final PendingInAppRoute? pendingInAppRoute;
  final Future<GeoPoint?> Function()? acquireCurrentPosition;
  final NavigationExportCoordinator? navigationExportCoordinator;
  final DestinationRoutePlanner? destinationRoutePlanner;
  final RoadRoutingService? roadRoutingService;
  final RouteGeometryEnricher? routeGeometryEnricher;
  final ImportedTrackMatcher? importedTrackMatcher;
  final Future<ImportedRoute> Function()? demoRouteLoader;

  /// Which bundled demo route "Load demo route" offers, and remembers (#934).
  /// Null where the choice is not wired, which loads the default route.
  final DemoRouteChoiceController? demoRouteChoice;

  /// Stored geometry, resolved from the app's own on-disk stores when these are
  /// null.
  ///
  /// The map opens these itself rather than having them threaded through the
  /// ride shell, for the same reason it owns the route file: the ride screen
  /// must not acquire a second opinion about which routes exist. Both stores
  /// are read fresh each time the picker opens, so a ride deleted from the
  /// archive stops being offered immediately.
  final RecordedRouteStore? recordedRouteStore;
  final CompletedRideStore? completedRideStore;
  final PersonalRideHeatmapController? personalRideHeatmap;
  final GlobalRideHeatmapController? globalRideHeatmap;

  /// A fully assembled library, for tests that want to fix the identity and
  /// timestamp of the route it produces.
  final StoredRouteLibrary? storedRouteLibrary;
  final Future<MotorcycleDiscoveryCatalogue> Function()?
  discoveryCatalogueLoader;
  final Future<BikerPlaceCatalogue> Function()? bikerPlaceCatalogueLoader;

  final DistanceUnit distanceUnit;
  final RidingDisplaySize ridingDisplaySize;
  final SpeedLimitDisplayController? speedLimitDisplay;

  /// Whether the follow camera zooms with speed (#936). Null is on.
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final bool showRouteProgress;

  /// Whether the group overview may be drawn at all (#850).
  ///
  /// The shell resolves this from the rider's own choice and, failing that, their
  /// role. Even when true the overview still needs a group to show - a solo ride
  /// has nobody to draw - so this is permission, not a demand.
  final bool showGroupMiniMap;

  /// Whether the overview is on because the rider said so, rather than because
  /// their role does. Only their own choice keeps it up on the move (#850).
  final bool groupMiniMapPinned;

  /// Dresses the dock's menu tile, for the sharing dot (#859).
  final Widget Function(Widget child)? rideMenuDecorator;

  /// Whether wet-glove touches are being ignored. Owned by the host where it has
  /// to outlive a tab change; without one the map keeps its own.
  final RainLockController? rainLockController;

  /// What a handlebar controller's buttons do. Without one, the standard layout.
  final HandlebarControllerPreferences? handlebarPreferences;

  /// Silences or restores spoken guidance, for the handlebar's mute button.
  final VoidCallback? onToggleMute;

  /// Lets a projected screen offer Skip stop and Rejoin, and press them.
  final RideMapCockpitBridge? cockpitBridge;

  /// Supplied by tests. Asked for nothing until the rain radar is turned on.
  final RainRadarLayerService? rainRadarService;

  /// Supplied by tests, for what depends on the time of day.
  final DateTime Function()? clock;

  /// Told whether this map is currently drawing the way to the ride menu.
  ///
  /// The host keeps its own way there for as long as the answer is no: a map
  /// that is still loading, or failed to, cannot be what a rider depends on to
  /// leave it (#404).
  final ValueChanged<bool>? onRideMenuShown;
  final bool disposeOfflineTileCache;
  final MotorcycleIconStyle localMotorcycleStyle;
  final RiderSymbol localRiderSymbol;
  final String localDisplayName;
  final Color localBadgeColor;

  /// The shape of the local rider's own marker: a star while they are the
  /// leader or the Tail End Charlie, a circle otherwise (#845).
  final RiderMarkerOutline localMarkerOutline;

  @override
  State<RideMapScreen> createState() => _RideMapScreenState();
}

class _RideMapScreenState extends State<RideMapScreen>
    with WidgetsBindingObserver {
  static const _personalHeatmapSource = 'ride-relay-personal-heatmap';
  static const _personalHeatmapLayer = 'ride-relay-personal-heatmap-layer';
  static const _globalHeatmapSource = 'ride-relay-global-heatmap';
  static const _globalHeatmapLayer = 'ride-relay-global-heatmap-layer';
  static const _rainRadarSource = 'ride-relay-rain-radar';
  static const _rainRadarLayer = 'ride-relay-rain-radar-layer';
  static const _riddenRouteSource = 'ride-relay-route-ridden';
  static const _remainingRouteSource = 'ride-relay-route-remaining';
  static const _riderTrailSource = 'ride-relay-rider-trails';
  static const _localTrailRiderId = 'local-map-rider';
  static const _casingHex = RouteTrailStyle.casingHex;
  static const _trailDirectionArrowSource = 'ride-relay-trail-direction-arrows';
  static const _waypointSource = 'ride-relay-waypoints';
  static const _positionSource = 'ride-relay-position';
  static const _overlaySource = 'ride-relay-overlays';
  static const _markerPlanSource = 'ride-relay-marker-plan';
  static const _trailDirectionArrowImage = 'ride-relay-trail-direction-arrow';
  static const _trailDirectionArrowCasingLayer =
      'ride-relay-trail-direction-arrow-casing';
  static const _trailDirectionArrowLayer = 'ride-relay-trail-direction-arrows';

  /// How many of the direction arrows the planned route may claim before the
  /// live cues take the rest. Half the budget: enough to read the route's
  /// direction along its whole length, while leaving the rejoin instruction and
  /// the group's trails the same room they had.
  static const _plannedRouteArrowReserve = 120;
  static const _trailDirectionArrowSampler = TrailDirectionArrowSampler();
  static const _navigationGuidancePlanner = NavigationGuidancePlanner();
  static const _discoveryLineSource = 'ride-relay-discovery-lines';
  static const _discoveryPointSource = 'ride-relay-discovery-points';
  static const _fuelPointSource = 'ride-relay-fuel-points';
  static const _fuelPointLayer = 'ride-relay-fuel-stations';

  final MapControllerImpl _mapController = MapControllerImpl();
  final _localTravelDirection = RiderTravelDirection();
  final RouteProgressTracker _routeProgressTracker = RouteProgressTracker();
  SharedPreferences? _progressPreferences;
  DateTime? _lastProgressSavedAt;
  static const _progressCheckpointKey = 'navigation_progress_v1';

  void _saveProgressCheckpoint({bool force = false}) {
    final preferences = _progressPreferences;
    if (preferences == null || _route == null) return;
    final now = DateTime.now();
    if (!force &&
        _lastProgressSavedAt != null &&
        now.difference(_lastProgressSavedAt!) < const Duration(seconds: 10)) {
      return;
    }
    _lastProgressSavedAt = now;
    unawaited(
      preferences
          .setString(
            _progressCheckpointKey,
            jsonEncode(_routeProgressTracker.checkpoint),
          )
          .catchError((Object _) => false),
    );
  }

  final RouteJourneyProgressTracker _routeJourneyProgressTracker =
      RouteJourneyProgressTracker();
  final RouteProgressTracker _rejoinProgressTracker = RouteProgressTracker();
  final RiderTrailRecorder _localTrailRecorder = RiderTrailRecorder();
  final ValueNotifier<NavigationGuidanceAssessment> _navigationGuidance =
      ValueNotifier(const NavigationGuidanceAssessment.noRoute());
  final BackgroundNavigationRefreshGate _backgroundNavigationRefreshGate =
      BackgroundNavigationRefreshGate();
  NavigationGuidanceAssessment _backgroundNavigationGuidance =
      const NavigationGuidanceAssessment.noRoute();
  final Map<int, Offset> _mapPointerOrigins = {};
  late final http.Client _routingClient;
  late final RoadRoutingService _roadRoutingService;

  /// The routing that planning goes through: [_roadRoutingService] with its
  /// answers checked against the rider's preferences (#840). The same service
  /// as [_roadRoutingService] when one was injected, so a test's router is used
  /// exactly as given. Not for the short legs a ride makes to rejoin or reach
  /// its start, which are not planning decisions.
  late final RoadRoutingService _planningRoutingService;
  late final RouteVerifier? _routeVerifier;
  late final Future<DiscoverySuggestionQueue> _suggestionQueue;
  late final DiscoverySuggestionConfiguration _suggestionConfiguration;
  late final DestinationRoutePlanner _defaultDestinationRoutePlanner;

  /// Routes the plan surface's plans through the destination planner's
  /// preference-aware service, with drawn adjustments as non-stopping controls
  /// (#847).
  late final RidePlanRouter _ridePlanRouter = RidePlanRouter(
    routingService: _destinationRoutePlanner.routingService,
  );
  late final RouteGeometryEnricher _defaultRouteGeometryEnricher;
  late final ImportedTrackMatcher _defaultImportedTrackMatcher;
  late SpeedLimitDisplayController _speedLimitDisplay;
  late bool _ownsSpeedLimitDisplay;
  PersonalRideHeatmapController? _personalRideHeatmap;
  bool _ownsPersonalRideHeatmap = false;
  Timer? _globalHeatmapDebounce;
  // The tracked rider camera starts at street level. MapLibre reports the real
  // value on its first camera callback; beginning here keeps plugin-less/test
  // maps faithful to that initial view without weakening the wide-area cutoff.
  double _lastViewportZoom = 14;
  late final GroupPipBridge _groupPipBridge;
  ml.MapLibreMapController? _mapLibreController;
  // Background location delivery must keep updating route state, but phone-map
  // camera and source work cannot be rendered while iOS is suspending either
  // the native or Flutter map. Dirty work is coalesced and flushed on resume.
  late bool _mapRenderingPaused;
  late final MapLibreOfflineManager _mapLibreOfflineManager;
  bool _mapLibreStyleReady = false;

  // Everything the map knows about its own background (#281). Until this
  // existed, a failed style, an unreachable tile endpoint and a working map of
  // an empty area were the same picture, and the rider was left to guess.
  //
  /// Set when the platform view calls back to say it loaded the style. Not the
  /// same as [_mapLibreStyleReady], which is set after the app's own layers go
  /// on afterwards and would be false for an unrelated reason.
  bool _basemapViewLoadedStyle = false;

  /// Set when [_basemapViewLoadWindow] elapses with no such callback.
  bool _basemapViewLoadTimedOut = false;

  /// Null until the probe has answered, and null forever if there was nothing
  /// it could sensibly ask for.
  bool? _basemapTilesReachable;
  bool _mapLibreLayerPreparationFailed = false;
  bool _flutterVectorFallbackReady = false;
  Future<vmt.Style>? _flutterVectorFallbackStyle;

  Timer? _basemapViewLoadWatchdog;

  /// Which style string the observations above belong to, so a style change
  /// starts them over rather than reporting the previous one's verdict.
  String? _observedBasemapStyle;

  /// How long the platform view gets to report a style load before the map
  /// says it did not. Generous on purpose: a slow, cold device that gets there
  /// eventually must not be accused of failing, because a badge that cries
  /// wolf is the same fault as no badge at all.
  static const _basemapViewLoadWindow = Duration(seconds: 8);

  bool get _usesMapLibreRenderer => rideMapUsesMapLibreRenderer(
    mapLibreConfigured: _basemap.usesMapLibre,
    platform: defaultTargetPlatform,
  );

  bool get _usesFlutterVectorFallback =>
      _basemap.usesMapLibre &&
      (!_usesMapLibreRenderer ||
          _basemapViewLoadTimedOut ||
          _basemapTilesReachable == false ||
          _mapLibreLayerPreparationFailed);

  BasemapStatus get _basemapStatus {
    if (!_basemap.isConfigured) return BasemapStatus.routeOnly;
    // The legacy raster path draws through flutter_map's own tile layer, which
    // has no style document, no platform view and none of the observations
    // below. It keeps the behaviour it had.
    if (!_basemap.usesMapLibre) return BasemapStatus.drawing;
    if (_usesFlutterVectorFallback && _flutterVectorFallbackReady) {
      return BasemapStatus.drawing;
    }
    return resolveBasemapStatus(
      styleOutcome: widget.mapStyleOutcome,
      viewLoadedStyle: _basemapViewLoadedStyle,
      viewLoadTimedOut: _basemapViewLoadTimedOut,
      tilesReachable: _basemapTilesReachable,
    );
  }

  /// The imported or leader-published route, when there is one.
  ///
  /// Riding without a GPX is a first-class mode, so **nothing** reads this to
  /// decide whether a safety, ride-lifecycle, camera or presence surface exists
  /// (#124). Every remaining `_route` test in this file is either null-safe data
  /// access or one of these genuinely route-derived surfaces, and each is
  /// annotated where it appears:
  ///
  /// - the app-bar title, and the plan/import/replace, navigate-or-export, fit,
  ///   offline-download and remove-route route actions;
  /// - "All turns" and the marker plan, which need manoeuvres;
  /// - the empty-route prompt, which exists to acquire a route;
  /// - the remaining planned-route geometry, waypoints, and
  ///   the guidance banner and off-course alerting derived from it.
  ///
  /// Trails, the group overview, presence, SOS, Leave, Report, pause, the ride
  /// menu, the follow camera and the speed limit are all independent of it. Add
  /// a justification here and at the site before adding another test, or the
  /// route-less ride quietly loses another control.
  ImportedRoute? _route;

  /// The route as it was planned or published, while [_route] is this rider's
  /// own copy of it with a stop skipped. Null when nothing has been skipped.
  ImportedRoute? _unskippedRoute;

  /// The leg the rider accepted to reach the planned route: to its start, or,
  /// with [_isCockpitRejoin], back onto it ahead of them.
  ImportedRoute? _routeStartConnector;
  Future<void> _stopBypasses = Future.value();
  bool _rejoiningPlannedRoute = false;
  bool _offPlannedRoute = false;
  ImportedRoute? _stopProgressRoute;
  List<double> _stopProgress = const [];
  Object? _loadError;
  bool _loading = true;
  bool _importing = false;
  bool _exporting = false;
  bool _routing = false;
  int _circularRideGeneration = 0;
  String? _circularRideGenerationStage;
  bool _routingToStart = false;
  bool _navigationMode = false;
  bool _navigationCanvasActive = false;
  bool _markerOverviewVisible = false;
  bool _markerPlanVisible = false;
  bool _autoFollowSuppressed = false;
  bool _cameraFramingRefreshScheduled = false;
  bool _emergencyAlertSending = false;
  bool _emergencyAlertSent = false;
  // The one-tap alert to the group (#849): in flight, and just sent. The second
  // is held for a few seconds so a rider in gloves, who cannot feel the tap, can
  // see that it took.
  bool _alertSending = false;
  bool _alertSent = false;
  Timer? _alertSentTimer;
  // The leader's broadcast list is open (#854), so the button cannot stack a
  // second sheet over it.
  bool _broadcastSheetOpen = false;
  bool _emergencyActionsOpen = false;
  bool _emergencyActionsDismissed = false;
  Object? _handledChangeRouteRequestToken;
  Object? _handledCircularRideRequestToken;
  Object? _handledEditRouteRequestToken;
  // Dismissal is per hazard, so passing this one and approaching the next
  // still raises a fresh warning.
  String? _dismissedEnforcementAlertId;

  /// Assigns the accepted route-start leg **and** tells the shell, so the two
  /// cannot drift. Every assignment goes through here for that reason.
  void _setRouteStartConnector(ImportedRoute? connector) {
    _routeStartConnector = connector;
    widget.onRouteStartConnectorChanged?.call(connector);
  }

  // Quick messages whose full-screen interrupt this rider has already closed,
  // and receipts of their own messages they have already read (#151). Per event
  // id in both cases: closing one interrupt must not suppress the next rider's
  // emergency, and the persistent row survives the interrupt either way, so
  // nothing is lost by dismissing.
  final Set<String> _dismissedQuickMessageInterrupts = {};
  final Set<String> _dismissedQuickMessageReceipts = {};
  String? _acknowledgingQuickMessageId;
  double _cameraBearingDegrees = 0;
  NavigationMapOrientation _mapOrientation =
      NavigationMapOrientation.directionOfTravel;
  final NavigationHeadingSmoother _headingSmoother =
      NavigationHeadingSmoother();
  // The map viewport and the bottom chrome band are measured from the last laid
  // out frame so the camera's forward bias is derived from the real geometry
  // rather than from assumed overlay heights.
  final GlobalKey _mapViewportKey = GlobalKey();
  final GlobalKey _speedOcclusionKey = GlobalKey();
  final GlobalKey _miniMapOcclusionKey = GlobalKey();
  String _lastOcclusionLayout = '';
  final GlobalKey _dockKey = GlobalKey();

  /// The place kept for the rain lock's pill, and what holds the pill to it.
  final GlobalKey _rainLockSlotKey = GlobalKey();
  final LayerLink _rainLockLink = LayerLink();
  final GlobalKey _sosButtonKey = GlobalKey();
  final GlobalKey _alertRailKey = GlobalKey();
  final GlobalKey _landscapeTrailingKey = GlobalKey();
  final GlobalKey _turnCardKey = GlobalKey();
  double? _smoothedNavigationSpeedMetersPerSecond;

  /// Decides when the follow camera's zoom may change with speed (#936). Fed the
  /// raw fix speed, because it filters for itself and more slowly than the
  /// smoothing above.
  final _speedZoomGovernor = NavigationZoomGovernor();

  RainLockController? _ownRainLock;
  RainLockController get _rainLock =>
      widget.rainLockController ?? (_ownRainLock ??= RainLockController());
  HandlebarControllerPreferences? _ownHandlebarPreferences;
  HandlebarControllerPreferences get _handlebarPreferences =>
      widget.handlebarPreferences ??
      (_ownHandlebarPreferences ??= HandlebarControllerPreferences.inMemory());

  /// Records a ride nobody started, for a rider who asked for that in Settings.
  /// Off unless they did.
  final _autoRide = AutoRideRecorderStateMachine();
  String? _autoRideId;
  DateTime? _autoRideLastFixAt;
  Timer? _autoRideIdleTimer;
  Future<void> _autoRideSaves = Future.value();

  /// Worse than this and a fix says little about where the bike has been.
  static const _autoRideAccuracyMeters = 50.0;

  /// The radar stands still between frames, and RainViewer publishes one every
  /// ten minutes. The service remembers its answer for that long, so asking more
  /// often only costs a request after one that failed.
  static const _rainRadarRefresh = Duration(minutes: 5);

  /// Older than this it no longer says where the rain is.
  static const _rainRadarMaximumAge = Duration(minutes: 60);
  static const _rainRadarOpacity = 0.55;

  /// RainViewer draws nothing closer than this, and serves a picture saying so.
  static const _rainRadarMaximumNativeZoom = 7;
  late final RainRadarLayerService _rainRadarService;
  bool _rainRadarVisible = false;
  RainRadarTileConfig? _rainRadarConfig;
  final ValueNotifier<String?> _rainRadarStatus = ValueNotifier(null);
  bool _rainRadarUnavailable = false;
  Timer? _rainRadarTimer;
  String? _mapLibreRainRadarUrl;
  Future<void> _mapLibreRainRadarChain = Future.value();

  /// The bends of [_curvatureRoute], worked out once per route on the phone.
  RouteCurvatureReport? _curvatureReport;
  List<geo.GeoPoint> _curvaturePoints = const [];
  ImportedRoute? _curvatureRoute;
  ({bool right, int distanceMeters})? _hairpinGlance;

  /// What the trip line last said about arriving.
  DateTime? _lastArrivalTime;

  // The speed readout is its own notifier so a new fix repaints the badge
  // without rebuilding the map: MapLibre keeps its platform view mounted and
  // only calls setState when navigation mode changes.
  /// The readout, and whether it is still current. Carrying both in one value
  /// keeps the badge from having to guess: a held number is shown differently
  /// from a fresh one rather than being indistinguishable from it.
  final ValueNotifier<({double value, bool ageing})?> _riderSpeed =
      ValueNotifier(null);
  final ValueNotifier<double> _mapBearing = ValueNotifier(0);

  /// Retires the speed readout when fixes stop arriving.
  ///
  /// A stationary rider produces no fixes at all — the platform stream carries a
  /// `distanceFilter`, so standing still is silence, not a stream of zeroes. The
  /// readout therefore cannot be driven by arriving fixes alone: it held 18 mph
  /// while a tester sat in a lay-by (#210). Ageing it is the only way to tell the
  /// truth without waiting for movement to prove the rider has stopped.
  ///
  /// Restarted by every speed-bearing fix, so the timer firing is itself the
  /// proof that none arrived inside the window.
  Timer? _riderSpeedStalenessTimer;

  /// Separate from the staleness timer: that one retires the number, this one
  /// decides whether the silence means the bike stopped (#445).
  Timer? _riderStoppedTimer;

  /// The last speed the platform actually reported, kept after the readout has
  /// been retired — it is what tells a stop apart from a lost signal.
  double? _lastObservedRiderSpeed;

  /// How long the readout survives **without a fix of any kind**, and how long a
  /// speed reads as current.
  ///
  /// Two issues meet here and the distinction between them is the whole fix.
  ///
  /// #210: a stationary rider produces no fixes at all, because the platform
  /// stream carries a `distanceFilter` - standing still is silence, not a stream
  /// of zeroes. So silence has to retire the number, and quickly, or a bike in a
  /// lay-by keeps reading 18 mph.
  ///
  /// #285: the readout flickered on a real ride, "on for 2-3 secs then off for
  /// 4-5 seconds". That was **not** this window expiring. A fix arriving without
  /// a usable speed cleared the readout outright, and on Android plenty of fixes
  /// carry no speed - so the number was being wiped several times a minute while
  /// the rider was moving normally.
  ///
  /// The signal that separates them is not elapsed time, it is whether a fix
  /// arrived at all. A fix without a speed is evidence the platform is still
  /// tracking and simply did not report one; only silence is evidence of having
  /// stopped. So **any** fix restarts this window, while only a speed-bearing fix
  /// replaces the value - and a value older than this window is marked as held
  /// rather than presented as current.
  static const _riderSpeedFreshness = Duration(seconds: 3);

  /// When the displayed speed was last actually observed, as opposed to when a
  /// fix last arrived.
  DateTime? _riderSpeedObservedAt;
  GeoPoint? _previousNavigationPoint;
  MapNavigationPosition? _lastHandledNavigationFix;
  GeoPoint? _lastHandledCurrentPosition;
  DateTime? _lastCameraUpdateAt;
  DateTime? _lastProgressUpdateAt;
  DateTime? _lastMapLibrePositionSyncAt;
  Duration _cameraTransitionDuration = const Duration(milliseconds: 450);
  bool _cameraUpdateInFlight = false;
  bool _cameraUpdateQueued = false;
  bool _initialCameraPositioned = false;
  bool _mapLibreSyncScheduled = false;
  bool _mapLibreSyncRunning = false;
  bool _mapLibreProgressDirty = false;
  bool _mapLibrePositionDirty = false;
  bool _mapLibreOverlaysDirty = false;
  bool _waitingRoutePromptDismissed = false;
  RouteProgressGeometry _progressGeometry = const RouteProgressGeometry.empty();
  RouteProgressGeometry _rejoinProgressGeometry =
      const RouteProgressGeometry.empty();
  bool _hadExternalRejoinRoute = false;
  double? _mainRouteGuidanceFloorMeters;
  TileDownloadProgress? _downloadProgress;
  TileDownloadCancellationToken? _downloadCancellation;
  Future<void>? _offlineDownloadTask;
  bool _offlineMapReady = false;
  bool _automaticOfflineMaps = true;
  String? _offlineMapError;
  MotorcycleDiscoveryCatalogue _discoveryCatalogue =
      const MotorcycleDiscoveryCatalogue([]);
  final Set<MotorcycleDiscoveryCategory> _enabledDiscoveryCategories = {
    MotorcycleDiscoveryCategory.twistyHighlight,
  };
  BikerPlaceCatalogue _bikerPlaceCatalogue = BikerPlaceCatalogue.empty;
  DiscoveryLayerPreferences? _discoveryLayerPreferences;

  /// What could not be loaded, named. Empty when everything came up.
  List<String> _discoveryLayerFailures = const [];
  bool _bikerCafesVisible = true;
  List<GeoPoint>? _discoveryViewportCorners;

  /// The bundled fuel station and charger layer, the rider's fuel, whether the
  /// layer is switched on, and the latest prices for the view (#951).
  FuelStationCatalogue _fuelStationCatalogue = FuelStationCatalogue.empty;
  FuelPreferenceController? _fuelPreference;
  bool _fuelStationsVisible = true;
  FuelPriceSnapshot _fuelPrices = FuelPriceSnapshot.empty;
  List<ChargerReading> _chargerReadings = const [];
  Timer? _chargingRefresh;
  int _chargingRequest = 0;
  Timer? _fuelPriceDebounce;
  final RideChromeStateMachine _chromeStateMachine = RideChromeStateMachine();
  Timer? _chromeTickTimer;
  PassportStore? _passports;
  BikerPlaceCatalogue _archive = BikerPlaceCatalogue.empty;
  RidePassport? _mapPassport;
  List<PassportTarget>? _passportTargets;
  bool _dismissedPassport = false;
  bool _discoveryLoaded = false;
  PersonalPoiStore? _personalPoiStore;
  List<PersonalPoi> _personalPois = const [];
  GeoPoint? _droppedPinPoint;

  BasemapConfiguration get _basemap => widget.offlineTileCache.configuration;

  ImportedRoute? get _externalRejoinRoute =>
      widget.rejoinNavigationRoute?.value;

  ImportedRoute? get _rejoinRoute =>
      _externalRejoinRoute ?? _routeStartConnector;

  GeoPoint? get _plannedRouteStart => _route?.paths
      .where((path) => path.points.isNotEmpty)
      .firstOrNull
      ?.points
      .first;

  double? get _routeStartOfferDistance {
    if (!widget.isNavigating ||
        _routeStartConnector != null ||
        _externalRejoinRoute != null) {
      return null;
    }
    final position = _effectivePosition;
    final start = _plannedRouteStart;
    final route = _route;
    if (position == null || start == null || route == null) return null;
    if (_progressGeometry.progressMeters > 50 ||
        distanceToRouteMeters(route, position) <= 250) {
      return null;
    }
    final distance = _mapDistanceMeters(position, start);
    return distance > 250 ? distance : null;
  }

  RouteProgressGeometry get _navigationProgressGeometry =>
      _rejoinRoute == null ? _progressGeometry : _rejoinProgressGeometry;

  /// Route-derived: the marker plan is an analysis of the planned route.
  RouteMarkerPlan get _markerPlan =>
      !widget.markerFeaturesEnabled || _route == null
      ? const RouteMarkerPlan(points: [])
      : const RouteMarkerPlanAnalyzer().analyze(_route!);

  /// The review action on the day: a green dot the group turns out not to need
  /// is rejected here rather than argued with at the roadside (#179).
  ///
  /// Reviewing the whole plan at leisure belongs on the route review screen and,
  /// in time, the web planner; this surface is for the one that is wrong now.
  Future<void> _showMarkerPlanPoint(MarkerPlanPoint point) async {
    final manual = point.source == MarkerPlanPointSource.manual;
    final reject = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                point.label,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              if (point.detail case final detail?) ...[
                const SizedBox(height: 6),
                Text(
                  detail,
                  style: const TextStyle(color: TecColors.textMuted),
                ),
              ],
              if (widget.canEditRoute) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  key: const Key('reject-marker-plan-point'),
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  icon: const Icon(Icons.block_outlined),
                  label: Text(
                    manual
                        ? 'Remove this added position'
                        : 'Not needed — reject for this route',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (reject != true || !mounted) return;
    await _rejectMarkerPlanPoint(point);
  }

  Future<void> _rejectMarkerPlanPoint(MarkerPlanPoint point) async {
    final route = _route;
    if (route == null || !widget.canEditRoute) return;
    final updated = route.withMarkerReview(
      point.source == MarkerPlanPointSource.manual
          ? route.markerReview.restoring(point.id)
          : route.markerReview.rejecting(point.toReviewPoint()),
    );
    // A stop this rider skipped is theirs alone, so what is saved and published
    // is the route that still has it.
    final shared = _unskippedRoute?.withMarkerReview(updated.markerReview);
    await widget.routeStore.saveActiveRoute(shared ?? updated);
    if (!mounted) return;
    setState(() {
      _route = updated;
      _unskippedRoute = shared;
    });
    await _syncMapLibreSources();
    widget.onRouteChanged?.call(updated);
    widget.onRouteCommitted?.call(shared ?? updated);
    _showMessage(
      point.source == MarkerPlanPointSource.manual
          ? '${point.label}: removed from the marker plan.'
          : '${point.label}: rejected for this route.',
    );
  }

  DestinationRoutePlanner get _destinationRoutePlanner =>
      widget.destinationRoutePlanner ?? _defaultDestinationRoutePlanner;

  RouteGeometryEnricher get _routeGeometryEnricher =>
      widget.routeGeometryEnricher ?? _defaultRouteGeometryEnricher;

  ImportedTrackMatcher get _importedTrackMatcher =>
      widget.importedTrackMatcher ?? _defaultImportedTrackMatcher;

  @override
  void initState() {
    super.initState();
    _chargingRefresh = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted &&
          _fuelPreference?.value.isElectric == true &&
          !_mapRenderingPaused) {
        _scheduleFuelPriceRefresh(immediate: true);
      }
    });
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _mapRenderingPaused =
        lifecycle != null && mapLibreSourceUpdatesShouldPause(lifecycle);
    // Restored from the shell, which outlives a tab change: see the field
    // comments on RideMapFeature (#282).
    _dismissedEnforcementAlertId = widget.dismissedEnforcementAlertId;
    _routeStartConnector = widget.initialRouteStartConnector;
    _routingClient = http.Client();
    _rainRadarService =
        widget.rainRadarService ??
        RainRadarLayerService(client: _routingClient);
    DiscoveryLayerPreferences.archiveChanges.addListener(_archiveChanged);
    RainRadarLayerPreference.changes.addListener(_loadRainRadarPreference);
    _suggestionQueue = DiscoverySuggestionQueue.openDefault();
    _suggestionConfiguration =
        DiscoverySuggestionConfiguration.fromEnvironment();
    unawaited(_openPersonalPoiStore());
    if (widget.hostChrome != null) unawaited(_openPassportStore());
    _chromeStateMachine.update(
      at: _navigationFix?.recordedAt ?? DateTime.now(),
      speedMetersPerSecond: _navigationFix?.speedMetersPerSecond,
      hasRide: widget.hostChrome == null,
      rideStarted: widget.rideStarted || widget.isNavigating,
    );
    final routingConfiguration = RoutingConfiguration.fromEnvironment();
    // Preferences the OSRM driving profile cannot express are sent to the same
    // Valhalla motorcycle service the web planner uses, by the same rule, so the
    // two surfaces agree about what a preference means (#182).
    _roadRoutingService =
        widget.roadRoutingService ??
        PreferenceAwareRoadRoutingService(
          osrm: OsrmRoadRoutingService(
            client: _routingClient,
            baseUrl: routingConfiguration.routingBaseUrl,
          ),
          motorcycle: ValhallaMotorcycleRoutingService(
            client: _routingClient,
            routeUrl: routingConfiguration.motorcycleRoutingUrl,
          ),
        );
    final routeVerifier = widget.roadRoutingService == null
        ? RouteVerifier.production(
            client: _routingClient,
            configuration: routingConfiguration,
          )
        : null;
    _routeVerifier = routeVerifier;
    _planningRoutingService = routeVerifier == null
        ? _roadRoutingService
        : VerifiedRoadRoutingService(
            routing: _roadRoutingService,
            verifier: routeVerifier,
          );
    _defaultDestinationRoutePlanner = DestinationRoutePlanner(
      loadBikeProfile: BikeProfileStore.load,
      searchService: buildDestinationSearchService(
        client: _routingClient,
        configuration: routingConfiguration,
      ),
      routingService: _planningRoutingService,
    );
    _defaultRouteGeometryEnricher = RouteGeometryEnricher(
      routingService: _planningRoutingService,
    );
    // Valhalla, not OSRM: the configured OSRM demo server caps `/match` at ten
    // trace coordinates, so this path returned 400 for every import ever
    // attempted (#575). Valhalla's limit is 200 km of path, which a long track
    // is split to fit, and it already serves speed limits and motorcycle
    // routing here.
    _defaultImportedTrackMatcher = ValhallaImportedTrackMatcher(
      client: _routingClient,
      traceUrl: routingConfiguration.trackMatchingUrl,
    );
    _ownsSpeedLimitDisplay = widget.speedLimitDisplay == null;
    _speedLimitDisplay =
        widget.speedLimitDisplay ?? SpeedLimitDisplayController.inMemory();
    _groupPipBridge = GroupPipBridge();
    _mapLibreOfflineManager =
        widget.mapLibreOfflineManager ?? _offlineManagerFor(_basemap);
    widget.currentPosition?.addListener(_onPositionChanged);
    widget.navigationPosition?.addListener(_onPositionChanged);
    // A fix already there when the map mounts is never announced to the
    // listener, so the zoom would start without its speed (#936).
    if (_navigationFix case final fix? when fix.speedMetersPerSecond != null) {
      _speedZoomGovernor.update(
        speedMetersPerSecond: fix.speedMetersPerSecond!,
        at: fix.recordedAt,
      );
    }
    _recordLocalTrail(_effectivePosition, _navigationFix?.recordedAt);
    if (_effectivePosition case final initialPoint?) {
      _localTravelDirection.update(
        point: initialPoint,
        at: _navigationFix?.recordedAt ?? DateTime.now(),
        headingDegrees: _navigationFix?.headingDegrees,
        speedMetersPerSecond: _navigationFix?.speedMetersPerSecond,
        accuracyMeters: _navigationFix?.accuracyMeters ?? 0,
      );
    }
    widget.overlayMarkers?.addListener(_onOverlayDataChanged);
    widget.riderTrails?.addListener(_onOverlayDataChanged);
    widget.rejoinNavigationRoute?.addListener(_onRejoinNavigationRouteChanged);
    _hadExternalRejoinRoute = _externalRejoinRoute != null;
    widget.leaderStatus?.addListener(_onGroupPipDataChanged);
    widget.junctionMarkerOverlay?.addListener(_onJunctionMarkerChanged);
    widget.enforcementAlert?.addListener(_onEnforcementAlertChanged);
    widget.globalRideHeatmap?.addListener(_onGlobalRideHeatmapChanged);
    _rejoinProgressGeometry = _rejoinProgressTracker.update(
      _rejoinRoute,
      _effectivePosition,
    );
    // The app-level AnimatedBuilder already listens to this shared controller.
    // Starting the lookup here used to notify that ancestor while its
    // FutureBuilder was still constructing this map (#485).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _observeSpeedLimit(_navigationFix);
    });
    _watchBasemapViewLoad();
    _markerOverviewVisible =
        widget.junctionMarkerOverlay?.value?.isLocalMarker ?? false;
    widget.cockpitBridge?._attach(this);
    _loadPersistedRoute();
    unawaited(_openPersonalRideHeatmap());
    unawaited(_loadDiscoveryCatalogue());
    unawaited(_loadRainRadarPreference());
    unawaited(_loadRiderSettings());
    _maybeHandleChangeRouteRequest();
    _maybeHandleCircularRideRequest();
    _maybeHandleEditRouteRequest();
    _maybeHandleFuelStopRequest();
  }

  @override
  void didUpdateWidget(RideMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cockpitBridge != widget.cockpitBridge) {
      oldWidget.cockpitBridge?._detach(this);
      widget.cockpitBridge?._attach(this);
    }
    _refreshCockpit();
    if (oldWidget.changeRouteRequestToken != widget.changeRouteRequestToken) {
      _maybeHandleChangeRouteRequest();
    }
    if (oldWidget.circularRideRequestToken != widget.circularRideRequestToken) {
      _maybeHandleCircularRideRequest();
    }
    if (oldWidget.editRouteRequestToken != widget.editRouteRequestToken) {
      _maybeHandleEditRouteRequest();
    }
    if (oldWidget.fuelStopRequestToken != widget.fuelStopRequestToken) {
      _maybeHandleFuelStopRequest();
    }
    if (oldWidget.globalRideHeatmap != widget.globalRideHeatmap) {
      oldWidget.globalRideHeatmap?.removeListener(_onGlobalRideHeatmapChanged);
      widget.globalRideHeatmap?.addListener(_onGlobalRideHeatmapChanged);
      _scheduleGlobalHeatmapRefresh();
    }
    if (oldWidget.currentPosition != widget.currentPosition) {
      oldWidget.currentPosition?.removeListener(_onPositionChanged);
      widget.currentPosition?.addListener(_onPositionChanged);
    }
    if (oldWidget.navigationPosition != widget.navigationPosition) {
      oldWidget.navigationPosition?.removeListener(_onPositionChanged);
      widget.navigationPosition?.addListener(_onPositionChanged);
    }
    if (oldWidget.overlayMarkers != widget.overlayMarkers) {
      oldWidget.overlayMarkers?.removeListener(_onOverlayDataChanged);
      widget.overlayMarkers?.addListener(_onOverlayDataChanged);
    }
    if (oldWidget.riderTrails != widget.riderTrails) {
      oldWidget.riderTrails?.removeListener(_onOverlayDataChanged);
      widget.riderTrails?.addListener(_onOverlayDataChanged);
    }
    if (oldWidget.rejoinNavigationRoute != widget.rejoinNavigationRoute) {
      oldWidget.rejoinNavigationRoute?.removeListener(
        _onRejoinNavigationRouteChanged,
      );
      widget.rejoinNavigationRoute?.addListener(
        _onRejoinNavigationRouteChanged,
      );
      _onRejoinNavigationRouteChanged();
    }
    if (oldWidget.leaderStatus != widget.leaderStatus) {
      oldWidget.leaderStatus?.removeListener(_onGroupPipDataChanged);
      widget.leaderStatus?.addListener(_onGroupPipDataChanged);
      _onGroupPipDataChanged();
    }
    if (oldWidget.junctionMarkerOverlay != widget.junctionMarkerOverlay) {
      oldWidget.junctionMarkerOverlay?.removeListener(_onJunctionMarkerChanged);
      widget.junctionMarkerOverlay?.addListener(_onJunctionMarkerChanged);
      _onJunctionMarkerChanged();
    }
    if (oldWidget.enforcementAlert != widget.enforcementAlert) {
      oldWidget.enforcementAlert?.removeListener(_onEnforcementAlertChanged);
      widget.enforcementAlert?.addListener(_onEnforcementAlertChanged);
      _onEnforcementAlertChanged();
    }
    if (oldWidget.localMarkerOutline != widget.localMarkerOutline) {
      // A handover changes the local rider's shape without moving them, and the
      // position source is otherwise only rewritten when they do (#845).
      _scheduleMapLibreSync(position: true);
    }
    if (oldWidget.isNavigating != widget.isNavigating ||
        oldWidget.rideStarted != widget.rideStarted ||
        (oldWidget.hostChrome == null) != (widget.hostChrome == null)) {
      _chromeStateMachine.update(
        at: _navigationFix?.recordedAt ?? DateTime.now(),
        speedMetersPerSecond: _navigationFix?.speedMetersPerSecond,
        hasRide: widget.hostChrome == null,
        rideStarted: widget.rideStarted || widget.isNavigating,
      );
      // The discovery layers are drawn only while the rider is not navigating
      // (#846), so the native sources have to follow the change.
      _scheduleMapLibreSync(overlays: true);
    }
    if (oldWidget.speedLimitDisplay != widget.speedLimitDisplay) {
      if (_ownsSpeedLimitDisplay) _speedLimitDisplay.dispose();
      _ownsSpeedLimitDisplay = widget.speedLimitDisplay == null;
      _speedLimitDisplay =
          widget.speedLimitDisplay ?? SpeedLimitDisplayController.inMemory();
      _observeSpeedLimit(_navigationFix);
    }
    _watchBasemapViewLoad();
  }

  /// Starts the clock on the platform view for a style it has not been given
  /// before.
  ///
  /// Guarded on the style string so a rebuild does not restart the window, and
  /// so a style change starts over rather than inheriting the previous style's
  /// verdict.
  void _watchBasemapViewLoad() {
    if (_observedBasemapStyle == widget.mapStyleString) return;
    _observedBasemapStyle = widget.mapStyleString;
    _basemapViewLoadWatchdog?.cancel();
    _basemapViewLoadWatchdog = null;
    _basemapViewLoadedStyle = false;
    _basemapViewLoadTimedOut = false;
    _basemapTilesReachable = null;
    _mapLibreLayerPreparationFailed = false;
    _flutterVectorFallbackReady = false;
    _flutterVectorFallbackStyle = null;
    // Nothing to wait for. Either there is no platform view on this path, or
    // the style never arrived and the badge already says which.
    if (!_usesMapLibreRenderer ||
        widget.mapStyleOutcome == MapStyleOutcome.unavailable ||
        widget.mapStyleOutcome == MapStyleOutcome.unconfigured) {
      return;
    }
    _basemapViewLoadWatchdog = Timer(_basemapViewLoadWindow, () {
      if (!mounted || _basemapViewLoadedStyle) return;
      setState(() => _basemapViewLoadTimedOut = true);
    });
  }

  @override
  void dispose() {
    widget.cockpitBridge?._detach(this);
    _saveProgressCheckpoint(force: true);
    WidgetsBinding.instance.removeObserver(this);
    _downloadCancellation?.cancel();
    widget.currentPosition?.removeListener(_onPositionChanged);
    widget.navigationPosition?.removeListener(_onPositionChanged);
    widget.overlayMarkers?.removeListener(_onOverlayDataChanged);
    widget.riderTrails?.removeListener(_onOverlayDataChanged);
    widget.rejoinNavigationRoute?.removeListener(
      _onRejoinNavigationRouteChanged,
    );
    widget.leaderStatus?.removeListener(_onGroupPipDataChanged);
    widget.junctionMarkerOverlay?.removeListener(_onJunctionMarkerChanged);
    widget.enforcementAlert?.removeListener(_onEnforcementAlertChanged);
    _mapLibreController?.onFeatureTapped.remove(_onMapLibreFeatureTapped);
    _mapLibreController?.removeListener(_scheduleCameraFramingRefresh);
    _mapController.dispose();
    _navigationGuidance.dispose();
    _riderSpeedStalenessTimer?.cancel();
    _riderSpeedStalenessTimer = null;
    _riderStoppedTimer?.cancel();
    _riderStoppedTimer = null;
    _basemapViewLoadWatchdog?.cancel();
    _basemapViewLoadWatchdog = null;
    _alertSentTimer?.cancel();
    _riderSpeed.dispose();
    _mapBearing.dispose();
    RainRadarLayerPreference.changes.removeListener(_loadRainRadarPreference);
    _rainRadarTimer?.cancel();
    _rainRadarStatus.dispose();
    _finishAutoRide(announce: false);
    _ownRainLock?.dispose();
    _ownHandlebarPreferences?.dispose();
    if (_ownsSpeedLimitDisplay) _speedLimitDisplay.dispose();
    _personalRideHeatmap?.removeListener(_onPersonalRideHeatmapChanged);
    if (_ownsPersonalRideHeatmap) _personalRideHeatmap?.dispose();
    widget.globalRideHeatmap?.removeListener(_onGlobalRideHeatmapChanged);
    _globalHeatmapDebounce?.cancel();
    _fuelPriceDebounce?.cancel();
    _chargingRefresh?.cancel();
    _chromeTickTimer?.cancel();
    _chromeTickTimer = null;
    DiscoveryLayerPreferences.archiveChanges.removeListener(_archiveChanged);
    unawaited(_passports?.close());
    if (_personalPoiStore != null) {
      unawaited(_personalPoiStore!.close());
      _personalPoiStore = null;
    }
    _fuelPreference?.removeListener(_onFuelPreferenceChanged);
    unawaited(_groupPipBridge.dispose());
    _routingClient.close();
    if (widget.disposeOfflineTileCache) widget.offlineTileCache.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state != AppLifecycleState.resumed) {
      _saveProgressCheckpoint(force: true);
    }
    // The system may end the app from here without another word.
    if (state == AppLifecycleState.paused) {
      if (_autoRideSnapshot(complete: false) case final ride?) {
        _saveAutoRide(ride, announce: false);
      }
    }
    final wasPaused = _mapRenderingPaused;
    _mapRenderingPaused = mapLibreSourceUpdatesShouldPause(state);
    final controller = _mapLibreController;
    if (controller != null && wasPaused != _mapRenderingPaused) {
      unawaited(
        _setMapLibreRenderingPaused(controller, paused: _mapRenderingPaused),
      );
    }
    if (!wasPaused && _mapRenderingPaused && !_usesMapLibreRenderer) {
      try {
        // The iOS fallback map may be midway through an animated follow when
        // focus is lost. Stop its ticker before frames are suspended; leaving
        // it active makes every later background trip retain more camera work.
        _mapController.stopAnimationRaw();
      } on Object {
        // The first lifecycle notification can beat map attachment.
      }
    }
    // One coalesced refresh catches the phone map up with every position and
    // overlay change received while iOS kept the Dart process in the background.
    if (wasPaused && !_mapRenderingPaused) {
      _backgroundNavigationRefreshGate.reset();
      _lastHandledNavigationFix = null;
      _lastHandledCurrentPosition = null;
      _onPositionChanged();
      // A post-frame callback does not request a frame by itself. Rebuild the
      // retained Flutter map with the latest background fix and guarantee the
      // catch-up camera command has a frame on which to run.
      if (mounted) setState(() {});
      _scheduleMapLibreSync(progress: true, position: true, overlays: true);
      if (_rainRadarVisible) unawaited(_refreshRainRadar());
      _scheduleCameraFramingRefresh();
      if (_navigationMode && _effectivePosition != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_followNavigationCamera(force: true));
        });
      }
    }
  }

  Future<void> _setMapLibreRenderingPaused(
    ml.MapLibreMapController controller, {
    required bool paused,
  }) async {
    try {
      if (paused) {
        await controller.pauseMap();
      } else {
        await controller.resumeMap();
      }
    } on Object catch (error) {
      // The platform view may finish disposal while a lifecycle notification
      // is crossing the channel. There is nothing left to pause in that case.
      if (kDebugMode) {
        debugPrint('Could not ${paused ? 'pause' : 'resume'} MapLibre: $error');
      }
    }
  }

  void _onEnforcementAlertChanged() {
    // A dismissal lasts only for this uninterrupted approach. GPS/provider
    // updates can briefly clear a camera and later arm the same catalogue ID;
    // retaining the old dismissal hid the popup while the independent speech
    // edge announced it again.
    if (widget.enforcementAlert?.value == null &&
        _dismissedEnforcementAlertId != null &&
        mounted) {
      setState(() => _dismissedEnforcementAlertId = null);
    }
  }

  Future<void> _loadPersistedRoute() async {
    try {
      await _readPersistedRoute();
    } finally {
      if (!_persistedRouteRead.isCompleted) _persistedRouteRead.complete();
    }
  }

  /// Completes once the stored route has been read, found or not, so a request
  /// that arrives with the map — Edit route, say — acts on the route the rider
  /// confirmed rather than on the empty map before it loads (#847).
  final Completer<void> _persistedRouteRead = Completer<void>();

  Future<void> _readPersistedRoute() async {
    try {
      final planned = await widget.routeStore.loadActiveRoute();
      try {
        _progressPreferences = await SharedPreferences.getInstance();
      } on Object {
        /* Checkpoint storage must not prevent route loading. */
      }
      if (!mounted) return;
      final skipped = planned == null ? null : _savedSkip(planned);
      final route = skipped ?? planned;
      if (route != null) {
        final saved = _progressPreferences?.getString(_progressCheckpointKey);
        if (saved != null) {
          try {
            _routeProgressTracker.restore(
              route,
              Map<String, Object?>.from(jsonDecode(saved) as Map),
            );
          } on Object {
            /* Ignore a damaged checkpoint, keep the route usable. */
          }
        }
      }
      setState(() {
        _route = route;
        _unskippedRoute = skipped == null ? null : planned;
        _mainRouteGuidanceFloorMeters = null;
        _setRouteStartConnector(null);
        _rejoinProgressTracker.reset();
        _rejoinProgressGeometry = _rejoinProgressTracker.update(
          _externalRejoinRoute,
          _effectivePosition,
        );
        _progressGeometry = _routeProgressTracker.update(
          route,
          _effectivePosition,
          recordedAt: _navigationFix?.recordedAt,
          accuracyMeters: _navigationFix?.accuracyMeters,
        );
        // Riding without a GPX is a first-class mode (#124), so following the
        // rider is driven by position and heading alone. A route changes what is
        // drawn, never whether the camera tracks the bike.
        _navigationMode = _isMoving && !_markerOverviewVisible;
        // A route load reframes the map, so any viewport follow mode had is gone.
        _releaseNavigationViewport();
        // Once we have a position, keep the map canvas at its navigation size.
        // Tying this to the instantaneous speed made the AppBar appear briefly
        // whenever a GPS update arrived while stopped.
        //
        // Only for a rider who is actually going somewhere, though. This
        // canvas takes the whole screen and the AppBar with it — the search
        // field, the layer menu, Settings — and it used to do that anywhere the
        // app knew where the rider was. Free roam therefore lost its entire top
        // band the moment location was granted, which is why the
        // discovery-layer menu "does not appear most of the time" (#572, #593)
        // and why there was no way to anything else from there (#600). A rider
        // standing still on a map with no route is not navigating.
        _navigationCanvasActive =
            _effectivePosition != null && (widget.isNavigating || _isMoving);
        _initialCameraPositioned = false;
        _loading = false;
      });
      _updateNavigationGuidance(_effectivePosition);
      _refreshCockpit();
      widget.onRouteChanged?.call(route);
      unawaited(_publishGroupPipSnapshot());
      if (_navigationMode) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_followNavigationCamera());
        });
      }
      if (_markerOverviewVisible) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_showMarkerOverview());
        });
      }
      // A route loaded on a standing bike frames the whole route, not the rider,
      // so the way back has to be offered from the first frame (#133).
      _scheduleCameraFramingRefresh();
      unawaited(_prepareOfflineRoute());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  /// Loads the three things the map's optional layers need.
  ///
  /// **Each independently.** This was one `Future.wait` behind a swallowing
  /// `catch`, and `Future.wait` fails the moment any single future does — so a
  /// failed discovery-catalogue read applied *none* of the three results. The
  /// cafés vanished, the discovery layers vanished, and
  /// `_discoveryLayerPreferences` stayed null, which turned every toggle in the
  /// layer sheet into a `?.` no-op that neither persisted nor redrew. Nothing
  /// was logged and nothing was said, so it read as "the menu does nothing"
  /// (#596, and half of #593).
  ///
  /// They have no dependency on one another. A discovery read that fails must
  /// not cost a rider their cafés, and must certainly not cost them the layer
  /// preferences they already set.
  Future<void> _loadDiscoveryCatalogue() async {
    final failures = <String>[];

    Future<void> load(String what, Future<void> Function() body) async {
      try {
        await body();
      } on Object catch (error) {
        failures.add(what);
        if (kDebugMode) debugPrint('Could not load $what: $error');
      }
    }

    await Future.wait([
      load('the discovery layers', () async {
        final catalogue =
            await (widget.discoveryCatalogueLoader ??
                MotorcycleDiscoveryCatalogue.loadAsset)();
        if (!mounted) return;
        setState(() => _discoveryCatalogue = catalogue);
      }),
      load('the biker café layer', () async {
        final catalogue =
            await (widget.bikerPlaceCatalogueLoader ??
                BikerPlaceCatalogue.loadAsset)();
        if (!mounted) return;
        setState(() => _bikerPlaceCatalogue = catalogue);
      }),
      load('the Bike + Brew archive', () async {
        final archive = await BikerPlaceCatalogue.loadArchive();
        if (mounted) setState(() => _archive = archive);
      }),
      load('the saved layer choices', () async {
        final preferences = await DiscoveryLayerPreferences.load();
        if (!mounted) return;
        setState(() {
          _discoveryLayerPreferences = preferences;
          _enabledDiscoveryCategories
            ..clear()
            ..addAll(preferences.categories);
          _bikerCafesVisible = preferences.bikerCafesVisible;
          _fuelStationsVisible = preferences.fuelStationsVisible;
        });
      }),
      load('the fuel station layer', () async {
        final catalogue = await FuelStationCatalogue.shared();
        final preference = await FuelPreferenceController.shared();
        if (!mounted) return;
        _fuelPreference?.removeListener(_onFuelPreferenceChanged);
        preference.addListener(_onFuelPreferenceChanged);
        setState(() {
          _fuelStationCatalogue = catalogue;
          _fuelPreference = preference;
        });
      }),
    ]);

    if (!mounted) return;
    // Said rather than swallowed. A layer that cannot be drawn, or a choice
    // that cannot be saved, is something the rider is entitled to know about
    // rather than discover by a toggle doing nothing.
    if (failures.isNotEmpty) {
      setState(() => _discoveryLayerFailures = List.unmodifiable(failures));
    }
    _scheduleMapLibreSync(overlays: true);
    setState(() => _discoveryLoaded = true);
    unawaited(_refreshRemoteDiscoveryOverlays());
  }

  Future<void> _refreshRemoteDiscoveryOverlays() async {
    final apiOrigin = _suggestionConfiguration.apiOrigin;
    final anchor = _effectivePosition;
    if (apiOrigin == null || anchor == null) return;
    try {
      final uri = apiOrigin
          .resolve('/api/v1/discovery/features')
          .replace(
            queryParameters: {
              'include_removals': 'true',
              'min_lat': (anchor.latitude - 2.0)
                  .clamp(-90.0, 90.0)
                  .toStringAsFixed(4),
              'max_lat': (anchor.latitude + 2.0)
                  .clamp(-90.0, 90.0)
                  .toStringAsFixed(4),
              'min_lon': (anchor.longitude - 2.0)
                  .clamp(-180.0, 180.0)
                  .toStringAsFixed(4),
              'max_lon': (anchor.longitude + 2.0)
                  .clamp(-180.0, 180.0)
                  .toStringAsFixed(4),
            },
          );
      final response = await _routingClient
          .get(uri)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200 || !mounted) return;
      final merged = DiscoveryOverlayMerger.merge(
        bundled: _discoveryCatalogue,
        bikerPlaces: _bikerPlaceCatalogue,
        remoteGeoJson: response.body,
      );
      if (!mounted) return;
      setState(() {
        _discoveryCatalogue = merged.catalogue;
        _bikerPlaceCatalogue = merged.bikerPlaces;
        _passportTargets = null;
      });
      _scheduleMapLibreSync(overlays: true);
    } on Object {
      // Offline or unreachable relay falls back silently to bundled assets.
    }
  }

  Future<void> _openPersonalRideHeatmap() async {
    try {
      final supplied = widget.personalRideHeatmap;
      final store = widget.completedRideStore;
      // Direct RideMapScreen embedders and focused tests do not implicitly open
      // platform storage. Production supplies the app's archive explicitly.
      if (supplied == null && store == null) return;
      final controller =
          supplied ?? await PersonalRideHeatmapController.load(store: store!);
      if (!mounted) {
        if (supplied == null) controller.dispose();
        return;
      }
      _ownsPersonalRideHeatmap = supplied == null;
      _personalRideHeatmap = controller;
      if (_discoveryViewportCorners case final corners?) {
        controller.setViewport(corners);
      }
      controller.addListener(_onPersonalRideHeatmapChanged);
      setState(() {});
      _scheduleMapLibreSync(overlays: true);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('Could not read personal ride heatmap: $error');
      }
    }
  }

  void _onPersonalRideHeatmapChanged() {
    if (!mounted || _mapRenderingPaused) return;
    setState(() {});
    _scheduleMapLibreSync(overlays: true);
  }

  PersonalRideHeatmap get _visiblePersonalHeatmap {
    final controller = _personalRideHeatmap;
    return controller?.visible == true
        ? controller!.visibleHeatmap
        : PersonalRideHeatmap.empty;
  }

  GlobalHeatmapSnapshot get _visibleGlobalHeatmap {
    final controller = widget.globalRideHeatmap;
    return controller?.visible == true
        ? controller!.snapshot
        : GlobalHeatmapSnapshot.empty;
  }

  List<CircularRideHeatCell> get _personalCircularHeatCells => [
    for (final cell in _personalRideHeatmap?.heatmap.cells ?? const [])
      CircularRideHeatCell(point: cell.centre, weight: cell.weight),
  ];

  List<CircularRideHeatCell> get _globalCircularHeatCells => [
    for (final cell in widget.globalRideHeatmap?.snapshot.cells ?? const [])
      CircularRideHeatCell(point: cell.point, weight: cell.weight),
  ];

  Future<void> _togglePersonalRideHeatmap() async {
    final controller = _personalRideHeatmap;
    if (controller == null) {
      _showMessage('The saved-ride layer is still loading.');
      return;
    }
    try {
      await controller.setVisible(!controller.visible);
    } on Object catch (error) {
      _showMessage('Could not read saved ride coverage: $error');
      return;
    }
    if (!mounted || !controller.visible) return;
    final cells = controller.heatmap.cells.length;
    _showMessage(
      cells == 0
          ? 'Personal rides is on. No travelled tracks are saved yet.'
          : 'Personal rides is on · $cells covered area${cells == 1 ? '' : 's'}.',
    );
  }

  void _onGlobalRideHeatmapChanged() {
    if (!mounted || _mapRenderingPaused) return;
    setState(() {});
    _scheduleMapLibreSync(overlays: true);
  }

  Future<void> _toggleGlobalRideHeatmap() async {
    final controller = widget.globalRideHeatmap;
    if (controller == null) {
      _showMessage('The global rides service is not configured in this build.');
      return;
    }
    await controller.setVisible(!controller.visible);
    if (!controller.visible) return;
    _showMessage(
      'Global rides shows thresholded public coverage. Viewing it does not share your rides.',
    );
    _scheduleGlobalHeatmapRefresh(immediate: true);
  }

  void _scheduleGlobalHeatmapRefresh({bool immediate = false}) {
    _globalHeatmapDebounce?.cancel();
    final controller = widget.globalRideHeatmap;
    final corners = _discoveryViewportCorners;
    if (controller?.visible != true || corners == null || corners.length < 2) {
      return;
    }
    _globalHeatmapDebounce = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 450),
      () {
        final west = math.min(corners[0].longitude, corners[1].longitude);
        final east = math.max(corners[0].longitude, corners[1].longitude);
        final south = math.min(corners[0].latitude, corners[1].latitude);
        final north = math.max(corners[0].latitude, corners[1].latitude);

        unawaited(
          controller!.refresh(
            west: west,
            south: south,
            east: east,
            north: north,
            zoom: _lastViewportZoom.round().clamp(6, 18),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _recordBottomChromeHeight();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final markerOverlay = widget.junctionMarkerOverlay?.value;
    final localMarkerOverlay = markerOverlay?.isLocalMarker == true
        ? markerOverlay
        : null;
    final markerOverviewActive = localMarkerOverlay != null;
    // Once navigation has started, retain the full map canvas through brief
    // traffic-light or GPS speed dips. Switching the AppBar in and out changes
    // the platform map's size and was the main source of visible flashing.
    // Not route-gated (#124): a ride with no GPX gets the same riding canvas.
    final hideChrome = _navigationCanvasActive || markerOverviewActive;
    // Notches, rounded corners and the home indicator are respected in every
    // orientation, with or without the AppBar. Scaffold already removes the
    // padding it consumed itself, so what is left is what the overlays owe.
    final safeInsets = MediaQuery.paddingOf(context);
    // Read once: it decides the title, three of the actions, the tail of the
    // row and the bottom band, and reading it in five places invites them to
    // disagree.
    final hostChrome = widget.hostChrome;
    final overlayLeft = safeInsets.left;
    final overlayRight = safeInsets.right;
    // Free Roam's bar, while it is up, is not the overlays' space (#573, #600).
    // One inset rather than a per-control offset, because the camera's
    // bottom-chrome fraction (#105) measures this band too and has to agree with
    // what is drawn in it.
    final overlayBottom = _overlayBottomInsetPixels;
    // Only the ride menu reaches the upper band (#125), and it still owes the
    // notch and the status bar their space.
    final overlayTop = safeInsets.top;
    // The group mini-map owns its own ValueListenableBuilder below. This
    // avoids relying on a parent platform-map rebuild to notice rider updates,
    // which left the portrait mini-map absent in the live simulator.
    final canShowGroupMiniMap =
        widget.showGroupMiniMap &&
        widget.overlayMarkers != null &&
        !markerOverviewActive;
    // Portrait stands it on the trailing end of the dock, beside the rider's
    // marker rather than under it even on a 360 point phone.
    // Landscape stops short of the rider's own marker on the smallest phone,
    // and is as wide as Leave and Riders under it. The card is 24 taller than
    // this for the rider count on its foot.
    final groupMiniMapWidth = landscape ? 188.0 : 132.0;
    final groupMiniMapHeight = landscape ? 92.0 : 96.0;
    // An active ride supplies its own named destination menu, and Free Roam has
    // the map's. Whatever else is hidden, one of the two is on screen or the map
    // becomes a dead end.
    final showRideMenu = hostChrome != null
        ? !_showHostBar
        : hideChrome && widget.onOpenRideMenu != null;
    // A ride that is not on the navigation canvas yet still has the shell's tabs
    // under it, but the map's own menu needs a way in.
    final showMapMenuPill = hostChrome == null && !hideChrome;
    // A route can contain manoeuvres before the device has a usable location.
    // The guidance banner is only composed into the band while guidance is
    // actually visible, so nothing reserves space for a banner that is absent.
    final routeStartOfferDistance = _routeStartOfferDistance;
    final hasGuidance =
        routeStartOfferDistance == null &&
        widget.isNavigating &&
        _navigationGuidance.value.isVisible;
    // Leaving a ride is a ride-lifecycle action, not a route action (#124).
    // Not gated on the ride having started (#579). Creating a ride by mistake,
    // or changing your mind about a solo one, is an ordinary thing to do, and
    // it used to cost a dig through the ride menu because LEAVE only appeared
    // once the ride was under way. Free roam is unaffected: there is no ride
    // there, so `onLeaveRide` is null and nothing is offered.
    final showLeaveRide = widget.onLeaveRide != null;
    // "Follow me" is the way into the navigation viewport, and it is on screen
    // whenever the camera is not locked into it (#141). The junction overview owns
    // the whole screen while it is up, so nothing is offered underneath it.
    final showFollowMe = _offersFollowMe && !markerOverviewActive;
    _reportRideMenuShown(showRideMenu && !_loading && _loadError == null);
    final interruptInsets = _interruptInsets(
      landscape: landscape,
      safeLeft: overlayLeft,
      safeTop: overlayTop,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _basemap.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? _ErrorState(error: _loadError!, onRetry: _loadPersistedRoute)
            : HandlebarInputScope(
                preferences: _handlebarPreferences,
                onAction: _onHandlebarAction,
                child: RainLockOverlay(
                  controller: _rainLock,
                  sosKey: _sosButtonKey,
                  pillLink: _rainLockLink,
                  child: Stack(
                    children: [
                      _RouteReturnListener(
                        onReturned: () => unawaited(_loadRiderSettings()),
                      ),
                      Positioned.fill(
                        child: Listener(
                          key: _mapViewportKey,
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: _onMapPointerDown,
                          onPointerMove: _onMapPointerMove,
                          onPointerUp: _onMapPointerUp,
                          onPointerCancel: _onMapPointerCancel,
                          onPointerSignal: (_) =>
                              _suppressFollowForMapGesture(),
                          child: _buildMap(),
                        ),
                      ),
                      Positioned.fill(
                        // The riding chrome follows the system text size only as far as
                        // [rideChromeTextScaleCeiling]; the rider's own Riding display
                        // size is the control for going larger than that (#848).
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: rideChromeTextScaleCeiling(
                            widget.ridingDisplaySize,
                          ),
                          // The lock takes a place above the dock and fades
                          // what it switches off.
                          child: ListenableBuilder(
                            listenable: _rainLock,
                            builder: (context, _) {
                              _recordBottomChromeHeight();
                              return _buildRideChrome(
                                landscape: landscape,
                                hideChrome: hideChrome,
                                markerOverviewActive: markerOverviewActive,
                                hasGuidance: hasGuidance,
                                routeStartOfferDistance:
                                    routeStartOfferDistance,
                                showRideMenu: showRideMenu,
                                showLeaveRide: showLeaveRide,
                                showFollowMe: showFollowMe,
                                canShowGroupMiniMap: canShowGroupMiniMap,
                                groupMiniMapWidth: groupMiniMapWidth,
                                groupMiniMapHeight: groupMiniMapHeight,
                                safeLeft: overlayLeft,
                                safeRight: overlayRight,
                                safeTop: overlayTop,
                                safeBottom: overlayBottom,
                              );
                            },
                          ),
                        ),
                      ),
                      // Route entry, and only while the map is still a planning
                      // surface. Once the riding canvas is up there is a rider on a
                      // moving bike behind this card, and a ride with no GPX is a
                      // first-class mode rather than a state to nag about (#124), so
                      // it gives way. Route entry stays reachable from the ride
                      // menu's "Change route" and from the app bar whenever this card
                      // is showing.
                      //
                      // Never in free roam. This card was written for a ride that has
                      // been created and has no route yet — it says so, offering to
                      // "continue to the live group map" — and free roam has no group
                      // and no ride to continue to. It also covers the map, which is
                      // the one thing free roam is: opening the app to a card asking
                      // for a route is the ceremony #600 is about, and the search
                      // field the host brought is directly above it.
                      // The compact pre-start bar in ActiveRideShell sets
                      // `suppressEmptyRoutePrompt: true` so it owns pre-start route
                      // choice without an oversized card obscuring the map.
                      if (!widget.suppressEmptyRoutePrompt &&
                          hostChrome == null &&
                          !hideChrome &&
                          !widget.rideStarted &&
                          _route == null &&
                          !_waitingRoutePromptDismissed)
                        Positioned.fill(
                          child: widget.canEditRoute
                              ? _EmptyRoutePrompt(
                                  importing: _importing,
                                  routing: _routing,
                                  onPlanDestination: _planDestination,
                                  onImport: _importGpx,
                                  onUseStoredRoute: _useStoredRoute,
                                  onLoadDemo: _loadDemoRoute,
                                  onDismiss: _continueWithoutRoute,
                                )
                              : _WaitingForLeaderRoutePrompt(
                                  onDismiss: _continueWithoutRoute,
                                ),
                        ),
                      if (_showHostBar) ...[
                        if (!_loading &&
                            _route == null &&
                            !_isMoving &&
                            !_mapRenderingPaused)
                          Positioned(
                            top: overlayTop + 12,
                            left: overlayLeft + 12,
                            right: overlayRight + 12,
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 460,
                                ),
                                child: _passportBanner(),
                              ),
                            ),
                          ),
                        Positioned(
                          right: overlayRight + hostMapBarMargin,
                          bottom: overlayBottom + 12,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MapCircleButton(
                                key: const Key('free-roam-layers-button'),
                                icon: Icons.layers_outlined,
                                tooltip: 'Map layers',
                                onPressed: () =>
                                    unawaited(_showDiscoveryLayersSheet()),
                              ),
                              if (_effectivePosition != null) ...[
                                const SizedBox(height: 12),
                                MapCircleButton(
                                  key: const Key('free-roam-locate-button'),
                                  icon: Icons.my_location_rounded,
                                  tooltip: 'Centre on my location',
                                  onPressed: _recenterOnEffectivePosition,
                                ),
                              ],
                            ],
                          ),
                        ),
                        Positioned(
                          left: overlayLeft + hostMapBarMargin,
                          right: overlayRight + hostMapBarMargin,
                          bottom: safeInsets.bottom + hostMapBarMargin,
                          child: HostMapBar(
                            search: hostChrome!.title,
                            actions: hostChrome.actions,
                            onMenu: () => unawaited(_openMapMenu()),
                          ),
                        ),
                      ],
                      if (showMapMenuPill)
                        Positioned(
                          left: overlayLeft + TecSize.margin,
                          top: overlayTop + TecSize.margin,
                          child: DecoratedBox(
                            decoration: tecHudPanel,
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                key: const Key('map-layer-actions'),
                                borderRadius: BorderRadius.circular(
                                  TecRadius.card,
                                ),
                                onTap: () => unawaited(_openMapMenu()),
                                child: Semantics(
                                  button: true,
                                  label: 'Route and map menu',
                                  child: const SizedBox(
                                    height: TecSize.control,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.menu_rounded,
                                            size: 22,
                                            color: TecColors.text,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Map menu',
                                            style: TextStyle(
                                              color: TecColors.text,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // An approaching camera or police report, in two parts: a bubble
                      // that announces it and a border that holds for the rest of the
                      // approach (#446). The announcement sits at the top-centre,
                      // clear of the rider marker and the bottom navigation rails.
                      if (widget.enforcementAlert != null)
                        Positioned.fill(
                          child: ValueListenableBuilder<EnforcementAlert?>(
                            valueListenable: widget.enforcementAlert!,
                            builder: (context, alert, _) {
                              if (alert == null ||
                                  alert.hazard.id ==
                                      _dismissedEnforcementAlertId) {
                                return const SizedBox.shrink();
                              }
                              return _EnforcementAlertLayer(
                                // A new hazard gets a new State, so its ten seconds
                                // start again rather than inheriting the last one's.
                                key: ValueKey(alert.hazard.id),
                                alert: alert,
                                distanceUnit: widget.distanceUnit,
                                // Under the turn card, never over it: the camera is
                                // why the rider needs to know which way to go.
                                topInset:
                                    overlayTop +
                                    (landscape || _measuredTurnCardHeight == 0
                                        ? 0
                                        : _measuredTurnCardHeight + 8),
                                leftInset: landscape && widget.isNavigating
                                    ? overlayLeft + rideHudColumnWidth + 10
                                    : 0,
                                rightInset: landscape && widget.isNavigating
                                    ? overlayRight + 82
                                    : 0,
                                onDismiss: () =>
                                    _dismissEnforcementAlert(alert.hazard.id),
                              );
                            },
                          ),
                        ),
                      // Above even that: a rider asking the group for help outranks a
                      // speed camera. Critical only - "Need fuel" must not blank the
                      // map at 60 mph (#151) - and transient, so it never becomes a
                      // permanent surface anywhere, let alone in the upper band
                      // (#104). The persistent row in the bottom band is what survives
                      // it being closed.
                      if (widget.quickMessageAlerts != null)
                        // Between the turn card and the dock rather than filling the
                        // screen. Opaque and full-bleed, it covered SOS and LEAVE and
                        // absorbed every tap, so a rider could neither leave nor call
                        // for help until they had cleared each interrupting message -
                        // one tap per message (#177).
                        Positioned.fill(
                          left: interruptInsets.left,
                          top: interruptInsets.top,
                          bottom: interruptInsets.bottom,
                          child:
                              ValueListenableBuilder<
                                List<RideQuickMessageAlert>
                              >(
                                valueListenable: widget.quickMessageAlerts!,
                                builder: (context, alerts, _) {
                                  final alert = _interruptingQuickMessage(
                                    alerts,
                                  );
                                  if (alert == null) {
                                    return const SizedBox.shrink();
                                  }
                                  return _QuickMessageInterruptOverlay(
                                    alert: alert,
                                    distanceUnit: widget.distanceUnit,
                                    acknowledging:
                                        _acknowledgingQuickMessageId ==
                                        alert.message.eventId,
                                    onAcknowledge:
                                        widget.onAcknowledgeQuickMessage == null
                                        ? null
                                        : () => unawaited(
                                            _acknowledgeQuickMessage(
                                              alert.message,
                                            ),
                                          ),
                                    onDismiss: () {
                                      final id = alert.message.eventId;
                                      setState(
                                        () => _dismissedQuickMessageInterrupts
                                            .add(id),
                                      );
                                      widget.onDismissQuickMessageInterrupt
                                          ?.call(id);
                                    },
                                  );
                                },
                              ),
                        ),
                      if (_circularRideGenerationStage case final stage?)
                        Positioned.fill(
                          child: _CircularRideGenerationOverlay(
                            stage: stage,
                            onCancel: _cancelCircularRideGeneration,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  /// Every persistent map overlay, anchored clear of the road ahead.
  ///
  /// Two surfaces, whatever is going on: the next turn, with the speed beside
  /// it, and the [RideDock]. Portrait puts them at the top and the bottom;
  /// landscape at the top and bottom of one left-hand column. Everything between
  /// them is map.
  ///
  /// Alerts are the exception and they stand on the dock, because they are
  /// there to be acted on and leave when they have been. [RideHudLayout] gives
  /// the dock its height before anything else is laid out, so no number of
  /// simultaneous overlays can cover or move a target (#89, #142).
  Widget _buildRideChrome({
    required bool landscape,
    required bool hideChrome,
    required bool markerOverviewActive,
    required bool hasGuidance,
    required double? routeStartOfferDistance,
    required bool showRideMenu,
    required bool showLeaveRide,
    required bool showFollowMe,
    required bool canShowGroupMiniMap,
    required double groupMiniMapWidth,
    required double groupMiniMapHeight,
    required double safeLeft,
    required double safeRight,
    required double safeTop,
    required double safeBottom,
  }) {
    Widget compose(
      LeaderRideStatus? leaderStatus,
      List<MapOverlayMarker> overlays,
      List<RideQuickMessageAlert> quickMessages,
    ) {
      final chromeVisibility = RideChromeVisibility.forMode(
        _chromeStateMachine.mode,
        isLeader: widget.onLeaderBroadcast != null,
        // Reached only while the overview is on for this rider, and it is on by
        // default for the leader and the TEC alone. So "on" at a standstill is
        // the role or the choice, and on the move it has to be the choice.
        isTailEndCharlie: widget.showGroupMiniMap,
        userPinnedMiniMap: widget.groupMiniMapPinned,
        mapHeadingDegrees: _mapBearing.value,
      );
      // At most one quick-message row, ever (#151). A group can raise several at
      // once, and three stacked rows would undo the band #125 and #133 spent the
      // day emptying - so the most urgent one is on screen with a count of what
      // is behind it, and acknowledging it reveals the next. The band therefore
      // grows by one row at its worst, not by one row per rider.
      final quickMessage = _presentedQuickMessage(quickMessages);
      final urgent = <Widget>[
        // A paused ride is a ride-lifecycle state, not a route state (#124).
        if (widget.ridePaused) const _RidePausedBanner(),
        if (widget.rideHasNoLeader) const _NoLeaderBanner(),
        if (leaderStatus != null && leaderStatus.offCourseAlerts.isNotEmpty)
          _OffCourseBanner(
            alerts: leaderStatus.offCourseAlerts,
            distanceUnit: widget.distanceUnit,
          ),
        // Last in the urgent run, so it is the urgent surface nearest the
        // rider's gaze and the targets their hand is already going to (#104's
        // ordering). It is also the one urgent surface carrying a target of its
        // own, and at the maximum overlay count in landscape - where #139
        // recorded the rail already overflowing the top of a 390 px screen -
        // being last means the paused banner and the off-course card give way
        // before the alert does.
        //
        // It stays until acknowledged, so a rider who glances away does not lose
        // it: the persistence the transient interrupt cannot provide.
        if (quickMessage != null)
          _QuickMessageAlertCard(
            alert: quickMessage,
            distanceUnit: widget.distanceUnit,
            outstandingCount: _outstandingQuickMessageCount(quickMessages),
            acknowledging:
                _acknowledgingQuickMessageId == quickMessage.message.eventId,
            onAcknowledge: widget.onAcknowledgeQuickMessage == null
                ? null
                : () =>
                      unawaited(_acknowledgeQuickMessage(quickMessage.message)),
            onDismissReceipt: () =>
                _dismissQuickMessageReceipt(quickMessage.message.eventId),
          ),
      ];
      final guidance = routeStartOfferDistance != null
          ? _RouteStartBanner(
              distanceMeters: routeStartOfferDistance,
              distanceUnit: widget.distanceUnit,
              routing: _routingToStart,
              onNavigate: _routingToStart ? null : _navigateToRouteStart,
            )
          : hasGuidance
          ? ValueListenableBuilder<NavigationGuidanceAssessment>(
              valueListenable: _navigationGuidance,
              builder: (context, assessment, _) => ListenableBuilder(
                listenable: _speedLimitDisplay,
                builder: (context, _) {
                  final guidance = assessment.guidance;
                  final minHeight = !landscape && _speedLimitDisplay.enabled
                      ? _speedTileHeight
                      : 0.0;
                  return guidance == null
                      ? _NavigationGuidanceStatusBanner(
                          assessment: assessment,
                          minHeight: minHeight,
                        )
                      : NavigationGuidanceBanner(
                          guidance: guidance,
                          distanceUnit: widget.distanceUnit,
                          compact: landscape,
                          displaySize: widget.ridingDisplaySize,
                          minHeight: minHeight,
                        );
                },
              ),
            )
          : null;
      // With nobody holding the TEC role there is nothing honest to show, so
      // the surface is hidden entirely and its space reclaimed rather than
      // presenting an empty or zero gap. A registered TEC keeps the surface
      // through its waiting, stale and tracking states.
      final tecGap = leaderStatus != null && leaderStatus.hasRegisteredTec
          ? _TecGapLine(
              status: leaderStatus,
              distanceUnit: widget.distanceUnit,
              displaySize: widget.ridingDisplaySize,
              trend: widget.tecGapTrend?.value ?? TecGapTrend.unknown,
            )
          : null;
      final groupMiniMap =
          canShowGroupMiniMap &&
              (_chromeStateMachine.mode != RideChromeMode.moving ||
                  chromeVisibility.showDefaultMiniMap)
          ? _buildGroupMiniMap(
              overlays: overlays,
              width: groupMiniMapWidth,
              height: groupMiniMapHeight,
            )
          : null;
      final miniMap = groupMiniMap == null
          ? null
          : KeyedSubtree(key: _miniMapOcclusionKey, child: groupMiniMap);
      // Nothing to count down until the ride is under way. Before that it was a
      // panel across the map to say how long the route is, which the route's own
      // screen says.
      final routeProgressPanel =
          !widget.showRouteProgress ||
              !widget.isNavigating ||
              markerOverviewActive ||
              _route == null ||
              _progressGeometry.totalMeters <= 0
          ? null
          : ValueListenableBuilder<({double value, bool ageing})?>(
              valueListenable: _riderSpeed,
              builder: (context, riderSpeed, _) {
                final progress = _routeJourneyProgressTracker.update(
                  route: _route,
                  durationFactor: _route == null
                      ? 1
                      : EtaCalibrationScope.of(context)?.factorFor(_route!) ??
                            1,
                  geometry: _progressGeometry,
                  rejoinRoute: _rejoinRoute,
                  rejoinGeometry: _rejoinProgressGeometry,
                  speedMetersPerSecond: riderSpeed?.ageing == false
                      ? riderSpeed!.value
                      : null,
                  now: (widget.clock ?? DateTime.now)(),
                );
                _lastArrivalTime = progress?.arrivalTime;
                return progress == null
                    ? const SizedBox.shrink()
                    : RouteProgressPanel(
                        progress: progress,
                        distanceUnit: widget.distanceUnit,
                        displaySize: widget.ridingDisplaySize,
                      );
              },
            );
      // Arriving and approaching a junction are mutually exclusive: the
      // suggestion only appears once the whole group is inside the destination
      // radius with the route run, so there is no next junction to draw. Taking
      // that slot rather than adding a row is what keeps the measured band
      // under its cap, which #380 required be measured rather than assumed.
      // A paused ride never reaches arrival - `_maybeAutomaticallyEndRide`
      // returns early on it, as it does on an active marker - so the suggestion
      // cannot share the band with the paused banner or the junction card. The
      // guard is repeated here because this is the layer whose height is
      // measured, and a caller that passed both would silently blow the cap.
      final completionSuggestion =
          widget.rideCompletionSuggestion == null || widget.ridePaused
          ? null
          : ValueListenableBuilder<RideCompletionAssessment?>(
              valueListenable: widget.rideCompletionSuggestion!,
              builder: (context, assessment, _) => assessment == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: TecSize.gap),
                      child: _RideCompletionSuggestion(
                        assessment: assessment,
                        onEndForEveryone: widget.onEndRideForEveryone,
                        onDismiss: widget.onDismissRideCompletion,
                      ),
                    ),
            );
      final junctionCard = markerOverviewActive
          ? ValueListenableBuilder<MapJunctionMarkerOverlay?>(
              key: const Key('junction-marker-overlay-position'),
              valueListenable: widget.junctionMarkerOverlay!,
              builder: (context, overlay, _) {
                if (overlay == null || !overlay.isLocalMarker) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(top: landscape ? 0 : TecSize.gap),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Align(
                      alignment: Alignment.bottomRight,
                      child: _JunctionMarkerOverlay(
                        overlay: overlay,
                        compact: landscape,
                        maxWidth: landscape
                            ? math.min(250.0, constraints.maxWidth)
                            : constraints.maxWidth,
                        distanceUnit: widget.distanceUnit,
                      ),
                    ),
                  ),
                );
              },
            )
          : null;
      // The way to everything that is not the next turn. A ride has its own menu,
      // owned by the shell; Free Roam has the map's. Offered only once the
      // navigation chrome is gone, because until then the tabs or the host's own
      // bar are on screen and say the same thing in words.
      final openMenu = !showRideMenu
          ? null
          : widget.onOpenRideMenu != null
          ? () => unawaited(widget.onOpenRideMenu!())
          : () => unawaited(_openMapMenu());
      // Safety and ride-lifecycle targets, all glove-sized: none of them is
      // derived from a planned route (#124).
      //
      // Each has a box fixed by the row it is in, so a control that changes what
      // it says never changes what it occupies (#142).
      //
      // "SOS seen" is #151's other half, and it costs no footprint: the point
      // of raising an alert is that somebody sees it, and the control the rider
      // already pressed is the cheapest place to tell them so.
      final emergencyAcknowledged =
          _emergencyAlertSent &&
          quickMessages.any(
            (alert) =>
                alert.message.raisedFromLocalRider &&
                alert.message.isAcknowledged &&
                alert.message.message == QuickMessage.emergencyStop,
          );
      // Report leads and SOS closes the row. The hand that is free on a moving
      // bike is the left one, Report is the target it wants most, and SOS is the
      // one that must not be hit on the way to it. The leader's Tell group sits
      // between them (#854).
      final locked = _rainLock.locked;
      final targets = <Widget>[
        if (widget.rideStarted && widget.onReportHazard != null)
          Expanded(
            child: RideDockTarget(
              key: const Key('report-sighting-button'),
              label: _alertSent ? 'Sent' : 'Report',
              semanticLabel: _alertSent
                  ? 'Alert sent to the group'
                  : 'Alert the group',
              icon: _alertSent
                  ? Icons.check_circle_rounded
                  : Icons.add_alert_rounded,
              fill: _alertSent ? TecColors.ok : TecColors.caution,
              ink: TecColors.onCaution,
              locked: locked,
              onPressed: _alertSending ? null : _raiseAlert,
            ),
          ),
        if (widget.rideStarted && widget.onLeaderBroadcast != null)
          Expanded(
            child: RideDockTarget(
              key: const Key('leader-broadcast-button'),
              label: 'Tell group',
              semanticLabel: 'Tell the group',
              icon: Icons.campaign_rounded,
              fill: TecColors.surface3,
              ink: TecColors.text,
              locked: locked,
              onPressed: _broadcastSheetOpen ? null : _openLeaderBroadcasts,
            ),
          ),
        if (widget.rideStarted && widget.onEmergencyAlert != null)
          SizedBox(
            // Where the rain lock lets a touch through, wherever this stands.
            key: _sosButtonKey,
            width: RideDockTarget.sosWidth,
            child: RideDockTarget(
              key: const Key('emergency-alert-button'),
              label: emergencyAcknowledged
                  ? 'SOS seen'
                  : _emergencyAlertSent
                  ? 'SOS sent'
                  : 'SOS',
              semanticLabel: emergencyAcknowledged
                  ? 'SOS seen. Open to stand down or say what you need'
                  : _emergencyAlertSent
                  ? 'SOS sent. Open to stand down or say what you need'
                  : 'SOS. Alert the leader and TEC',
              icon: emergencyAcknowledged
                  ? Icons.visibility
                  : _emergencyAlertSent
                  ? Icons.check_circle
                  : null,
              busy: _emergencyAlertSending,
              fill: TecColors.danger,
              ink: TecColors.onDanger,
              // The first press sends, with nothing in between (#177). Once it
              // has gone, a second press is a rider who wants to say more or
              // take it back, so it opens the sheet that does both.
              onPressed: _emergencyAlertSending
                  ? null
                  : _emergencyAlertSent
                  ? () => unawaited(_showEmergencyActions(requested: true))
                  : _triggerEmergencyAlert,
            ),
          ),
        // Free roam only. A ride's route belongs to the group and leaves through
        // LEAVE or the ride menu; out here the route is the rider's own, and the
        // panel that says "you are navigating" carries the way to stop, in words
        // (#615, #306).
        if (widget.hostChrome != null &&
            widget.canEditRoute &&
            widget.isNavigating &&
            _route != null)
          Expanded(
            child: RideDockTarget(
              key: const Key('stop-navigating'),
              label: 'Stop navigating',
              icon: Icons.close_rounded,
              fill: TecColors.surface3,
              ink: TecColors.text,
              height: RideDockTarget.standstillHeight,
              locked: locked,
              onPressed: () => unawaited(_stopFreeRoamNavigation()),
            ),
          ),
      ];
      final standstillActions = <Widget>[
        if (showLeaveRide && chromeVisibility.showLeaveButton) ...[
          RideDockTarget(
            key: const Key('leave-ride-button'),
            label: 'Leave',
            semanticLabel: 'Stop sharing and leave this ride',
            icon: Icons.logout_rounded,
            fill: TecColors.surface3,
            ink: TecColors.text,
            height: RideDockTarget.standstillHeight,
            onPressed: widget.onLeaveRide,
          ),
          if (widget.rideStarted &&
              widget.onOpenRoster != null &&
              (widget.groupRiderCount ?? 0) > 1)
            RideDockTarget(
              key: const Key('open-roster-button'),
              label: 'Riders',
              icon: Icons.groups_rounded,
              fill: TecColors.surface3,
              ink: TecColors.text,
              height: RideDockTarget.standstillHeight,
              onPressed: widget.onOpenRoster,
            ),
        ],
      ];
      final riders = widget.groupRiderCount ?? 0;
      final hasDock =
          targets.isNotEmpty ||
          (!landscape && standstillActions.isNotEmpty) ||
          openMenu != null ||
          routeProgressPanel != null ||
          tecGap != null;
      final dock = !hasDock
          ? null
          : RideDock(
              trip: routeProgressPanel == null
                  ? null
                  : KeyedSubtree(
                      key: const Key('route-progress-panel-position'),
                      child: routeProgressPanel,
                    ),
              tec: tecGap,
              note: riders > 1 ? '$riders riders' : 'Riding',
              onOpenMenu: openMenu,
              menuDecorator: widget.rideMenuDecorator,
              standstillActions: landscape ? const [] : standstillActions,
              targets: targets,
              locked: locked,
            );
      // The posted limit over the rider's own speed (#125).
      final speedLimit = markerOverviewActive || !widget.isNavigating
          ? null
          : KeyedSubtree(
              key: const Key('posted-speed-limit-position'),
              child: AnimatedBuilder(
                animation: _speedLimitDisplay,
                builder: (context, _) => _speedLimitDisplay.enabled
                    ? ValueListenableBuilder<({double value, bool ageing})?>(
                        valueListenable: _riderSpeed,
                        builder: (context, riderSpeed, _) =>
                            _EnforcementEmphasis(
                              alert: widget.enforcementAlert,
                              dismissedHazardId: _dismissedEnforcementAlertId,
                              builder: (emphasised) => _HudTile(
                                // As tall as the card it stands beside, unless
                                // the compass is under it.
                                minHeight:
                                    landscape || !_chromeStateMachine.isMoving
                                    ? 0
                                    : _measuredTurnCardHeight,
                                child: _PostedSpeedLimitBadge(
                                  status: _speedLimitDisplay.status,
                                  outcome: _speedLimitDisplay.lastOutcome,
                                  limit: _speedLimitDisplay.limit,
                                  distanceUnit: widget.distanceUnit,
                                  riderSpeedMetersPerSecond: riderSpeed?.value,
                                  riderSpeedIsAgeing:
                                      riderSpeed?.ageing ?? false,
                                  emphasised: emphasised,
                                ),
                              ),
                            ),
                      )
                    : chromeVisibility.showSpeedLimitSetupChip
                    ? _SpeedLimitOptInChip(
                        onPressed: _confirmEnableSpeedLimitDisplay,
                      )
                    : const SizedBox.shrink(),
              ),
            );
      // Only at a standstill. On the move the map turns with the road, so a
      // compass there is a second thing in the corner telling the rider what the
      // map already does.
      final compass = speedLimit == null || _chromeStateMachine.isMoving
          ? null
          : ValueListenableBuilder<double>(
              valueListenable: _mapBearing,
              builder: (context, bearing, _) => _RideCompass(
                bearingDegrees: bearing,
                diameter: 56,
                orientation: _mapOrientation,
                onTap: _toggleMapOrientation,
              ),
            );
      final speedCluster = speedLimit == null
          ? null
          : KeyedSubtree(
              key: _speedOcclusionKey,
              // Under the speed in portrait, beside it in landscape, where the
              // height belongs to the corner below.
              child: Flex(
                key: const Key('speed-compass-cluster'),
                direction: landscape ? Axis.horizontal : Axis.vertical,
                verticalDirection: VerticalDirection.down,
                textDirection: TextDirection.rtl,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: landscape
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  speedLimit,
                  if (compass != null) ...[
                    const SizedBox.square(dimension: 8),
                    compass,
                  ],
                ],
              ),
            );
      final followMe = showFollowMe
          ? FloatingActionButton.extended(
              key: const Key('navigation-follow-button'),
              // Its own tag, like every other action here. Sharing the default
              // with them put two heroes of the same tag on screen whenever this
              // control was up, which is most of a ride now that it is the way
              // into the navigation viewport (#141).
              heroTag: 'ride-relay-follow-me',
              tooltip: 'Follow my location',
              onPressed: _toggleNavigationMode,
              icon: const Icon(Icons.navigation_rounded),
              label: const Text('Follow me'),
            )
          : null;
      final turnCard = guidance == null
          ? null
          : KeyedSubtree(key: _turnCardKey, child: guidance);
      // Everything that has something to say right now, standing on the dock.
      // Least urgent first, so what matters most is nearest the rider's hand.
      final alerts = <Widget>[
        ?_offlineMapNotice,
        if (_basemapStatus.isFault)
          _BasemapStatusBadge(
            status: _basemapStatus,
            onTap: () => _showMessage(_basemapStatus.explanation),
          ),
        // One line, and only while the rail has room to spare: a bend or a
        // sunset never stands on top of a rider who needs something.
        if (!markerOverviewActive)
          ?(urgent.length > 1
              ? null
              : _hairpinNotice ??
                    (urgent.isEmpty && !_chromeStateMachine.isMoving
                        ? _sunsetNotice
                        : null)),
        ...urgent,
      ];
      // These two decide for themselves whether they have anything to say, so
      // they bring their own gap. A gap between the rows would be drawn under a
      // row that was not there.
      final alertRail =
          alerts.isEmpty &&
              completionSuggestion == null &&
              (landscape || junctionCard == null)
          ? null
          : Column(
              key: _alertRailKey,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._stacked(alerts),
                ?completionSuggestion,
                if (!landscape) ?junctionCard,
              ],
            );
      final keyedDock = dock == null
          ? null
          : KeyedSubtree(key: _dockKey, child: dock);

      if (landscape) {
        return Stack(
          children: [
            // Left column: the next turn at the top, everything a hand reaches
            // for at the bottom, road between and beside them.
            Positioned(
              left: safeLeft + 10,
              top: safeTop + 10,
              bottom: safeBottom + 10,
              width: rideHudColumnWidth,
              child: RideHudLayout(
                top: turnCard,
                alerts: alertRail,
                dock: _withRainLockSlot(keyedDock),
              ),
            ),
            if (speedCluster != null)
              Positioned(
                right: safeRight + 10,
                top: safeTop + 10,
                child: speedCluster,
              ),
            // The clock (#452). Landscape hides the system status bar on an
            // iPhone, and a helmet and gloves make a wrist watch useless.
            // Portrait keeps the system's own.
            if (widget.isNavigating && chromeVisibility.showInAppClock)
              Positioned(
                key: const Key('ride-clock-position'),
                left: safeLeft + rideHudColumnWidth + 20,
                right: safeRight + 90,
                top: safeTop + 12,
                child: IgnorePointer(
                  child: Center(child: RideClock(darkMap: _basemap.dark)),
                ),
              ),
            Positioned(
              right: safeRight + 10,
              bottom: safeBottom + 10,
              child: KeyedSubtree(
                key: _landscapeTrailingKey,
                child: Column(
                  key: const Key('map-landscape-right-rail'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _stacked([
                    ?followMe,
                    ?miniMap,
                    if (junctionCard != null)
                      SizedBox(width: 250, child: junctionCard),
                    // Held sideways the column has no height for a third row, so
                    // what a standstill adds goes here, clear of the targets and
                    // of the rider's marker.
                    if (standstillActions.isNotEmpty)
                      Row(
                        key: const Key('ride-dock-standstill-row'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final action in standstillActions)
                            Padding(
                              padding: EdgeInsets.only(
                                left: action == standstillActions.first ? 0 : 8,
                              ),
                              child: Opacity(
                                opacity: locked ? RideDock.lockedOpacity : 1,
                                child: DecoratedBox(
                                  decoration: tecHudPanel,
                                  child: SizedBox(width: 90, child: action),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ]),
                ),
              ),
            ),
          ],
        );
      }

      // Portrait: the turn card and the speed across the top, the dock across
      // the bottom, and road in between. The turn used to sit in the bottom band
      // with everything else (#848), which made that band a third of the screen;
      // at the top it is where the eye already is when it looks up the road.
      final topRow = turnCard == null && speedCluster == null
          ? null
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: turnCard ?? const SizedBox.shrink()),
                if (speedCluster != null) ...[
                  if (turnCard != null) const SizedBox(width: 8),
                  speedCluster,
                ],
              ],
            );
      return Stack(
        children: [
          Positioned(
            left: safeLeft + _portraitHudMargin,
            right: safeRight + _portraitHudMargin,
            top: safeTop + 8,
            bottom: safeBottom + _portraitHudMargin,
            child: RideHudLayout(
              top: topRow,
              leadingAside: followMe,
              trailingAside: miniMap,
              // The dock the camera measures is also the one a test measures:
              // the GlobalKey inside is per-instance and cannot be reached from
              // a test, so the same subtree carries a stable public key for
              // #105's `bottomChromeFraction` to be asserted rather than
              // estimated.
              dock: _withRainLockSlot(
                KeyedSubtree(
                  key: portraitBottomChromeKey,
                  child: keyedDock ?? const SizedBox.shrink(),
                ),
              ),
              alerts: alertRail,
            ),
          ),
        ],
      );
    }

    Widget withQuickMessages(
      LeaderRideStatus? leaderStatus,
      List<MapOverlayMarker> overlays,
    ) => widget.quickMessageAlerts == null
        ? compose(leaderStatus, overlays, const [])
        : ValueListenableBuilder<List<RideQuickMessageAlert>>(
            valueListenable: widget.quickMessageAlerts!,
            builder: (context, quickMessages, _) =>
                compose(leaderStatus, overlays, quickMessages),
          );

    Widget withOverlays(LeaderRideStatus? leaderStatus) =>
        widget.overlayMarkers == null
        ? withQuickMessages(leaderStatus, const [])
        : ValueListenableBuilder<List<MapOverlayMarker>>(
            valueListenable: widget.overlayMarkers!,
            builder: (context, overlays, _) =>
                withQuickMessages(leaderStatus, overlays),
          );

    // The leader status and rider overlays only reach the tree through their
    // own listenables: rebuilding the parent platform map on every rider update
    // resizes the native view and was a source of visible flashing.
    return widget.leaderStatus == null
        ? withOverlays(null)
        : ValueListenableBuilder<LeaderRideStatus?>(
            valueListenable: widget.leaderStatus!,
            builder: (context, status, _) => withOverlays(status),
          );
  }

  /// The dock, with room above it for the rain lock's pill while that is on.
  ///
  /// Room rather than an overlap: the alerts stand on the dock too, and a rider
  /// asking for help must not be behind the pill.
  Widget? _withRainLockSlot(Widget? dock) {
    final locked = _rainLock.locked;
    if (dock == null && !locked) return null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (locked) ...[
          CompositedTransformTarget(
            key: _rainLockSlotKey,
            link: _rainLockLink,
            child: const SizedBox(height: RainLockOverlay.pillHeight),
          ),
          const SizedBox(height: RideHudLayout.gap),
        ],
        ?dock,
      ],
    );
  }

  static List<Widget> _stacked(List<Widget> children) => [
    for (var index = 0; index < children.length; index += 1) ...[
      if (index > 0) const SizedBox(height: 8),
      children[index],
    ],
  ];

  /// Null when there is nothing to draw — a solo ride, or no riders yet.
  ///
  /// Null and not `SizedBox.shrink()`: the landscape layout decides where the
  /// SOS/LEAVE/REPORT cluster goes by asking whether a mini-map exists, and an
  /// invisible widget answers yes. On every solo ride that reserved 240pt of
  /// corner for nothing and exiled the safety cluster to the middle of the
  /// screen (#619) — reported from ride 723888 as "the sos and other buttons
  /// somehow end up aligned to the middle".
  Widget? _buildGroupMiniMap({
    required List<MapOverlayMarker> overlays,
    required double width,
    required double height,
  }) {
    final groupRiders = groupMiniMapRiders(overlays);
    final inferredGroupSize =
        groupRiders.length + (_effectivePosition == null ? 0 : 1);
    // The participant count is a snapshot supplied by the ride shell, while
    // rider overlays are live. Taking only the snapshot left the iOS mini-map
    // hidden when it still said "1" after remote positions arrived.
    final groupSize = math.max(widget.groupRiderCount ?? 0, inferredGroupSize);
    if (groupSize <= 1) return null;
    return _GroupMiniMap(
      width: width,
      height: height,
      routePaths:
          _route?.paths
              .map((path) => path.points)
              .where((points) => points.length >= 2)
              .toList(growable: false) ??
          const [],
      leaderPaths: [
        for (final trace in _visibleRiderTrails)
          if (trace.kind == RiderTrailKind.leader) trace.points,
      ],
      currentPosition: _effectivePosition,
      localHeadingDegrees: _localTravelHeading,
      riders: groupRiders,
      riderCount: groupSize,
      localMotorcycleStyle: widget.localMotorcycleStyle,
      localRiderSymbol: widget.localRiderSymbol,
      localDisplayName: widget.localDisplayName,
      localColor: widget.localBadgeColor,
      localOutline: widget.localMarkerOutline,
      onTap: widget.onOpenRoster,
      distanceUnit: widget.distanceUnit,
      renderer: groupMiniMapRenderer(
        mapLibreEnabled: _basemap.usesMapLibre,
        platform: defaultTargetPlatform,
      ),
      mapStyleUrl: _basemap.styleUrl,
      mapStyleString: widget.mapStyleString,
    );
  }

  Widget _buildMap() {
    if (_usesMapLibreRenderer && !_usesFlutterVectorFallback) {
      return _buildMapLibreMap();
    }
    if (_usesFlutterVectorFallback) {
      return _buildFlutterVectorFallbackMap();
    }
    return _buildFlutterMap();
  }

  Widget _buildFlutterVectorFallbackMap() {
    final style = _flutterVectorFallbackStyle ??=
        readFlutterVectorStyle(_basemap).then((style) {
          if (mounted && !_flutterVectorFallbackReady) {
            setState(() => _flutterVectorFallbackReady = true);
          }
          return style;
        });
    return KeyedSubtree(
      key: const Key('ride-map-flutter-vector-fallback'),
      child: FutureBuilder<vmt.Style>(
        future: style,
        builder: (context, snapshot) =>
            _buildFlutterMap(vectorStyle: snapshot.data),
      ),
    );
  }

  Widget _buildFlutterMap({vmt.Style? vectorStyle}) {
    final route = _route;
    final points = route?.allPoints.map(_latLng).toList(growable: false) ?? [];
    // With no route the rider's own position is the framing (#124); the UK-wide
    // overview is only for a map that has neither.
    final rider = _effectivePosition;
    final options = points.length > 1
        ? MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(42),
            ),
            initialZoom: 13,
            onMapEvent: _onFlutterMapEvent,
            onLongPress: (_, latLng) =>
                _onMapLongPressCoords(latLng.latitude, latLng.longitude),
          )
        : MapOptions(
            initialCenter:
                points.firstOrNull ??
                (rider == null ? const LatLng(54.5, -3.2) : _latLng(rider)),
            initialZoom: points.isEmpty && rider == null ? 5 : 14,
            onMapEvent: _onFlutterMapEvent,
            onLongPress: (_, latLng) =>
                _onMapLongPressCoords(latLng.latitude, latLng.longitude),
          );

    final map = FlutterMap(
      key: ValueKey(route?.id ?? 'empty-map'),
      mapController: _mapController,
      options: options,
      children: [
        if (vectorStyle != null)
          RideVectorTileLayer(
            style: vectorStyle,
            maximumZoom: _basemap.maximumNativeZoom.toDouble(),
          ),
        if (_basemap.usesLegacyRaster)
          TileLayer(
            urlTemplate: _basemap.urlTemplate,
            userAgentPackageName: 'me.osholt.ride_relay',
            maxNativeZoom: _basemap.maximumNativeZoom,
            tileProvider: LicensedCachingTileProvider(
              cache: widget.offlineTileCache,
            ),
          ),
        if (_visiblePersonalHeatmap.cells.isNotEmpty)
          RideHeatmapLayer(
            key: const Key('personal-rides-heatmap-layer'),
            resolution: _visiblePersonalHeatmap.resolution,
            points: [
              for (final cell in _visiblePersonalHeatmap.cells)
                RideHeatPoint(_latLng(cell.centre), cell.weight),
            ],
          ),
        if (_visibleGlobalHeatmap.cells.isNotEmpty)
          RideHeatmapLayer(
            key: const Key('global-rides-heatmap-layer'),
            resolution: _visibleGlobalHeatmap.resolution,
            global: true,
            points: [
              for (final cell in _visibleGlobalHeatmap.cells)
                RideHeatPoint(_latLng(cell.point), cell.weight),
            ],
          ),
        if (_drawnRainRadar case final radar?)
          _RainRadarTileLayer(
            key: const Key('rain-radar-layer'),
            urlTemplate: radar.urlTemplate,
            opacity: _rainRadarOpacity,
            maxNativeZoom: _rainRadarMaximumNativeZoom,
          ),
        if (_visibleDiscoveryFeatures.any((feature) => !feature.isPoint))
          PolylineLayer(
            key: const Key('free-roam-discovery-lines-layer'),
            polylines: _visibleDiscoveryFeatures
                .where((feature) => !feature.isPoint)
                .map(
                  (feature) => Polyline(
                    points: feature.points.map(_latLng).toList(growable: false),
                    color: _discoveryColour(feature.category),
                    strokeWidth: 4,
                    // Opaque, to match the MapLibre casing (#133).
                    borderColor: RouteTrailStyle.casing,
                    borderStrokeWidth: 2,
                    pattern:
                        feature.category ==
                            MotorcycleDiscoveryCategory.twistyHighlight
                        ? StrokePattern.dashed(segments: const [8, 6])
                        : const StrokePattern.solid(),
                  ),
                )
                .toList(growable: false),
          ),
        if (_visibleDiscoveryFeatures.isNotEmpty)
          MarkerLayer(
            markers: _visibleDiscoveryFeatures
                .map(
                  (feature) => Marker(
                    point: _latLng(feature.anchor),
                    width: 40,
                    height: 40,
                    child: Semantics(
                      button: true,
                      label: '${feature.category.label}: ${feature.name}',
                      child: GestureDetector(
                        onTap: () => _showDiscoveryFeature(feature),
                        child: Icon(
                          _passVisited(feature)
                              ? Icons.check_circle
                              : feature.category ==
                                    MotorcycleDiscoveryCategory.mountainPass
                              ? Icons.terrain
                              : Icons.route,
                          color: _passVisited(feature)
                              ? TecColors.ok
                              : _discoveryColour(feature.category),
                          size: 30,
                          shadows: const [
                            Shadow(color: Color(0xFF10151C), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        if (_visibleBikerCafes.isNotEmpty)
          MarkerLayer(
            key: const Key('free-roam-biker-cafes-layer'),
            markers: _visibleBikerCafes
                .map(
                  (place) => Marker(
                    point: _latLng(place.point),
                    width: 42,
                    height: 42,
                    child: Semantics(
                      button: true,
                      label:
                          '${place.isCafe ? 'Biker café' : 'Place'}: ${place.name}${_stampDescription(place.id)}',
                      child: GestureDetector(
                        onTap: () => _showBikerPlace(place),
                        child: Icon(
                          _visited(place.id)
                              ? Icons.check_circle
                              : stopIcon(place),
                          color: _visited(place.id)
                              ? TecColors.ok
                              : place.archived
                              ? TecColors.textMuted
                              : TecColors.caution,
                          size: 30,
                          shadows: const [
                            Shadow(color: Color(0xFF10151C), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        if (_visibleFuelOptions.isNotEmpty)
          MarkerLayer(
            key: const Key('fuel-stations-layer'),
            markers: [
              for (final option in _visibleFuelOptions)
                Marker(
                  point: LatLng(
                    option.station.point.latitude,
                    option.station.point.longitude,
                  ),
                  width: 92,
                  height: 52,
                  alignment: Alignment.topCenter,
                  child: _FuelPin(
                    option: option,
                    label: fuelPinLabel(option, DateTime.now()),
                    onTap: () => unawaited(_showFuelStation(option)),
                  ),
                ),
            ],
          ),
        // Both the completed plan and actual travelled trails remain visible
        // behind the rider. The former keeps route progress legible even when
        // location recording has a gap; the latter shows where the bike really
        // went, including while navigating without a group ride (#658).
        if (_activePassport == null && _personalPois.isNotEmpty)
          MarkerLayer(
            key: const Key('personal-pois-layer'),
            markers: _personalPois
                .map(
                  (poi) => Marker(
                    point: LatLng(poi.latitude, poi.longitude),
                    width: 42,
                    height: 42,
                    child: Semantics(
                      button: true,
                      label: 'My place: ${poi.name}',
                      child: GestureDetector(
                        onTap: () => unawaited(_showPersonalPoiSheet(poi)),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF9333EA),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x88000000),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(
                            _visited(personalStop(poi).id)
                                ? Icons.check_circle
                                : _personalCategoryIcon(poi.category),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        if (_droppedPinPoint case final dropped?)
          MarkerLayer(
            key: const Key('dropped-pin-layer'),
            markers: [
              Marker(
                point: _latLng(dropped),
                width: 42,
                height: 42,
                child: const Icon(
                  Icons.location_pin,
                  color: Color(0xFFFF7A1A),
                  size: 38,
                  shadows: [Shadow(color: Color(0xFF10151C), blurRadius: 6)],
                ),
              ),
            ],
          ),
        if (route != null || _visibleRiderTrails.isNotEmpty)
          PolylineLayer(polylines: _orderedLinePolylines()),
        if (route != null || _visibleRiderTrails.isNotEmpty)
          MarkerLayer(
            key: const Key('trail-direction-arrow-layer'),
            markers: _trailDirectionArrows()
                .map(
                  (item) => Marker(
                    point: _latLng(item.arrow.point),
                    width: 24,
                    height: 24,
                    child: ExcludeSemantics(
                      child: Transform.rotate(
                        angle: item.arrow.bearingDegrees * math.pi / 180,
                        child: Icon(
                          Icons.navigation_rounded,
                          color: item.color,
                          size: RouteTrailStyle.directionArrowSize,
                          shadows: const [
                            Shadow(color: Color(0xFF10151C), blurRadius: 4),
                            Shadow(color: Color(0xFF10151C), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        if (route != null && route.waypoints.isNotEmpty)
          MarkerLayer(
            key: const Key('ride-route-waypoint-layer'),
            // Pins stay upright on screen as the map turns under them. Left
            // to turn with the tiles a pin is upside down heading south (#935).
            rotate: true,
            markers: () {
              // The same decision the MapLibre layer makes, from the same
              // function, so the two renderers cannot drift apart (#574).
              final style = waypointCircleStyle(route.waypoints.length);
              final dense = style.radius < 7;
              return route.waypoints
                  .take(_renderedWaypointLimit)
                  .map(
                    (waypoint) => Marker(
                      point: _latLng(waypoint.point),
                      width: dense ? 14 : 42,
                      height: dense ? 14 : 42,
                      child: dense
                          // A dot, not a pin with a tooltip: at this density
                          // the pins overlap into a solid band and the label
                          // belongs to whichever happens to be on top.
                          ? Opacity(
                              opacity: style.opacity,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFFC857),
                                  border: Border.fromBorderSide(
                                    BorderSide(color: Color(0xFF10151C)),
                                  ),
                                ),
                              ),
                            )
                          : Tooltip(
                              message: waypoint.name ?? 'GPX waypoint',
                              child: const Icon(
                                Icons.location_on,
                                color: Color(0xFFFFC857),
                                size: 36,
                              ),
                            ),
                    ),
                  )
                  .toList(growable: false);
            }(),
          ),
        if (_markerPlanVisible && _markerPlan.points.isNotEmpty)
          MarkerLayer(
            key: const Key('ride-marker-plan-layer'),
            markers: _markerPlan.points
                .take(500)
                .map(
                  (point) => Marker(
                    point: _latLng(point.position),
                    width: 38,
                    height: 38,
                    child: GestureDetector(
                      key: Key('ride-marker-plan-${point.id}'),
                      onTap: () => unawaited(_showMarkerPlanPoint(point)),
                      child: Tooltip(
                        message: point.label,
                        child: Icon(
                          point.source == MarkerPlanPointSource.manual
                              ? Icons.add_location_alt_outlined
                              : switch (point.kind) {
                                  MarkerPlanPointKind.likelyMarker =>
                                    Icons.person_pin_circle_outlined,
                                  MarkerPlanPointKind.safetyReview =>
                                    Icons.warning_amber_rounded,
                                  MarkerPlanPointKind.musterPoint =>
                                    Icons.groups_2_outlined,
                                },
                          color: switch (point.kind) {
                            MarkerPlanPointKind.likelyMarker => const Color(
                              0xFF6ED89A,
                            ),
                            MarkerPlanPointKind.safetyReview => const Color(
                              0xFFFF8A4C,
                            ),
                            MarkerPlanPointKind.musterPoint => const Color(
                              0xFF68A9FF,
                            ),
                          },
                          size: 32,
                          shadows: const [
                            Shadow(color: Color(0xFF10151C), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        if (_effectivePosition case final currentPosition?)
          MarkerLayer(
            rotate: true,
            markers: [
              Marker(
                point: _latLng(currentPosition),
                width: 38,
                height: 38,
                child: _CurrentPositionMarker(
                  // The marker follows the bike, not the plan (#124).
                  headingDegrees: _localTravelHeading,
                  style: widget.localMotorcycleStyle,
                  symbol: widget.localRiderSymbol,
                  displayName: widget.localDisplayName,
                  badgeColor: widget.localBadgeColor,
                  outline: widget.localMarkerOutline,
                ),
              ),
            ],
          ),
        if (widget.overlayMarkers != null)
          ValueListenableBuilder<List<MapOverlayMarker>>(
            valueListenable: widget.overlayMarkers!,
            builder: (context, overlays, _) => MarkerLayer(
              rotate: true,
              markers: overlays
                  .take(1000)
                  .map(
                    (overlay) => Marker(
                      key: ValueKey(overlay.id),
                      point: _latLng(overlay.point),
                      // A reported hazard gets a larger box than a rider so its
                      // badge is not clipped and so a gloved tap lands: the issue
                      // asks for the tap to work without fine interaction while
                      // moving.
                      width: overlay.hazardSymbol == null ? 42 : 52,
                      height: overlay.hazardSymbol == null ? 42 : 52,
                      child: Tooltip(
                        message: overlay.label,
                        child: _overlayMarkerChild(overlay),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
      ],
    );

    return Stack(
      key: const Key('enforcement-alert-layer'),
      children: [
        Positioned.fill(
          child: ColoredBox(color: const Color(0xFF111820), child: map),
        ),
        // MapLibre draws its own credit button. This map stands in for it when
        // the phone's map view does not load, over the same licensed data.
        if (_basemap.attribution.trim().isNotEmpty &&
            (vectorStyle != null || _basemap.usesLegacyRaster))
          _buildMapCredit(),
      ],
    );
  }

  Widget _buildMapCredit() {
    final corner = _creditCorner(
      MediaQuery.orientationOf(context) == Orientation.landscape,
    );
    // The button is 48 square around a 24 picture, and it is the picture that
    // lines up with the chrome.
    return Positioned(
      left: corner.x - 12,
      bottom: corner.y - 12,
      child: IconButton(
        key: const Key('map-credit-button'),
        tooltip: 'Map credits',
        color: _basemap.dark ? TecColors.text : TecColors.background,
        icon: const Icon(Icons.info_outline),
        onPressed: () => unawaited(_showMapCredit()),
      ),
    );
  }

  Future<void> _showMapCredit() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Map credits'),
      content: Text(_basemap.attribution),
      actions: [
        TextButton(
          onPressed: () => unawaited(
            launchUrl(
              Uri.https('www.openstreetmap.org', '/copyright'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          child: const Text('OpenStreetMap'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  /// Records that the view got as far as loading the style, and asks the tile
  /// endpoint whether it is answering.
  ///
  /// The engine fetches tiles itself and tells the Flutter side nothing, so
  /// without this one request a style that loads over a dead tile endpoint is
  /// a silent blank map — the exact report in #281, and the one case the style
  /// outcome above cannot see.
  Future<void> _onBasemapStyleLoaded() async {
    _basemapViewLoadWatchdog?.cancel();
    _basemapViewLoadWatchdog = null;
    if (mounted && (!_basemapViewLoadedStyle || _basemapViewLoadTimedOut)) {
      setState(() {
        _basemapViewLoadedStyle = true;
        _basemapViewLoadTimedOut = false;
      });
    }
    final style = widget.mapStyleString;
    final reachable = await widget.basemapTileProbe.reachable(
      style,
      client: _routingClient,
    );
    // A style change during the probe makes its answer about the wrong map.
    if (!mounted || style != widget.mapStyleString) return;
    if (reachable == _basemapTilesReachable) return;
    setState(() => _basemapTilesReachable = reachable);
  }

  bool get _offersFollowMe => widget.isNavigating && !_navigationViewportLocked;

  /// Where the map credit's button goes, from the bottom left of the screen: just
  /// above whatever is at the bottom of the map, so the credit the map data is
  /// used under can always be opened. At a fixed corner it was under the action
  /// band for the whole of a ride.
  math.Point<double> _creditCorner(bool landscape) {
    final beside =
        landscape && _measuredBottomChromeHeight > _portraitHudMargin;
    return math.Point(
      MediaQuery.paddingOf(context).left +
          12 +
          (beside ? rideHudColumnWidth + 8 : 0),
      _overlayBottomInsetPixels +
          (beside ? 0 : _measuredBottomChromeHeight) +
          // Portrait stands Follow me on the dock's leading edge, so the credit
          // stands on that.
          (!landscape && _offersFollowMe ? TecSize.control + TecSize.gap : 0) +
          TecSize.gap,
    );
  }

  /// [_creditCorner] as MapLibre wants it: iOS measures from its own safe area,
  /// Android from the edge.
  math.Point<double> _attributionMargins(bool landscape) {
    final corner = _creditCorner(landscape);
    if (defaultTargetPlatform != TargetPlatform.iOS) return corner;
    final padding = MediaQuery.paddingOf(context);
    return math.Point(corner.x - padding.left, corner.y - padding.bottom);
  }

  Widget _buildMapLibreMap() {
    final planned = _route?.allPoints.toList(growable: false) ?? const [];
    // As above: no route still frames the rider rather than the whole country.
    final routePoints = planned.isNotEmpty ? planned : [?_effectivePosition];
    final initial = routePoints.isEmpty
        ? const ml.CameraPosition(target: ml.LatLng(54.5, -3.2), zoom: 5)
        : ml.CameraPosition(
            target: ml.LatLng(
              routePoints.first.latitude,
              routePoints.first.longitude,
            ),
            zoom: routePoints.length == 1 ? 14 : 11,
          );
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Stack(
      children: [
        Positioned.fill(
          child: ml.MapLibreMap(
            styleString: widget.mapStyleString,
            initialCameraPosition: initial,
            onMapCreated: _onMapLibreCreated,
            onMapLongClick: (_, coordinates) => _onMapLongPressCoords(
              coordinates.latitude,
              coordinates.longitude,
            ),
            attributionButtonPosition: ml.AttributionButtonPosition.bottomLeft,
            attributionButtonMargins: _attributionMargins(landscape),
            onStyleLoadedCallback: () {
              // Recorded before the app's own layers go on: this callback is
              // the platform's only signal that it read the style at all, and
              // it must not be conditional on the layer set-up below
              // succeeding (#281).
              unawaited(_onBasemapStyleLoaded());
              unawaited(_prepareMapLibreStyle());
            },
            onCameraMove: _onMapLibreCameraMove,
            onCameraIdle: () => unawaited(_updateMapLibreDiscoveryViewport()),
            // Without this the platform never reports its camera, and
            // `MapLibreMapController.cameraPosition` keeps the value it was
            // constructed with for the whole ride: iOS returns early from
            // `mapViewRegionIsChanging` on `if !trackCameraPosition`, sends
            // `camera#onIdle` with an empty payload, and answers `getCamera`
            // with nil; Android gates all three the same way. That is what beat
            // both previous attempts at "Follow me" (#141). Read off an SE on
            // 26 July 2026: through 79 pan events and both orientations the map
            // reported exactly one camera, `51.467612,-2.506995 z=11.000`, so
            // the framing was measured against where the map *opened* and the
            // tolerance was derived from the opening zoom - 1333 m of ground at
            // z=11. `framed` could not become false, and the button could not
            // appear. The listener and the pan gestures were both arriving; only
            // the camera value was frozen.
            trackCameraPosition: true,
            logoEnabled: false,
            // The platform compass has a fixed diameter and cannot be aligned
            // with TEC's speed sign on every viewport. Ride chrome draws one
            // from the same camera bearing instead.
            compassEnabled: false,
            // Stated rather than inherited: these are ride-map capabilities,
            // and Android field testing specifically depends on both remaining
            // enabled while live overlays and follow mode are active (#248).
            scrollGesturesEnabled: true,
            zoomGesturesEnabled: true,
            minMaxZoomPreference: ml.MinMaxZoomPreference(
              3,
              _basemap.maximumNativeZoom.toDouble(),
            ),
          ),
        ),
      ],
    );
  }

  void _onMapLibreCreated(ml.MapLibreMapController controller) {
    final previous = _mapLibreController;
    previous?.onFeatureTapped.remove(_onMapLibreFeatureTapped);
    previous?.removeListener(_scheduleCameraFramingRefresh);
    _mapLibreController = controller;
    if (_mapRenderingPaused) {
      unawaited(_setMapLibreRenderingPaused(controller, paused: true));
    }
    controller.onFeatureTapped.add(_onMapLibreFeatureTapped);
    // The controller notifies on every camera move, which is how the map's own
    // camera reaches the arrival test (#141). It only ever *reports* that camera
    // when `trackCameraPosition` is set - see [_buildMapLibreMap]. The
    // measurement is deferred and only rebuilds when its answer changes, so the
    // platform view is not resized mid-gesture.
    controller.addListener(_scheduleCameraFramingRefresh);
  }

  void _onMapLibreCameraMove(ml.CameraPosition camera) {
    if (_mapRenderingPaused ||
        !MapCameraCommand.isUsable(
          latitude: camera.target.latitude,
          longitude: camera.target.longitude,
          zoom: camera.zoom,
          tilt: camera.tilt,
          bearing: camera.bearing,
        )) {
      return;
    }
    _updateViewportZoom(camera.zoom);
    if ((camera.bearing - _mapBearing.value).abs() >= 0.25) {
      _mapBearing.value = camera.bearing;
    }
    if (kDebugMode) {
      final commanded = _commandedViewport;
      final drift = commanded == null
          ? null
          : _mapDistanceMeters(
              GeoPoint(
                latitude: camera.target.latitude,
                longitude: camera.target.longitude,
              ),
              commanded.target,
            );
      debugPrint(
        'Ride map camera: centre=${camera.target.latitude.toStringAsFixed(6)},'
        '${camera.target.longitude.toStringAsFixed(6)} '
        'zoom=${camera.zoom.toStringAsFixed(2)} '
        'follow=$_navigationMode '
        'commanded=${commanded != null} '
        'drift=${drift?.toStringAsFixed(1) ?? 'n/a'}m '
        'locked=$_cameraArrivedAtCommandedViewport',
      );
    }
    _scheduleCameraFramingRefresh();
  }

  MapNavigationPosition? get _navigationFix => widget.navigationPosition?.value;

  GeoPoint? get _effectivePosition =>
      _navigationFix?.point ?? widget.currentPosition?.value;

  bool get _isMoving => _navigationFix?.isMoving ?? false;

  /// Speed used to decide whether the reported course can be trusted. A fix
  /// without a speed still counts as moving when the position source says so;
  /// otherwise a device that reports heading but no speed would never rotate.
  double get _bearingSpeedMetersPerSecond {
    final speed =
        _smoothedNavigationSpeedMetersPerSecond ??
        _navigationFix?.speedMetersPerSecond;
    if (speed != null && speed.isFinite) return speed;
    return _isMoving ? _headingSmoother.freezeBelowMetersPerSecond : 0;
  }

  double get _navigationCameraBearingDegrees => navigationCameraBearingFor(
    orientation: _mapOrientation,
    travelBearingDegrees: _cameraBearingDegrees,
  );

  void _toggleMapOrientation() {
    setState(() {
      _mapOrientation = switch (_mapOrientation) {
        NavigationMapOrientation.northUp =>
          NavigationMapOrientation.directionOfTravel,
        NavigationMapOrientation.directionOfTravel =>
          NavigationMapOrientation.northUp,
      };
      if (_effectivePosition != null) {
        // Orientation is independent of following. Keep the rider anchored
        // while the compass changes the frame from north-up to heading-up or
        // back again (#656).
        _navigationMode = true;
        _navigationCanvasActive = true;
        _autoFollowSuppressed = false;
        _releaseNavigationViewport();
      }
    });
    if (_navigationMode && _effectivePosition != null) {
      unawaited(
        _followNavigationCamera(
          force: true,
          transitionDuration: const Duration(milliseconds: 450),
        ),
      );
    }
  }

  /// Restarts the silence window. Called for **every** fix, with or without a
  /// speed, because a fix arriving is evidence the platform is still tracking.
  void _markRiderTrackingObserved() {
    final windows = riderSpeedSilenceWindows(
      lastObservedSpeedMetersPerSecond: _lastObservedRiderSpeed,
    );
    _riderSpeedStalenessTimer?.cancel();
    _riderSpeedStalenessTimer = Timer(windows.freshFor, _retireRiderSpeed);
    // A second, longer timer that decides what silence *means* (#445).
    //
    // The window above retires the number; this one asks whether the rider
    // stopped. It cannot be the same timer because they answer different
    // questions and a stopped rider must be able to read zero rather than a
    // blank where their speed used to be.
    _riderStoppedTimer?.cancel();
    _riderStoppedTimer = Timer(windows.resolveAfter, _resolveSilentSpeed);
  }

  /// Decides whether continued silence means the bike stopped, or that tracking
  /// was lost (#445).
  void _resolveSilentSpeed() {
    if (!mounted) return;
    final reading = stoppedSpeedReading(
      lastObservedSpeedMetersPerSecond: _lastObservedRiderSpeed,
      silence: riderSpeedSilenceWindows(
        lastObservedSpeedMetersPerSecond: _lastObservedRiderSpeed,
      ).resolveAfter,
    );
    _riderSpeed.value = switch (reading) {
      // Not `ageing`: this is a current, believed reading rather than a held
      // one.
      StoppedSpeedReading.stopped => (value: 0, ageing: false),
      StoppedSpeedReading.unknown => null,
    };
  }

  /// Marks a held value as no longer current once it is older than the freshness
  /// window, while fixes are still arriving.
  void _ageRiderSpeedIfStale(DateTime at) {
    final observedAt = _riderSpeedObservedAt;
    if (observedAt == null) return;
    if (at.difference(observedAt) < _riderSpeedFreshness) return;
    if (_riderSpeed.value case final current? when !current.ageing) {
      _riderSpeed.value = (value: current.value, ageing: true);
    }
  }

  /// Ages the readout and clears the smoother together.
  ///
  /// Leaving the smoother primed with the last moving value would blend it back
  /// in on the first fix after a stop, so a rider pulling away would watch the
  /// number climb out of a stale one instead of reading their real speed.
  void _retireRiderSpeed() {
    _riderSpeedStalenessTimer?.cancel();
    _riderSpeedStalenessTimer = null;
    _riderSpeedObservedAt = null;
    _smoothedNavigationSpeedMetersPerSecond = null;
    if (_riderSpeed.value case final current? when !current.ageing) {
      _riderSpeed.value = (value: current.value, ageing: true);
    }
  }

  /// The rotation deadband tightens inside this distance so the map bearing
  /// cannot lag at the junction the rider is being told about.
  static const _maneuverDeadbandTightenMeters = 150.0;

  bool get _maneuverImminent {
    final guidance = _navigationGuidance.value.guidance;
    return guidance != null &&
        guidance.distanceMeters <= _maneuverDeadbandTightenMeters;
  }

  /// Height of the map viewport as laid out, falling back to the screen height
  /// before the first frame.
  double get _mapViewportHeightPixels {
    final height = _mapViewportKey.currentContext?.size?.height;
    return height != null && height > 0
        ? height
        : MediaQuery.sizeOf(context).height;
  }

  /// Width of the laid-out map, with the screen as the first-frame fallback.
  double get _mapViewportWidthPixels {
    final width = _mapViewportKey.currentContext?.size?.width;
    return width != null && width > 0
        ? width
        : MediaQuery.sizeOf(context).width;
  }

  /// Whether this route is ridden on the left.
  ///
  /// The driving side remains route metadata for projected displays. It no
  /// longer mirrors the landscape camera: the status/action rail is fixed on
  /// the left, so both driving sides keep the bike in the open right third.
  ///
  /// The asymmetry below is deliberate, and reads the field as the engine seems
  /// to mean it: `left` is only ever emitted where the data says so, while
  /// `right` also arrives where the engine simply has nothing — which is why two
  /// thirds of a British ride came back `right`. So one explicit `left`
  /// outweighs any number of `right`s, and only a route with no `left` anywhere
  /// is treated as right-hand traffic. An unannotated route keeps the product's
  /// UK default, as before.
  ///
  /// The cost of this asymmetry is a genuinely right-hand-traffic route carrying
  /// one spurious `left` step being reported as left-hand traffic. Camera
  /// visibility is unaffected because its anchor is now jurisdiction-neutral.
  bool get _routeUsesLeftHandTraffic {
    var right = 0;
    for (final maneuver in _route?.maneuvers ?? const <RouteManeuver>[]) {
      switch (maneuver.drivingSide?.trim().toLowerCase()) {
        case 'left':
          return true;
        case 'right':
          right += 1;
      }
    }
    return right == 0;
  }

  /// The space a full-screen interrupt must leave alone.
  ///
  /// A critical message from another rider takes the map over, but not the next
  /// turn and not the dock: a rider has to be able to leave, call for help and
  /// see where they are going without clearing somebody else's alert first
  /// (#177). Portrait leaves the measured card and band; landscape has both of
  /// them in one column, so it leaves the column, and the row in the opposite
  /// corner that Leave is in.
  EdgeInsets _interruptInsets({
    required bool landscape,
    required double safeLeft,
    required double safeTop,
  }) {
    if (landscape) {
      return EdgeInsets.only(
        left: safeLeft + 10 + rideHudColumnWidth + 10,
        bottom: widget.onLeaveRide == null
            ? 0
            : _overlayBottomInsetPixels +
                  10 +
                  RideDockTarget.standstillHeight +
                  8,
      );
    }
    final band = _measuredBottomChromeHeight > 0
        ? _measuredBottomChromeHeight
        : _portraitDockFallback;
    return EdgeInsets.only(
      top: _measuredTurnCardHeight > 0
          ? safeTop + 8 + _measuredTurnCardHeight + 8
          : 0,
      bottom: band + _overlayBottomInsetPixels + 8,
    );
  }

  static const _portraitHudMargin = 12.0;

  /// The dock at its tallest with nothing standing on it. Only used before the
  /// first frame has been measured, where covering a target would be worse than
  /// reserving slightly too much.
  static const _portraitDockFallback =
      8.0 +
      RideDockTarget.standstillHeight +
      8 +
      48 +
      8 +
      RideDockTarget.targetHeight +
      8 +
      _portraitHudMargin;

  /// The bottom band's height as last laid out.
  ///
  /// Recorded after a frame rather than read during one: a render object's size
  /// is not available while building. The band is on screen continuously, so by
  /// the time an alert interrupts this is already the real measurement.
  double _measuredBottomChromeHeight = 0;

  /// The turn card's height as last laid out, or zero when there is none.
  double _measuredTurnCardHeight = 0;

  /// The last answer given to [RideMapScreen.onRideMenuShown]. Null until the
  /// first, so a new map always says where it stands.
  bool? _reportedRideMenuShown;

  void _reportRideMenuShown(bool shown) {
    if (widget.onRideMenuShown == null || shown == _reportedRideMenuShown) {
      return;
    }
    _reportedRideMenuShown = shown;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRideMenuShown?.call(shown);
    });
  }

  void _recordBottomChromeHeight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Initial fitting owns the first camera move. Starting a second move
      // before FlutterMap finishes that fit gets overwritten and throttles the
      // real follow request. Reframe changed chrome only after arrival.
      final layout = _navigationOcclusions.toString();
      if (layout != _lastOcclusionLayout) {
        _lastOcclusionLayout = layout;
        if (_navigationMode &&
            _cameraArrivedAtCommandedViewport &&
            _effectivePosition != null) {
          unawaited(
            _followNavigationCamera(
              force: true,
              transitionDuration: Duration.zero,
            ),
          );
        }
      }
      final measured = _bottomChromeHeightPixels;
      final turnCard = _turnCardKey.currentContext?.size?.height ?? 0;
      if (measured == _measuredBottomChromeHeight &&
          turnCard == _measuredTurnCardHeight) {
        return;
      }
      setState(() {
        _measuredBottomChromeHeight = measured;
        _measuredTurnCardHeight = turnCard;
      });
    });
  }

  /// Height of the portrait bottom chrome band as laid out, including the
  /// margin below it.
  double get _bottomChromeHeightPixels {
    final dock = _dockKey.currentContext?.size?.height ?? 0;
    final alerts = _alertRailVisibleHeight;
    final pill = _rainLockSlotKey.currentContext?.size?.height ?? 0;
    if (dock == 0 && alerts == 0 && pill == 0) return 0;
    return dock +
        alerts +
        (pill > 0 ? pill + RideHudLayout.gap : 0) +
        (dock > 0 && alerts > 0 ? RideHudLayout.gap : 0) +
        _portraitHudMargin;
  }

  /// The alerts as drawn, not as long as they would be if they did not scroll.
  double get _alertRailVisibleHeight {
    final rail = _alertRailKey.currentContext;
    if (rail == null) return 0;
    final box = Scrollable.maybeOf(rail)?.context.findRenderObject();
    // The scroll view ends with the gap that stands it off the dock.
    return box is RenderBox && box.hasSize
        ? math.max(0, box.size.height - RideHudLayout.gap)
        : 0;
  }

  /// The offset the bottom rail is drawn at, which the rail's own height is
  /// measured on top of.
  ///
  /// This is `overlayBottom` in [build], and deliberately the same expression:
  /// the system inset plus the host's bar, if a host stands one on this map.
  /// The comment there says the camera's bottom-chrome fraction "measures this
  /// band too and has to agree with what is drawn in it" — and it did not. The
  /// two measurements below report only how tall the rail is, so the camera was
  /// told a band that started at the bottom of the display while the rail
  /// actually starts this far above it (#608).
  ///
  /// Counted in both orientations, unlike the two below: the system inset and a
  /// host's bar are both full width, so there is no orientation in which the
  /// marker escapes them.
  double get _overlayBottomInsetPixels =>
      MediaQuery.paddingOf(context).bottom +
      (widget.hostChrome?.bottomInset ?? 0) +
      (_showHostBar ? hostMapBarHeight + hostMapBarMargin : 0);

  /// Whether Free Roam's bar is on the map: while it is being browsed, and not
  /// once a route is being followed. Then the dock is the bottom of the screen
  /// and its menu holds everything the bar did.
  bool get _showHostBar =>
      widget.hostChrome != null &&
      !widget.isNavigating &&
      !_navigationCanvasActive;

  /// Every surface the rider's marker must not be drawn under.
  List<Rect> get _navigationOcclusions {
    final viewport = _mapViewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return const [];
    final origin = viewport.localToGlobal(Offset.zero);
    return [
      for (final key in [
        _turnCardKey,
        _dockKey,
        _rainLockSlotKey,
        _alertRailKey,
        _landscapeTrailingKey,
        _speedOcclusionKey,
        _miniMapOcclusionKey,
      ])
        if (key.currentContext?.findRenderObject() case final RenderBox box
            when box.hasSize)
          (box.localToGlobal(Offset.zero) - origin) & box.size,
    ];
  }

  /// The camera framing following the rider would produce right now.
  ///
  /// Shared by [_followNavigationCamera], which drives the map to it, and by
  /// [_measureMapFramedOnRider], which measures the map against it, so the
  /// framing the camera aims for and the framing the map is judged by cannot
  /// drift apart.
  ({GeoPoint target, NavigationCameraPlan plan}) _followCameraFraming(
    GeoPoint position,
  ) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final viewportHeight = _mapViewportHeightPixels;
    final viewportWidth = _mapViewportWidthPixels;
    final plan = NavigationCameraPlanner.plan(
      speedMetersPerSecond:
          _smoothedNavigationSpeedMetersPerSecond ??
          _navigationFix?.speedMetersPerSecond,
      landscape: landscape,
      viewportHeightPixels: viewportHeight,
      viewportWidthPixels: viewportWidth,
      latitudeDegrees: position.latitude,
      bottomChromeFraction: viewportHeight <= 0
          ? 0
          // Landscape has no band: its surfaces are beside the rider, and the
          // occlusions below say exactly where.
          : ((landscape ? 0 : _bottomChromeHeightPixels) +
                    _overlayBottomInsetPixels) /
                viewportHeight,
      leftHandTraffic: _routeUsesLeftHandTraffic,
      occlusions: _navigationOcclusions,
      topInsetPixels: MediaQuery.paddingOf(context).top,
      speedZoomOffset: (widget.speedAdaptiveZoom?.enabled ?? true)
          ? _speedZoomGovernor.offset
          : null,
    );
    // MapLibre is tilted, so the bias is the perspective look-ahead the plan
    // solved. FlutterMap is flat, so it is a straight ground offset at that
    // renderer's own scale.
    final lookAhead = _usesMapLibreRenderer
        ? plan.lookAheadMeters
        : NavigationCameraPlanner.flatLookAheadMetersFor(
            zoom: plan.zoom,
            forwardBiasPixels: plan.forwardBiasPixels,
            latitudeDegrees: position.latitude,
          );
    final lateralOffset = NavigationCameraPlanner.lateralTargetOffsetMetersFor(
      zoom: plan.zoom,
      lateralBiasPixels: plan.lateralBiasPixels,
      latitudeDegrees: position.latitude,
      tileSize: _usesMapLibreRenderer ? 512 : 256,
    );
    var target = lookAhead == 0
        ? position
        : _pointAhead(position, _cameraBearingDegrees, lookAhead);
    if (lateralOffset != 0) {
      target = _pointAhead(
        target,
        _cameraBearingDegrees + (lateralOffset > 0 ? 90 : -90),
        lateralOffset.abs(),
      );
    }
    return (target: target, plan: plan);
  }

  /// Whether the camera **is** the navigation viewport right now: follow mode
  /// owns it, and the map has reported arriving at the framing follow commanded.
  ///
  /// This is the condition "Follow me" answers, and it is deliberately not "is
  /// the rider roughly in frame". The maintainer's contract (#141) is that the
  /// control is there whenever the camera has moved away from the navigation
  /// viewport *at all*, that tapping it goes to that viewport - following the
  /// rider icon, heading up, road ahead - and that it hides only once the camera
  /// is genuinely locked into it.
  ///
  /// Three attempts got here:
  ///
  /// - #125 asked whether a pan had interrupted an *active* follow. Follow mode
  ///   needs movement, so a phone on a desk was never following, a pan suppressed
  ///   nothing, and the button never appeared.
  /// - #133 asked whether the rider was roughly in frame, against a freshly
  ///   planned framing with a 56 px tolerance. Two things beat it on a phone, both
  ///   measured on an SE on 26 July 2026: the MapLibre camera was frozen (see
  ///   `trackCameraPosition` in [_buildMapLibreMap]), and once unfrozen that
  ///   tolerance was 1363 m of ground at the zoom the map sat at, so a map panned
  ///   468 m off the rider still reported itself framed.
  /// - This one asks whether follow mode owns the camera and has arrived. Losing
  ///   the viewport is not a distance judgement at all: a pan hands the camera
  ///   over ([_stopFollowing]), and the control returns on the first 8 px of
  ///   movement. Distance is only used to decide whether a camera follow mode is
  ///   still easing has got there yet.
  bool get _navigationViewportLocked {
    if (_effectivePosition == null) return false;
    if (!_navigationMode) return false;
    return _cameraArrivedAtCommandedViewport;
  }

  /// The framing [_followNavigationCamera] last drove the camera to.
  ///
  /// Compared against what the map reports, this answers "did the camera get
  /// where we sent it". Comparing against a freshly *planned* framing instead is
  /// what let a camera the app had never driven pass the test (#141).
  ({GeoPoint target, double zoom})? _commandedViewport;

  /// Sticky once the camera has arrived: while follow mode still owns the camera,
  /// the only things that can take the viewport away are a gesture and another
  /// surface claiming the camera, and both clear [_navigationMode]. Re-testing
  /// the distance every frame would flicker the control on and off as the camera
  /// chases a moving rider between commands.
  bool _cameraArrivedAtCommandedViewport = false;

  /// Forgets both the commanded viewport and the arrival, so nothing can report a
  /// lock the camera no longer has. Called from every site that takes the camera
  /// away from follow mode.
  void _releaseNavigationViewport() {
    _commandedViewport = null;
    _cameraArrivedAtCommandedViewport = false;
  }

  bool _measureCameraArrival() {
    final rider = _effectivePosition;
    if (rider == null) return false;
    if (!_navigationMode) return false;
    // Already locked, and follow mode still owns the camera.
    if (_cameraArrivedAtCommandedViewport) return true;
    final commanded = _commandedViewport;
    // Follow mode has not driven the camera anywhere yet, so there is no
    // viewport to be locked into.
    if (commanded == null) return false;
    if (_usesMapLibreRenderer) {
      final camera = _mapLibreController?.cameraPosition;
      // A camera the platform has not reported is not an arrival. #133 read the
      // unknown case as "framed" and hid the control on the strength of it.
      if (camera == null) return false;
      return NavigationCameraPlanner.settledOnViewport(
        driftMeters: _mapDistanceMeters(
          GeoPoint(
            latitude: camera.target.latitude,
            longitude: camera.target.longitude,
          ),
          commanded.target,
        ),
        zoomDelta: camera.zoom - commanded.zoom,
        zoom: camera.zoom,
        latitudeDegrees: rider.latitude,
        tileSize: 512,
      );
    }
    try {
      final camera = _mapController.camera;
      return NavigationCameraPlanner.settledOnViewport(
        driftMeters: _mapDistanceMeters(
          GeoPoint(
            latitude: camera.center.latitude,
            longitude: camera.center.longitude,
          ),
          commanded.target,
        ),
        zoomDelta: camera.zoom - commanded.zoom,
        zoom: camera.zoom,
        latitudeDegrees: rider.latitude,
        tileSize: 256,
      );
    } on Object {
      // FlutterMap throws until it has been laid out once, and an unattached map
      // has not arrived anywhere.
      return false;
    }
  }

  /// Re-tests the arrival after the frame currently being built.
  ///
  /// Always deferred: the measurement reads laid-out sizes, and camera events
  /// can arrive from inside a build or layout pass, where `BuildContext.size`
  /// throws.
  void _scheduleCameraFramingRefresh() {
    if (_mapRenderingPaused || _cameraFramingRefreshScheduled) return;
    _cameraFramingRefreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cameraFramingRefreshScheduled = false;
      if (!mounted) return;
      final arrived = _measureCameraArrival();
      if (arrived == _cameraArrivedAtCommandedViewport) return;
      setState(() => _cameraArrivedAtCommandedViewport = arrived);
    });
  }

  /// Reads what Settings may have changed: when the map opens, and each time it
  /// is in front again. Settings keeps copies of its own, so nothing is pushed.
  Future<void> _loadRiderSettings() async {
    try {
      final handlebar = widget.handlebarPreferences == null
          ? await HandlebarControllerPreferences.load()
          : null;
      final autoRide = _autoRideOffered
          ? (await AutoRideRecorderPreferences.load()).read()
          : null;
      if (!mounted) {
        handlebar?.dispose();
        return;
      }
      if (autoRide != null) {
        // Switching it off keeps what it had already recorded.
        if (!autoRide.enabled) _finishAutoRide();
        _autoRide.updateSettings(autoRide);
      }
      if (handlebar == null) return;
      if (handlebar.preset == _handlebarPreferences.preset) {
        handlebar.dispose();
        return;
      }
      final previous = _ownHandlebarPreferences;
      setState(() => _ownHandlebarPreferences = handlebar);
      previous?.dispose();
    } on Object catch (error) {
      // The standard layout and no recording: what a rider who never opened
      // Settings has.
      if (kDebugMode) debugPrint('Could not read rider settings: $error');
    }
  }

  /// Free roam only. A group ride keeps its own record.
  bool get _autoRideOffered =>
      widget.hostChrome != null && widget.completedRideStore != null;

  void _observeAutoRide(MapNavigationPosition fix) {
    if (!_autoRideOffered || !_autoRide.settings.enabled) return;
    // Navigation is recorded by the screen that owns it.
    if (widget.isNavigating) {
      _finishAutoRide();
      return;
    }
    if ((fix.accuracyMeters ?? 0) > _autoRideAccuracyMeters) return;
    // The app was asleep for longer than a stop may last, so this is another
    // ride and not the next metre of that one.
    final last = _autoRideLastFixAt;
    if (last != null &&
        fix.recordedAt.difference(last) >= _autoRide.settings.stopIdleTimeout) {
      _finishAutoRide();
    }
    _autoRideLastFixAt = fix.recordedAt;
    final update = _autoRide.onSample(
      point: fix.point,
      // A fix without a speed is not a stop (#285).
      speedMetersPerSecond:
          fix.speedMetersPerSecond ?? _lastObservedRiderSpeed ?? 0,
      timestamp: fix.recordedAt,
    );
    if (update.promotedToRecording) {
      _autoRideId = 'auto-${const Uuid().v4()}';
      _showMessage('Recording this ride on this phone.');
    }
    if (update.shouldFinalise) {
      _finishAutoRide();
      return;
    }
    _autoRideIdleTimer?.cancel();
    // A parked bike sends no fixes at all, so nothing else would end the ride.
    _autoRideIdleTimer = _autoRideId == null
        ? null
        : Timer(_autoRide.settings.stopIdleTimeout, _finishAutoRide);
  }

  CompletedRide? _autoRideSnapshot({required bool complete}) {
    final id = _autoRideId;
    final points = _autoRide.recordedPoints;
    if (id == null || points.length < 2) return null;
    final startedAt = points.first.recordedAt!;
    final endedAt = points.last.recordedAt!;
    return CompletedRide(
      recordingComplete: complete,
      rideId: id,
      rideCode: 'PERSONAL',
      rideName: 'Recorded ride',
      localDisplayName: widget.localDisplayName,
      localRole: RideRole.rider,
      startedAt: startedAt,
      endedAt: endedAt,
      archivedAt: DateTime.now().toUtc(),
      riderCount: 1,
      eventCount: points.length,
      totalDistanceMeters: _autoRide.recordedDistanceMeters,
      markerSessions: const [],
      plannedRoute: null,
      traveledRoute: ImportedRoute(
        id: '$id-travelled',
        name: 'Recorded ride',
        importedAt: endedAt,
        sourceFileName: 'recorded-ride.gpx',
        paths: [
          for (final segment in _localTrailRecorder.continuousSegments(points))
            if (segment.length >= 2)
              RoutePath(kind: RoutePathKind.track, points: segment),
        ],
        waypoints: const [],
      ),
    );
  }

  void _finishAutoRide({bool announce = true}) {
    _autoRideIdleTimer?.cancel();
    _autoRideIdleTimer = null;
    final ride = _autoRideSnapshot(complete: true);
    _autoRide.reset();
    _autoRideId = null;
    _autoRideLastFixAt = null;
    if (ride != null) _saveAutoRide(ride, announce: announce);
  }

  /// In turn, so a checkpoint cannot land on top of the finished ride.
  void _saveAutoRide(CompletedRide ride, {required bool announce}) {
    final store = widget.completedRideStore;
    if (store == null) return;
    final library = widget.recordedRouteStore;
    _autoRideSaves = _autoRideSaves.then((_) async {
      try {
        await fileCompletedRide(store, ride, library: library);
        if (announce) _showMessage('Ride saved to My rides.');
      } on Object catch (error) {
        if (kDebugMode) debugPrint('Could not save a recorded ride: $error');
        if (announce) {
          _showMessage('This ride could not be saved to My rides.');
        }
      }
    });
  }

  void _onPositionChanged() {
    if (!mounted) return;
    final position = _effectivePosition;
    final navigationFix = _navigationFix;
    if (navigationFix != null) {
      if (navigationFix == _lastHandledNavigationFix) return;
      _lastHandledNavigationFix = navigationFix;
      _lastHandledCurrentPosition = null;
    } else {
      if (_sameMapPoint(position, _lastHandledCurrentPosition)) return;
      _lastHandledCurrentPosition = position;
      _lastHandledNavigationFix = null;
    }
    if (position != null) {
      _localTravelDirection.update(
        point: position,
        at: navigationFix?.recordedAt ?? DateTime.now(),
        headingDegrees: navigationFix?.headingDegrees,
        speedMetersPerSecond: navigationFix?.speedMetersPerSecond,
        accuracyMeters: navigationFix?.accuracyMeters ?? 0,
      );
    }
    if (navigationFix != null) _observeAutoRide(navigationFix);
    if (_mapRenderingPaused) {
      final observedAt = navigationFix?.recordedAt ?? DateTime.now();
      if (!_backgroundNavigationRefreshGate.accept(observedAt)) return;
      _progressGeometry = _routeProgressTracker.update(
        _route,
        position,
        recordedAt: navigationFix?.recordedAt ?? DateTime.now(),
        accuracyMeters: navigationFix?.accuracyMeters,
      );
      _saveProgressCheckpoint();
      _rejoinProgressGeometry = _rejoinProgressTracker.update(
        _rejoinRoute,
        position,
      );
      _finishCockpitRejoinIfReached(position);
      _updateBackgroundNavigationGuidance(position);
      _refreshCockpit();
      return;
    }
    _recordLocalTrail(position, navigationFix?.recordedAt);
    _finishRouteStartConnectorIfReached(position);
    final suppliedHeading = _navigationFix?.headingDegrees;
    double? observedHeading;
    if (suppliedHeading != null && suppliedHeading.isFinite) {
      observedHeading = suppliedHeading;
    } else if (position != null &&
        _previousNavigationPoint != null &&
        _pointsDiffer(position, _previousNavigationPoint!)) {
      observedHeading = _bearingDegrees(_previousNavigationPoint!, position);
    }
    _previousNavigationPoint = position;
    if (navigationFix != null) {
      // Any fix, with or without a speed, proves the platform is still tracking,
      // so it restarts the silence window that #210 relies on.
      final at = navigationFix.recordedAt;
      if (navigationFix.speedMetersPerSecond case final speed?
          when speed.isFinite) {
        final boundedSpeed = speed.clamp(0.0, 50.0);
        final previousSpeed = _smoothedNavigationSpeedMetersPerSecond;
        _smoothedNavigationSpeedMetersPerSecond = previousSpeed == null
            ? boundedSpeed
            : previousSpeed * 0.72 + boundedSpeed * 0.28;
        _speedZoomGovernor.update(speedMetersPerSecond: boundedSpeed, at: at);
        _riderSpeedObservedAt = at;
        // Kept past the readout being retired: it is what tells a stop apart
        // from a lost signal when the fixes go quiet (#445).
        _lastObservedRiderSpeed = _smoothedNavigationSpeedMetersPerSecond;
        _riderSpeed.value = (
          value: _smoothedNavigationSpeedMetersPerSecond!,
          ageing: false,
        );
      } else {
        // Deliberately does not clear. Clearing here is what made the readout
        // flicker on a real ride (#285): on Android plenty of fixes carry no
        // speed, so the number was wiped several times a minute while the rider
        // was moving normally. The held value is marked as no longer current
        // instead, and genuine silence still retires it above.
        _ageRiderSpeedIfStale(at);
      }
      // The timer is speed-aware: with a 10 m platform distance filter, a slow
      // town fix is expected to take longer than a motorway fix (#285).
      _markRiderTrackingObserved();
    }
    // The camera follows a smoothed bearing, never the raw per-fix course. The
    // marker keeps the raw heading: it is only drawn rotated while the map is
    // north-up, where an honest arrow matters more than a stable one.
    final smoothedBearing = _headingSmoother.update(
      headingDegrees: observedHeading,
      speedMetersPerSecond: _bearingSpeedMetersPerSecond,
      at: navigationFix?.recordedAt ?? DateTime.now(),
      maneuverImminent: _maneuverImminent,
    );
    if (smoothedBearing != null) _cameraBearingDegrees = smoothedBearing;

    final progressNow = navigationFix?.recordedAt ?? DateTime.now();
    final refreshProgress =
        _lastProgressUpdateAt == null ||
        progressNow.difference(_lastProgressUpdateAt!) >=
            const Duration(milliseconds: 400);
    if (refreshProgress) _lastProgressUpdateAt = progressNow;
    final refreshMapLibrePosition =
        !_usesMapLibreRenderer ||
        _lastMapLibrePositionSyncAt == null ||
        progressNow.difference(_lastMapLibrePositionSyncAt!) >=
            const Duration(milliseconds: 250);
    if (refreshMapLibrePosition) _lastMapLibrePositionSyncAt = progressNow;

    if (!_isMoving) _autoFollowSuppressed = false;
    final previousChromeMode = _chromeStateMachine.mode;
    final nextChromeMode = _chromeStateMachine.update(
      at: progressNow,
      speedMetersPerSecond: navigationFix?.speedMetersPerSecond,
      hasRide: widget.hostChrome == null,
      rideStarted: widget.rideStarted || widget.isNavigating,
    );
    _scheduleChromeModeTick(progressNow);
    final chromeModeChanged = nextChromeMode != previousChromeMode;
    final offerEmergencyActions =
        _emergencyAlertSent &&
        !_isMoving &&
        !_emergencyActionsOpen &&
        !_emergencyActionsDismissed;
    // Both are driven by the bike, not by whether a route was imported (#124).
    final autoFollow = _isMoving && !_autoFollowSuppressed;
    final enableNavigationMode = autoFollow && !_navigationMode;
    // As in `_loadPersistedRoute`: a position is not a reason to take the whole
    // screen away from the chrome. Navigating or moving is (#600).
    final activateNavigationCanvas =
        position != null &&
        (widget.isNavigating || _isMoving) &&
        !_navigationCanvasActive;
    if (refreshProgress) {
      _progressGeometry = _routeProgressTracker.update(
        _route,
        position,
        recordedAt: navigationFix?.recordedAt ?? DateTime.now(),
        accuracyMeters: navigationFix?.accuracyMeters,
      );
      _saveProgressCheckpoint();
      _rejoinProgressGeometry = _rejoinProgressTracker.update(
        _rejoinRoute,
        position,
      );
      _finishCockpitRejoinIfReached(position);
      _updateNavigationGuidance(position);
      _updateHairpinGlance();
      _refreshCockpit();
    }
    _observeSpeedLimit(navigationFix);
    // MapLibre receives sources directly. Keep its platform view mounted while
    // the simulation is running; only FlutterMap needs a widget rebuild for
    // fresh route-progress geometry.
    if (!_usesMapLibreRenderer ||
        enableNavigationMode ||
        activateNavigationCanvas ||
        chromeModeChanged) {
      setState(() {
        if (activateNavigationCanvas) _navigationCanvasActive = true;
        if (autoFollow) {
          _navigationMode = true;
          _navigationCanvasActive = true;
        }
      });
    }
    _scheduleMapLibreSync(
      progress: refreshProgress,
      position: refreshMapLibrePosition,
    );
    if (_navigationMode && position != null && !_mapRenderingPaused) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_followNavigationCamera());
      });
    }
    // A rider standing still with the map panned away gets no camera events at
    // all, so the fix that arrives while they stand there is the one chance to
    // notice the framing was lost (#133).
    _scheduleCameraFramingRefresh();
    if (offerEmergencyActions) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_showEmergencyActions());
      });
    }
    unawaited(_publishGroupPipSnapshot());
  }

  /// Feeds the speed-limit controller, which resolves the road from one fix.
  ///
  /// Deliberately the navigation fix rather than the bare current position: the
  /// confidence test that replaced the wait-for-movement delay is built on
  /// reported accuracy and heading, and a position without them cannot be tested
  /// for confidence at all (#126).
  void _observeSpeedLimit(MapNavigationPosition? fix) {
    if (fix == null) return;
    final location = SpeedLimitLocation(
      point: fix.point,
      recordedAt: fix.recordedAt,
      accuracyMeters: fix.accuracyMeters,
      headingDegrees: fix.headingDegrees,
    );
    _speedLimitDisplay.observe(location);
    _speedLimitDisplay.prefetchAhead(
      current: location,
      routeAhead:
          _navigationProgressGeometry.remainingPaths.firstOrNull ??
          const <GeoPoint>[],
    );
  }

  void _updateNavigationGuidance(GeoPoint? position) {
    final next = _assessNavigationGuidance(position);
    _backgroundNavigationGuidance = next;
    final current = _navigationGuidance.value;
    final visibilityChanged = current.isVisible != next.isVisible;
    final stateChanged = current.state != next.state;
    final unchanged = _sameNavigationGuidance(current, next);
    if (!unchanged) {
      _navigationGuidance.value = next;
      widget.onNavigationGuidanceChanged?.call(next.guidance);
      if (stateChanged && kDebugMode) {
        debugPrint('Navigation guidance: ${next.state.name} — ${next.message}');
      }
      if ((visibilityChanged || stateChanged) && mounted) setState(() {});
    }
  }

  NavigationGuidanceAssessment _assessNavigationGuidance(GeoPoint? position) {
    final navigationRoute = _rejoinRoute ?? _route;
    // The course and speed belong to the fix, so they are only used when the
    // position being judged is that fix (#941).
    final fix = _navigationFix;
    final fixAtPosition = fix != null && identical(fix.point, position);
    return _navigationGuidancePlanner.assess(
      route: navigationRoute,
      position: position,
      progressMeters: _navigationProgressGeometry.progressMeters,
      minimumManeuverProgressMeters: _rejoinRoute == null
          ? _mainRouteGuidanceFloorMeters
          : null,
      headingDegrees: fixAtPosition ? fix.headingDegrees : null,
      speedMetersPerSecond: fixAtPosition ? fix.speedMetersPerSecond : null,
    );
  }

  void _updateBackgroundNavigationGuidance(GeoPoint? position) {
    final next = _assessNavigationGuidance(position);
    final unchanged = _sameNavigationGuidance(
      _backgroundNavigationGuidance,
      next,
    );
    if (!unchanged) {
      _backgroundNavigationGuidance = next;
      // Speech and CarPlay are owned by the shell and remain useful while the
      // phone is locked. Do not touch the map's ValueNotifier or call setState:
      // both are presentation work for a suspended Flutter surface.
      widget.onNavigationGuidanceChanged?.call(next.guidance);
    }
  }

  static bool _sameNavigationGuidance(
    NavigationGuidanceAssessment current,
    NavigationGuidanceAssessment next,
  ) {
    if (current.state != next.state) return false;
    final currentGuidance = current.guidance;
    final nextGuidance = next.guidance;
    if (currentGuidance == null || nextGuidance == null) {
      return currentGuidance == null && nextGuidance == null;
    }
    // A short final step must still replace the countdown with the arrival.
    return currentGuidance.maneuver == nextGuidance.maneuver &&
        currentGuidance.atArrival == nextGuidance.atArrival &&
        (currentGuidance.distanceMeters - nextGuidance.distanceMeters).abs() <
            5;
  }

  void _onRejoinNavigationRouteChanged() {
    final hasExternalRejoinRoute = _externalRejoinRoute != null;
    if (_hadExternalRejoinRoute && !hasExternalRejoinRoute) {
      // The advisory route has just delivered the rider through its rejoin
      // junction. Do not immediately resurrect the planned-route instruction
      // for that same junction; continue with the first genuinely later turn.
      _mainRouteGuidanceFloorMeters =
          _progressGeometry.progressMeters +
          _navigationGuidancePlanner.passedToleranceMeters;
    }
    _hadExternalRejoinRoute = hasExternalRejoinRoute;
    if (_externalRejoinRoute != null && _routeStartConnector != null) {
      setState(() {
        _setRouteStartConnector(null);
        _rejoinProgressTracker.reset();
      });
    }
    _rejoinProgressGeometry = _rejoinProgressTracker.update(
      _rejoinRoute,
      _effectivePosition,
    );
    _updateNavigationGuidance(_effectivePosition);
    _refreshCockpit();
    _observeSpeedLimit(_navigationFix);
    _scheduleMapLibreSync(progress: true, overlays: true);
  }

  void _onOverlayDataChanged() {
    if (!mounted || _mapRenderingPaused) return;
    // The mini-map listens to rider updates itself. Rebuilding the parent
    // platform map here can resize it and briefly bring the top chrome back.
    if (!_usesMapLibreRenderer) setState(() {});
    _scheduleMapLibreSync(overlays: true);
    unawaited(_publishGroupPipSnapshot());
  }

  void _onGroupPipDataChanged() {
    unawaited(_publishGroupPipSnapshot());
  }

  void _onJunctionMarkerChanged() {
    if (!mounted) return;
    final visible = widget.junctionMarkerOverlay?.value?.isLocalMarker ?? false;
    if (visible == _markerOverviewVisible) return;
    setState(() {
      _markerOverviewVisible = visible;
      if (visible) {
        // The junction overview owns the camera while it is up, and takes the
        // whole screen with it: nothing is offered underneath it (#125).
        _navigationMode = false;
        _autoFollowSuppressed = false;
        _releaseNavigationViewport();
      } else if (_effectivePosition != null) {
        // Resuming needs a position, not a route (#124).
        _navigationMode = true;
        _navigationCanvasActive = true;
        _autoFollowSuppressed = false;
      }
    });
    if (visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_showMarkerOverview());
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            _followNavigationCamera(
              force: true,
              transitionDuration: const Duration(milliseconds: 700),
            ),
          );
        }
      });
    }
    unawaited(_publishGroupPipSnapshot());
  }

  void _onFlutterMapEvent(MapEvent event) {
    if (event.source == MapEventSource.nonRotatedSizeChange) return;
    _updateViewportZoom(event.camera.zoom);
    final bearing = compassBearingForFlutterMapRotation(event.camera.rotation);
    if (shortestBearingDeltaDegrees(bearing, _mapBearing.value).abs() >= 0.25) {
      _mapBearing.value = bearing;
    }
    if (_navigationMode &&
        event.source != MapEventSource.mapController &&
        (event.source == MapEventSource.dragStart ||
            event.source == MapEventSource.multiFingerGestureStart ||
            event.source == MapEventSource.doubleTap ||
            event.source == MapEventSource.scrollWheel)) {
      _stopFollowing(suppressAutomatic: _isMoving);
    }
    // Every camera change, including the ones this app asked for: the framing is
    // measured, so the button appears and disappears from where the map actually
    // is rather than from which gesture moved it (#133).
    _scheduleCameraFramingRefresh();
    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd ||
        event is MapEventScrollWheelZoom) {
      final bounds = event.camera.visibleBounds;
      _setDiscoveryViewportCorners([
        GeoPoint(latitude: bounds.south, longitude: bounds.west),
        GeoPoint(latitude: bounds.north, longitude: bounds.east),
      ]);
    }
  }

  Future<void> _updateMapLibreDiscoveryViewport() async {
    if (_mapRenderingPaused) return;
    final controller = _mapLibreController;
    if (controller == null) return;
    try {
      final bounds = await controller.getVisibleRegion();
      _setDiscoveryViewportCorners([
        GeoPoint(
          latitude: bounds.southwest.latitude,
          longitude: bounds.southwest.longitude,
        ),
        GeoPoint(
          latitude: bounds.northeast.latitude,
          longitude: bounds.northeast.longitude,
        ),
      ]);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('Could not update discovery viewport: $error');
      }
    }
  }

  void _setDiscoveryViewportCorners(List<GeoPoint> corners) {
    final previous = _discoveryViewportCorners;
    if (previous != null &&
        previous.length == corners.length &&
        List.generate(
          corners.length,
          (index) =>
              (previous[index].latitude - corners[index].latitude).abs() <
                  0.001 &&
              (previous[index].longitude - corners[index].longitude).abs() <
                  0.001,
        ).every((same) => same)) {
      _scheduleGlobalHeatmapRefresh();
      return;
    }
    if (!mounted) return;
    _personalRideHeatmap?.setViewport(corners);
    setState(() => _discoveryViewportCorners = corners);
    _scheduleMapLibreSync(overlays: true);
    _scheduleGlobalHeatmapRefresh();
    _scheduleFuelPriceRefresh();
  }

  void _updateViewportZoom(double zoom) {
    final previousBand = (_lastViewportZoom * 4).floor();
    _lastViewportZoom = zoom;
    if (!mounted || previousBand == (zoom * 4).floor()) return;
    setState(() {});
    _scheduleMapLibreSync(overlays: true);
  }

  void _onMapPointerDown(PointerDownEvent event) {
    _mapPointerOrigins[event.pointer] = event.localPosition;
    if (_mapPointerOrigins.length > 1) {
      if (kDebugMode) {
        debugPrint('Ride map gesture: pinch started; handing camera to rider.');
      }
      _suppressFollowForMapGesture();
    }
  }

  void _onMapPointerMove(PointerMoveEvent event) {
    final origin = _mapPointerOrigins[event.pointer];
    if (origin != null && (event.localPosition - origin).distance >= 8) {
      if (kDebugMode) {
        debugPrint(
          'Ride map gesture: pan threshold crossed; handing camera to rider.',
        );
      }
      _suppressFollowForMapGesture();
    }
  }

  void _onMapPointerUp(PointerUpEvent event) {
    _mapPointerOrigins.remove(event.pointer);
  }

  void _onMapPointerCancel(PointerCancelEvent event) {
    _mapPointerOrigins.remove(event.pointer);
  }

  void _suppressFollowForMapGesture() {
    if (_navigationMode) {
      _stopFollowing(suppressAutomatic: _isMoving);
    }
  }

  Future<void> _toggleNavigationMode() async {
    if (_navigationMode) {
      _stopFollowing(suppressAutomatic: _isMoving);
      return;
    }
    if (_effectivePosition == null) {
      final acquired = await widget.acquireCurrentPosition?.call();
      if (!mounted) return;
      if (acquired == null && _effectivePosition == null) {
        _showMessage(
          'Could not get your position. Check Location Services and '
          'Tail End Charlie location access.',
        );
        return;
      }
    }
    setState(() {
      _navigationMode = true;
      _navigationCanvasActive = true;
      _autoFollowSuppressed = false;
      // Taking the camera is not arriving at the viewport. The control stays on
      // screen until the map reports it got there (#141), because a rider
      // watching the map ease across has not been given the viewport yet.
      _releaseNavigationViewport();
    });
    // Going to the navigation viewport is a change of framing, not a tracking
    // update, so it is eased rather than run at the linear rate the per-fix
    // updates use.
    unawaited(
      _followNavigationCamera(
        force: true,
        transitionDuration: const Duration(milliseconds: 700),
      ),
    );
  }

  /// Hands the camera back to the rider.
  ///
  /// Every caller is a deliberate act - a pan, a pinch, a scroll, or fitting the
  /// whole route. Giving the camera up is what puts "Follow me" back on screen
  /// (#141): the control returns on the first 8 px of a pan, with no distance
  /// judgement that could swallow it.
  void _stopFollowing({required bool suppressAutomatic}) {
    if (!mounted) return;
    setState(() {
      _navigationMode = false;
      _autoFollowSuppressed = suppressAutomatic;
      _releaseNavigationViewport();
    });
    // FlutterMap does not cancel a controller-driven animation when a gesture
    // starts, and each tick of that animation sets the camera outright - so a pan
    // begun during a follow transition was silently dragged back onto the rider.
    // Handing the camera over means letting go of it.
    if (!_usesMapLibreRenderer) {
      try {
        _mapController.stopAnimationRaw();
      } on Object {
        // Nothing is attached yet, so nothing is animating.
      }
    }
    _scheduleCameraFramingRefresh();
  }

  /// The one quick message on screen, or null.
  ///
  /// Another rider's outstanding message always wins over this rider's own
  /// receipt: somebody waiting for help outranks being told that somebody saw
  /// you. The list arrives most-urgent-first, so this is a scan for the first
  /// row that is still worth showing rather than a re-sort.
  RideQuickMessageAlert? _presentedQuickMessage(
    List<RideQuickMessageAlert> alerts,
  ) {
    for (final alert in alerts) {
      if (!alert.message.raisedFromLocalRider) return alert;
    }
    for (final alert in alerts) {
      if (alert.message.isAcknowledged &&
          !_dismissedQuickMessageReceipts.contains(alert.message.eventId) &&
          !widget.dismissedQuickMessageReceiptIds.contains(
            alert.message.eventId,
          )) {
        return alert;
      }
    }
    return null;
  }

  /// How many other riders' messages are still waiting, so the row can say what
  /// is behind it rather than hiding it.
  int _outstandingQuickMessageCount(List<RideQuickMessageAlert> alerts) =>
      alerts.where((alert) => !alert.message.raisedFromLocalRider).length;

  /// The quick message that may take the screen over right now, if any.
  ///
  /// Critical only, never this rider's own, and never one whose interrupt has
  /// already been closed. Closing it loses nothing: the persistent row in the
  /// band stays until the message is acknowledged.
  RideQuickMessageAlert? _interruptingQuickMessage(
    List<RideQuickMessageAlert> alerts,
  ) {
    for (final alert in alerts) {
      if (alert.message.interrupts &&
          !alert.message.raisedFromLocalRider &&
          !_dismissedQuickMessageInterrupts.contains(alert.message.eventId) &&
          !widget.dismissedQuickMessageInterruptIds.contains(
            alert.message.eventId,
          )) {
        return alert;
      }
    }
    return null;
  }

  void _dismissQuickMessageReceipt(String id) {
    setState(() => _dismissedQuickMessageReceipts.add(id));
    widget.onDismissQuickMessageReceipt?.call(id);
  }

  void _dismissEnforcementAlert(String hazardId) {
    setState(() => _dismissedEnforcementAlertId = hazardId);
    // Reported up so the decision survives this widget being rebuilt by a tab
    // change (#282).
    widget.onDismissEnforcementAlert?.call(hazardId);
  }

  /// A press on the handlebar controller. It works through the rain lock, which
  /// is there for what lands on the glass.
  void _onHandlebarAction(HandlebarAction action) {
    switch (action) {
      case HandlebarAction.zoomIn:
        _zoomMapBy(1);
      case HandlebarAction.zoomOut:
        _zoomMapBy(-1);
      case HandlebarAction.panNorth:
        _panMapBy(const Offset(0, -1));
      case HandlebarAction.panSouth:
        _panMapBy(const Offset(0, 1));
      case HandlebarAction.panEast:
        _panMapBy(const Offset(1, 0));
      case HandlebarAction.panWest:
        _panMapBy(const Offset(-1, 0));
      case HandlebarAction.recenter:
        if (_navigationMode) {
          unawaited(_followNavigationCamera(force: true));
        } else if (_offersFollowMe) {
          unawaited(_toggleNavigationMode());
        } else {
          unawaited(_recenterOnEffectivePosition());
        }
      case HandlebarAction.toggleMute:
        widget.onToggleMute?.call();
      case HandlebarAction.reportHazard:
        if (widget.rideStarted) unawaited(_raiseAlert());
      case HandlebarAction.acknowledgeAlert:
        _acknowledgeFromHandlebar();
      case HandlebarAction.toggleRainLock:
        _rainLock.toggle();
      case HandlebarAction.skipWaypoint:
        // Only out of this rider's own directions. The group's route is not
        // something a single unconfirmed press may change.
        if (_skipNextStop() case final refusal?) _showMessage(refusal);
    }
  }

  static const _skippedStopKey = 'navigation_skipped_stop_v1';

  /// A skip outlives a tab change and a restart, not the day it was made on.
  static const _skippedStopLifetime = Duration(hours: 12);

  /// How far either side of a skipped stop the route may be redrawn. Enough to
  /// drop a detour to a café; the rest of the plan is ridden as it was drawn.
  static const _stopBypassMeters = 1500.0;

  /// The next stop the rider may leave out, or null when there is none.
  ({int index, String? name, double progressMeters})? get _nextSkippableStop {
    final route = _route;
    if (route == null || !widget.isNavigating) return null;
    if (!identical(route, _stopProgressRoute)) {
      _stopProgressRoute = route;
      _stopProgress = routeWaypointProgressMeters(route);
    }
    return nextIntermediateStop(
      route,
      waypointProgressMeters: _stopProgress,
      progressMeters: _progressGeometry.progressMeters,
    );
  }

  /// Leaves the next stop out of this rider's directions. Returns why not, or
  /// null when it was skipped.
  ///
  /// The skip takes effect at once and without signal: the stop is no longer a
  /// stop and the planned line carries on. The road past it is then asked for,
  /// and used only if it is a shorter way that needs no turning round.
  ///
  /// Nothing here is saved to the route store or committed, because a commit
  /// replaces the route for every rider in the group.
  String? _skipNextStop() {
    final route = _route;
    final stop = _nextSkippableStop;
    if (route == null || stop == null) return 'There is no stop to skip.';
    final skipped = route.waypoints[stop.index];
    _useRouteWithSkip(routeWithoutStop(route, stop.index));
    _showMessage('Skipped stop: ${stop.name ?? 'next stop'}');
    // In turn, so a second skip cannot replace the first one's road.
    _stopBypasses = _stopBypasses.then(
      (_) => _bypassStop(skipped, stop.progressMeters),
    );
    return null;
  }

  void _useRouteWithSkip(ImportedRoute next) {
    final previous = _route!;
    final planned = _unskippedRoute ??= previous;
    final fingerprint = RouteProgressTracker.fingerprint(next);
    if (fingerprint != RouteProgressTracker.fingerprint(previous)) {
      // The road is unchanged up to the rider, so their distance along it is.
      _routeProgressTracker.restore(next, {
        ..._routeProgressTracker.checkpoint,
        'route': fingerprint,
      });
    }
    setState(() {
      _route = next;
      _progressGeometry = _routeProgressTracker.update(
        next,
        _effectivePosition,
        recordedAt: _navigationFix?.recordedAt,
        accuracyMeters: _navigationFix?.accuracyMeters,
      );
    });
    _saveProgressCheckpoint(force: true);
    unawaited(
      _progressPreferences
          ?.setString(
            _skippedStopKey,
            jsonEncode({
              'planned': RouteProgressTracker.fingerprint(planned),
              'at': DateTime.now().toUtc().toIso8601String(),
              'route': next.toJson(),
            }),
          )
          .catchError((Object _) => false),
    );
    if (_mapRenderingPaused) {
      _updateBackgroundNavigationGuidance(_effectivePosition);
    } else {
      _updateNavigationGuidance(_effectivePosition);
    }
    _refreshCockpit();
    _scheduleMapLibreSync(progress: true, overlays: true);
    widget.onRouteChanged?.call(next);
  }

  ImportedRoute? _savedSkip(ImportedRoute planned) {
    final raw = _progressPreferences?.getString(_skippedStopKey);
    if (raw == null) return null;
    try {
      final saved = jsonDecode(raw) as Map;
      final age = DateTime.now().difference(
        DateTime.parse(saved['at'] as String),
      );
      if (saved['planned'] != RouteProgressTracker.fingerprint(planned) ||
          age > _skippedStopLifetime) {
        return null;
      }
      return ImportedRoute.fromJson(
        Map<String, Object?>.from(saved['route'] as Map),
      ).withMarkerReview(planned.markerReview);
    } on Object {
      // A damaged record only means the stop is back on the route.
      return null;
    }
  }

  void _forgetSkip() {
    _unskippedRoute = null;
    unawaited(
      _progressPreferences
          ?.remove(_skippedStopKey)
          .catchError((Object _) => false),
    );
  }

  /// Replaces the stretch of road around a skipped stop with the way past it.
  Future<void> _bypassStop(RouteWaypoint stop, double nearMeters) async {
    final base = _route;
    if (!mounted || base == null || _unskippedRoute == null) return;
    final at = routeRejoinProgress(base, stop.point, nearMeters);
    if (at == null) return;
    // Far enough ahead that the rider has not reached it when the answer comes.
    final lead = math.max(150.0, _bearingSpeedMetersPerSecond * 15);
    final bypass = StopBypass.around(
      base,
      stopProgressMeters: at.progressMeters,
      earliestDepartureMeters: _progressGeometry.progressMeters + lead,
      reachMeters: _stopBypassMeters,
    );
    if (bypass == null) return;
    try {
      final road = await _roadRoutingService.routeThrough(
        [bypass.departure, bypass.arrival],
        preferences: base.preferences,
        originBearingDegrees: bypass.departureBearingDegrees,
      );
      final current = _route;
      // A route chosen meanwhile has nothing to do with this one. A second skip
      // keeps the same line, so it still does.
      if (!mounted ||
          current == null ||
          !identical(current.paths, base.paths) ||
          _progressGeometry.progressMeters > bypass.departureMeters) {
        return;
      }
      final next = bypass.apply(current, road);
      if (next != null) _useRouteWithSkip(next);
    } on Object catch (error) {
      // The stop is skipped either way; the planned line is still good to ride.
      if (kDebugMode) debugPrint('Could not route past a skipped stop: $error');
    }
  }

  static const _cockpitRejoinRider = 'cockpit';

  bool get _isCockpitRejoin =>
      _routeStartConnector?.id.startsWith('rejoin-$_cockpitRejoinRider-') ??
      false;

  bool get _canRejoinPlannedRoute =>
      _offPlannedRoute && _rejoinRoute == null && !_rejoiningPlannedRoute;

  /// Directions from here to the planned route ahead of where the rider left
  /// it, never back to its start. Returns why not, or null when they are ready.
  Future<String?> _rejoinPlannedRoute() async {
    final route = _route;
    final fix = _navigationFix;
    final position = _effectivePosition;
    if (route == null || position == null || !_offPlannedRoute) {
      return 'You are already on the route.';
    }
    if (_rejoinRoute != null || _rejoiningPlannedRoute) {
      return 'Directions back to the route are already on their way.';
    }
    final now = DateTime.now();
    final heading = fix?.headingDegrees;
    final speed = fix?.speedMetersPerSecond;
    LocationSample sampleAt(GeoPoint point) => LocationSample(
      position: geo.GeoPoint(
        latitude: point.latitude,
        longitude: point.longitude,
      ),
      recordedAt: fix?.recordedAt ?? now,
      accuracyMeters: math.max(0, fix?.accuracyMeters ?? 0),
      speedMetersPerSecond: speed != null && speed.isFinite && speed >= 0
          ? speed
          : null,
      headingDegrees: heading != null && heading.isFinite
          ? (heading % 360 + 360) % 360
          : null,
    );
    RouteDeviationAssessment assessed(RouteTrackingState state) =>
        RouteDeviationAssessment(
          state: state,
          alertLevel: RouteAlertLevel.none,
          audience: RouteAlertAudience.rider,
          evaluatedAt: now,
          message: '',
        );
    // Only what is left to ride, so that ahead is the only way back there is.
    final ahead = routeSlice(
      primaryRoutePoints(route),
      _progressGeometry.progressMeters,
      double.infinity,
    );
    if (ahead.length < 2) return 'There is no route left to rejoin.';
    final awarenessAhead = [
      for (final point in ahead)
        geo.GeoPoint(latitude: point.latitude, longitude: point.longitude),
    ];
    // One planner per press: the rider asked now, so nothing is throttled. A
    // follower far off course keeps the group's rule, which refuses a way back
    // that might come out ahead of the leader.
    final planner = RouteRejoinPlanner(
      routingService: _roadRoutingService,
      thresholds: widget.routeAuthority == RouteAuthority.follower
          ? const RouteRejoinThresholds()
          : RouteRejoinThresholds.solo,
      distanceUnit: widget.distanceUnit,
    );
    _rejoiningPlannedRoute = true;
    _refreshCockpit();
    try {
      // Tells the planner where the rider left the route.
      await planner.update(
        riderId: _cockpitRejoinRider,
        sample: sampleAt(ahead.first),
        assessment: assessed(RouteTrackingState.onRoute),
        plannedRoute: awarenessAhead,
      );
      final plan = await planner.update(
        riderId: _cockpitRejoinRider,
        sample: sampleAt(position),
        assessment: assessed(RouteTrackingState.offRoute),
        plannedRoute: awarenessAhead,
      );
      if (!mounted) return 'The map was closed. Try again.';
      final leg = rejoinNavigationRoute(plan);
      if (leg == null) return plan.guidance;
      if (!identical(route.paths, _route?.paths)) {
        return 'The route has changed. Try again.';
      }
      // Back on it, or the ride's own way back arrived first.
      if (!_offPlannedRoute || _rejoinRoute != null) return null;
      setState(() {
        _setRouteStartConnector(leg);
        _rejoinProgressTracker.reset();
        _rejoinProgressGeometry = _rejoinProgressTracker.update(
          leg,
          _effectivePosition,
        );
      });
      if (_mapRenderingPaused) {
        _updateBackgroundNavigationGuidance(_effectivePosition);
      } else {
        _updateNavigationGuidance(_effectivePosition);
      }
      _scheduleMapLibreSync(progress: true, overlays: true);
      _showMessage('Rejoining the route ahead.');
      return null;
    } finally {
      _rejoiningPlannedRoute = false;
      if (mounted) _refreshCockpit();
    }
  }

  void _finishCockpitRejoinIfReached(GeoPoint? position) {
    final route = _route;
    if (!_isCockpitRejoin || route == null || position == null) return;
    if (_progressGeometry.distanceOffRouteMeters > 40) {
      // Ridden away from. Dropped, so that Rejoin is offered from here instead
      // of holding on to directions from a road the rider has left.
      if (_rejoinProgressGeometry.progressMeters > 0 &&
          _rejoinProgressGeometry.distanceOffRouteMeters > 150) {
        _dropCockpitRejoin();
      }
      return;
    }
    final left =
        _rejoinProgressGeometry.totalMeters -
        _rejoinProgressGeometry.progressMeters;
    // Crossing the route on the way to the join is not joining it.
    if (left > 60 &&
        routeTravel(
              position: position,
              path: primaryRoutePoints(route),
              headingDegrees: _navigationFix?.headingDegrees,
              speedMetersPerSecond: _navigationFix?.speedMetersPerSecond,
            ) !=
            RouteTravel.along) {
      return;
    }
    // As when the ride's own rejoin route ends: the junction just completed is
    // not the next instruction.
    _mainRouteGuidanceFloorMeters =
        _progressGeometry.progressMeters +
        _navigationGuidancePlanner.passedToleranceMeters;
    _dropCockpitRejoin();
  }

  void _dropCockpitRejoin() {
    setState(() {
      _setRouteStartConnector(null);
      _rejoinProgressTracker.reset();
      _rejoinProgressGeometry = const RouteProgressGeometry.empty();
    });
    _scheduleMapLibreSync(progress: true, overlays: true);
  }

  /// Works out what a projected screen can offer, and says so when it changes.
  void _refreshCockpit() {
    // A rider yet to reach the route is not off it; "Navigate to start" is for
    // them. The gap between the two distances stops the offer flickering.
    _offPlannedRoute =
        _route != null &&
        widget.isNavigating &&
        _progressGeometry.progressMeters > 0 &&
        _progressGeometry.distanceOffRouteMeters >
            (_offPlannedRoute ? 60 : 120);
    final bridge = widget.cockpitBridge;
    if (bridge == null) return;
    final stop = _nextSkippableStop;
    bridge._publish(
      this,
      RideMapCockpitAvailability(
        canSkipNextStop: stop != null,
        nextStopName: stop?.name,
        offRoute: _offPlannedRoute,
        canRejoinRoute: _canRejoinPlannedRoute,
      ),
    );
  }

  /// Answers whatever is most urgent on screen: another rider first, then this
  /// rider's own receipt, then the camera ahead.
  void _acknowledgeFromHandlebar() {
    final alert = _presentedQuickMessage(
      widget.quickMessageAlerts?.value ?? const [],
    );
    if (alert != null) {
      if (alert.message.raisedFromLocalRider) {
        _dismissQuickMessageReceipt(alert.message.eventId);
      } else {
        unawaited(_acknowledgeQuickMessage(alert.message));
      }
      return;
    }
    final enforcement = widget.enforcementAlert?.value;
    if (enforcement != null &&
        enforcement.hazard.id != _dismissedEnforcementAlertId) {
      _dismissEnforcementAlert(enforcement.hazard.id);
    }
  }

  /// Zooming by hand takes the camera from the follow mode, as a pinch does:
  /// the next fix would otherwise put the zoom straight back.
  void _zoomMapBy(double levels) {
    if (_mapRenderingPaused) return;
    _suppressFollowForMapGesture();
    if (_usesMapLibreRenderer && !_usesFlutterVectorFallback) {
      final controller = _mapLibreController;
      if (controller == null) return;
      unawaited(controller.animateCamera(ml.CameraUpdate.zoomBy(levels)));
      return;
    }
    try {
      final camera = _mapController.camera;
      _mapController.move(
        camera.center,
        (camera.zoom + levels).clamp(3.0, 19.0),
      );
    } on Object {
      // Pressed before the map was attached. There is nothing to zoom yet.
    }
  }

  /// Moves the map a quarter of its shorter side.
  void _panMapBy(Offset direction) {
    if (_mapRenderingPaused) return;
    _suppressFollowForMapGesture();
    final step =
        direction *
        math.min(_mapViewportWidthPixels, _mapViewportHeightPixels) *
        0.25;
    if (_usesMapLibreRenderer && !_usesFlutterVectorFallback) {
      final controller = _mapLibreController;
      if (controller == null) return;
      unawaited(
        controller.animateCamera(ml.CameraUpdate.scrollBy(step.dx, step.dy)),
      );
      return;
    }
    try {
      final camera = _mapController.camera;
      _mapController.move(
        camera.screenOffsetToLatLng(
          camera.nonRotatedSize.center(Offset.zero) + step,
        ),
        camera.zoom,
      );
    } on Object {
      // As above.
    }
  }

  Future<void> _acknowledgeQuickMessage(ReceivedQuickMessage message) async {
    final acknowledge = widget.onAcknowledgeQuickMessage;
    if (acknowledge == null || _acknowledgingQuickMessageId != null) return;
    setState(() => _acknowledgingQuickMessageId = message.eventId);
    try {
      await acknowledge(message);
      if (!mounted) return;
      setState(() {
        _acknowledgingQuickMessageId = null;
        _dismissedQuickMessageInterrupts.add(message.eventId);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _acknowledgingQuickMessageId = null);
      _showMessage('Could not acknowledge ${message.label}: $error');
    }
  }

  Future<void> _triggerEmergencyAlert() async {
    final send = widget.onEmergencyAlert;
    if (send == null || _emergencyAlertSending) return;
    setState(() => _emergencyAlertSending = true);
    try {
      await send();
      if (!mounted) return;
      setState(() {
        _emergencyAlertSending = false;
        _emergencyAlertSent = true;
        _emergencyActionsDismissed = false;
      });
      _showMessage('Emergency alert sent to ${_emergencyContactLabel()}.');
      if (!_isMoving) unawaited(_showEmergencyActions());
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _emergencyAlertSending = false);
      _showMessage('Could not send emergency alert: $error');
    }
  }

  String _emergencyContactLabel() {
    final contacts = widget.emergencyContacts;
    if (contacts.isEmpty) return 'the ride group';
    return contacts.map((contact) => contact.shortRoleLabel).join(' and ');
  }

  /// Opens what a rider can do once an SOS has gone.
  ///
  /// Offered unasked only at a standstill. [requested] is the rider pressing SOS
  /// again, which is answered whatever the bike is doing.
  Future<void> _showEmergencyActions({bool requested = false}) async {
    if (!_emergencyAlertSent || _emergencyActionsOpen) return;
    if (_isMoving && !requested) return;
    _emergencyActionsOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (context) => _EmergencyActionsSheet(
          contacts: widget.emergencyContacts,
          stopped: !_isMoving,
          onStandDown: widget.onEmergencyIssue == null
              ? null
              : _standDownEmergency,
          onSendAgain: _triggerEmergencyAlert,
          onIssueSelected: _sendEmergencyIssue,
          onOpenMessages: _openEmergencyMessages,
          onCallContact: _callEmergencyContact,
          onMessageContact: _messageEmergencyContact,
        ),
      );
    } finally {
      _emergencyActionsOpen = false;
      _emergencyActionsDismissed = true;
    }
  }

  Future<void> _sendEmergencyIssue(QuickMessage message) async {
    final send = widget.onEmergencyIssue;
    if (send == null) return;
    await send(message);
    if (!mounted) return;
    _showMessage('${message.label} sent to ${_emergencyContactLabel()}.');
  }

  /// Takes an SOS back, for the rider who hit it by mistake or no longer needs
  /// it.
  ///
  /// `resolved` is what every version of the app already understands as "that is
  /// over": it retires the earlier message on each phone that received it, so a
  /// group is not left turning round for somebody who is fine.
  Future<void> _standDownEmergency() async {
    final send = widget.onEmergencyIssue;
    if (send == null) return;
    try {
      await send(QuickMessage.resolved);
      if (!mounted) return;
      setState(() {
        _emergencyAlertSent = false;
        _emergencyActionsDismissed = false;
      });
      _showMessage('SOS cancelled. The group has been told.');
    } on Object catch (error) {
      if (mounted) _showMessage('Could not cancel the SOS: $error');
    }
  }

  /// Opens the phone's messaging app with a body ready, and **no recipient**.
  ///
  /// Deliberately no recipient: a ride invite carries a code, never a phone
  /// number, so the app has none for the leader, the TEC or anyone else. They
  /// have already been told in-app by the alert that opened this sheet; this is
  /// the rider's route to somebody outside the ride, and they choose who.
  ///
  /// It read as broken because nothing said so at the point of use. On iOS an
  /// empty To: field looks like a bug, and on Android an empty `sms:` is offered
  /// to every messaging app, so picking WhatsApp produced "that phone number is
  /// not registered with WhatsApp" (#173). The control now says what it does,
  /// and the body carries where the rider is, which is the thing worth sending.
  Future<void> _openEmergencyMessages() async {
    final opened = await launchUrl(
      Uri(
        scheme: 'sms',
        queryParameters: {'body': emergencyMessageBody(_effectivePosition)},
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      _showMessage('Could not open Messages on this device.');
    }
  }

  /// Rings a coordination role on the number they themselves shared (#188).
  ///
  /// Only ever reached from a row whose contact carries a number, so there is no
  /// path that dials an ICE contact by mistake: an ICE number never populates
  /// [MapEmergencyContact].
  Future<void> _callEmergencyContact(MapEmergencyContact contact) =>
      _launchEmergencyContact(contact, scheme: 'tel');

  /// Texts a coordination role, with the rider's position already in the body —
  /// the same body #173 put in the contacts-book fallback, because "I have
  /// stopped" is not actionable without where.
  Future<void> _messageEmergencyContact(MapEmergencyContact contact) =>
      _launchEmergencyContact(contact, scheme: 'sms');

  Future<void> _launchEmergencyContact(
    MapEmergencyContact contact, {
    required String scheme,
  }) async {
    final number = contact.phoneNumber;
    if (number == null || number.isEmpty) return;
    widget.onEmergencyContactUsed?.call(contact);
    final opened = await launchUrl(
      Uri(
        scheme: scheme,
        path: number,
        queryParameters: scheme == 'sms'
            ? {'body': emergencyMessageBody(_effectivePosition)}
            : null,
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      _showMessage('Could not reach ${contact.displayName} from this device.');
    }
  }

  void _showWholeRoute() {
    _stopFollowing(suppressAutomatic: _isMoving);
    _fitRoute();
  }

  Future<void> _showMarkerOverview() async {
    final overlay = widget.junctionMarkerOverlay?.value;
    if (overlay == null || !overlay.isLocalMarker) return;
    final points = <GeoPoint>[overlay.markerPoint];
    final localPosition = _effectivePosition;
    if (localPosition != null) points.add(localPosition);
    for (final rider in widget.overlayMarkers?.value ?? const []) {
      if (!rider.id.startsWith('rider-')) continue;
      if (_mapDistanceMeters(overlay.markerPoint, rider.point) <= 1600) {
        points.add(rider.point);
      }
    }
    final distinctPoints = <GeoPoint>[];
    for (final point in points) {
      if (distinctPoints.every((existing) => _pointsDiffer(existing, point))) {
        distinctPoints.add(point);
      }
    }
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final safeInsets = MediaQuery.paddingOf(context);
    final overlayWidth = landscape
        ? math.min(312.0, screenWidth - safeInsets.horizontal - 24)
        : screenWidth - safeInsets.horizontal - 24;
    // The card lives in the lower-right corner. Reserve that area when fitting
    // riders so no rider or route decision is hidden underneath it.
    final rightPadding = landscape ? overlayWidth + 36.0 : 32.0;
    final bottomPadding = landscape ? 228.0 : 276.0;
    // A stationary marker view should be a genuine overview even when every
    // rider is briefly at the same junction. These anchors prevent a close
    // single-point camera from ignoring the reserved card area.
    final cameraPoints = <GeoPoint>[
      ...distinctPoints,
      _pointAhead(overlay.markerPoint, 0, 360),
      _pointAhead(overlay.markerPoint, 180, 360),
    ];
    if (_usesMapLibreRenderer) {
      if (_mapRenderingPaused) return;
      final controller = _mapLibreController;
      if (controller == null) return;
      final markerBounds = _mapLibreBounds(cameraPoints);
      if (!_boundsAreUsable(markerBounds)) return;
      await controller.animateCamera(
        ml.CameraUpdate.newLatLngBounds(
          markerBounds,
          left: 36,
          top: 36,
          right: rightPadding,
          bottom: bottomPadding,
        ),
        duration: const Duration(milliseconds: 700),
      );
      return;
    }
    try {
      final fitted = CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(
          cameraPoints.map(_latLng).toList(growable: false),
        ),
        padding: EdgeInsets.fromLTRB(36, 36, rightPadding, bottomPadding),
        maxZoom: 14.2,
      ).fit(_mapController.camera);
      _mapController.moveAndRotateAnimatedRaw(
        fitted.center,
        fitted.zoom,
        0,
        offset: Offset.zero,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
        hasGesture: false,
        source: MapEventSource.mapController,
      );
    } on StateError {
      // The marker can activate before FlutterMap finishes attaching.
    }
  }

  Future<void> _followNavigationCamera({
    bool force = false,
    Duration? transitionDuration,
  }) async {
    if (!_navigationMode) return;
    // Location fixes continue while iOS is inactive and backgrounded. Never
    // animate either phone renderer then: the native map races suspension, and
    // Flutter camera callbacks otherwise accumulate until the next frame.
    if (_mapRenderingPaused) return;
    final position = _effectivePosition;
    if (position == null) return;
    if (_cameraUpdateInFlight) {
      _cameraUpdateQueued = true;
      return;
    }
    final now = DateTime.now();
    final previousCameraUpdate = _lastCameraUpdateAt;
    if (!force &&
        previousCameraUpdate != null &&
        now.difference(previousCameraUpdate) <
            const Duration(milliseconds: 400)) {
      return;
    }
    if (previousCameraUpdate != null && transitionDuration == null) {
      final elapsed = now.difference(previousCameraUpdate).inMilliseconds;
      _cameraTransitionDuration = Duration(
        milliseconds: (elapsed * 1.1).round().clamp(360, 560),
      );
    }
    _lastCameraUpdateAt = now;
    _cameraUpdateInFlight = true;
    // The rider is anchored low in the frame so most of the screen is road
    // ahead. The anchor is a documented fraction of the measured viewport
    // height, pulled back far enough to keep the marker clear of the bottom
    // chrome band, so a look-ahead can never push the rider's own marker off
    // screen or under an overlay the way a fixed distance up the route once
    // did. The same framing is what "Follow me" is measured against (#133).
    final framing = _followCameraFraming(position);
    final cameraPlan = framing.plan;
    final cameraBearing = _navigationCameraBearingDegrees;
    final cameraDuration = transitionDuration ?? _cameraTransitionDuration;
    // Recorded before the camera is driven, so the arrival test compares the map
    // against what this app actually asked for rather than against a framing
    // planned afresh from whatever the state happens to be (#141).
    _commandedViewport = (target: framing.target, zoom: cameraPlan.zoom);
    widget.onNavigationViewportChanged?.call(
      NavigationCameraViewport(
        latitude: framing.target.latitude,
        longitude: framing.target.longitude,
        zoom: cameraPlan.zoom,
        tilt: _usesMapLibreRenderer ? cameraPlan.tilt : 0,
        bearing: cameraBearing,
        sourceViewportHeightPixels: _mapViewportHeightPixels,
        sourceViewportWidthPixels: _mapViewportWidthPixels,
        riderViewportFraction: cameraPlan.riderViewportFraction,
        riderHorizontalViewportFraction:
            cameraPlan.riderHorizontalViewportFraction,
        leftHandTraffic: _routeUsesLeftHandTraffic,
        mapStyleUrl: _basemap.styleUrl,
        mapStyleJson: widget.mapStyleString,
        mapStyleDark: _basemap.dark,
      ),
    );
    // MapLibre throws out of a C++ constructor on a coordinate that is not
    // finite, and the throw takes the app with it (#359). The follow target is
    // a ground point projected from the tilt, zoom and measured viewport
    // height, so a viewport that has not been laid out - zero height - divides
    // through that geometry and produces one. Dropping the command costs
    // nothing visible: the next position fix issues another.
    if (!MapCameraCommand.isUsable(
      latitude: framing.target.latitude,
      longitude: framing.target.longitude,
      zoom: cameraPlan.zoom,
      tilt: cameraPlan.tilt,
      bearing: cameraBearing,
    )) {
      return;
    }
    try {
      if (_usesMapLibreRenderer) {
        final controller = _mapLibreController;
        if (controller == null) return;
        // maplibre_gl exposes no camera padding, so the anchor is applied by
        // aiming at the ground point that renders where the rider should not
        // be. The distance comes from the tilt and viewport geometry, so the
        // rider still lands at the planned viewport fraction.
        await controller.easeCamera(
          ml.CameraUpdate.newCameraPosition(
            ml.CameraPosition(
              target: ml.LatLng(
                framing.target.latitude,
                framing.target.longitude,
              ),
              zoom: cameraPlan.zoom,
              tilt: cameraPlan.tilt,
              bearing: cameraBearing,
            ),
          ),
          duration: cameraDuration,
          interpolation: transitionDuration == null
              ? ml.CameraAnimationInterpolation.linear
              : null,
        );
        return;
      }
      // FlutterMap has no tilt, so the bias is a flat ground offset at its own
      // scale. It goes into the target rather than into the call's screen-space
      // `offset`, which is silently dropped whenever the bearing has not
      // changed - the common case once the rotation deadband is holding.
      if (cameraDuration == Duration.zero) {
        _mapController.stopAnimationRaw();
        _mapController.moveAndRotate(
          _latLng(framing.target),
          cameraPlan.zoom,
          flutterMapRotationForBearing(
            bearingDegrees: cameraBearing,
            currentRotationDegrees: _mapController.camera.rotation,
          ),
        );
        return;
      }
      _mapController.moveAndRotateAnimatedRaw(
        _latLng(framing.target),
        cameraPlan.zoom,
        flutterMapRotationForBearing(
          bearingDegrees: cameraBearing,
          currentRotationDegrees: _mapController.camera.rotation,
        ),
        offset: Offset.zero,
        duration: cameraDuration,
        curve: transitionDuration == null
            ? Curves.linear
            : Curves.easeInOutCubic,
        hasGesture: false,
        source: MapEventSource.mapController,
      );
    } on StateError {
      // The first position may arrive before FlutterMap has attached.
    } finally {
      _cameraUpdateInFlight = false;
      // The command has been issued; whether the map got there is a separate
      // question, re-asked from the camera the map reports (#141).
      _scheduleCameraFramingRefresh();
      if (_cameraUpdateQueued) {
        _cameraUpdateQueued = false;
        if (mounted) unawaited(_followNavigationCamera(force: true));
      }
    }
  }

  /// The badge for one overlay marker in the flutter_map fallback.
  ///
  /// A reported hazard draws [HazardMapSymbolPainter] - the same painter the
  /// MapLibre images are baked from - and answers a tap the way the native
  /// renderer does, so the two behave the same rather than one of them needing a
  /// long press to reveal a tooltip (#141).
  Widget _overlayMarkerChild(MapOverlayMarker overlay) {
    final hazard = overlay.hazardSymbol;
    if (hazard != null) {
      return GestureDetector(
        onTap: () => _showMessage(overlay.label),
        child: HazardMapSymbolBadge(symbol: hazard),
      );
    }
    final style = overlay.motorcycleStyle;
    return style == null
        ? _IconBadge(icon: overlay.icon, badgeColor: overlay.color, size: 34)
        : Builder(
            builder: (context) => RiderMarkerBadge(
              mapMarker: true,
              headingDegrees: overlay.headingDegrees,
              mapBearingDegrees: -MapCamera.of(context).rotation,
              style: style,
              symbol: overlay.riderSymbol,
              displayName: overlay.riderDisplayName ?? overlay.label,
              badgeColor: RideMapPalette.riderFill(overlay.color),
              size: 34,
              outline: overlay.outline,
            ),
          );
  }

  static const _hazardIconImage = 'ride-relay-hazard-warning';
  bool _markerImagesRegistered = false;
  final Set<String> _registeredRiderSymbolImages = {};

  /// The star shapes are drawn only for the leader and the Tail End Charlie, and
  /// each is a distance field that takes a frame or two to rasterise, so they are
  /// registered the first time a marker needs one rather than for every ride
  /// (#845).
  bool _starShapesRegistered = false;

  Future<void> _registerMarkerImages(
    ml.MapLibreMapController controller,
  ) async {
    if (_markerImagesRegistered) {
      await _ensureRiderSymbolImages(controller);
      return;
    }
    await _registerRiderMarkerShapes(
      controller,
      _nativeMarkerPixelRatio(context),
    );
    for (final style in MotorcycleIconStyle.values) {
      await controller.addImage(
        style.name,
        await loadMotorcycleIconPng(style),
        true,
      );
    }
    await controller.addImage(
      _hazardIconImage,
      await rasterizeIconGlyphPng(Icons.warning_amber_rounded),
      true,
    );
    // Every hazard badge the map can draw, baked from the shared painter. Full
    // colour, so registered with `sdf: false` and drawn by its own layer, which
    // applies no `icon-color`: the fill and the ring are artwork rather than
    // layer paint, because the flutter_map fallback has no layer paint to match
    // them with.
    for (final symbol in HazardMapSymbols.catalogue) {
      await controller.addImage(
        symbol.imageName,
        await rasterizeHazardMapSymbolPng(symbol),
        false,
      );
    }
    await controller.addImage(
      _trailDirectionArrowImage,
      await rasterizeIconGlyphPng(Icons.navigation_rounded),
      true,
    );
    _markerImagesRegistered = true;
    await _ensureRiderSymbolImages(controller);
  }

  Future<void> _ensureRiderSymbolImages(
    ml.MapLibreMapController controller,
  ) async {
    final needsStar =
        widget.localMarkerOutline == RiderMarkerOutline.star ||
        (widget.overlayMarkers?.value ?? const <MapOverlayMarker>[]).any(
          (overlay) =>
              overlay.motorcycleStyle != null &&
              overlay.outline == RiderMarkerOutline.star,
        );
    if (needsStar && !_starShapesRegistered) {
      _starShapesRegistered = true;
      await _registerRiderMarkerShapes(
        controller,
        _nativeMarkerPixelRatio(context),
        outline: RiderMarkerOutline.star,
      );
    }
    final riders =
        <({RiderSymbol symbol, String displayName, MotorcycleIconStyle style})>[
          (
            symbol: widget.localRiderSymbol,
            displayName: widget.localDisplayName,
            style: widget.localMotorcycleStyle,
          ),
          for (final overlay
              in widget.overlayMarkers?.value ?? const <MapOverlayMarker>[])
            if (overlay.motorcycleStyle case final style?)
              (
                symbol: overlay.riderSymbol,
                displayName: overlay.riderDisplayName ?? overlay.label,
                style: style,
              ),
        ];
    for (final rider in riders) {
      if (rider.symbol.kind == RiderSymbolKind.motorcycle) continue;
      final imageName = rider.symbol.imageName(rider.displayName, rider.style);
      if (!_registeredRiderSymbolImages.add(imageName)) continue;
      final raster = await rasterizeRiderSymbolPng(
        symbol: rider.symbol,
        displayName: rider.displayName,
        motorcycleStyle: rider.style,
      );
      await controller.addImage(imageName, raster.bytes, raster.sdf);
    }
  }

  Future<void> _prepareMapLibreStyle() async {
    final controller = _mapLibreController;
    if (controller == null) return;
    _mapLibreStyleReady = false;
    // A new style starts with none of the layers added to the last one.
    _mapLibreRainRadarUrl = null;
    // Read before the first await: the layers below size their images by it.
    final pixelRatio = _nativeMarkerPixelRatio(context);
    try {
      await _registerMarkerImages(controller);
      final heatmapBelowLayerId = heatmapRoadLayerId(widget.mapStyleString);
      await controller.addGeoJsonSource(
        _globalHeatmapSource,
        _visibleGlobalHeatmap.toGeoJson(),
      );
      await controller.addHeatmapLayer(
        _globalHeatmapSource,
        _globalHeatmapLayer,
        ml.HeatmapLayerProperties(
          heatmapRadius: heatmapRadiusExpression(),
          heatmapWeight: ['get', 'weight'],
          heatmapIntensity: globalHeatmapIntensity,
          heatmapColor: globalHeatmapRamp.toMapLibreExpression(),
          heatmapOpacity: globalHeatmapRamp.layerOpacity,
        ),
        belowLayerId: heatmapBelowLayerId,
      );
      await controller.addGeoJsonSource(
        _personalHeatmapSource,
        _visiblePersonalHeatmap.toGeoJson(),
      );
      await controller.addHeatmapLayer(
        _personalHeatmapSource,
        _personalHeatmapLayer,
        ml.HeatmapLayerProperties(
          heatmapRadius: heatmapRadiusExpression(),
          heatmapWeight: ['get', 'weight'],
          heatmapIntensity: 0.85,
          heatmapColor: personalHeatmapRamp.toMapLibreExpression(),
          heatmapOpacity: personalHeatmapRamp.layerOpacity,
        ),
        belowLayerId: heatmapBelowLayerId,
      );
      await controller.addGeoJsonSource(
        _discoveryLineSource,
        _discoveryLineGeoJson(),
      );
      // Opaque, both of them. These were the only geometry on the map whose
      // casing was translucent and whose line was drawn at 90%, which left them
      // the only lines with nothing solid behind them: 1.80:1 for the good-biking
      // blue over the dark motorway fill, against 4.12:1 once the casing is
      // opaque (#133). #107 already ruled that route geometry uses opaque colour
      // over a casing rather than translucency; this is the last place that had
      // not caught up.
      await controller.addLineLayer(
        _discoveryLineSource,
        'ride-relay-discovery-line-casing',
        const ml.LineLayerProperties(
          lineColor: RouteTrailStyle.casingHex,
          lineWidth: 7,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _discoveryLineSource,
        'ride-relay-discovery-lines',
        const ml.LineLayerProperties(
          lineColor: ['get', 'color'],
          lineWidth: 4,
          lineCap: 'round',
          lineJoin: 'round',
        ),
      );
      await controller.addGeoJsonSource(
        _discoveryPointSource,
        _discoveryPointGeoJson(),
      );
      await controller.addCircleLayer(
        _discoveryPointSource,
        'ride-relay-discovery-points',
        const ml.CircleLayerProperties(
          circleRadius: 10,
          circleColor: ['get', 'color'],
          circleStrokeWidth: 2.5,
          circleStrokeColor: '#10151C',
        ),
      );
      await controller.addSymbolLayer(
        _discoveryPointSource,
        'ride-relay-discovery-point-glyphs',
        const ml.SymbolLayerProperties(
          textField: ['get', 'glyph'],
          textFont: ['Noto Sans Regular'],
          textSize: 10,
          textColor: '#10151C',
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ),
        enableInteraction: false,
      );
      // Fuel stations and chargers for the rider's fuel, with the price and
      // its age under each (#951).
      await controller.addGeoJsonSource(_fuelPointSource, _fuelPointGeoJson());
      await controller.addCircleLayer(
        _fuelPointSource,
        _fuelPointLayer,
        const ml.CircleLayerProperties(
          circleRadius: 9,
          circleColor: ['get', 'color'],
          circleStrokeWidth: 2.5,
          circleStrokeColor: '#10151C',
        ),
      );
      await controller.addSymbolLayer(
        _fuelPointSource,
        'ride-relay-fuel-glyphs',
        const ml.SymbolLayerProperties(
          textField: ['get', 'glyph'],
          textFont: ['Noto Sans Regular'],
          textSize: 10,
          textColor: '#10151C',
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ),
        enableInteraction: false,
      );
      await controller.addSymbolLayer(
        _fuelPointSource,
        'ride-relay-fuel-prices',
        const ml.SymbolLayerProperties(
          textField: ['get', 'price'],
          textFont: ['Noto Sans Regular'],
          textSize: 11,
          textOffset: [0, 1.3],
          textAnchor: 'top',
          textColor: [
            'case',
            ['get', 'current'],
            '#F5F7FA',
            '#98A3B1',
          ],
          textHaloColor: '#10151C',
          textHaloWidth: 1.5,
          textOptional: true,
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(
        _riddenRouteSource,
        _riddenRouteGeoJson(),
      );
      await controller.addGeoJsonSource(
        _riderTrailSource,
        _riderTrailGeoJson(),
      );
      await controller.addGeoJsonSource(
        _remainingRouteSource,
        _remainingRouteGeoJson(),
      );
      // Bottom to top, in the one order the flutter_map renderer reads too: the
      // route lines, the leader's trail over them, then the rejoin route. Every
      // rider marker is a symbol layer added below this loop, so it sits over
      // all of them (#842).
      for (final line in RouteTrailStyle.lineOrder) {
        switch (line.trailKind) {
          case final kind?:
            await _addTrailLayers(controller, kind);
          case null when line == RideMapLine.riddenRoute:
            await _addRiddenRouteLayers(controller);
          case null:
            await _addRemainingRouteLayers(controller);
        }
      }
      await controller.addGeoJsonSource(
        _trailDirectionArrowSource,
        _trailDirectionArrowGeoJson(),
      );
      // The arrow, over a larger dark copy of itself that is its edge. Sized from
      // the pixel ratio like every native image (#900), and not given an
      // `icon-halo`: the image is a plain mask, so a halo was nothing at the
      // right size and a solid square behind the arrow at any other.
      final arrowSize = iconGlyphIconSize(
        glyphSize: RouteTrailStyle.directionArrowSize,
        pixelRatio: pixelRatio,
      );
      for (final (layerId, colour, scale) in <(String, Object, double)>[
        (
          _trailDirectionArrowCasingLayer,
          RouteTrailStyle.casingHex,
          RouteTrailStyle.directionArrowCasingScale,
        ),
        (_trailDirectionArrowLayer, const ['get', 'color'], 1.0),
      ]) {
        await controller.addSymbolLayer(
          _trailDirectionArrowSource,
          layerId,
          ml.SymbolLayerProperties(
            iconImage: _trailDirectionArrowImage,
            iconColor: colour,
            iconSize: arrowSize * scale,
            iconRotate: const ['get', 'bearing'],
            iconRotationAlignment: 'map',
            iconPitchAlignment: 'map',
            iconAllowOverlap: true,
            iconIgnorePlacement: true,
          ),
          enableInteraction: false,
        );
      }
      await controller.addGeoJsonSource(_waypointSource, _waypointGeoJson());
      await controller.addCircleLayer(
        _waypointSource,
        'ride-relay-waypoint-circles',
        const ml.CircleLayerProperties(
          // Read off each feature so a route that gains or loses waypoints
          // restyles with its source, without rebuilding the layer (#574).
          circleRadius: ['get', 'radius'],
          circleOpacity: ['get', 'opacity'],
          circleColor: '#FFC857',
          circleStrokeWidth: 2,
          circleStrokeColor: '#10151C',
          circleStrokeOpacity: ['get', 'opacity'],
          // A circle has no heading to lose, but it can be flattened into an
          // ellipse lying on a tilted map. Stated rather than left to the
          // default: these are the route's start, stops and end (#935).
          circlePitchAlignment: 'viewport',
        ),
      );
      await controller.addGeoJsonSource(
        _markerPlanSource,
        _markerPlanGeoJson(),
      );
      await controller.addCircleLayer(
        _markerPlanSource,
        'ride-relay-marker-plan-points',
        const ml.CircleLayerProperties(
          circleRadius: [
            'case',
            [
              '==',
              ['get', 'kind'],
              'safety',
            ],
            9,
            7,
          ],
          circleColor: ['get', 'color'],
          circleStrokeWidth: 3,
          circleStrokeColor: '#10151C',
        ),
      );
      await controller.addGeoJsonSource(_positionSource, _positionGeoJson());
      await controller.addSymbolLayer(
        _positionSource,
        'ride-relay-position-badge',
        _RideMapScreenState._riderShapeProperties(
          diameter: _localBadgeRadius * 2,
          color: _hexColor(RideMapPalette.riderFill(widget.localBadgeColor)),
          // The same white edge the flutter_map renderer gives the local rider.
          borderColor: RideMapPalette.localRiderOutlineHex,
          borderWidth: 3,
        ),
        enableInteraction: false,
      );
      await controller.addSymbolLayer(
        _positionSource,
        'ride-relay-position-icon',
        ml.SymbolLayerProperties(
          iconImage: widget.localRiderSymbol.imageName(
            widget.localDisplayName,
            widget.localMotorcycleStyle,
          ),
          // Dark on a light badge: see [RouteTrailStyle.markerGlyph] (#133).
          iconColor: RouteTrailStyle.markerGlyphHex,
          // One image, so the size is settled here rather than per feature —
          // but by the same rule the other rider layers use (#259).
          iconSize: widget.localRiderSymbol.kind == RiderSymbolKind.motorcycle
              ? riderGlyphIconSize(
                  badgeDiameter: _localBadgeRadius * 2,
                  pixelRatio: pixelRatio,
                )
              : riderInitialsIconSize(
                  badgeDiameter: _localBadgeRadius * 2,
                  pixelRatio: pixelRatio,
                ),
          iconRotationAlignment: 'viewport',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(_overlaySource, _overlayGeoJson());
      // A colour alone was hard to pick out against some basemaps. A solid
      // badge behind a fixed-white glyph reads clearly regardless of what's
      // underneath, and matches the "you are here" marker's badge look.
      //
      // Riders only. A reported hazard brings its own complete badge as one
      // image, so a circle drawn under it would show through the corners of the
      // enforcement plate.
      await controller.addSymbolLayer(
        _overlaySource,
        'ride-relay-overlay-badges',
        _RideMapScreenState._riderShapeProperties(
          diameter: _riderBadgeRadius * 2,
          color: ['get', 'color'],
        ),
        filter: _riderOverlayFilter,
        enableInteraction: false,
      );
      await controller.addSymbolLayer(
        _overlaySource,
        'ride-relay-overlay-icons',
        ml.SymbolLayerProperties(
          iconImage: ['get', 'iconImage'],
          // As above: the badge carries the colour, the glyph carries the shape,
          // and a dark glyph is the only way the shape survives on a light badge.
          iconColor: RouteTrailStyle.markerGlyphHex,
          iconSize: _riderIconSize(_riderBadgeRadius * 2, pixelRatio),
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
        filter: _riderOverlayFilter,
      );
      // Reported cameras, police sightings and road defects (#135). One layer,
      // one constant size, no paint properties: everything that distinguishes a
      // fresh camera from a fading police sighting is in the image, drawn by the
      // painter the fallback renderer also uses.
      await controller.addSymbolLayer(
        _overlaySource,
        _hazardSymbolLayer,
        ml.SymbolLayerProperties(
          iconImage: ['get', 'iconImage'],
          iconSize: hazardMapSymbolIconSize(pixelRatio: pixelRatio),
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
        filter: _hazardOverlayFilter,
      );
      _mapLibreStyleReady = true;
      await _syncMapLibreSources();
      if (_rainRadarVisible) unawaited(_syncMapLibreRainRadar());
      if (_navigationMode) {
        await _followNavigationCamera();
      } else if (!_initialCameraPositioned) {
        _fitRoute();
      }
    } on Object catch (error, stackTrace) {
      if (mounted && !_mapLibreLayerPreparationFailed) {
        setState(() => _mapLibreLayerPreparationFailed = true);
      }
      if (kDebugMode) {
        debugPrint(
          'Could not prepare MapLibre ride layers: $error\n$stackTrace',
        );
      }
    }
  }

  /// The planned route the rider has already covered.
  Future<void> _addRiddenRouteLayers(
    ml.MapLibreMapController controller,
  ) async {
    final style = RideMapPalette.lineStyle(RideMapLine.riddenRoute)!;
    await controller.addLineLayer(
      _riddenRouteSource,
      'ride-relay-route-ridden-border',
      ml.LineLayerProperties(
        lineColor: _casingHex,
        lineWidth: style.casingWidthPixels,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _riddenRouteSource,
      'ride-relay-route-ridden',
      ml.LineLayerProperties(
        lineColor: _hexColor(style.color),
        lineWidth: style.widthPixels,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      enableInteraction: false,
    );
  }

  /// The planned route that has not been ridden yet.
  Future<void> _addRemainingRouteLayers(
    ml.MapLibreMapController controller,
  ) async {
    final style = RideMapPalette.lineStyle(RideMapLine.remainingRoute)!;
    await controller.addLineLayer(
      _remainingRouteSource,
      'ride-relay-route-remaining-border',
      ml.LineLayerProperties(
        lineColor: _casingHex,
        lineWidth: style.casingWidthPixels,
        lineDasharray: style.maplibreCasingDashArray,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _remainingRouteSource,
      'ride-relay-route-remaining',
      ml.LineLayerProperties(
        lineColor: _hexColor(style.color),
        lineWidth: style.widthPixels,
        lineDasharray: style.maplibreDashArray,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      enableInteraction: false,
    );
  }

  /// Adds one trail kind's casing and line layers.
  ///
  /// Every paint value is a constant per layer, filtered by kind, because
  /// MapLibre cannot data-drive `line-dasharray` and a wrongly typed
  /// data-driven paint value would fail the whole style set-up, not just one
  /// layer. A new kind therefore means one more call here.
  Future<void> _addTrailLayers(
    ml.MapLibreMapController controller,
    RiderTrailKind kind,
  ) async {
    final style = RideMapPalette.lineStyle(RouteTrailStyle.lineForTrail(kind))!;
    final filter = <Object>[
      '==',
      ['get', 'kind'],
      kind.name,
    ];
    await controller.addLineLayer(
      _riderTrailSource,
      'ride-relay-trail-${kind.name}-casing',
      ml.LineLayerProperties(
        lineColor: _casingHex,
        lineWidth: style.casingWidthPixels,
        lineDasharray: style.maplibreCasingDashArray,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: filter,
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _riderTrailSource,
      'ride-relay-trail-${kind.name}-line',
      ml.LineLayerProperties(
        lineColor: _hexColor(style.color),
        lineWidth: style.widthPixels,
        lineDasharray: style.maplibreDashArray,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: filter,
      enableInteraction: false,
    );
  }

  Future<void> _syncMapLibreSources() async {
    final controller = _mapLibreController;
    if (!_usesMapLibreRenderer ||
        _mapRenderingPaused ||
        !_mapLibreStyleReady ||
        controller == null) {
      return;
    }
    try {
      await _ensureRiderSymbolImages(controller);
      final updates = <(String, Map<String, dynamic> Function())>[
        (_globalHeatmapSource, _visibleGlobalHeatmap.toGeoJson),
        (_personalHeatmapSource, _visiblePersonalHeatmap.toGeoJson),
        (_discoveryLineSource, _discoveryLineGeoJson),
        (_discoveryPointSource, _discoveryPointGeoJson),
        (_fuelPointSource, _fuelPointGeoJson),
        (_riddenRouteSource, _riddenRouteGeoJson),
        (_remainingRouteSource, _remainingRouteGeoJson),
        (_riderTrailSource, _riderTrailGeoJson),
        (_trailDirectionArrowSource, _trailDirectionArrowGeoJson),
        (_waypointSource, _waypointGeoJson),
        (_markerPlanSource, _markerPlanGeoJson),
        (_positionSource, _positionGeoJson),
        (_overlaySource, _overlayGeoJson),
      ];
      for (final (sourceId, geoJson) in updates) {
        if (!await _setMapLibreGeoJsonSource(controller, sourceId, geoJson)) {
          return;
        }
      }
    } on Object catch (error) {
      _recoverFromMapLibreSourceFailure(error);
    }
  }

  /// The radar frame on the map right now, or null.
  RainRadarTileConfig? get _drawnRainRadar =>
      _rainRadarVisible ? _rainRadarConfig : null;

  /// Reads the rider's choice, at the start and whenever a sheet changes it.
  Future<void> _loadRainRadarPreference() async {
    final bool visible;
    try {
      visible = await RainRadarLayerPreference.load();
    } on Object {
      // Unreadable is not a yes, and a yes is what lets anything be fetched.
      return;
    }
    if (!mounted || visible == _rainRadarVisible) return;
    setState(() => _rainRadarVisible = visible);
    _rainRadarTimer?.cancel();
    _rainRadarTimer = null;
    if (visible) {
      _rainRadarStatus.value = 'Loading rain radar…';
      _rainRadarTimer = Timer.periodic(
        _rainRadarRefresh,
        (_) => unawaited(_refreshRainRadar()),
      );
      await _refreshRainRadar();
    } else {
      _rainRadarConfig = null;
      _rainRadarUnavailable = false;
      _rainRadarStatus.value = null;
      await _syncMapLibreRainRadar();
    }
  }

  Future<void> _refreshRainRadar() async {
    if (!_rainRadarVisible || _mapRenderingPaused) return;
    final fetched = await _rainRadarService.fetchLatest();
    if (!mounted || !_rainRadarVisible) return;
    final candidate = fetched ?? _rainRadarConfig;
    final current =
        candidate != null &&
            DateTime.now().toUtc().difference(candidate.frameTimeUtc) <
                _rainRadarMaximumAge
        ? candidate
        : null;
    if (current?.urlTemplate != _rainRadarConfig?.urlTemplate) {
      setState(() => _rainRadarConfig = current);
      await _syncMapLibreRainRadar();
      if (!mounted || !_rainRadarVisible) return;
    }
    final frameTime = current == null
        ? null
        : TimeOfDay.fromDateTime(
            current.frameTimeUtc.toLocal(),
          ).format(context);
    _rainRadarStatus.value = frameTime == null
        ? 'Rain radar is unavailable. It needs signal and will try again.'
        : fetched == null
        ? 'No signal. Showing rain from $frameTime.'
        : 'Showing rain from $frameTime. RainViewer.';
    // Said once. A rider in a valley for an hour is not told every five minutes.
    if (current == null && !_rainRadarUnavailable) {
      _showMessage('Rain radar is unavailable. It will try again.');
    }
    _rainRadarUnavailable = current == null;
  }

  /// Puts the radar frame into the native map, or takes it out.
  ///
  /// One at a time, and never fatal: the ride's own layers are already up, and a
  /// weather picture that will not draw is no reason to fall back to another map.
  Future<void> _syncMapLibreRainRadar() {
    if (!_usesMapLibreRenderer) return Future.value();
    return _mapLibreRainRadarChain = _mapLibreRainRadarChain.then((_) async {
      final controller = _mapLibreController;
      if (!mounted || controller == null || !_mapLibreStyleReady) return;
      final url = _drawnRainRadar?.urlTemplate;
      if (url == _mapLibreRainRadarUrl) return;
      try {
        if (_mapLibreRainRadarUrl != null) {
          _mapLibreRainRadarUrl = null;
          try {
            await controller.removeLayer(_rainRadarLayer);
          } on Object {
            // Only its source went in. That still has to come out.
          }
          await controller.removeSource(_rainRadarSource);
        }
        if (url == null || !mounted) return;
        _mapLibreRainRadarUrl = url;
        await controller.addSource(
          _rainRadarSource,
          ml.RasterSourceProperties(
            tiles: [url],
            tileSize: 256,
            maxzoom: _rainRadarMaximumNativeZoom.toDouble(),
            attribution: 'RainViewer',
          ),
        );
        await controller.addRasterLayer(
          _rainRadarSource,
          _rainRadarLayer,
          const ml.RasterLayerProperties(rasterOpacity: _rainRadarOpacity),
          belowLayerId: 'ride-relay-discovery-line-casing',
        );
      } on Object catch (error) {
        if (kDebugMode) debugPrint('Could not draw the rain radar: $error');
      }
    });
  }

  void _scheduleMapLibreSync({
    bool progress = false,
    bool position = false,
    bool overlays = false,
  }) {
    if (!_usesMapLibreRenderer) return;
    _mapLibreProgressDirty |= progress;
    _mapLibrePositionDirty |= position;
    _mapLibreOverlaysDirty |= overlays;
    if (_mapLibreSyncScheduled || !mounted || _mapRenderingPaused) {
      return;
    }
    _mapLibreSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mapLibreSyncScheduled = false;
      if (mounted) unawaited(_flushScheduledMapLibreSync());
    });
  }

  Future<void> _flushScheduledMapLibreSync() async {
    if (_mapRenderingPaused) return;
    if (_mapLibreSyncRunning) {
      _scheduleMapLibreSync();
      return;
    }
    final controller = _mapLibreController;
    if (!_mapLibreStyleReady || controller == null) return;
    final progress = _mapLibreProgressDirty;
    final position = _mapLibrePositionDirty;
    final overlays = _mapLibreOverlaysDirty;
    _mapLibreProgressDirty = false;
    _mapLibrePositionDirty = false;
    _mapLibreOverlaysDirty = false;
    _mapLibreSyncRunning = true;
    try {
      if (position || overlays) {
        await _ensureRiderSymbolImages(controller);
      }
      if (progress) {
        for (final (sourceId, geoJson) in [
          (_riddenRouteSource, _riddenRouteGeoJson),
          (_remainingRouteSource, _remainingRouteGeoJson),
        ]) {
          if (!await _setMapLibreGeoJsonSource(controller, sourceId, geoJson)) {
            return;
          }
        }
      }
      if (position) {
        if (!await _setMapLibreGeoJsonSource(
          controller,
          _positionSource,
          _positionGeoJson,
        )) {
          return;
        }
        if (widget.riderTrails == null) {
          if (!await _setMapLibreGeoJsonSource(
            controller,
            _riderTrailSource,
            _riderTrailGeoJson,
          )) {
            return;
          }
        }
      }
      if (overlays) {
        final updates = <(String, Map<String, dynamic> Function())>[
          (_globalHeatmapSource, _visibleGlobalHeatmap.toGeoJson),
          (_personalHeatmapSource, _visiblePersonalHeatmap.toGeoJson),
          (_discoveryLineSource, _discoveryLineGeoJson),
          (_discoveryPointSource, _discoveryPointGeoJson),
          (_fuelPointSource, _fuelPointGeoJson),
          (_riderTrailSource, _riderTrailGeoJson),
          (_markerPlanSource, _markerPlanGeoJson),
          (_overlaySource, _overlayGeoJson),
        ];
        for (final (sourceId, geoJson) in updates) {
          if (!await _setMapLibreGeoJsonSource(controller, sourceId, geoJson)) {
            return;
          }
        }
      }
      if (progress || overlays) {
        await _setMapLibreGeoJsonSource(
          controller,
          _trailDirectionArrowSource,
          _trailDirectionArrowGeoJson,
        );
      }
    } on Object catch (error) {
      _recoverFromMapLibreSourceFailure(error);
    } finally {
      _mapLibreSyncRunning = false;
    }
    if (_mapLibreProgressDirty ||
        _mapLibrePositionDirty ||
        _mapLibreOverlaysDirty) {
      _scheduleMapLibreSync();
    }
  }

  /// Keeps confirmed routes visible when a native source update is rejected.
  ///
  /// MapLibre source errors used to be debug-printed and swallowed. That left
  /// the source installed but empty, so an imported route could preview
  /// correctly and then disappear after confirmation (#731). The existing
  /// Flutter renderer reads the same in-memory geometry and remains usable even
  /// when the native style cannot accept a source refresh.
  void _recoverFromMapLibreSourceFailure(Object error) {
    if (mounted && !_mapLibreLayerPreparationFailed) {
      setState(() => _mapLibreLayerPreparationFailed = true);
    }
    if (kDebugMode) {
      debugPrint(
        'Could not refresh MapLibre ride layers; using fallback: $error',
      );
    }
  }

  Future<bool> _setMapLibreGeoJsonSource(
    ml.MapLibreMapController controller,
    String sourceId,
    Map<String, dynamic> Function() geoJson,
  ) async {
    if (_mapRenderingPaused) return false;
    await controller.setGeoJsonSource(sourceId, geoJson());
    return !_mapRenderingPaused;
  }

  Map<String, dynamic> _remainingRouteGeoJson() => MapGeoJson.lines(
    _progressGeometry.remainingPaths,
    idPrefix: 'remaining-route',
  );

  Map<String, dynamic> _riddenRouteGeoJson() =>
      MapGeoJson.lines(_progressGeometry.riddenPaths, idPrefix: 'ridden-route');

  void _recordLocalTrail(GeoPoint? position, DateTime? recordedAt) {
    if (widget.riderTrails != null || position == null) return;
    _localTrailRecorder.record(
      riderId: _localTrailRiderId,
      point: GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        elevationMeters: position.elevationMeters,
        recordedAt: position.recordedAt ?? recordedAt,
      ),
    );
  }

  /// Every rider's travelled trail with enough geometry to draw. Rendering is
  /// deliberately independent of whether a route is loaded or matched (#100).
  List<MapOverlayTrace> get _visibleRiderTrails {
    final connector = _externalRejoinRoute == null
        ? _routeStartConnector
        : null;
    return [
      ...(widget.riderTrails?.value ?? const <MapOverlayTrace>[]),
      if (widget.riderTrails == null)
        for (final segment
            in _localTrailRecorder
                .continuousSegments(
                  _localTrailRecorder.trailFor(_localTrailRiderId),
                )
                .indexed)
          MapOverlayTrace(
            id: 'local-map-trail-${segment.$1}',
            points: segment.$2,
            label: 'Your travelled track',
          ),
      if (connector != null)
        MapOverlayTrace(
          id: 'route-start-connector',
          points: connector.paths
              .expand((path) => path.points)
              .toList(growable: false),
          label: _isCockpitRejoin
              ? 'Route back to the planned route'
              : 'Route to planned start',
          kind: RiderTrailKind.rejoin,
        ),
      // A ride shell publishes its rider's rejoin route among the trails it
      // supplies. A map with no shell above it (Where To, #940) draws its own.
      if (widget.riderTrails == null && _externalRejoinRoute != null)
        MapOverlayTrace(
          id: 'solo-rejoin-route',
          points: _externalRejoinRoute!.paths
              .expand((path) => path.points)
              .toList(growable: false),
          label: 'Route back to the planned route',
          kind: RiderTrailKind.rejoin,
        ),
    ].where((trace) => trace.points.length >= 2).toList(growable: false);
  }

  Polyline _routePolyline(List<GeoPoint> path, RouteLineStyle style) =>
      Polyline(
        points: path.map(_latLng).toList(growable: false),
        color: style.color,
        strokeWidth: style.widthPixels,
        borderColor: RouteTrailStyle.casing,
        borderStrokeWidth: style.fallbackBorderWidthPixels,
        pattern: style.dashPixels == null
            ? const StrokePattern.solid()
            : StrokePattern.dashed(segments: style.dashPixels!),
      );

  /// Every route and trail line, bottom first, in
  /// [RouteTrailStyle.lineOrder] - the order the MapLibre renderer adds its
  /// layers in too, so the leader's trail is over the route lines on both
  /// platforms (#842).
  List<Polyline> _orderedLinePolylines() => [
    for (final line in RouteTrailStyle.lineOrder)
      ...switch (line.trailKind) {
        final kind? => _trailPolylines(kind),
        null when line == RideMapLine.riddenRoute =>
          _progressGeometry.riddenPaths.map(
            (path) => _routePolyline(
              path,
              RideMapPalette.lineStyle(RideMapLine.riddenRoute)!,
            ),
          ),
        null => _progressGeometry.remainingPaths.map(
          (path) => _routePolyline(
            path,
            RideMapPalette.lineStyle(RideMapLine.remainingRoute)!,
          ),
        ),
      },
  ];

  Iterable<Polyline> _trailPolylines(RiderTrailKind kind) => _visibleRiderTrails
      .where((trace) => trace.kind == kind)
      .map((trace) => _routePolyline(trace.points, trace.style));

  /// Which lines carry direction arrows, in priority order.
  ///
  /// The planned route comes first and against its own reserve. It is the base
  /// line of the map and the one a rider reads *before* setting off, when there
  /// is no ridden path and no trail — which is how it came to have no arrows at
  /// all (#363): every source of them was something that only exists once the
  /// ride is already moving.
  ///
  /// The selection itself lives in `selectTrailDirectionArrows` so it can be
  /// asserted. Nothing here decides how many arrows anything gets.
  List<_StyledTrailDirectionArrow> _trailDirectionArrows() {
    // Whole-group rides can hold more trail than the arrow budget allows, so
    // the cues a rider needs to interpret someone else's path come before the
    // ordinary ones.
    final byImportance = _visibleRiderTrails.toList()
      ..sort(
        (first, second) =>
            _arrowPriority(first.kind).compareTo(_arrowPriority(second.kind)),
      );
    final selected = selectTrailDirectionArrows<_TrailArrowStyle>(
      sampler: _trailDirectionArrowSampler,
      sources: [
        TrailDirectionArrowSource(
          paths: _progressGeometry.remainingPaths,
          reserve: _plannedRouteArrowReserve,
          style: _TrailArrowStyle(
            color: RideMapPalette.lineStyle(RideMapLine.remainingRoute)!.color,
            idPrefix: 'route-ahead',
            semanticLabel: 'Route direction',
          ),
        ),
        for (final trace in byImportance)
          TrailDirectionArrowSource(
            paths: [trace.points],
            style: _TrailArrowStyle(
              color: trace.style.color,
              idPrefix: trace.id,
              semanticLabel: '${trace.label} direction',
            ),
          ),
      ],
    );
    return [
      for (final (index, item) in selected.indexed)
        _StyledTrailDirectionArrow(
          id: '${item.style.idPrefix}-$index',
          arrow: item.arrow,
          color: item.style.color,
          semanticLabel: item.style.semanticLabel,
        ),
    ];
  }

  static int _arrowPriority(RiderTrailKind kind) => switch (kind) {
    // The rejoin route is the local rider's own live instruction, so its
    // direction arrows are the last thing the budget may drop.
    RiderTrailKind.rejoin => 0,
    RiderTrailKind.leader => 1,
    RiderTrailKind.offRoute => 2,
    RiderTrailKind.rider => 3,
  };

  Map<String, dynamic> _trailDirectionArrowGeoJson() => MapGeoJson.points(
    _trailDirectionArrows().map(
      (item) => MapGeoJsonPoint(
        id: item.id,
        point: item.arrow.point,
        properties: {
          'bearing': item.arrow.bearingDegrees,
          'color': _hexColor(item.color),
        },
      ),
    ),
  );

  /// Discovery data is a national catalogue. Feeding every road and café into
  /// Flutter's fallback renderer made opening the free-roam map build thousands
  /// of off-screen widgets. Keep the layer local to the route/rider; MapLibre
  /// receives the same bounded set, so both renderers behave consistently.
  List<GeoPoint> get _discoveryAnchorPoints {
    if (_discoveryViewportCorners case final viewport?) return viewport;
    final routePoints = _route?.allPoints.toList(growable: false) ?? const [];
    if (routePoints.isNotEmpty) return routePoints;
    return [?_effectivePosition];
  }

  Object? _discoverySelectionKey;
  List<Object> _discoverySelectionCache = const [];

  /// What the map is being used for, which decides whether the discovery layers
  /// are drawn at all (#846).
  DiscoveryLayerContext get _discoveryLayerContext => discoveryLayerContextFor(
    navigating: widget.isNavigating,
    rideStarted: widget.rideStarted,
    hasRoute: _route != null,
  );

  List<Object> get _selectedDiscoveries {
    if (!discoveryLayersShownIn(_discoveryLayerContext)) {
      // Not drawn while navigating. The saved layer choices are untouched, and
      // the cached selection is forgotten so it is worked out afresh, rather
      // than replayed empty, when navigation ends.
      _discoverySelectionKey = null;
      return _discoverySelectionCache = const [];
    }
    final anchors = _discoveryAnchorPoints;
    final key = (
      _discoveryCatalogue,
      _bikerPlaceCatalogue,
      _activePassport,
      _discoveryLayerPreferences?.showArchive,
      _archive,
      Object.hashAll(_enabledDiscoveryCategories),
      _bikerCafesVisible,
      _usesMapLibreRenderer,
      Object.hashAll(anchors.map((point) => (point.latitude, point.longitude))),
      (_lastViewportZoom * 4).floor(),
    );
    if (key == _discoverySelectionKey) return _discoverySelectionCache;
    _discoverySelectionKey = key;
    final focus = _activePassport;
    if (focus != null) {
      return _discoverySelectionCache = selectDiscoveryMarkers<Object>(
        [
          for (final p in focus.stops)
            DiscoveryMarkerCandidate(
              id: p.id,
              point: p.point,
              value: p,
              usefulness: _visited(p.id)
                  ? DiscoveryMarkerUsefulness.useful
                  : DiscoveryMarkerUsefulness.standard,
            ),
        ],
        zoom: _lastViewportZoom,
        minimumZoom: 0,
        separationPixels: 36,
        viewport: _discoveryViewportCorners ?? const [],
        tileSize: _usesMapLibreRenderer ? 512 : 256,
      );
    }
    if (anchors.isEmpty ||
        !motorcycleDiscoveryVisibleAtZoom(_lastViewportZoom)) {
      return _discoverySelectionCache = const [];
    }
    final west = anchors.map((p) => p.longitude).reduce(math.min);
    final east = anchors.map((p) => p.longitude).reduce(math.max);
    final south = anchors.map((p) => p.latitude).reduce(math.min);
    final north = anchors.map((p) => p.latitude).reduce(math.max);
    final features = _discoveryCatalogue.visible(
      categories: _enabledDiscoveryCategories,
      west: west - .6,
      south: south - .6,
      east: east + .6,
      north: north + .6,
    );
    final cafes = <String, BikerPlace>{
      if (_discoveryLayerPreferences?.showArchive == true)
        for (final place in _archive.nearRoute(anchors)) place.id: place,
      if (_bikerCafesVisible)
        for (final place in _bikerPlaceCatalogue.nearRoute(anchors))
          if (place.isCafe ||
              place.category == 'start' ||
              place.category == 'viewpoint')
            place.id: place,
    }.values;
    return _discoverySelectionCache = selectDiscoveryMarkers<Object>(
      [
        for (final feature in features)
          DiscoveryMarkerCandidate(
            id: 'discovery-${feature.id}',
            group: feature.category.apiValue,
            point: feature.anchor,
            value: feature,
            usefulness: switch (feature.researchStatus) {
              DiscoveryResearchStatus.researched =>
                DiscoveryMarkerUsefulness.useful,
              DiscoveryResearchStatus.pending =>
                DiscoveryMarkerUsefulness.pending,
              DiscoveryResearchStatus.unstated =>
                DiscoveryMarkerUsefulness.standard,
            },
          ),
        for (final cafe in cafes)
          DiscoveryMarkerCandidate(
            id: 'cafe-${cafe.id}',
            group: 'cafes',
            point: cafe.point,
            value: cafe,
            usefulness: DiscoveryMarkerUsefulness.useful,
          ),
      ],
      zoom: (_lastViewportZoom * 4).floor() / 4,
      viewport: _discoveryViewportCorners ?? const [],
      tileSize: _usesMapLibreRenderer ? 512 : 256,
    );
  }

  List<MotorcycleDiscoveryFeature> get _visibleDiscoveryFeatures =>
      _selectedDiscoveries.whereType<MotorcycleDiscoveryFeature>().toList(
        growable: false,
      );

  List<BikerPlace> get _visibleBikerCafes =>
      _selectedDiscoveries.whereType<BikerPlace>().toList(growable: false);

  Object? _fuelSelectionKey;
  List<FuelStation> _fuelSelectionCache = const [];

  /// The fuel stations or chargers drawn (#951): for the rider's fuel, in
  /// view, thinned like the discovery pins but on a budget of their own, so
  /// pumps never crowd out cafés and roads. Drawn under [fuelLayerShownIn].
  List<FuelStation> get _visibleFuelStations {
    final preference = _fuelPreference?.value;
    if (preference == null ||
        !fuelLayerShownIn(
          _discoveryLayerContext,
          layerEnabled: _fuelStationsVisible,
          riderAskedForFuel: _fuelStopRequested,
        )) {
      _fuelSelectionKey = null;
      return _fuelSelectionCache = const [];
    }
    final anchors = _discoveryAnchorPoints;
    final key = (
      _fuelStationCatalogue,
      preference,
      _usesMapLibreRenderer,
      Object.hashAll(anchors.map((point) => (point.latitude, point.longitude))),
      (_lastViewportZoom * 4).floor(),
    );
    if (key == _fuelSelectionKey) return _fuelSelectionCache;
    _fuelSelectionKey = key;
    if (anchors.isEmpty || _lastViewportZoom < fuelStationMinimumZoom) {
      return _fuelSelectionCache = const [];
    }
    final stations = _fuelStationCatalogue
        .within(
          west: anchors.map((p) => p.longitude).reduce(math.min) - .02,
          south: anchors.map((p) => p.latitude).reduce(math.min) - .02,
          east: anchors.map((p) => p.longitude).reduce(math.max) + .02,
          north: anchors.map((p) => p.latitude).reduce(math.max) + .02,
          kind: preference.isElectric
              ? FuelStationKind.charging
              : FuelStationKind.fuel,
        )
        .where(
          (station) =>
              station.compatibilityWith(preference) !=
              FuelCompatibility.incompatible,
        );
    return _fuelSelectionCache = selectDiscoveryMarkers<FuelStation>(
      [
        for (final station in stations)
          DiscoveryMarkerCandidate(
            id: station.id,
            group: 'fuel',
            point: GeoPoint(
              latitude: station.point.latitude,
              longitude: station.point.longitude,
            ),
            value: station,
          ),
      ],
      zoom: (_lastViewportZoom * 4).floor() / 4,
      viewport: _discoveryViewportCorners ?? const [],
      tileSize: _usesMapLibreRenderer ? 512 : 256,
      maximumMarkers: 40,
    );
  }

  Object? _fuelOptionsKey;
  List<FuelStopOption> _fuelOptionsCache = const [];

  /// [_visibleFuelStations] with the prices the relay has for them.
  List<FuelStopOption> get _visibleFuelOptions {
    final stations = _visibleFuelStations;
    final preference = _fuelPreference?.value;
    if (preference == null ||
        !fuelLayerShownIn(
          _discoveryLayerContext,
          layerEnabled: _fuelStationsVisible,
          riderAskedForFuel: _fuelStopRequested,
        ) ||
        _lastViewportZoom < fuelStationMinimumZoom) {
      return const [];
    }
    if (preference.isElectric) {
      final now = DateTime.now();
      final attached = attachChargers(
        stations: stations,
        readings: _chargerReadings,
        preference: preference,
      );
      final thinned = thinLabelledFuelMarkers<FuelStopOption>(
        [
          for (final option in attached)
            DiscoveryMarkerCandidate(
              id: option.station.id,
              group: 'charger',
              point: GeoPoint(
                latitude: option.station.point.latitude,
                longitude: option.station.point.longitude,
              ),
              value: option,
              usefulness:
                  option.charging?.available(preference, now) == true ||
                      (option.charging?.sockets.any(
                            (s) => s.pencePerKwh != null,
                          ) ??
                          false)
                  ? DiscoveryMarkerUsefulness.useful
                  : DiscoveryMarkerUsefulness.standard,
            ),
        ],
        zoom: (_lastViewportZoom * 4).floor() / 4,
        viewport: _discoveryViewportCorners ?? const [],
        tileSize: _usesMapLibreRenderer ? 512 : 256,
        maximumMarkers: 40,
      );
      return fuelMapDrawOrder(thinned);
    }
    if (stations.isEmpty) return const [];
    final key = (stations, _fuelPrices, preference);
    if (key == _fuelOptionsKey) return _fuelOptionsCache;
    _fuelOptionsKey = key;
    final attached = attachFuelPrices(
      stations: stations,
      snapshot: _fuelPrices,
      preference: preference,
    );
    return _fuelOptionsCache = thinLabelledFuelMarkers<FuelStopOption>(
      [
        for (final option in attached)
          DiscoveryMarkerCandidate(
            id: option.station.id,
            group: 'fuel',
            point: GeoPoint(
              latitude: option.station.point.latitude,
              longitude: option.station.point.longitude,
            ),
            value: option,
            usefulness: option.quote != null
                ? DiscoveryMarkerUsefulness.useful
                : DiscoveryMarkerUsefulness.standard,
          ),
      ],
      zoom: (_lastViewportZoom * 4).floor() / 4,
      viewport: _discoveryViewportCorners ?? const [],
      tileSize: _usesMapLibreRenderer ? 512 : 256,
      maximumMarkers: 40,
    );
  }

  void _onFuelPreferenceChanged() {
    if (!mounted) return;
    setState(() {
      _fuelPrices = FuelPriceSnapshot.empty;
      _chargerReadings = const [];
      _chargingRequest++;
    });
    _scheduleMapLibreSync(overlays: true);
    _scheduleFuelPriceRefresh(immediate: true);
  }

  /// Fuel prices and charger observations for the stations in view,
  /// only while the layer is drawn, and only at a
  /// zoom where the view fits the relay's small boxes. The relay client
  /// caches, so panning back and forth asks nothing new.
  void _scheduleFuelPriceRefresh({bool immediate = false}) {
    _fuelPriceDebounce?.cancel();
    final request = ++_chargingRequest;
    final corners = _discoveryViewportCorners;
    final preference = _fuelPreference?.value;
    if (corners == null ||
        corners.length < 2 ||
        preference == null ||
        !fuelLayerShownIn(
          _discoveryLayerContext,
          layerEnabled: _fuelStationsVisible,
          riderAskedForFuel: _fuelStopRequested,
        ) ||
        _lastViewportZoom < fuelStationMinimumZoom) {
      return;
    }
    final west = math.min(corners[0].longitude, corners[1].longitude);
    final east = math.max(corners[0].longitude, corners[1].longitude);
    final south = math.min(corners[0].latitude, corners[1].latitude);
    final north = math.max(corners[0].latitude, corners[1].latitude);
    if (north - south > 1.0 || east - west > 1.5) return;
    _fuelPriceDebounce = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 600),
      () async {
        if (preference.isElectric) {
          final readings = await RelayChargingClient.shared().fetch(
            fuelPriceTiles(
              west: west,
              south: south,
              east: east,
              north: north,
              limit: 4,
            ),
          );
          if (!mounted ||
              request != _chargingRequest ||
              _fuelPreference?.value != preference) {
            return;
          }
          setState(
            () => _chargerReadings = readings
                .where(
                  (r) =>
                      r.point.latitude >= south &&
                      r.point.latitude <= north &&
                      r.point.longitude >= west &&
                      r.point.longitude <= east,
                )
                .toList(),
          );
          _scheduleMapLibreSync(overlays: true);
          return;
        }
        final result = await RelayFuelPriceClient.shared().fetch(
          fuelPriceTiles(
            west: west,
            south: south,
            east: east,
            north: north,
            limit: 4,
          ),
        );
        if (!mounted ||
            result.availability != FuelPriceAvailability.available) {
          return;
        }
        setState(() => _fuelPrices = result.snapshot);
        _scheduleMapLibreSync(overlays: true);
      },
    );
  }

  Map<String, dynamic> _fuelPointGeoJson() {
    final now = DateTime.now();
    return MapGeoJson.points([
      for (final option in _visibleFuelOptions)
        MapGeoJsonPoint(
          id: 'fuel-station-${option.station.id}',
          point: GeoPoint(
            latitude: option.station.point.latitude,
            longitude: option.station.point.longitude,
          ),
          properties: {
            'name': option.label,
            'glyph': option.station.kind == FuelStationKind.charging
                ? 'EV'
                : 'F',
            'color': _hexColor(
              option.station.kind == FuelStationKind.charging
                  ? chargerLayerColour
                  : fuelStationLayerColour,
            ),
            // Only a current price is drawn at full strength; a stale one is
            // dimmed by the layer, and an unconfirmed one is left off.
            'price': fuelPinLabel(option, now)?.text ?? '',
            'current': fuelPinLabel(option, now)?.current ?? false,
          },
        ),
    ]);
  }

  /// A fuel station or charger tapped on the map (#951).
  Future<void> _showFuelStation(FuelStopOption option) async {
    final station = option.station;
    final now = DateTime.now();
    final isCharging = station.kind == FuelStationKind.charging;
    final price = option.priceText(now);
    final catalogue = _fuelStationCatalogue;
    final statusLine = isCharging
        ? '${station.chargerSummary}. ${option.chargingText(now)}'
        : price ?? 'No price available.';
    final attribution = [
      catalogue.attribution,
      ?option.source?.attribution,
      ?option.charging?.attribution,
    ].join('\n');
    final savedPoi = _findSavedPersonalPoi(
      sourceNamespace: isCharging ? 'ev_charger' : 'fuel_station',
      sourceId: station.id,
      latitude: station.point.latitude,
      longitude: station.point.longitude,
    );
    await MapPlaceSheet.show(
      context,
      routeVia: _route != null,
      data: MapPlaceSheetData(
        title: option.label,
        kind: isCharging ? MapPlaceKind.charger : MapPlaceKind.fuel,
        latitude: station.point.latitude,
        longitude: station.point.longitude,
        // Carries the price's one date. A second, worked out here, could and did
        // disagree with it.
        statusLine: statusLine,
        attribution: attribution,
        externalUrl: option.source?.reportErrorUrl?.toString(),
        isSaved: savedPoi != null,
        sourceId: station.id,
        sourceNamespace: isCharging ? 'ev_charger' : 'fuel_station',
      ),
      onNavigate: _routing
          ? null
          : () => unawaited(_addPlaceToPlan(fuelStopPlace(option))),
      onToggleSave: (save) => _toggleSaveFromPlaceSheet(
        save: save,
        existing: savedPoi,
        name: option.label,
        latitude: station.point.latitude,
        longitude: station.point.longitude,
        category: isCharging
            ? PersonalPoiCategory.charger
            : PersonalPoiCategory.fuel,
        sourceNamespace: isCharging ? 'ev_charger' : 'fuel_station',
        sourceId: station.id,
      ),
      onSubmitPublicSuggestion: _submitMapPlaceSuggestion,
      onOpenLink: option.source?.reportErrorUrl == null
          ? null
          : (url) => unawaited(
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
    );
  }

  RidePassport? get _activePassport =>
      _showHostBar && _route == null ? _mapPassport : null;

  String? _lastVisit(String id) {
    final store = _passports;
    if (store == null) return null;
    final passport = _activePassport;
    if (passport != null) return passport.lastVisit(store.visits, id);
    return store.visits[id]?.firstOrNull;
  }

  bool _passVisited(MotorcycleDiscoveryFeature feature) =>
      feature.category == MotorcycleDiscoveryCategory.mountainPass &&
      _visited(passStop(feature).id);

  bool _visited(String id) => _lastVisit(id) != null;
  String _stampDescription(String id) => switch (_lastVisit(id)) {
    final day? => ' · Visited ${displayDay(context, day)}',
    null => '',
  };

  void _archiveChanged() {
    if (!mounted) return;
    setState(() => _discoverySelectionKey = null);
    _scheduleMapLibreSync(overlays: true);
  }

  Future<void> _openPassportStore() async {
    try {
      final store = await PassportStore.open();
      if (!mounted) {
        await store.close();
        return;
      }
      setState(() => _passports = store);
      _scheduleMapLibreSync(overlays: true);
    } catch (error) {
      if (kDebugMode) debugPrint('Passports unavailable: $error');
    }
  }

  PassportCatalogue _passportCatalogue(PassportStore store) =>
      PassportCatalogue(
        store: store,
        everyday: _bikerPlaceCatalogue,
        archive: _archive,
        discovery: _discoveryCatalogue,
        personal: _personalPois,
      );

  void _setPassportMap(RidePassport? list) {
    setState(() {
      _mapPassport = list;
      _passportTargets = null;
      _discoverySelectionKey = null;
    });
    _scheduleMapLibreSync(overlays: true);
    if (list != null && list.stops.isNotEmpty) {
      _suppressFollowForMapGesture();
      _framePoints([
        for (final place in list.stops) place.point,
      ], const EdgeInsets.fromLTRB(36, 140, 50, 150));
    }
  }

  Future<void> _openPassports() async {
    final store = _passports;
    if (store == null) {
      _showMessage(
        'Passports are unavailable. Check phone storage and try again.',
      );
      return;
    }
    if (!_discoveryLoaded) {
      _showMessage('Places are still loading. Try again in a moment.');
      return;
    }
    final wasEnabled = store.suggest;
    final choice = await Navigator.of(context).push<PassportChoice>(
      MaterialPageRoute(
        builder: (_) => PassportScreen(
          catalogue: _passportCatalogue(store),
          origin: _effectivePosition,
          initial: _activePassport?.id,
          unit: widget.distanceUnit,
        ),
      ),
    );
    if (!mounted) return;
    if (!wasEnabled && store.suggest) _dismissedPassport = false;
    _setPassportMap(choice?.destination == null ? choice?.passport : null);
    if (choice?.destination case final place?) {
      await _planPassportStop(place);
    }
  }

  Future<void> _planPassportStop(BikerPlace place) async {
    setState(() => _dismissedPassport = true);
    await _addPlaceToPlan(RidePlanPlace(point: place.point, label: place.name));
  }

  Future<void> _visits(BikerPlace place) async {
    final store = _passports;
    if (store == null) return;
    await visitHistory(context, store, place, passport: _activePassport);
    if (!mounted) return;
    setState(() {
      _passportTargets = null;
      _discoverySelectionKey = null;
    });
    _scheduleMapLibreSync(overlays: true);
  }

  Widget _passportBanner() {
    final store = _passports;
    if (store == null) return const SizedBox.shrink();
    final passport = _activePassport;
    if (passport != null) {
      return Material(
        color: TecColors.surface1,
        elevation: 5,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          leading: const Icon(Icons.beenhere_outlined, color: TecColors.ok),
          title: Text(
            passport.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${passport.progress(store.visits)} · Tap pins for visits',
          ),
          onTap: _openPassports,
          trailing: IconButton(
            tooltip: 'Close passport map',
            icon: const Icon(Icons.close),
            onPressed: () => _setPassportMap(null),
          ),
        ),
      );
    }
    final origin = _effectivePosition;
    if (!store.suggest ||
        !_discoveryLoaded ||
        _archive.places.isEmpty ||
        origin == null ||
        _dismissedPassport ||
        _routing ||
        store.joined.isEmpty) {
      return const SizedBox.shrink();
    }
    final targets = _passportTargets ??= nextPassportStops(
      passports: _passportCatalogue(store).all,
      joined: store.joined,
      visits: store.visits,
      excluded: store.excluded,
      origin: origin,
      today: visitDay(DateTime.now()),
    );
    if (targets.isEmpty) return const SizedBox.shrink();
    return PassportSuggestion(
      key: ObjectKey(targets),
      targets: targets,
      origin: origin,
      routing: _planningRoutingService,
      unit: widget.distanceUnit,
      onPlan: _planPassportStop,
      onDismiss: () => setState(() => _dismissedPassport = true),
    );
  }

  Future<void> _openPersonalPoiStore() async {
    if (_personalPoiStore != null) return;
    try {
      final store = await PersonalPoiStore.open();
      if (!mounted) {
        await store.close();
        return;
      }
      _personalPoiStore = store;
      await _reloadPersonalPois();
    } on Object {
      // Widget tests without a real sqflite plugin degrade cleanly to memory.
    }
  }

  Future<void> _reloadPersonalPois() async {
    final store = _personalPoiStore;
    if (store == null) return;
    try {
      final pois = await store.query();
      if (!mounted) return;
      setState(() {
        _personalPois = pois;
        _passportTargets = null;
      });
      _scheduleMapLibreSync(overlays: true);
    } on Object {
      // Keep last known personal places if storage is temporarily unavailable.
    }
  }

  PersonalPoi? _findSavedPersonalPoi({
    String? sourceNamespace,
    String? sourceId,
    required double latitude,
    required double longitude,
  }) {
    if (sourceNamespace != null && sourceId != null) {
      for (final poi in _personalPois) {
        if (poi.sourceNamespace == sourceNamespace &&
            poi.sourceId == sourceId) {
          return poi;
        }
      }
    }
    final target = GeoPoint(latitude: latitude, longitude: longitude);
    for (final poi in _personalPois) {
      if (_mapDistanceMeters(
            target,
            GeoPoint(latitude: poi.latitude, longitude: poi.longitude),
          ) <=
          30) {
        return poi;
      }
    }
    return null;
  }

  Future<void> _toggleSaveFromPlaceSheet({
    required bool save,
    PersonalPoi? existing,
    required String name,
    required double latitude,
    required double longitude,
    PersonalPoiCategory category = PersonalPoiCategory.custom,
    String? notes,
    String? sourceNamespace,
    String? sourceId,
  }) async {
    // The sheet stays open after a place is removed, so what it opened with may
    // be gone by now.
    final matched =
        _personalPois
            .where((poi) => existing != null && poi.id == existing.id)
            .firstOrNull ??
        _findSavedPersonalPoi(
          sourceNamespace: sourceNamespace,
          sourceId: sourceId,
          latitude: latitude,
          longitude: longitude,
        );
    if (!save) {
      if (matched == null) return;
      if (_personalPoiStore != null) {
        await _personalPoiStore!.delete(matched.id);
        await _reloadPersonalPois();
      } else if (mounted) {
        setState(
          () => _personalPois = _personalPois
              .where((poi) => poi.id != matched.id)
              .toList(growable: false),
        );
        _scheduleMapLibreSync(overlays: true);
      }
      _showMessage('Removed "$name" from My places.');
      return;
    }
    if (matched != null) return;
    final gate = TecEntitlements.instance.gatePersonalPoiSave(
      currentCount: _personalPois.length,
    );
    if (gate.denied) {
      if (mounted &&
          canPresentPaywall(
            isMoving: _isMoving,
            isJoiningGroup: false,
            isEmergencyActive: _emergencyAlertSent,
            isInMarkerMode:
                widget.junctionMarkerOverlay?.value?.isLocalMarker ?? false,
          )) {
        unawaited(TecProSheet.show(context));
      }
      throw StateError('Free personal place limit reached.');
    }
    final now = DateTime.now().toUtc();
    // Saving a place just removed puts it back as it was, notes and all.
    final created =
        existing ??
        PersonalPoi(
          id: 'poi-${now.microsecondsSinceEpoch}',
          name: name.trim().isEmpty ? 'Saved place' : name.trim(),
          latitude: latitude,
          longitude: longitude,
          category: category,
          notes: notes,
          sourceNamespace: sourceNamespace,
          sourceId: sourceId,
          createdAt: now,
          updatedAt: now,
        );
    if (_personalPoiStore != null) {
      await _personalPoiStore!.upsert(created);
      await _reloadPersonalPois();
    } else if (mounted) {
      setState(() => _personalPois = [..._personalPois, created]);
      _scheduleMapLibreSync(overlays: true);
    }
    _showMessage('Saved "${created.name}" to My places.');
  }

  Future<void> _submitMapPlaceSuggestion(MapPlaceSuggestion suggestion) async {
    final place = suggestion.place;
    final DiscoveryCategory category = switch (place.kind) {
      MapPlaceKind.cafe => DiscoveryPoiCategory.bikerStop,
      MapPlaceKind.fuel => DiscoveryPoiCategory.fuelStation,
      MapPlaceKind.charger => DiscoveryPoiCategory.evCharger,
      MapPlaceKind.discovery => MotorcycleDiscoveryCategory.goodBikingRoad,
      MapPlaceKind.droppedPin ||
      MapPlaceKind.personal => DiscoveryPoiCategory.bikerStop,
    };
    final action = switch (suggestion.report) {
      null => DiscoverySuggestionAction.add,
      MapPlaceReport.stillOpen => DiscoverySuggestionAction.stillOpen,
      MapPlaceReport.closed => DiscoverySuggestionAction.close,
      MapPlaceReport.movedPin ||
      MapPlaceReport.wrongDetails ||
      MapPlaceReport.notBikerFriendly => DiscoverySuggestionAction.correct,
    };
    final reason = [
      ?suggestion.report?.label,
      ?suggestion.note,
      if (suggestion.report == null && suggestion.note == null)
        'Rider suggested public place from map.',
    ].join(' — ');
    final queue = await _suggestionQueue;
    await queue.enqueue(
      category: category,
      action: action,
      targetId: place.sourceId,
      observation: suggestion.report?.label,
      name: place.title,
      reason: reason.length < 5 ? 'Rider map report: $reason' : reason,
      point: GeoPoint(latitude: place.latitude, longitude: place.longitude),
    );
    _showMessage(
      'Suggestion saved offline. Send queued suggestions from Map layers.',
    );
  }

  IconData _personalCategoryIcon(PersonalPoiCategory category) =>
      switch (category) {
        PersonalPoiCategory.cafe => Icons.local_cafe,
        PersonalPoiCategory.fuel => Icons.local_gas_station,
        PersonalPoiCategory.charger => Icons.ev_station,
        PersonalPoiCategory.viewpoint => Icons.landscape_outlined,
        PersonalPoiCategory.meetup => Icons.groups_outlined,
        PersonalPoiCategory.home => Icons.home_outlined,
        PersonalPoiCategory.work => Icons.work_outline,
        PersonalPoiCategory.custom => Icons.star,
      };

  PersonalPlaceView _toPersonalPlaceView(PersonalPoi poi) => PersonalPlaceView(
    id: poi.id,
    name: poi.name,
    latitude: poi.latitude,
    longitude: poi.longitude,
    category: switch (poi.category) {
      PersonalPoiCategory.cafe => PersonalPlaceCategory.cafe,
      PersonalPoiCategory.fuel => PersonalPlaceCategory.fuel,
      PersonalPoiCategory.charger => PersonalPlaceCategory.charger,
      PersonalPoiCategory.viewpoint => PersonalPlaceCategory.viewpoint,
      PersonalPoiCategory.meetup => PersonalPlaceCategory.meetup,
      PersonalPoiCategory.home ||
      PersonalPoiCategory.work ||
      PersonalPoiCategory.custom => PersonalPlaceCategory.custom,
    },
    notes: poi.notes,
    collection: poi.collection,
  );

  PersonalPoiCategory _fromPersonalPlaceCategory(
    PersonalPlaceCategory category,
  ) => switch (category) {
    PersonalPlaceCategory.cafe => PersonalPoiCategory.cafe,
    PersonalPlaceCategory.fuel => PersonalPoiCategory.fuel,
    PersonalPlaceCategory.charger => PersonalPoiCategory.charger,
    PersonalPlaceCategory.viewpoint => PersonalPoiCategory.viewpoint,
    PersonalPlaceCategory.meetup => PersonalPoiCategory.meetup,
    PersonalPlaceCategory.custom => PersonalPoiCategory.custom,
  };

  Future<void> _showPersonalPoiSheet(PersonalPoi poi) async {
    await MapPlaceSheet.show(
      context,
      onVisits: _passports == null ? null : () => _visits(personalStop(poi)),
      routeVia: _route != null,
      data: MapPlaceSheetData(
        title: poi.name,
        subtitle: [?poi.collection, ?poi.notes].join(' · '),
        kind: MapPlaceKind.personal,
        latitude: poi.latitude,
        longitude: poi.longitude,
        statusLine:
            'Private on this phone${_stampDescription(personalStop(poi).id)}',
        isSaved: true,
      ),
      onNavigate: _routing
          ? null
          : () => unawaited(
              _addPlaceToPlan(
                RidePlanPlace(
                  point: GeoPoint(
                    latitude: poi.latitude,
                    longitude: poi.longitude,
                  ),
                  label: poi.name,
                  description: poi.notes,
                ),
              ),
            ),
      onToggleSave: (save) => _toggleSaveFromPlaceSheet(
        save: save,
        existing: poi,
        name: poi.name,
        latitude: poi.latitude,
        longitude: poi.longitude,
        category: poi.category,
      ),
      onSubmitPublicSuggestion: _submitMapPlaceSuggestion,
      onEdit: () => unawaited(_openPlaceEditor(poi)),
      onDelete: () => unawaited(_deletePersonalPoi(poi)),
    );
  }

  Future<void> _deletePersonalPoi(PersonalPoi poi) async {
    if (_personalPoiStore != null) {
      await _personalPoiStore!.delete(poi.id);
      await _reloadPersonalPois();
    } else if (mounted) {
      setState(
        () => _personalPois = _personalPois
            .where((item) => item.id != poi.id)
            .toList(growable: false),
      );
      _scheduleMapLibreSync(overlays: true);
    }
    _showMessage('Deleted "${poi.name}".');
  }

  Future<void> _openPlaceEditor(
    PersonalPoi? existing, {
    GeoPoint? initialPoint,
  }) async {
    final fallback =
        initialPoint ??
        _effectivePosition ??
        const GeoPoint(latitude: 51.5074, longitude: -0.1278);
    final initial = existing != null
        ? _toPersonalPlaceView(existing)
        : PersonalPlaceView(
            name: '',
            latitude: fallback.latitude,
            longitude: fallback.longitude,
          );
    await PlaceEditorSheet.show(
      context,
      initial: initial,
      onSave: (edited) async {
        final now = DateTime.now().toUtc();
        if (existing == null) {
          final gate = TecEntitlements.instance.gatePersonalPoiSave(
            currentCount: _personalPois.length,
          );
          if (gate.denied) {
            if (mounted &&
                canPresentPaywall(
                  isMoving: _isMoving,
                  isJoiningGroup: false,
                  isEmergencyActive: _emergencyAlertSent,
                  isInMarkerMode:
                      widget.junctionMarkerOverlay?.value?.isLocalMarker ??
                      false,
                )) {
              unawaited(TecProSheet.show(context));
            }
            throw StateError('Free personal place limit reached.');
          }
        }
        final saved = PersonalPoi(
          id: existing?.id ?? 'poi-${now.microsecondsSinceEpoch}',
          kind: existing?.kind ?? PersonalPoiKind.custom,
          name: edited.name,
          latitude: edited.latitude,
          longitude: edited.longitude,
          category: _fromPersonalPlaceCategory(edited.category),
          notes: edited.notes,
          collection: edited.collection,
          sourceNamespace: existing?.sourceNamespace,
          sourceId: existing?.sourceId,
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        );
        if (_personalPoiStore != null) {
          await _personalPoiStore!.upsert(saved);
          await _reloadPersonalPois();
        } else if (mounted) {
          setState(() {
            _personalPois = [
              for (final item in _personalPois)
                if (item.id != saved.id) item,
              saved,
            ];
          });
          _scheduleMapLibreSync(overlays: true);
        }
        _showMessage('Saved "${saved.name}".');
      },
      onDelete: existing == null ? null : () => _deletePersonalPoi(existing),
    );
  }

  Future<void> _onMapLongPressCoords(double latitude, double longitude) async {
    if (_isMoving || widget.isNavigating) return;
    final dropped = GeoPoint(latitude: latitude, longitude: longitude);
    if (mounted) setState(() => _droppedPinPoint = dropped);
    final savedPoi = _findSavedPersonalPoi(
      latitude: latitude,
      longitude: longitude,
    );
    try {
      await MapPlaceSheet.show(
        context,
        routeVia: _route != null,
        data: MapPlaceSheetData(
          title: savedPoi?.name ?? 'Dropped pin',
          subtitle: formatPlaceCoordinates(latitude, longitude),
          kind: savedPoi != null
              ? MapPlaceKind.personal
              : MapPlaceKind.droppedPin,
          latitude: latitude,
          longitude: longitude,
          isSaved: savedPoi != null,
        ),
        onNavigate: _routing
            ? null
            : () => unawaited(
                _addPlaceToPlan(
                  RidePlanPlace(
                    point: dropped,
                    label: savedPoi?.name ?? 'Dropped pin',
                    description: formatPlaceCoordinates(latitude, longitude),
                  ),
                ),
              ),
        onToggleSave: (save) async {
          if (!save) {
            await _toggleSaveFromPlaceSheet(
              save: false,
              existing: savedPoi,
              name: savedPoi?.name ?? 'Dropped pin',
              latitude: latitude,
              longitude: longitude,
            );
            return;
          }
          // Save immediately so the rider gets instant glove-friendly feedback,
          // and they can refine the name/category via My places or Edit.
          await _toggleSaveFromPlaceSheet(
            save: true,
            existing: savedPoi,
            name:
                'Pin ${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}',
            latitude: latitude,
            longitude: longitude,
          );
        },
        onSubmitPublicSuggestion: _submitMapPlaceSuggestion,
        onEdit: savedPoi == null
            ? null
            : () => unawaited(_openPlaceEditor(savedPoi)),
        onDelete: savedPoi == null
            ? null
            : () => unawaited(_deletePersonalPoi(savedPoi)),
      );
    } finally {
      if (mounted) setState(() => _droppedPinPoint = null);
    }
  }

  Future<void> _openMyPlacesSheet() async {
    await _openPersonalPoiStore();
    if (!mounted) return;
    await MyPlacesSheet.show(
      context,
      places: _personalPois.map(_toPersonalPlaceView).toList(growable: false),
      onOpen: (place) {
        final poi = _personalPois
            .where((item) => item.id == place.id)
            .firstOrNull;
        if (poi == null) return;
        _panMapToPoint(
          GeoPoint(latitude: poi.latitude, longitude: poi.longitude),
        );
        unawaited(_showPersonalPoiSheet(poi));
      },
      onNavigate: _routing
          ? null
          : (place) => unawaited(
              _addPlaceToPlan(
                RidePlanPlace(
                  point: GeoPoint(
                    latitude: place.latitude,
                    longitude: place.longitude,
                  ),
                  label: place.name,
                  description: place.notes,
                ),
              ),
            ),
      onCreate: () => unawaited(_saveCurrentSpot()),
    );
  }

  Future<void> _saveCurrentSpot() async {
    final point =
        _effectivePosition ?? await widget.acquireCurrentPosition?.call();
    if (!mounted) return;
    if (point == null) {
      _showMessage(
        'Waiting for a GPS fix — or press and hold anywhere on the map to save a place.',
      );
      return;
    }
    await _openPlaceEditor(null, initialPoint: point);
  }

  void _panMapToPoint(GeoPoint point, {double zoom = 14.5}) {
    if (_usesMapLibreRenderer) {
      final controller = _mapLibreController;
      if (controller == null || _mapRenderingPaused) return;
      if (!MapCameraCommand.isUsable(
        latitude: point.latitude,
        longitude: point.longitude,
        zoom: zoom,
      )) {
        return;
      }
      unawaited(
        controller.animateCamera(
          ml.CameraUpdate.newLatLngZoom(
            ml.LatLng(point.latitude, point.longitude),
            zoom,
          ),
        ),
      );
      return;
    }
    _mapController.move(_latLng(point), zoom);
  }

  Future<void> _recenterOnEffectivePosition() async {
    final point =
        _effectivePosition ?? await widget.acquireCurrentPosition?.call();
    if (!mounted) return;
    if (point == null) {
      _showMessage('Location is not available yet.');
      return;
    }
    _panMapToPoint(point);
  }

  void _scheduleChromeModeTick(DateTime now) {
    _chromeTickTimer?.cancel();
    _chromeTickTimer = null;
    final remaining = _chromeStateMachine.timeUntilChange(now);
    if (remaining == null) return;
    _chromeTickTimer = Timer(
      remaining > Duration.zero ? remaining : Duration.zero,
      () {
        if (!mounted) return;
        final before = _chromeStateMachine.mode;
        final after = _chromeStateMachine.tick(DateTime.now());
        if (after != before) setState(() {});
      },
    );
  }

  Map<String, dynamic> _discoveryLineGeoJson() => {
    'type': 'FeatureCollection',
    'features': [
      for (final feature in _visibleDiscoveryFeatures.where(
        (feature) => !feature.isPoint,
      ))
        {
          'type': 'Feature',
          'id': feature.id,
          'properties': {
            'name': feature.name,
            'category': feature.category.apiValue,
            'color': _hexColor(_discoveryColour(feature.category)),
          },
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final point in feature.points)
                [point.longitude, point.latitude],
            ],
          },
        },
    ],
  };

  Map<String, dynamic> _discoveryPointGeoJson() => MapGeoJson.points([
    for (final feature in _visibleDiscoveryFeatures)
      MapGeoJsonPoint(
        id: feature.id,
        point: feature.anchor,
        properties: {
          'name': feature.name,
          'category': feature.category.apiValue,
          'glyph': _passVisited(feature)
              ? '✓'
              : feature.category == MotorcycleDiscoveryCategory.mountainPass
              ? 'P'
              : 'R',
          'color': _passVisited(feature)
              ? '#4CD08A'
              : _hexColor(_discoveryColour(feature.category)),
        },
      ),
    for (final place in _visibleBikerCafes)
      MapGeoJsonPoint(
        id: 'biker-cafe-${place.id}',
        point: place.point,
        properties: {
          'name': place.name,
          'category': 'biker_cafe',
          'glyph': _visited(place.id)
              ? '✓'
              : switch (place.category) {
                  'pass' => 'P',
                  'personal' => '★',
                  'start' => 'M',
                  _ => 'C',
                },
          'color': _visited(place.id)
              ? '#4CD08A'
              : place.archived
              ? '#A7B1BE'
              : '#FFC857',
        },
      ),
    if (_activePassport == null)
      for (final poi in _personalPois)
        MapGeoJsonPoint(
          id: 'personal-poi-${poi.id}',
          point: GeoPoint(latitude: poi.latitude, longitude: poi.longitude),
          properties: {
            'name': poi.name,
            'category': 'personal_poi',
            'glyph': _visited(personalStop(poi).id) ? '✓' : '★',
            'color': _visited(personalStop(poi).id) ? '#4CD08A' : '#A855F7',
          },
        ),
  ]);

  Map<String, dynamic> _riderTrailGeoJson() => {
    'type': 'FeatureCollection',
    'features': [
      for (final trace in _visibleRiderTrails)
        {
          'type': 'Feature',
          'id': trace.id,
          // The kind selects the layer, which carries the whole style.
          'properties': {'kind': trace.kind.name, 'label': trace.label},
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final point in trace.points)
                [point.longitude, point.latitude],
            ],
          },
        },
    ],
  };

  Map<String, dynamic> _waypointGeoJson() {
    final waypoints = _route?.waypoints ?? const <RouteWaypoint>[];
    final style = waypointCircleStyle(waypoints.length);
    return MapGeoJson.points(
      waypoints
          .take(_renderedWaypointLimit)
          .indexed
          .map(
            (entry) => MapGeoJsonPoint(
              id: 'waypoint-${entry.$1}',
              point: entry.$2.point,
              properties: {
                'label': entry.$2.name ?? 'GPX waypoint',
                'radius': style.radius,
                'opacity': style.opacity,
              },
            ),
          ),
    );
  }

  Map<String, dynamic> _markerPlanGeoJson() => MapGeoJson.points(
    _markerPlanVisible
        ? _markerPlan.points.map(
            (point) => MapGeoJsonPoint(
              id: point.id,
              point: point.position,
              properties: {
                'label': point.label,
                'kind': switch (point.kind) {
                  MarkerPlanPointKind.likelyMarker => 'marker',
                  MarkerPlanPointKind.safetyReview => 'safety',
                  MarkerPlanPointKind.musterPoint => 'muster',
                },
                'color': switch (point.kind) {
                  MarkerPlanPointKind.likelyMarker => '#6ED89A',
                  MarkerPlanPointKind.safetyReview => '#FF8A4C',
                  MarkerPlanPointKind.musterPoint => '#68A9FF',
                },
              },
            ),
          )
        : const <MapGeoJsonPoint>[],
  );

  double? get _localTravelHeading =>
      _localTravelDirection.headingAt(DateTime.now());

  /// Registers the two shapes of one [outline]: the one a rider with a heading
  /// is drawn in, and the one that makes no claim about it.
  static Future<void> _registerRiderMarkerShapes(
    ml.MapLibreMapController controller,
    double pixelRatio, {
    RiderMarkerOutline outline = RiderMarkerOutline.circle,
  }) async {
    for (final directional in [true, false]) {
      await controller.addImage(
        riderMarkerShapeImageName(outline: outline, directional: directional),
        await rasterizeRiderMarkerShapePng(
          directional: directional,
          outline: outline,
          pixelRatio: pixelRatio,
        ),
        true,
      );
    }
  }

  static ml.SymbolLayerProperties _riderShapeProperties({
    required double diameter,
    required Object color,
    Object borderColor = RideMapPalette.otherRiderOutlineHex,
    double borderWidth = 2,
  }) => ml.SymbolLayerProperties(
    iconImage: riderShapeImageExpression,
    iconColor: color,
    iconSize: diameter / riderMarkerShapeUnits,
    iconHaloColor: borderColor,
    // As much of the outline as the shape's distance field can hold; more is a
    // solid square behind the marker (#843).
    iconHaloWidth: riderBadgeHaloWidth(
      badgeDiameter: diameter,
      requested: borderWidth,
    ),
    iconRotate: [
      'coalesce',
      ['get', 'bearing'],
      0,
    ],
    iconRotationAlignment: 'map',
    // The navigation camera is tilted 51 to 58 degrees, and a symbol that lies
    // on the map is foreshortened by it into an ellipse, with the glyph (which
    // faces the camera) standing over it. The badge faces the camera too, so it
    // is the circle iOS draws; it still turns with the map, so the pointer keeps
    // the rider's heading on the ground (#843).
    iconPitchAlignment: 'viewport',
    iconAllowOverlap: true,
    iconIgnorePlacement: true,
  );

  Map<String, dynamic> _positionGeoJson() {
    final point = _effectivePosition;
    return MapGeoJson.points(
      point == null
          ? const <MapGeoJsonPoint>[]
          : [
              MapGeoJsonPoint(
                id: 'current-position',
                point: point,
                properties: {
                  'bearing': ?_localTravelHeading,
                  'outline': widget.localMarkerOutline.name,
                },
              ),
            ],
    );
  }

  /// Layer holding the reported-hazard badges (#135).
  static const _hazardSymbolLayer = 'ride-relay-hazard-symbols';

  /// Which overlay features each of the two badge families draws.
  ///
  /// A single flag on the feature rather than a test on its icon name, so the
  /// filters and the GeoJSON writer below cannot drift apart.
  static const _hazardOverlayFilter = [
    '==',
    ['get', 'hazardSymbol'],
    true,
  ];
  static const _riderOverlayFilter = [
    '!=',
    ['get', 'hazardSymbol'],
    true,
  ];

  /// Radius of the coloured badge behind another rider's glyph: the 34 box the
  /// flutter_map renderer gives it, so a marker is one size on both platforms.
  static const _riderBadgeRadius = 17.0;

  /// Radius of the local rider's own badge, which is drawn a little larger: the
  /// 38 box the flutter_map renderer gives it.
  static const _localBadgeRadius = 19.0;

  /// `icon-size` for a rider glyph, as an expression: a bike is one size, and an
  /// initials or emoji raster - a 128 pixel square mapped onto the badge - is
  /// another.
  ///
  /// A bike sits *inside* the badge. Initials are not a pictogram: they are meant
  /// to fill the circle, and inheriting a bike's size is what left them at about
  /// three quarters of what the symbol picker's preview promised (#259). Both are
  /// derived from the badge and from [pixelRatio] - what the native map divides
  /// every image by, see [_nativeMarkerPixelRatio] - by the rules in
  /// `motorcycle_icon.dart`, so the three rider layers and the picker cannot
  /// answer differently again, and a marker is the same size on every density
  /// (#843).
  static Object _riderIconSize(
    double badgeDiameter,
    double pixelRatio,
  ) => <Object>[
    'case',
    <Object>['get', 'rasterSymbol'],
    riderInitialsIconSize(badgeDiameter: badgeDiameter, pixelRatio: pixelRatio),
    riderGlyphIconSize(badgeDiameter: badgeDiameter, pixelRatio: pixelRatio),
  ];

  Map<String, dynamic> _overlayGeoJson() => MapGeoJson.points(
    (widget.overlayMarkers?.value ?? const <MapOverlayMarker>[])
        .take(1000)
        .map(
          (overlay) => MapGeoJsonPoint(
            id: overlay.id,
            point: overlay.point,
            properties: {
              'label': overlay.label,
              'color': _hexColor(RideMapPalette.riderFill(overlay.color)),
              'outline': overlay.outline.name,
              'bearing': ?overlay.headingDegrees,
              'hazardSymbol': overlay.hazardSymbol != null,
              'iconImage': _overlayIconImage(overlay),
              'rasterSymbol':
                  overlay.hazardSymbol == null &&
                  overlay.riderSymbol.kind != RiderSymbolKind.motorcycle,
            },
          ),
        ),
  );

  String _overlayIconImage(MapOverlayMarker overlay) {
    final hazardImage = overlay.hazardSymbol?.imageName;
    if (hazardImage != null) return hazardImage;
    final style = overlay.motorcycleStyle;
    if (style == null) return _hazardIconImage;
    return overlay.riderSymbol.imageName(
      overlay.riderDisplayName ?? overlay.label,
      style,
    );
  }

  void _onMapLibreFeatureTapped(
    math.Point<double> point,
    ml.LatLng coordinates,
    String id,
    String layerId,
    ml.Annotation? annotation,
  ) {
    if ((layerId == _fuelPointLayer || layerId == 'ride-relay-fuel-glyphs') &&
        id.startsWith('fuel-station-')) {
      final stationId = id.substring('fuel-station-'.length);
      final option = _visibleFuelOptions
          .where((option) => option.station.id == stationId)
          .firstOrNull;
      if (option != null) unawaited(_showFuelStation(option));
      return;
    }
    if (layerId == 'ride-relay-discovery-lines' ||
        layerId == 'ride-relay-discovery-points' ||
        layerId == 'ride-relay-discovery-point-glyphs') {
      if (id.startsWith('personal-poi-')) {
        final poiId = id.substring('personal-poi-'.length);
        final poi = _personalPois.where((p) => p.id == poiId).firstOrNull;
        if (poi != null) unawaited(_showPersonalPoiSheet(poi));
        return;
      }
      if (id.startsWith('biker-cafe-')) {
        final placeId = id.substring('biker-cafe-'.length);
        final place = _visibleBikerCafes
            .where((place) => place.id == placeId)
            .firstOrNull;
        if (place != null) unawaited(_showBikerPlace(place));
        return;
      }
      final feature = _discoveryCatalogue.features
          .where((feature) => feature.id == id)
          .firstOrNull;
      if (feature != null) _showDiscoveryFeature(feature);
      return;
    }
    if (layerId == 'ride-relay-marker-plan-points') {
      final point = _markerPlan.points
          .where((item) => item.id == id)
          .firstOrNull;
      if (point != null) unawaited(_showMarkerPlanPoint(point));
      return;
    }
    if (layerId != 'ride-relay-overlay-icons' &&
        layerId != _hazardSymbolLayer &&
        layerId != 'ride-relay-waypoint-circles') {
      return;
    }
    final overlay = (widget.overlayMarkers?.value ?? const <MapOverlayMarker>[])
        .where((item) => item.id == id)
        .firstOrNull;
    final waypoint = _route?.waypoints.indexed
        .where((entry) => 'waypoint-${entry.$1}' == id)
        .map((entry) => entry.$2)
        .firstOrNull;
    final label = overlay?.label ?? waypoint?.name ?? 'GPX waypoint';
    _showMessage(label);
  }

  Future<void> _importGpx() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final route = await widget.routeImporter.importFromPicker();
      if (route == null) return;
      await _reviewAndActivateRoute(route);
    } on FormatException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Could not import GPX: $error');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  /// Loads a route prepared on the web planner. The plan code has no
  /// relationship to a live ride or its credentials - this only fetches a
  /// GPX file through the same parse-and-activate pipeline as a manual
  /// import, exactly like [_importGpx] and [_importSharedGpx] above.
  Future<void> _loadPlannedRoute() async {
    if (_importing) return;
    final code = await _promptForPlanCode();
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() => _importing = true);
    try {
      final directory =
          widget.planDirectory ?? HttpPlanDirectory.fromEnvironment();
      final plan = await directory.fetch(code);
      final route = widget.routeImporter.importFromFile(
        PickedGpxFile(
          name: '${plan.name ?? 'planned-route'}.gpx',
          bytes: Uint8List.fromList(utf8.encode(plan.gpx)),
        ),
      );
      await _reviewAndActivateRoute(route);
    } on PlanDirectoryException catch (error) {
      _showMessage(error.message);
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on Object catch (error) {
      _showMessage('Could not load planned route: $error');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<String?> _promptForPlanCode() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Load a planned route'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          maxLength: 16,
          decoration: const InputDecoration(
            labelText: 'Plan code',
            hintText: 'e.g. 7F3K9QRT',
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Load'),
          ),
        ],
      ),
    );
  }

  /// A new destination for this map, planned on the plan surface (#847).
  ///
  /// The destination comes first and the start is the rider's location, as on
  /// Home. This used to be a text form, then a review whose "Edit stops" went
  /// back to the form and lost every stop added on the map and every drawn
  /// adjustment; the plan surface edits all of them in one place.
  Future<void> _planDestination() async {
    if (_routing) return;
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      _showMessage(refusal);
      return;
    }
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: _destinationRoutePlanner.searchService,
      title: 'Where to?',
      currentPoint: _effectivePosition,
    );
    if (choice is! PlaceSearchPlace || !mounted) return;
    await _planOnSurface(
      RidePlan.toDestination(
        choice.place,
        preferences: await _preferencesMemory.load(),
      ),
    );
  }

  /// The route options a new plan starts with: the rider's last (#894).
  RoutePreferencesMemory get _preferencesMemory =>
      const RoutePreferencesMemory();

  /// Opens the plan surface for [plan] and takes the route it confirms.
  ///
  /// [editing] is the route the plan was read from, when it is an edit: its
  /// identity and library details carry over, and a material change is
  /// compared against it.
  Future<ImportedRoute?> _planOnSurface(
    RidePlan plan, {
    ImportedRoute? editing,
    bool replanOnOpen = false,
    bool keepRouteUntilEdited = false,
    List<String> warnings = const [],
    ImportedRoute? previousRoute,
    ImportedRoute? comparisonRoute,
    double? distanceMeters,
    Duration? duration,
    RouteVerification? verification,
  }) async {
    final outcome = await RouteReviewScreen.showPlan(
      context,
      planning: RidePlanEditing(
        plan: plan,
        route: (plan, location) => _ridePlanRouter.route(
          plan,
          currentLocation: location,
          base: editing,
          distanceUnit: widget.distanceUnit,
        ),
        searchService: _destinationRoutePlanner.searchService,
        currentLocation:
            widget.currentPosition ??
            ValueNotifier<GeoPoint?>(_effectivePosition),
        acquireCurrentLocation: widget.acquireCurrentPosition,
        confirmLabel: (_) => widget.rideStarted ? 'Update route' : 'Use route',
        replanOnOpen: replanOnOpen,
        keepRouteUntilEdited: keepRouteUntilEdited,
        loadStyleAlternatives: !keepRouteUntilEdited,
        preferencesMemory: _preferencesMemory,
        exportCoordinator:
            widget.navigationExportCoordinator ??
            const NavigationExportCoordinator(),
      ),
      route: editing,
      warnings: warnings,
      previousRoute: previousRoute,
      comparisonRoute: comparisonRoute,
      distanceMeters: distanceMeters,
      duration: duration,
      verification: verification,
      distanceUnit: widget.distanceUnit,
      basemapConfiguration: _basemap,
      showMarkerPlan: widget.markerFeaturesEnabled,
    );
    if (outcome == null || !mounted) return null;
    return _commitRoute(outcome.route);
  }

  /// An imported GPX, a recording or a saved route, on the plan surface with
  /// its line exactly as it came (#892).
  ///
  /// Imports used to open a separate review that could reshape the line but
  /// not edit its start, stops or destination. Here they get the whole plan
  /// surface, and nothing about the route changes until the rider changes
  /// something: confirming it untouched rides the line that was imported. The
  /// surface says, before any edit, that an edit re-plans it on roads.
  Future<ImportedRoute?> _reviewImportOnPlanSurface(
    ImportedRoute route, {
    double? distanceMeters,
    Duration? duration,
    List<String> warnings = const [],
    RouteVerification? verification,
    ImportedRoute? comparisonRoute,
  }) async {
    // A backstop behind the rider-facing checks, as in [_reviewRoute].
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      throw FormatException(refusal);
    }
    // A GPX route (route points, not a track) still needs its roads; a track
    // is never touched here.
    final enrichment = await _routeGeometryEnricher.enrich(route);
    final activeRoute = enrichment.route;
    if (!mounted) return null;
    return _planOnSurface(
      RidePlan.fromRoute(activeRoute),
      editing: activeRoute,
      keepRouteUntilEdited: true,
      warnings: [
        ...warnings,
        ?enrichment.warning,
        if (enrichment.attempted &&
            !enrichment.changed &&
            enrichment.warning != null)
          'Online road recalculation was unavailable. The original geometry '
              'is shown and remains usable offline.',
      ],
      previousRoute: comparisonRoute ?? _route,
      comparisonRoute: comparisonRoute,
      distanceMeters: distanceMeters,
      duration: duration,
      // The geometry that is reviewed is what was checked (#840).
      verification: enrichment.changed
          ? enrichment.verification ?? verification
          : verification,
    );
  }

  Future<void> _planCircularRide() async {
    if (_routing) return;
    var origin = _effectivePosition;
    origin ??= await widget.acquireCurrentPosition?.call();
    origin ??= _effectivePosition;
    if (!mounted) return;
    // No fix no longer refuses the loop: its sheet has a start row, and a
    // rider can plan from a meeting point they are not yet at (#847).
    var request = await CircularRideSheet.show(
      context,
      start: origin,
      distanceUnit: widget.distanceUnit,
      personalHeatmapCells: _personalCircularHeatCells,
      globalHeatmapCells: _globalCircularHeatCells,
      searchService: _destinationRoutePlanner.searchService,
    );
    while (request != null && mounted) {
      final requestedRide = request;
      final generation = ++_circularRideGeneration;
      setState(() {
        _routing = true;
        _circularRideGenerationStage =
            'Preparing your road preferences and suggested stops…';
      });
      String? failureMessage;
      try {
        final preparedRequest = await _withSuggestedDayRideStops(requestedRide);
        if (!_isCircularRideGenerationCurrent(generation)) return;
        _setCircularRideGenerationStage(
          generation,
          'Routing the complete road loop and checking its shape…',
        );
        final planner = CircularRidePlanner(
          routingService: _roadRoutingService,
          verifier: _routeVerifier,
        );
        var plan = await planner.generate(preparedRequest);
        if (!_isCircularRideGenerationCurrent(generation)) return;
        _setCircularRideGenerationStage(
          generation,
          'Preparing the route preview…',
        );
        final review = await _reviewRoute(
          plan.route,
          distanceMeters: plan.actualDistanceMeters,
          duration: plan.duration,
          twistinessScore: plan.twistinessScore,
          warnings: _circularRideReviewWarnings(plan),
          verification: plan.routeVerification,
          canEditStops: true,
          canGenerateAlternative: true,
          onGenerateAlternative: () async {
            final alternativeRequest = await _withSuggestedDayRideStops(
              plan.request.another(),
            );
            plan = await planner.generate(alternativeRequest);
            return RouteReviewAlternative(
              route: plan.route,
              distanceMeters: plan.actualDistanceMeters,
              duration: plan.duration,
              twistinessScore: plan.twistinessScore,
              warnings: _circularRideReviewWarnings(plan),
              verification: plan.routeVerification,
            );
          },
        );
        if (!_isCircularRideGenerationCurrent(generation)) return;
        if (!mounted) return;
        if (review.action == RouteReviewAction.another) {
          request = plan.request.another();
          continue;
        }
        if (review.action == RouteReviewAction.edit) {
          request = await CircularRideSheet.show(
            context,
            start: origin,
            distanceUnit: widget.distanceUnit,
            initialRequest: plan.request,
            personalHeatmapCells: _personalCircularHeatCells,
            globalHeatmapCells: _globalCircularHeatCells,
            searchService: _destinationRoutePlanner.searchService,
          );
          continue;
        }
        if (review.action == RouteReviewAction.confirm) {
          final library =
              widget.recordedRouteStore ??
              await JsonFileRecordedRouteStore.openDefault();
          await saveCircularRideToLibrary(review.route, library);
          final route = await _commitRoute(review.route);
          _showMessage('${route.name} saved to the Ride Library.');
        }
        return;
      } on FormatException catch (error) {
        if (!_isCircularRideGenerationCurrent(generation)) return;
        failureMessage = error.message;
      } on Object catch (error) {
        if (!_isCircularRideGenerationCurrent(generation)) return;
        failureMessage = 'Could not generate the circular ride: $error';
      } finally {
        if (_isCircularRideGenerationCurrent(generation)) {
          setState(() {
            _routing = false;
            _circularRideGenerationStage = null;
          });
        }
      }
      if (!mounted) return;
      final recovery = await showDialog<RouteReviewAction>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Circular route unavailable'),
          content: Text(
            failureMessage ??
                'No suitable road loop was found. Try another direction or distance.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, RouteReviewAction.cancel),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('edit-failed-circular-route'),
              onPressed: () =>
                  Navigator.pop(dialogContext, RouteReviewAction.edit),
              child: const Text('Edit route'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, RouteReviewAction.another),
              child: const Text('Try another loop'),
            ),
          ],
        ),
      );
      if (!mounted ||
          recovery == null ||
          recovery == RouteReviewAction.cancel) {
        return;
      }
      if (recovery == RouteReviewAction.another) {
        // The planner already tried a batch. Advance beyond those instead
        // of sending the same unsuccessful requests on every tap.
        request = requestedRide.withVariant(
          requestedRide.variant + CircularRidePlanner.maximumCandidateVariants,
        );
        continue;
      }
      request = await CircularRideSheet.show(
        context,
        start: origin,
        distanceUnit: widget.distanceUnit,
        initialRequest: requestedRide,
        personalHeatmapCells: _personalCircularHeatCells,
        globalHeatmapCells: _globalCircularHeatCells,
        searchService: _destinationRoutePlanner.searchService,
      );
    }
  }

  bool _isCircularRideGenerationCurrent(int generation) =>
      mounted && generation == _circularRideGeneration;

  void _setCircularRideGenerationStage(int generation, String stage) {
    if (!_isCircularRideGenerationCurrent(generation)) return;
    setState(() => _circularRideGenerationStage = stage);
  }

  void _cancelCircularRideGeneration() {
    if (_circularRideGenerationStage == null) return;
    _circularRideGeneration += 1;
    setState(() {
      _routing = false;
      _circularRideGenerationStage = null;
    });
    _showMessage('Circular route calculation cancelled.');
  }

  List<String> _circularRideReviewWarnings(CircularRidePlan plan) {
    final request = plan.request;
    return [
      'The distance is approximate because the road network decides the final loop.',
      ...plan.warnings,
      if (request.dayLength != RideDayLength.custom)
        'Fuel, bathroom/comfort and meal stops are suggestions. Edit each one and verify opening hours and facilities before accepting.',
      if (request.heatmapPreference != CircularRideHeatmapPreference.none &&
          circularRideHeatmapBiasAvailable(
            request.heatmapCells,
            start: request.start,
          ))
        '${request.heatmapPreference.label} gently influenced the shaping controls; it did not require the route to use those roads.',
    ];
  }

  Future<CircularRideRequest> _withSuggestedDayRideStops(
    CircularRideRequest request,
  ) async {
    final rideDuration = request.dayLength.duration;
    if (rideDuration == null) return request;
    var catalogue = _bikerPlaceCatalogue;
    if (catalogue.places.isEmpty) {
      catalogue = await BikerPlaceCatalogue.loadAsset();
    }
    final schedule = circularRideItinerary(request);
    final shapes = circularRideShapingPoints(request);
    final used = <String>{};
    final planned = <CircularRideStop>[];
    for (final scheduled in schedule) {
      final fraction = scheduled.after.inMinutes / rideDuration.inMinutes;
      final target = shapes[math.min(2, (fraction * 3).floor())];
      final needsMeal = scheduled.kinds.contains(CircularRideStopKind.meal);
      BikerPlace? nearest;
      if (needsMeal) {
        final candidates =
            catalogue.places
                .where((place) => place.isCafe && !used.contains(place.id))
                .map(
                  (place) => (
                    place: place,
                    distance: _mapDistanceMeters(target, place.point),
                  ),
                )
                .where((candidate) => candidate.distance <= 50000)
                .toList()
              ..sort(
                (first, second) => first.distance.compareTo(second.distance),
              );
        nearest = candidates.firstOrNull?.place;
        if (nearest != null) used.add(nearest.id);
      }
      final needs = _circularStopNeedsLabel(scheduled.kinds);
      planned.add(
        CircularRideStop(
          fraction: fraction,
          kinds: scheduled.kinds,
          scheduledAfter: scheduled.after,
          waypoint: RouteWaypoint(
            point: nearest?.point ?? target,
            name: nearest == null
                ? 'Suggested $needs stop area'
                : 'Suggested $needs · ${nearest.name}',
            description:
                nearest?.address ??
                'No verified nearby facility was available. Choose a suitable open stop near this point before accepting the route.',
            symbol: needsMeal
                ? 'Restaurant'
                : scheduled.kinds.contains(CircularRideStopKind.fuel)
                ? 'Gas Station'
                : 'Restroom',
          ),
        ),
      );
    }
    return request.withPlannedStops(planned);
  }

  static String _circularStopNeedsLabel(Set<CircularRideStopKind> kinds) => [
    if (kinds.contains(CircularRideStopKind.fuel)) 'fuel',
    if (kinds.contains(CircularRideStopKind.comfort)) 'comfort',
    if (kinds.contains(CircularRideStopKind.meal)) 'meal',
  ].join(' + ');

  Future<void> _loadDemoRoute() async {
    try {
      final injected = widget.demoRouteLoader;
      if (injected != null) {
        await _reviewAndActivateRoute(await injected());
        return;
      }
      final choice = widget.demoRouteChoice;
      var demo = choice?.current ?? DemoRoutes.fallback;
      if (choice != null) {
        final picked = await showDemoRoutePicker(context, current: demo);
        // Dismissed: the rider changed their mind, so load nothing.
        if (picked == null || !mounted) return;
        demo = picked;
        await choice.choose(picked);
      }
      await _reviewAndActivateRoute(await BundledDemoRouteLoader(demo).load());
    } catch (error) {
      _showMessage('Could not load demo route: $error');
    }
  }

  /// Picks a route out of the geometry already on this phone - a recorded
  /// route, or a previous ride's plan or track - and feeds it through exactly
  /// the same pipeline a GPX import uses (#155).
  ///
  /// The only difference between this and [_importGpx] is where the
  /// [ImportedRoute] comes from. Everything after it - road matching, the
  /// review screen, `RouteStore`, `RouteProgressTracker`, breadcrumbs,
  /// manoeuvres - is the shared path, so a route from history and a route from
  /// a file are indistinguishable once selected.
  Future<void> _useStoredRoute() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final library = widget.storedRouteLibrary ?? await _openStoredRoutes();
      if (!mounted) return;
      final selection = await StoredRoutePickerScreen.show(
        context,
        library: library,
        distanceUnit: widget.distanceUnit,
        basemapConfiguration: _basemap,
      );
      if (selection == null || !mounted) return;
      final prepared = library.prepare(selection);
      await _reviewAndActivateRoute(prepared.route, warnings: prepared.notes);
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on Object catch (error) {
      _showMessage('Could not read saved routes: $error');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<StoredRouteLibrary> _openStoredRoutes() async => StoredRouteLibrary(
    recordedRoutes:
        widget.recordedRouteStore ??
        await JsonFileRecordedRouteStore.openDefault(),
    completedRides:
        widget.completedRideStore ??
        await JsonFileCompletedRideStore.openDefault(),
  );

  Future<ImportedRoute?> _reviewAndActivateRoute(
    ImportedRoute route, {
    double? distanceMeters,
    Duration? duration,
    List<String> warnings = const [],
    RouteVerification? verification,
  }) async {
    // A backstop, not the rider-facing path: every caller that a rider can
    // reach checks the authority first and says so plainly. Reaching this
    // means a caller was added without that check.
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      throw FormatException(refusal);
    }
    ImportedRoute? comparisonRoute;
    if (_canGenerateNavigableRoute(route)) {
      final choice = await _chooseImportedTrackTreatment(route);
      if (choice == _ImportedTrackChoice.cancel || !mounted) return null;
      final savedRoutes =
          widget.recordedRouteStore ??
          await JsonFileRecordedRouteStore.openDefault();
      await savedRoutes.save(route);
      if (choice == _ImportedTrackChoice.generateNavigable) {
        _showMessage('Matching the imported line to roads…');
        if (mounted) setState(() => _routing = true);
        late final ImportedTrackMatch match;
        try {
          match = await _importedTrackMatcher.match(route);
        } finally {
          if (mounted) setState(() => _routing = false);
        }
        comparisonRoute = route;
        route = match.route;
        distanceMeters = routeLengthMeters(route);
        duration = route.plannedDuration;
        warnings = [...warnings, ...match.reviewWarnings];
      }
    }
    return _reviewImportOnPlanSurface(
      route,
      distanceMeters: distanceMeters,
      duration: duration,
      warnings: warnings,
      verification: verification,
      comparisonRoute: comparisonRoute,
    );
  }

  Future<({RouteReviewAction action, ImportedRoute route})> _reviewRoute(
    ImportedRoute route, {
    double? distanceMeters,
    Duration? duration,
    double? twistinessScore,
    List<String> warnings = const [],
    RouteVerification? verification,
    bool canEditStops = false,
    bool canGenerateAlternative = false,
    RouteAlternativeCallback? onGenerateAlternative,
    ImportedRoute? previousRoute,
    ImportedRoute? comparisonRoute,
  }) async {
    // As above: a backstop behind the rider-facing checks, not one of them.
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      throw FormatException(refusal);
    }
    final enrichment = await _routeGeometryEnricher.enrich(route);
    final activeRoute = enrichment.route;
    if (!mounted) {
      return (action: RouteReviewAction.cancel, route: activeRoute);
    }
    final reviewWarnings = [
      ...warnings,
      ?enrichment.warning,
      if (enrichment.attempted &&
          !enrichment.changed &&
          enrichment.warning != null)
        'Online road recalculation was unavailable. The original geometry is '
            'shown and remains usable offline.',
    ];
    // The review screen is where suggested marking positions are accepted or
    // rejected, so its decisions have to come back out with the route (#179).
    var reviewedRoute = activeRoute;
    var markerReview = activeRoute.markerReview;
    final action = await RouteReviewScreen.show(
      context,
      route: activeRoute,
      distanceUnit: widget.distanceUnit,
      basemapConfiguration: _basemap,
      distanceMeters: distanceMeters,
      duration: duration,
      twistinessScore: twistinessScore,
      warnings: reviewWarnings,
      // The geometry that is reviewed is what was checked, so re-snapped
      // geometry is judged on its own check and not on the plan's (#840).
      verification: enrichment.changed
          ? enrichment.verification ?? verification
          : verification,
      previousRoute: previousRoute ?? _route,
      comparisonRoute: comparisonRoute,
      canEditStops: canEditStops,
      canGenerateAlternative: canGenerateAlternative,
      onGenerateAlternative: onGenerateAlternative,
      showMarkerPlan: widget.markerFeaturesEnabled,
      onMarkerReviewChanged: (review) => markerReview = review,
      onReshapeRoute: (candidate, shapingPoints) => RouteReshapePlanner(
        routingService: _planningRoutingService,
      ).reshape(candidate, shapingPoints),
      onRouteChanged: (candidate) => reviewedRoute = candidate,
    );
    return (
      action: action,
      route: reviewedRoute.withMarkerReview(markerReview),
    );
  }

  bool _canGenerateNavigableRoute(ImportedRoute route) =>
      canGenerateNavigableRoute(route);

  Future<_ImportedTrackChoice> _chooseImportedTrackTreatment(
    ImportedRoute route,
  ) async =>
      await showDialog<_ImportedTrackChoice>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Add turn directions?'),
          content: Text(
            '${route.name} is an imported line without turn instructions. '
            'You can follow it exactly as supplied, or use an internet '
            'connection to generate a navigable road route.\n\n'
            'The original line will be kept in Saved routes either way.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_ImportedTrackChoice.cancel),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('follow-original-track'),
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(_ImportedTrackChoice.followOriginal),
              child: const Text('Follow original line'),
            ),
            FilledButton(
              key: const Key('generate-navigable-route'),
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(_ImportedTrackChoice.generateNavigable),
              child: const Text('Generate navigable route'),
            ),
          ],
        ),
      ) ??
      _ImportedTrackChoice.cancel;

  Future<ImportedRoute> _commitRoute(ImportedRoute activeRoute) async {
    await widget.routeStore.saveActiveRoute(activeRoute);
    if (!mounted) return activeRoute;
    _routeProgressTracker.reset();
    _forgetSkip();
    setState(() {
      _route = activeRoute;
      _mainRouteGuidanceFloorMeters = null;
      _setRouteStartConnector(null);
      _rejoinProgressTracker.reset();
      _rejoinProgressGeometry = _rejoinProgressTracker.update(
        _externalRejoinRoute,
        _effectivePosition,
      );
      _progressGeometry = _routeProgressTracker.update(
        activeRoute,
        _effectivePosition,
      );
      _initialCameraPositioned = false;
      if (_isMoving && !_autoFollowSuppressed) {
        _navigationMode = true;
        _navigationCanvasActive = true;
      }
    });
    _saveProgressCheckpoint(force: true);
    _updateNavigationGuidance(_effectivePosition);
    _refreshCockpit();
    await _syncMapLibreSources();
    _fitRoute();
    if (_navigationMode) unawaited(_followNavigationCamera());
    widget.onRouteChanged?.call(activeRoute);
    widget.onRouteCommitted?.call(activeRoute);
    _showMessage('${activeRoute.name}: route saved on this phone.');
    unawaited(_prepareOfflineRoute());
    return activeRoute;
  }

  Future<void> _prepareOfflineRoute() async {
    if (!widget.prepareOfflineMaps ||
        !_basemap.canDownloadOffline ||
        !_basemap.usesMapLibre) {
      return;
    }
    final route = _route;
    _downloadCancellation?.cancel();
    await _offlineDownloadTask;
    if (!mounted || route == null || !identical(route, _route)) return;
    setState(() {
      _offlineMapReady = false;
      _offlineMapError = null;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      final automatic =
          preferences.getBool('automatic_offline_route_maps') ?? true;
      final ready = await _mapLibreOfflineManager.isRouteReady(route);
      if (!mounted || !identical(route, _route)) return;
      setState(() {
        _offlineMapReady = ready;
        _automaticOfflineMaps = automatic;
      });
      if (!ready && automatic) await _downloadOfflineMap();
    } on Object catch (error) {
      if (mounted && identical(route, _route)) {
        setState(() => _offlineMapError = '$error');
      }
    }
  }

  Future<void> _showOfflineMapDetails() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Offline route map',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Downloads the whole route plus 2 km on either side, from overview to riding zoom, in day and night colours. Keep TEC open until it says Ready. New routes beyond that area still need a connection.',
              ),
              SwitchListTile(
                title: const Text('Download maps when choosing a route'),
                subtitle: const Text(
                  'Uses your current connection. You can cancel a download.',
                ),
                value: _automaticOfflineMaps,
                onChanged: (value) async {
                  final preferences = await SharedPreferences.getInstance();
                  await preferences.setBool(
                    'automatic_offline_route_maps',
                    value,
                  );
                  if (!mounted) return;
                  setState(() => _automaticOfflineMaps = value);
                  if (!value) _downloadCancellation?.cancel();
                  if (context.mounted) refresh(() {});
                },
              ),
              if (_offlineMapError != null)
                Text('Map not ready: $_offlineMapError'),
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: Icon(
                  _offlineMapReady ? Icons.offline_pin : Icons.download,
                ),
                label: Text(
                  _offlineMapReady
                      ? 'Ready for offline riding'
                      : 'Download full route map',
                ),
                onPressed: _downloadProgress != null || _offlineMapReady
                    ? null
                    : () {
                        Navigator.pop(context);
                        unawaited(_downloadOfflineMap());
                      },
              ),
            ],
          ),
        ),
      ),
    ),
  );

  /// The next hairpin within a glance, while the rider is on the route.
  ///
  /// The distance is in 50 m steps so the native map, which is not rebuilt for a
  /// fix, is rebuilt only when the words change.
  void _updateHairpinGlance() {
    final route = _route;
    ({bool right, int distanceMeters})? glance;
    if (route != null &&
        widget.isNavigating &&
        _rejoinRoute == null &&
        _progressGeometry.totalMeters > 0 &&
        _progressGeometry.distanceOffRouteMeters <= 60) {
      final progress = _progressGeometry.progressMeters;
      final bend = _curvatureFor(
        route,
      ).upcomingHairpin(progress, lookaheadMeters: 450);
      if (bend != null) {
        glance = (
          right: _bendsRight(bend),
          distanceMeters: ((bend.distanceMeters - progress) / 50).round() * 50,
        );
      }
    }
    if (glance == _hairpinGlance) return;
    setState(() => _hairpinGlance = glance);
  }

  RouteCurvatureReport _curvatureFor(ImportedRoute route) {
    final known = _curvatureReport;
    if (known != null && identical(route, _curvatureRoute)) return known;
    // Progress is measured along the longest path, so that is the one the bends
    // are measured along.
    var points = const <geo.GeoPoint>[];
    var longest = -1.0;
    for (final path in route.paths) {
      final candidate = [
        for (final point in path.points)
          geo.GeoPoint(latitude: point.latitude, longitude: point.longitude),
      ];
      var length = 0.0;
      for (var index = 1; index < path.points.length; index += 1) {
        length += _mapDistanceMeters(
          path.points[index - 1],
          path.points[index],
        );
      }
      if (length > longest) {
        longest = length;
        points = candidate;
      }
    }
    _curvatureRoute = route;
    _curvaturePoints = points;
    return _curvatureReport = RouteCurvatureAnalyzer.analyze(points);
  }

  /// Which way a hairpin goes, from where the road is 40 m either side of it.
  ///
  /// The turn between two headings cannot say: 190 degrees to the right and 170
  /// to the left are the same two headings.
  bool _bendsRight(RouteBend bend) {
    geo.GeoPoint along(double meters) {
      var left = math.max(0.0, meters);
      for (var index = 1; index < _curvaturePoints.length; index += 1) {
        final from = _curvaturePoints[index - 1];
        final to = _curvaturePoints[index];
        final length = GeoCalculations.distanceMeters(from, to);
        if (length > 0 && left <= length) {
          final part = left / length;
          return geo.GeoPoint(
            latitude: from.latitude + (to.latitude - from.latitude) * part,
            longitude: from.longitude + (to.longitude - from.longitude) * part,
          );
        }
        left -= length;
      }
      return _curvaturePoints.last;
    }

    final before = along(bend.distanceMeters - 40);
    final apex = along(bend.distanceMeters);
    final after = along(bend.distanceMeters + 40);
    // East is positive x and north positive y, so clockwise is negative. The
    // scale of a degree of longitude does not change the sign.
    final turn =
        (apex.longitude - before.longitude) * (after.latitude - apex.latitude) -
        (apex.latitude - before.latitude) * (after.longitude - apex.longitude);
    return turn == 0 ? bend.signedTurnDegrees > 0 : turn < 0;
  }

  Widget? get _hairpinNotice {
    final glance = _hairpinGlance;
    if (glance == null || !widget.isNavigating) return null;
    final right = glance.right;
    final side = right ? 'right' : 'left';
    final distance = glance.distanceMeters;
    return HudNotice(
      key: const Key('hairpin-glance'),
      icon: right ? Icons.u_turn_right_rounded : Icons.u_turn_left_rounded,
      accent: TecColors.caution,
      title: distance < 50
          ? 'Hairpin $side'
          : 'Hairpin $side in '
                '${MeasurementFormatter(widget.distanceUnit).distance(distance.toDouble())}',
      titleMaxLines: 1,
    );
  }

  /// Said at a standstill, and only when the light will matter: arriving after
  /// sunset, or within half an hour of it.
  Widget? get _sunsetNotice {
    final arrival = _lastArrivalTime;
    final destination = _route?.paths
        .where((path) => path.points.isNotEmpty)
        .lastOrNull
        ?.points
        .last;
    if (arrival == null || destination == null || !widget.isNavigating) {
      return null;
    }
    // The calendar day where the sun is, which is not always the UTC one.
    final solarDay = arrival.toUtc().add(
      Duration(minutes: (destination.longitude * 4).round()),
    );
    final solar = SolarCalculator.forPoint(
      geo.GeoPoint(
        latitude: destination.latitude,
        longitude: destination.longitude,
      ),
      DateTime.utc(solarDay.year, solarDay.month, solarDay.day),
    );
    final sunset = solar.sunsetUtc;
    if (sunset == null ||
        (!solar.isDarkAt(arrival) &&
            arrival.isBefore(sunset.subtract(const Duration(minutes: 30))))) {
      return null;
    }
    return HudNotice(
      key: const Key('sunset-eta-note'),
      icon: Icons.wb_twilight_rounded,
      accent: TecColors.caution,
      title:
          'Arriving: '
          '${formatSunsetEtaNote(arrivalLocal: arrival.toLocal(), solar: solar, use24Hour: MediaQuery.alwaysUse24HourFormatOf(context))}',
      titleMaxLines: 1,
    );
  }

  /// Whether the route's map is on the phone, as one row.
  ///
  /// The state, the bar and the way to cancel are the same fact, and used to be
  /// a card and a pill one above the other.
  Widget? get _offlineMapNotice {
    final progress = _downloadProgress;
    if (progress != null) {
      return HudNotice(
        key: const Key('offline-route-status'),
        icon: Icons.download_for_offline_outlined,
        accent: TecColors.text,
        title: 'Downloading route map…',
        titleMaxLines: 1,
        progress: progress.fraction,
        detail:
            '${(progress.fraction.clamp(0.0, 1.0) * 100).round()}% · '
            '${(progress.downloadedBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
        onTap: _showOfflineMapDetails,
        actions: [
          HudNoticeAction(
            label: 'Cancel',
            onPressed: _downloadCancellation?.cancel,
          ),
        ],
      );
    }
    if (!widget.prepareOfflineMaps ||
        _route == null ||
        !_basemap.canDownloadOffline ||
        !_basemap.usesMapLibre ||
        widget.isNavigating ||
        _isMoving) {
      return null;
    }
    return HudNotice(
      key: const Key('offline-route-status'),
      icon: _offlineMapReady
          ? Icons.offline_pin
          : Icons.download_for_offline_outlined,
      accent: _offlineMapReady ? TecColors.ok : TecColors.caution,
      title: _offlineMapReady ? 'Offline map ready' : 'Offline map not ready',
      onTap: _showOfflineMapDetails,
    );
  }

  Future<void> _downloadOfflineMap() => _offlineDownloadTask ??=
      _runOfflineDownload().whenComplete(() => _offlineDownloadTask = null);

  Future<void> _runOfflineDownload() async {
    final route = _route;
    if (route == null || !_basemap.canDownloadOffline) return;
    final cancellation = TileDownloadCancellationToken();
    setState(() {
      _downloadCancellation = cancellation;
      _offlineMapReady = false;
      _offlineMapError = null;
      _downloadProgress = const TileDownloadProgress(
        completedTiles: 0,
        totalTiles: 1,
        downloadedBytes: 0,
      );
    });
    try {
      final summary = _basemap.usesMapLibre
          ? await _mapLibreOfflineManager.downloadRouteRegion(
              route,
              cancellationToken: cancellation,
              onProgress: (progress) {
                if (mounted) setState(() => _downloadProgress = progress);
              },
            )
          : await widget.offlineTileCache.downloadRouteCorridor(
              route,
              cancellationToken: cancellation,
              onProgress: (progress) {
                if (mounted) setState(() => _downloadProgress = progress);
              },
            );
      // A finished download says so in the notice's own row ("Offline map
      // ready"), so only a cancelled one needs a message.
      if (summary.cancelled && !widget.isNavigating && !_isMoving) {
        _showMessage('Offline map download cancelled.');
      }
      if (mounted && identical(route, _route)) {
        setState(() => _offlineMapReady = !summary.cancelled);
      }
    } catch (error) {
      if (mounted && identical(route, _route)) {
        setState(() => _offlineMapError = '$error');
      }
      _showMessage('Offline map download stopped: $error');
    } finally {
      if (mounted) {
        setState(() {
          _downloadCancellation = null;
          _downloadProgress = null;
        });
      }
    }
  }

  Future<void> _openNavigationExport() async {
    final route = _route;
    if (route == null) return;
    final target = await NavigationExportSheet.show(context);
    if (target == null || !mounted) return;
    await _exportRoute(target, route);
  }

  Future<void> _exportRoute(
    NavigationTarget target,
    ImportedRoute route,
  ) async {
    setState(() => _exporting = true);
    try {
      final renderObject = context.findRenderObject();
      final origin = renderObject is RenderBox && renderObject.hasSize
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;
      final result =
          await (widget.navigationExportCoordinator ??
                  const NavigationExportCoordinator())
              .export(target, route, sharePositionOrigin: origin);
      _showMessage(result.message);
    } catch (error) {
      _showMessage('Could not export route: $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _navigateToRouteStart() async {
    final position = _effectivePosition;
    final start = _plannedRouteStart;
    if (position == null || start == null || _routingToStart) return;
    setState(() => _routingToStart = true);
    try {
      final result = await _roadRoutingService.routeThrough([position, start]);
      if (result.points.length < 2) {
        throw const FormatException(
          'The routing service returned no usable route.',
        );
      }
      final connector = ImportedRoute(
        id: 'route-start-${DateTime.now().microsecondsSinceEpoch}',
        name: 'Ride to route start',
        importedAt: DateTime.now().toUtc(),
        sourceFileName: 'route-start',
        paths: [
          RoutePath(
            kind: RoutePathKind.route,
            name: 'Route to planned start',
            points: result.points,
          ),
        ],
        waypoints: const [],
        maneuvers: result.maneuvers,
        plannedDuration: result.duration,
      );
      if (!mounted) return;
      setState(() {
        _setRouteStartConnector(connector);
        _rejoinProgressTracker.reset();
        _rejoinProgressGeometry = _rejoinProgressTracker.update(
          connector,
          _effectivePosition,
        );
      });
      _updateNavigationGuidance(_effectivePosition);
      _scheduleMapLibreSync(progress: true, overlays: true);
      _showMessage('Directions to the planned route start are ready.');
    } on Object catch (error) {
      _showMessage('Could not plan a route to the start: $error');
    } finally {
      if (mounted) setState(() => _routingToStart = false);
    }
  }

  void _finishRouteStartConnectorIfReached(GeoPoint? position) {
    final start = _plannedRouteStart;
    if (_routeStartConnector == null ||
        _isCockpitRejoin ||
        position == null ||
        start == null ||
        _mapDistanceMeters(position, start) > 100) {
      return;
    }
    setState(() {
      _setRouteStartConnector(null);
      _rejoinProgressTracker.reset();
      _rejoinProgressGeometry = const RouteProgressGeometry.empty();
    });
    _scheduleMapLibreSync(progress: true, overlays: true);
    _showMessage('Planned route reached. Following the main route.');
  }

  /// Room around a framed route, so that neither end of it - and before a ride
  /// starts everybody is standing at one of them - is under the clock or under
  /// what stands at the bottom of the map.
  EdgeInsets get _routeFitPadding {
    const margin = 42.0;
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      return const EdgeInsets.all(margin);
    }
    return EdgeInsets.fromLTRB(
      margin,
      margin + MediaQuery.paddingOf(context).top,
      margin,
      margin + _overlayBottomInsetPixels + _bottomChromeHeightPixels,
    );
  }

  /// Frames the whole route, or the rider when there is no route.
  ///
  /// This is also the initial framing once the map is ready. Without the
  /// fallback a route-less ride opened on a UK-wide overview and stayed there
  /// until the bike moved fast enough to arm the follow camera (#124).
  void _fitRoute() {
    final padding = _routeFitPadding;
    final planned = _route?.allPoints.toList(growable: false) ?? const [];
    final routePoints = planned.isNotEmpty ? planned : [?_effectivePosition];
    _framePoints(routePoints, padding);
  }

  void _framePoints(List<GeoPoint> routePoints, EdgeInsets padding) {
    if (_usesMapLibreRenderer) {
      if (_mapRenderingPaused) return;
      final controller = _mapLibreController;
      if (controller == null || routePoints.isEmpty) return;
      _initialCameraPositioned = true;
      if (routePoints.length == 1) {
        final only = routePoints.single;
        if (!MapCameraCommand.isUsable(
          latitude: only.latitude,
          longitude: only.longitude,
          zoom: 14,
        )) {
          return;
        }
        unawaited(
          controller.animateCamera(
            ml.CameraUpdate.newLatLngZoom(
              ml.LatLng(only.latitude, only.longitude),
              14,
            ),
          ),
        );
        return;
      }
      final bounds = _mapLibreBounds(routePoints);
      if (!_boundsAreUsable(bounds)) return;
      unawaited(
        controller.animateCamera(
          ml.CameraUpdate.newLatLngBounds(
            bounds,
            left: padding.left,
            top: padding.top,
            right: padding.right,
            bottom: padding.bottom,
          ),
        ),
      );
      return;
    }
    final points = routePoints.map(_latLng).toList(growable: false);
    if (points.isEmpty) return;
    _initialCameraPositioned = true;
    if (points.length == 1) {
      _mapController.move(points.single, 14);
    } else {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: padding,
        ),
      );
    }
  }

  Color _discoveryColour(MotorcycleDiscoveryCategory category) =>
      switch (category) {
        MotorcycleDiscoveryCategory.twistyHighlight => const Color(0xFFF97316),
        MotorcycleDiscoveryCategory.mountainPass => const Color(0xFF0F9D8A),
        MotorcycleDiscoveryCategory.goodBikingRoad => const Color(0xFF2583E9),
      };

  Future<void> _showDiscoveryLayersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Map layers',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Remembered on this phone. Zoom in if a layer is not showing.',
                  style: TextStyle(color: TecColors.textMuted),
                ),
                // A toggle that cannot work says so, rather than doing
                // nothing and leaving the rider to conclude the menu is
                // broken (#596).
                if (_discoveryLayerFailures.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  LayerLoadFailureNotice(failures: _discoveryLayerFailures),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('biker-cafes-layer-toggle'),
                  value: _bikerCafesVisible,
                  secondary: const Icon(
                    Icons.local_cafe,
                    color: Color(0xFFFFC857),
                  ),
                  title: const Text('Cafés and meeting points'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (enabled) {
                    final visible = enabled;
                    setState(() => _bikerCafesVisible = visible);
                    setSheetState(() {});
                    unawaited(
                      _discoveryLayerPreferences?.setBikerCafesVisible(visible),
                    );
                    _scheduleMapLibreSync(overlays: true);
                  },
                ),
                ArchiveLayerToggle(preferences: _discoveryLayerPreferences),
                SwitchListTile(
                  key: const Key('fuel-stations-layer-toggle'),
                  value: _fuelStationsVisible,
                  secondary: const Icon(
                    Icons.local_gas_station,
                    color: fuelStationLayerColour,
                  ),
                  title: const Text('Fuel stations and chargers'),
                  subtitle: const Text('For the fuel set in Settings'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (enabled) {
                    final visible = enabled;
                    setState(() => _fuelStationsVisible = visible);
                    setSheetState(() {});
                    unawaited(
                      _discoveryLayerPreferences?.setFuelStationsVisible(
                        visible,
                      ),
                    );
                    _scheduleMapLibreSync(overlays: true);
                    _scheduleFuelPriceRefresh(immediate: true);
                  },
                ),
                RainRadarLayerToggle(status: _rainRadarStatus),
                for (final category in MotorcycleDiscoveryCategory.values)
                  SwitchListTile(
                    key: Key('discovery-layer-${category.apiValue}'),
                    value: _enabledDiscoveryCategories.contains(category),
                    secondary: Icon(
                      category == MotorcycleDiscoveryCategory.mountainPass
                          ? Icons.terrain
                          : Icons.route,
                      color: _discoveryColour(category),
                    ),
                    title: Text(category.label),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (enabled) {
                      final visible = enabled;
                      setState(() {
                        if (visible) {
                          _enabledDiscoveryCategories.add(category);
                        } else {
                          _enabledDiscoveryCategories.remove(category);
                        }
                      });
                      setSheetState(() {});
                      unawaited(
                        _discoveryLayerPreferences?.setCategory(
                          category,
                          visible,
                        ),
                      );
                      _scheduleMapLibreSync(overlays: true);
                    },
                  ),
                SwitchListTile(
                  key: const Key('personal-rides-heatmap-toggle'),
                  value: _personalRideHeatmap?.visible ?? false,
                  secondary: const Icon(Icons.timeline_rounded),
                  title: const Text('Personal rides heatmap'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (_) async {
                    await _togglePersonalRideHeatmap();
                    if (sheetContext.mounted) setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  key: const Key('global-rides-heatmap-toggle'),
                  value: widget.globalRideHeatmap?.visible ?? false,
                  secondary: const Icon(Icons.public_rounded),
                  title: const Text('Global rides heatmap'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (_) async {
                    await _toggleGlobalRideHeatmap();
                    if (sheetContext.mounted) setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  key: const Key('layers-speed-limit-toggle'),
                  value: _speedLimitDisplay.enabled,
                  secondary: const Icon(Icons.speed_rounded),
                  title: const Text('Show mapped speed limit'),
                  contentPadding: EdgeInsets.zero,
                  onChanged: (_) async {
                    await _handleMenuAction(_MapAction.speedLimitDisplay);
                    if (sheetContext.mounted) setSheetState(() {});
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(_showDiscoverySuggestionForm());
                  },
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Suggest an addition'),
                ),
                if (_suggestionConfiguration.apiOrigin != null)
                  FutureBuilder<DiscoverySuggestionQueue>(
                    future: _suggestionQueue,
                    builder: (context, snapshot) {
                      final count = snapshot.data?.drafts.length ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: TecSize.gap),
                        child: FilledButton.tonalIcon(
                          key: const Key('layers-send-suggestions'),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            unawaited(_confirmSendDiscoverySuggestions());
                          },
                          icon: const Icon(Icons.outbox_outlined),
                          label: Text(
                            'Send $count queued suggestion${count == 1 ? '' : 's'}',
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: TecSize.gap),
                FilledButton.tonalIcon(
                  key: const Key('layers-clear-offline-tiles'),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(_handleMenuAction(_MapAction.clearOfflineTiles));
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Clear downloaded map data'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Map data © OpenStreetMap contributors, ODbL. Check access, closures, weather and road conditions.',
                  style: TextStyle(fontSize: 12, color: TecColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDiscoveryFeature(MotorcycleDiscoveryFeature feature) async {
    final stop =
        feature.category == MotorcycleDiscoveryCategory.mountainPass &&
            _passports != null
        ? passStop(feature)
        : null;
    await DiscoveryRoadSheet.show(
      context,
      feature: feature,
      visitLabel: stop == null
          ? null
          : 'Visits and photos${_stampDescription(stop.id)}',
      onVisits: stop == null
          ? null
          : () {
              Navigator.of(context).pop();
              unawaited(_visits(stop));
            },
      onAddToRoute: _routing
          ? null
          : () {
              Navigator.of(context).pop();
              unawaited(_addDiscoveryFeatureToRoute(feature));
            },
      onSuggestCorrection: () {
        Navigator.of(context).pop();
        unawaited(
          _showDiscoverySuggestionForm(feature: feature, action: 'correct'),
        );
      },
      onOpenLink: (url) => unawaited(
        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      ),
    );
  }

  Future<void> _showBikerPlace(BikerPlace place) async {
    if (_activePassport != null) {
      await _visits(place);
      return;
    }
    final savedPoi = _findSavedPersonalPoi(
      sourceNamespace: 'biker_cafe',
      sourceId: place.id,
      latitude: place.point.latitude,
      longitude: place.point.longitude,
    );
    await MapPlaceSheet.show(
      context,
      routeVia: _route != null,
      data: MapPlaceSheetData(
        title: place.name,
        subtitle: place.address.isEmpty ? null : place.address,
        kind: place.isCafe ? MapPlaceKind.cafe : MapPlaceKind.discovery,
        statusLine: place.archived
            ? 'Archive · may have closed${_stampDescription(place.id)}'
            : _visited(place.id)
            ? 'Visited ${displayDay(context, _lastVisit(place.id)!)}'
            : null,
        latitude: place.point.latitude,
        longitude: place.point.longitude,
        attribution: place.source,
        externalUrl: place.sourceUrl,
        isSaved: savedPoi != null,
        sourceId: place.id,
        sourceNamespace: 'biker_cafe',
      ),
      onVisits: _passports == null ? null : () => _visits(place),
      onNavigate: _routing || place.archived
          ? null
          : () => unawaited(_addBikerPlaceToRoute(place)),
      onToggleSave: (save) => _toggleSaveFromPlaceSheet(
        save: save,
        existing: savedPoi,
        name: place.name,
        latitude: place.point.latitude,
        longitude: place.point.longitude,
        category: place.isCafe
            ? PersonalPoiCategory.cafe
            : PersonalPoiCategory.meetup,
        notes: place.address.isEmpty ? null : place.address,
        sourceNamespace: 'biker_cafe',
        sourceId: place.id,
      ),
      onSubmitPublicSuggestion: _submitMapPlaceSuggestion,
      onOpenLink: place.sourceUrl == null
          ? null
          : (url) => unawaited(
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
    );
  }

  Future<void> _addBikerPlaceToRoute(BikerPlace place) => _addPlaceToPlan(
    RidePlanPlace(
      point: place.point,
      label: place.name,
      description: place.address.isEmpty ? null : place.address,
      symbol: 'Restaurant',
    ),
  );

  Future<void> _addDiscoveryFeatureToRoute(
    MotorcycleDiscoveryFeature feature,
  ) => _addPlaceToPlan(
    RidePlanPlace(
      point: feature.anchor,
      label: feature.name,
      description: '${feature.category.label}; ${feature.warning}',
      symbol: 'Scenic Area',
    ),
  );

  Future<void> _showDiscoverySuggestionForm({
    MotorcycleDiscoveryFeature? feature,
    String action = 'add',
  }) async {
    final point =
        feature?.anchor ??
        _effectivePosition ??
        _route?.paths.lastOrNull?.points.lastOrNull;
    if (point == null) {
      _showMessage(
        'Enable location or load a route before placing a suggestion.',
      );
      return;
    }
    DiscoveryCategory category =
        feature?.category ?? DiscoveryPoiCategory.bikerStop;
    var selectedAction = action;
    final name = TextEditingController(text: feature?.name ?? '');
    final reason = TextEditingController();
    final evidence = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            feature == null ? 'Suggest an addition' : 'Suggest a map update',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (feature != null)
                  DropdownButtonFormField<String>(
                    initialValue: selectedAction,
                    decoration: const InputDecoration(labelText: 'Change'),
                    items: const [
                      DropdownMenuItem(
                        value: DiscoverySuggestionAction.correct,
                        child: Text('Correct entry'),
                      ),
                      DropdownMenuItem(
                        value: DiscoverySuggestionAction.stillOpen,
                        child: Text('Confirm still open'),
                      ),
                      DropdownMenuItem(
                        value: DiscoverySuggestionAction.close,
                        child: Text('Report closed, restricted or unsafe'),
                      ),
                    ],
                    onChanged: (value) => setDialogState(
                      () => selectedAction = value ?? selectedAction,
                    ),
                  ),
                DropdownButtonFormField<DiscoveryCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final item in DiscoveryCategory.values)
                      DropdownMenuItem(value: item, child: Text(item.label)),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => category = value ?? category),
                ),
                TextField(
                  controller: name,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: reason,
                  maxLength: 500,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Reason or current condition',
                  ),
                ),
                TextField(
                  controller: evidence,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Evidence link (optional)',
                  ),
                ),
                Text(
                  'Location: ${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}\n'
                  'Saved privately on this device until you explicitly send it. Not a safety endorsement.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty || reason.text.trim().length < 5) {
                  _showMessage('Enter a name and a short reason.');
                  return;
                }
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Save offline draft'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final queue = await _suggestionQueue;
    await queue.enqueue(
      category: category,
      action: selectedAction,
      targetFeatureId: feature?.id,
      name: name.text,
      reason: reason.text,
      evidenceUrl: evidence.text,
      point: point,
      geometryPoints: feature?.points,
    );
    _showMessage(
      'Suggestion saved offline. It will only be sent when you choose Send queued suggestions.',
    );
  }

  Future<void> _confirmSendDiscoverySuggestions() async {
    final apiOrigin = _suggestionConfiguration.apiOrigin;
    if (apiOrigin == null) return;
    final queue = await _suggestionQueue;
    if (queue.drafts.isEmpty || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send suggestions for review?'),
        content: Text(
          '${queue.drafts.length} private draft${queue.drafts.length == 1 ? '' : 's'} will be sent to the administrator queue. Nothing becomes public automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep offline'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Send now'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final sent = await queue.sendAfterConfirmation(
        client: _routingClient,
        apiOrigin: apiOrigin,
      );
      _showMessage(
        sent == 0
            ? 'Suggestions could not be sent and remain saved offline.'
            : '$sent suggestion${sent == 1 ? '' : 's'} sent for administrator review.',
      );
    } on Object {
      _showMessage('Suggestions could not be sent and remain saved offline.');
    }
  }

  /// Unified, minimal menu for both Free Roam and standalone / pre-start maps.
  ///
  /// Actions are grouped into compact cards with zero duplication: map overlay
  /// toggles and offline-tile clearing live in the dedicated Map layers sheet
  /// (always one tap away in Free Roam) and Settings, keeping this sheet
  /// scannable at a glance without scrolling.
  Future<void> _openMapMenu() async {
    final host = widget.hostChrome;
    final route = _route;
    final hasTurns = route?.maneuvers.isNotEmpty ?? false;
    final hostActions = host?.menuActions ?? const <HostMapMenuAction>[];
    MapMenuEntry hostEntry(HostMapMenuAction action) => MapMenuEntry(
      key: Key(action.id),
      icon: action.icon,
      label: action.label,
      onSelected: action.onSelected,
    );
    final routeHostEntries = [
      for (final action in hostActions)
        if (action.group == HostMapMenuGroup.route) hostEntry(action),
    ];
    final planHostEntries = [
      for (final action in hostActions)
        if (action.group == HostMapMenuGroup.plan) hostEntry(action),
    ];
    final appHostEntries = [
      for (final action in hostActions)
        if (action.group == HostMapMenuGroup.app) hostEntry(action),
      if (host?.onMore case final more?)
        MapMenuEntry(
          key: const Key('home-more-actions'),
          icon: Icons.more_horiz_rounded,
          label: 'More actions',
          onSelected: more,
        ),
    ];

    final quickTopEntries = [...routeHostEntries, ...appHostEntries];

    final sections = <MapMenuSections>[
      [
        if (quickTopEntries.isNotEmpty) (null, quickTopEntries),
        if (route != null)
          (
            // Named, because nothing else on a Free Roam map says which it is.
            route.name,
            [
              _menuEntry(
                _MapAction.fitRoute,
                Icons.fit_screen_rounded,
                'Show the whole route',
                key: 'fit-route-menu-item',
              ),
              if (hasTurns)
                _menuEntry(
                  _MapAction.maneuverList,
                  Icons.format_list_bulleted_rounded,
                  'All turns for this route',
                ),
              if (hasTurns && widget.markerFeaturesEnabled)
                _menuEntry(
                  _MapAction.markerPlan,
                  Icons.pin_drop_outlined,
                  _markerPlanVisible ? 'Hide marker plan' : 'Show marker plan',
                ),
              _menuEntry(
                _MapAction.exportRoute,
                Icons.ios_share_rounded,
                'Navigate or export route',
                key: 'export-route-menu-item',
                enabled: !_exporting,
              ),
              _menuEntry(
                _MapAction.downloadOffline,
                Icons.download_for_offline_outlined,
                _basemap.canDownloadOffline
                    ? (_offlineMapReady
                          ? 'Offline map ready'
                          : 'Offline route map')
                    : 'Offline map download unavailable',
                enabled:
                    _basemap.canDownloadOffline && _downloadProgress == null,
              ),
              if (widget.canEditRoute)
                _menuEntry(
                  _MapAction.removeRoute,
                  Icons.close_rounded,
                  'Remove route',
                  tint: TecColors.dangerText,
                ),
            ],
          ),
        (
          'Plan & map',
          [
            if (widget.canEditRoute) ...[
              if (host == null)
                _menuEntry(
                  _MapAction.planDestination,
                  Icons.add_road_rounded,
                  'Plan a destination',
                  enabled: !_routing,
                ),
              _menuEntry(
                _MapAction.circularRide,
                Icons.loop_rounded,
                'Create a circular ride',
              ),
              ...planHostEntries,
              _menuEntry(
                _MapAction.importGpx,
                Icons.upload_file_rounded,
                route == null ? 'Import GPX route' : 'Replace GPX route',
                enabled: !_importing,
              ),
              if (host?.onOpenRideLibrary != null)
                _menuEntry(
                  _MapAction.rideLibrary,
                  Icons.collections_bookmark_outlined,
                  'Ride library',
                  key: 'home-ride-library',
                ),
            ],
            if (host != null && !widget.isNavigating)
              _menuEntry(
                _MapAction.passports,
                Icons.beenhere_outlined,
                'Passports',
                key: 'menu-passports',
              ),
            _menuEntry(
              _MapAction.myPlaces,
              Icons.bookmarks_outlined,
              'My places',
              key: 'menu-my-places',
            ),
            _menuEntry(
              _MapAction.discoveryLayers,
              Icons.layers_outlined,
              'Map layers',
            ),
            if (host == null &&
                !kIsWeb &&
                defaultTargetPlatform == TargetPlatform.android)
              _menuEntry(
                _MapAction.groupPip,
                Icons.picture_in_picture_alt_outlined,
                'Show mini-map over another app',
              ),
            if (host == null && widget.canEditRoute)
              _menuEntry(
                _MapAction.loadDemo,
                Icons.science_outlined,
                'Load demo route',
              ),
          ],
        ),
      ],
    ].single;
    await showMapMenuSheet(context, sections: sections);
  }

  MapMenuEntry _menuEntry(
    _MapAction action,
    IconData icon,
    String label, {
    String? key,
    bool enabled = true,
    Color? tint,
  }) => MapMenuEntry(
    key: key == null ? null : Key(key),
    icon: icon,
    label: label,
    iconColor: tint,
    labelColor: tint,
    onSelected: enabled ? () => unawaited(_handleMenuAction(action)) : null,
  );

  Future<void> _handleMenuAction(_MapAction action) async {
    switch (action) {
      case _MapAction.rideLibrary:
        widget.hostChrome?.onOpenRideLibrary?.call();
      case _MapAction.planDestination:
        await _planDestination();
      case _MapAction.importGpx:
        await _importGpx();
      case _MapAction.loadDemo:
        await _loadDemoRoute();
      case _MapAction.circularRide:
        await _planCircularRide();
      case _MapAction.passports:
        await _openPassports();
      case _MapAction.myPlaces:
        await _openMyPlacesSheet();
      case _MapAction.saveCurrentSpot:
        await _saveCurrentSpot();
      case _MapAction.discoveryLayers:
        await _showDiscoveryLayersSheet();
      case _MapAction.speedLimitDisplay:
        if (_speedLimitDisplay.enabled) {
          await _speedLimitDisplay.setEnabled(false);
        } else {
          await _confirmEnableSpeedLimitDisplay();
        }
      case _MapAction.maneuverList:
        await _showManeuverList();
      case _MapAction.fitRoute:
        _showWholeRoute();
      case _MapAction.exportRoute:
        await _openNavigationExport();
      case _MapAction.markerPlan:
        setState(() => _markerPlanVisible = !_markerPlanVisible);
        _scheduleMapLibreSync(overlays: true);
      case _MapAction.groupPip:
        await _openGroupPip();
      case _MapAction.downloadOffline:
        await _showOfflineMapDetails();
      case _MapAction.removeRoute:
        // Free roam has no group to clear a route for (#847).
        if (widget.hostChrome != null && widget.canEditRoute) {
          await _stopFreeRoamNavigation();
          return;
        }
        if (!widget.canEditRoute || !await _confirmRemoveRoute()) return;
        await _clearActiveRouteAndState();
      case _MapAction.clearOfflineTiles:
        if (!await _confirmClearOfflineMaps()) return;
        await _mapLibreOfflineManager.clearAll();
        await widget.offlineTileCache.clearAll();
        if (mounted) setState(() => _offlineMapReady = false);
        _showMessage('Offline map data cleared.');
    }
  }

  /// Lists every manoeuvre for the loaded route.
  ///
  /// Distances come from the persisted route and the map's own progress tracker,
  /// so the list works with no network and no fresh routing call.
  Future<void> _showManeuverList() async {
    final route = _route;
    if (route == null) return;
    await ManeuverListScreen.show(
      context,
      route: route,
      distanceUnit: widget.distanceUnit,
      progressMeters: _effectivePosition == null
          ? null
          : _progressGeometry.progressMeters,
    );
  }

  Future<void> _openGroupPip() async {
    if (!await _groupPipBridge.isSupported()) {
      _showMessage(
        'Picture-in-Picture is not supported on this Android device.',
      );
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Show the group over another app?'),
        content: const Text(
          'Android will pin a small, non-interactive route and rider view. '
          'It uses no map tiles and can remain visible while you open your '
          'navigation app. Close it with Android’s Picture-in-Picture control.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-group-pip'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Show mini-map'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final entered = await _groupPipBridge.enter(_groupPipSnapshot());
    if (!entered) {
      _showMessage('The Android mini-map could not be opened.');
    }
  }

  Future<void> _publishGroupPipSnapshot() =>
      _groupPipBridge.publish(_groupPipSnapshot());

  GroupPipSnapshot _groupPipSnapshot() {
    final overlays = widget.overlayMarkers?.value ?? const <MapOverlayMarker>[];
    final currentPosition = _effectivePosition;
    final leaderStatus = widget.leaderStatus?.value;
    final markerStatus = widget.junctionMarkerOverlay?.value;
    final offCourseCount = leaderStatus?.offCourseAlerts.length ?? 0;
    String? status;
    if (markerStatus?.isLocalMarker == true) {
      status = markerStatus!.instruction;
    } else if (offCourseCount > 0) {
      status =
          '$offCourseCount rider${offCourseCount == 1 ? '' : 's'} '
          'need attention';
    } else if (leaderStatus?.distanceToTecMeters case final distance?) {
      status =
          'TEC '
          '${MeasurementFormatter(widget.distanceUnit).distance(distance)} '
          'behind';
    } else if (widget.groupRiderCount case final count?) {
      status = '$count rider${count == 1 ? '' : 's'}';
    }
    return GroupPipSnapshot(
      routePaths:
          _route?.paths.map((path) => path.points).toList(growable: false) ??
          const [],
      markers: [
        if (currentPosition != null)
          GroupPipMarker(
            point: currentPosition,
            label: 'You',
            colourArgb: widget.localBadgeColor.toARGB32(),
            kind: GroupPipMarkerKind.rider,
            isLocal: true,
          ),
        for (final marker in overlays)
          GroupPipMarker(
            point: marker.point,
            label: marker.label,
            colourArgb: marker.color.toARGB32(),
            kind: marker.motorcycleStyle == null
                ? GroupPipMarkerKind.hazard
                : GroupPipMarkerKind.rider,
          ),
      ],
      status: status,
      alert:
          offCourseCount > 0 ||
          overlays.any((marker) => marker.motorcycleStyle == null),
    );
  }

  /// Alerts the group with one tap (#849): no sheet, no choice, no confirmation.
  ///
  /// This used to open a sheet asking whether it was a speed camera or the police.
  /// It is neither, or either, or something else - the rider has seen something
  /// the group should look out for, and a rider in gloves on a moving bike does
  /// not have a second tap to spend on saying what. A stray tap costs a glance on
  /// everyone else's screen; the alternative cost the warning.
  Future<void> _raiseAlert() async {
    final report = widget.onReportHazard;
    if (report == null || _alertSending) return;
    setState(() => _alertSending = true);
    try {
      await report(HazardType.alert);
      if (!mounted) return;
      _alertSentTimer?.cancel();
      setState(() {
        _alertSending = false;
        _alertSent = true;
      });
      _alertSentTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _alertSent = false);
      });
      _showMessage('Alert sent to the group.');
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _alertSending = false);
      _showMessage('Alert not sent. ${error.message}');
    } on Object {
      if (!mounted) return;
      setState(() => _alertSending = false);
      _showMessage('Alert not sent. Try again in a moment.');
    }
  }

  /// Opens the leader's broadcasts and sends the one they tap (#854).
  ///
  /// One tap on an option sends it and closes the list: no confirmation, because
  /// the leader is riding and none of these is an emergency.
  Future<void> _openLeaderBroadcasts() async {
    final send = widget.onLeaderBroadcast;
    if (send == null || _broadcastSheetOpen) return;
    setState(() => _broadcastSheetOpen = true);
    final QuickMessage? message;
    try {
      message = await showLeaderBroadcastSheet(context);
    } finally {
      if (mounted) setState(() => _broadcastSheetOpen = false);
    }
    if (message == null || !mounted) return;
    try {
      await send(message);
      if (!mounted) return;
      _showMessage('${message.label} sent to the group.');
    } on FormatException catch (error) {
      if (!mounted) return;
      _showMessage('Not sent. ${error.message}');
    } on Object {
      if (!mounted) return;
      _showMessage('Not sent. Try again in a moment.');
    }
  }

  Future<void> _confirmEnableSpeedLimitDisplay() async {
    if (_speedLimitDisplay.enabled) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Show mapped speed limits?'),
        content: const Text(
          'When this is on, the app sends your current and recent foreground '
          'GPS positions, plus sampled points up to 1 km ahead on your route '
          'or heading, to a Valhalla road-matching service. It uses mapped '
          'OpenStreetMap limits in the road country’s units. They may be '
          'missing or out of date. Roadside signs always apply.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            key: const Key('confirm-speed-limit-opt-in'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Turn on'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _speedLimitDisplay.setEnabled(true);
    _observeSpeedLimit(_navigationFix);
  }

  /// Clears the active route and every piece of state that follows from it.
  ///
  /// Shared by the overflow menu's "Remove route" and by the ETA card's
  /// "Stop navigating" (#615), so the two exits cannot drift apart.
  Future<void> _clearActiveRouteAndState() async {
    await widget.routeStore.clearActiveRoute();
    if (!mounted) return;
    _routeProgressTracker.reset();
    _forgetSkip();
    setState(() {
      _route = null;
      _mainRouteGuidanceFloorMeters = null;
      _setRouteStartConnector(null);
      _rejoinProgressTracker.reset();
      _rejoinProgressGeometry = _rejoinProgressTracker.update(
        _externalRejoinRoute,
        _effectivePosition,
      );
      _progressGeometry = const RouteProgressGeometry.empty();
      _navigationMode = false;
      _navigationCanvasActive = false;
      _markerPlanVisible = false;
      _initialCameraPositioned = false;
      _releaseNavigationViewport();
    });
    _navigationGuidance.value = const NavigationGuidanceAssessment.noRoute();
    widget.onNavigationGuidanceChanged?.call(null);
    _refreshCockpit();
    await _syncMapLibreSources();
    widget.onRouteChanged?.call(null);
    widget.onRouteCommitted?.call(null);
  }

  /// The way out of navigating in free roam (#615).
  ///
  /// Ride 723888's rider followed a route for 48 minutes and could not find how
  /// to stop: the only exit was the overflow menu's "Remove route", an
  /// unlabelled ellipsis and a scroll away. This sits on the ETA card — the
  /// surface that says "you are navigating" — and asks in free roam's own
  /// words. `_confirmRemoveRoute` is deliberately not reused: it speaks of the
  /// group route being removed for every rider, and free roam has no group.
  Future<void> _stopFreeRoamNavigation() async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Stop navigating?'),
            content: const Text('The route is removed from the map.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Keep going'),
              ),
              FilledButton(
                key: const Key('confirm-stop-navigating'),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Stop navigating'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    await _clearActiveRouteAndState();
  }

  Future<bool> _confirmClearOfflineMaps() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Clear downloaded map data?'),
          content: const Text(
            'Every map downloaded to this phone is deleted. Without signal the '
            'map will be blank until it is downloaded again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm-clear-offline-tiles'),
              style: FilledButton.styleFrom(
                backgroundColor: TecColors.danger,
                foregroundColor: TecColors.onDanger,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Clear map data'),
            ),
          ],
        ),
      ) ??
      false;

  Future<bool> _confirmRemoveRoute() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Clear the group route?'),
          content: const Text(
            'The route will be removed for every rider after this signed '
            'change is relayed. This cannot be undone offline.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm-clear-group-route'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Clear route'),
            ),
          ],
        ),
      ) ??
      false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(hudMessage(message, margin: _messageMargin));
  }

  /// Clear of the dock, of Free Roam's bar and of a standstill's Leave. A
  /// passing message across the bottom of the screen used to cover SOS for as
  /// long as it was up, and the first one a rider sees is that their SOS went.
  EdgeInsets get _messageMargin {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final bar =
        _overlayBottomInsetPixels - MediaQuery.paddingOf(context).bottom;
    if (landscape && _dockKey.currentContext != null) {
      return hudMessageMargin(
        landscape: true,
        leaveShown: widget.onLeaveRide != null,
      );
    }
    return hudMessageMargin(
      landscape: false,
      below: bar + (landscape ? 0 : _measuredBottomChromeHeight),
    );
  }

  // A fresh token (any non-null Object, compared by identity) means an
  // ancestor - the ride's main menu - wants this screen to open its route
  // picker. Consumed once per token, after the first post-mount frame so a
  // BuildContext with a Navigator is always available.
  //
  // This State is rebuilt from scratch every time the tab switch leaves and
  // returns to the map (there is no keep-alive), so _handledChangeRouteRequestToken
  // resets to null on every remount while the ancestor's token does not. Only
  // the ancestor survives that round trip, so onChangeRouteRequestHandled asks
  // it to null the token back out - otherwise every later visit to this tab
  // would see a "new" token and reopen the sheet unprompted.
  void _maybeHandleChangeRouteRequest() {
    final token = widget.changeRouteRequestToken;
    if (token == null || identical(token, _handledChangeRouteRequestToken)) {
      return;
    }
    _handledChangeRouteRequestToken = token;
    final sharedFile = widget.pendingSharedGpxFile;
    final inAppRoute = widget.pendingInAppRoute;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onChangeRouteRequestHandled?.call();
      if (!mounted) return;
      if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
        _showMessage(refusal);
        return;
      }
      if (sharedFile != null) {
        unawaited(_importSharedGpx(sharedFile));
      } else if (inAppRoute != null) {
        unawaited(() async {
          // Confirmed on the plan surface already: taken as it is, with no
          // second review (#624, #847).
          final route = inAppRoute.reviewed
              ? await _commitRoute(inAppRoute.route)
              : await _reviewAndActivateRoute(
                  inAppRoute.route,
                  warnings: inAppRoute.reviewNotes,
                  verification: inAppRoute.verification,
                );
          final target = inAppRoute.handoffTarget;
          if (route != null && target != null && mounted) {
            await _exportRoute(target, route);
          }
        }());
      } else {
        _showChangeRouteSheet();
      }
    });
  }

  /// Opens the same circular-route planner as the map overflow when Home's
  /// destination sheet requests it. The token prevents a rebuild or tab return
  /// from reopening the sheet.
  void _maybeHandleCircularRideRequest() {
    final token = widget.circularRideRequestToken;
    if (token == null || identical(token, _handledCircularRideRequestToken)) {
      return;
    }
    _handledCircularRideRequestToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onCircularRideRequestHandled?.call();
      if (!mounted) return;
      if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
        _showMessage(refusal);
        return;
      }
      unawaited(_planCircularRide());
    });
  }

  Object? _handledFuelStopRequestToken;

  /// True while the rider is choosing a fuel stop they asked for. The fuel
  /// layer is drawn then even while navigating (#951, #846).
  bool _fuelStopRequested = false;

  /// Finds a fuel stop or charger when the host asks (#951).
  void _maybeHandleFuelStopRequest() {
    final token = widget.fuelStopRequestToken;
    if (token == null || identical(token, _handledFuelStopRequestToken)) {
      return;
    }
    _handledFuelStopRequestToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onFuelStopRequestHandled?.call();
      if (mounted) unawaited(_findFuelStop());
    });
  }

  /// "Navigate to fuel" / "Navigate to charger" (#951).
  ///
  /// Stations for the rider's fuel, ahead on the route still to ride or around
  /// the rider without one, ranked by detour and price. The choice becomes a
  /// stop on the leg nearest it, confirmed on the plan surface like a café
  /// added from the map, or the destination when there is no route.
  Future<void> _findFuelStop() async {
    await _persistedRouteRead.future;
    if (!mounted || _routing || _fuelStopRequested) return;
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      _showMessage(refusal);
      return;
    }
    final route = _route;
    final query = fuelStopQueryFor(
      routePath: route == null
          ? null
          : RouteMarkerPlanAnalyzer.primaryRiddenPath(route),
      remainingPaths:
          widget.isNavigating && _progressGeometry.progressMeters > 0
          ? _progressGeometry.remainingPaths
          : null,
      rider: _effectivePosition,
    );
    if (query == null) {
      _showMessage(
        'Your location is not known yet, so there is nowhere to search from.',
      );
      return;
    }
    setState(() => _fuelStopRequested = true);
    _scheduleMapLibreSync(overlays: true);
    _scheduleFuelPriceRefresh(immediate: true);
    try {
      final finder = await FuelStopFinder.shared();
      if (!mounted) return;
      final chosen = await FuelStopSheet.show(
        context,
        search: finder.find(query),
        distanceUnit: widget.distanceUnit,
        actionLabel: route == null ? 'Go' : 'Add stop',
      );
      if (chosen == null || !mounted) return;
      await _addPlaceToPlan(fuelStopPlace(chosen));
    } finally {
      if (mounted) {
        setState(() => _fuelStopRequested = false);
        _scheduleMapLibreSync(overlays: true);
      }
    }
  }

  /// Reopens the route on the plan surface when the host asks (#847).
  void _maybeHandleEditRouteRequest() {
    final token = widget.editRouteRequestToken;
    if (token == null || identical(token, _handledEditRouteRequestToken)) {
      return;
    }
    _handledEditRouteRequestToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onEditRouteRequestHandled?.call();
      if (mounted) unawaited(_editRoute());
    });
  }

  /// Edit route: the confirmed route, back on the plan surface with its start,
  /// stops, drawn adjustments and options as they were confirmed (#847).
  ///
  /// Confirming a route used to be final: every way back replaced it from
  /// scratch. A start that was the rider's location is their location again,
  /// so an edit made under way re-plans from where they are, as Google Maps
  /// does. With no route there is nothing to edit, and this is a new plan.
  Future<void> _editRoute() async {
    await _persistedRouteRead.future;
    if (!mounted || _routing) return;
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      _showMessage(refusal);
      return;
    }
    // A leader edits the shared plan even after a personal skip.
    final route = widget.routeAuthority == RouteAuthority.leader
        ? _unskippedRoute ?? _route
        : _route;
    if (route == null) {
      await _planDestination();
      return;
    }
    // Under way, the plan is what is left of the ride: from here, through the
    // stops still ahead (#893). The revision it becomes leaves out the part
    // already ridden.
    final position = _effectivePosition;
    final underWay = widget.isNavigating && position != null;
    await _planOnSurface(
      underWay
          ? remainingRidePlan(
              route,
              progressMeters: _progressGeometry.progressMeters,
              position: position,
            )
          : RidePlan.fromRoute(route),
      editing: route,
      replanOnOpen: underWay,
      // Not under way, a route read from a recording or a file keeps its line
      // until the rider changes something (#892).
      keepRouteUntilEdited: !underWay,
    );
  }

  /// A café or highlight added from the map is a stop on the plan, on the leg
  /// nearest to it, rather than a new leg after the destination (#847). With
  /// no route it is where the plan goes.
  Future<void> _addPlaceToPlan(RidePlanPlace place) async {
    if (_routing) return;
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      _showMessage(refusal);
      return;
    }
    // A leader edits the shared plan even after a personal skip.
    final route = widget.routeAuthority == RouteAuthority.leader
        ? _unskippedRoute ?? _route
        : _route;
    if (route == null || route.waypoints.length < 2) {
      await _planOnSurface(
        RidePlan.toDestination(
          place,
          preferences: await _preferencesMemory.load(),
        ),
      );
      return;
    }
    final withStop = insertRouteWaypoint(
      route,
      place.toWaypoint(defaultSymbol: RidePlanRouter.stopSymbol),
    );
    await _planOnSurface(RidePlan.fromRoute(withStop), editing: route);
  }

  /// A file the platform already handed us (Open in..., a share sheet)
  /// skips the picker sheet entirely and goes straight through the same
  /// parse-and-activate pipeline a manual import uses.
  Future<void> _importSharedGpx(PickedGpxFile file) async {
    try {
      final route = widget.routeImporter.importFromFile(file);
      await _reviewAndActivateRoute(route);
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on Object catch (error) {
      _showMessage('Could not import GPX: $error');
    }
  }

  Future<void> _showChangeRouteSheet() async {
    if (widget.routeAuthority.routeChangeRefusal case final refusal?) {
      _showMessage(refusal);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Edit before replace: the confirmed route's stops, drawn
              // adjustments and options come back as they were (#847).
              if (_route != null) ...[
                ListTile(
                  key: const Key('edit-route-sheet-item'),
                  leading: const Icon(Icons.edit_road_outlined),
                  title: const Text('Edit this route'),
                  subtitle: const Text('Start, stops and route options'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(_editRoute());
                  },
                ),
                const Divider(height: 1),
              ],
              ListTile(
                key: const Key('continue-without-route-sheet-item'),
                leading: const Icon(Icons.map_outlined),
                title: Text(
                  _route == null
                      ? 'Continue without a route'
                      : 'Keep current route',
                ),
                subtitle: _route == null
                    ? const Text('Use the live group map without navigation')
                    : null,
                onTap: () {
                  _continueWithoutRoute();
                  Navigator.of(sheetContext).pop();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.add_road),
                title: const Text('Plan a destination'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _planDestination();
                },
              ),
              // Stored geometry sits beside "choose a file", not behind it: a
              // rider picking a route should not have to know which one the
              // app wants (#155).
              ListTile(
                key: const Key('use-stored-route-sheet-item'),
                leading: const Icon(Icons.history),
                title: const Text('Use a saved route'),
                subtitle: const Text('A recorded route or a previous ride'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _useStoredRoute();
                },
              ),
              ListTile(
                leading: const Icon(Icons.upload_file),
                title: Text(
                  _route == null ? 'Import GPX route' : 'Replace GPX route',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _importGpx();
                },
              ),
              ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text('Load a planned route'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _loadPlannedRoute();
                },
              ),
              ListTile(
                leading: const Icon(Icons.route_outlined),
                title: const Text('Load demo route'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _loadDemoRoute();
                },
              ),
              // Route-derived: nothing to remove without one.
              if (_route != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Remove route'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _handleMenuAction(_MapAction.removeRoute);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _continueWithoutRoute() {
    if (_waitingRoutePromptDismissed) return;
    setState(() => _waitingRoutePromptDismissed = true);
  }
}

/// What the rider can do about the route in one press, wherever the button is.
@immutable
class RideMapCockpitAvailability {
  const RideMapCockpitAvailability({
    this.canSkipNextStop = false,
    this.nextStopName,
    this.offRoute = false,
    this.canRejoinRoute = false,
  });

  static const none = RideMapCockpitAvailability();

  final bool canSkipNextStop;
  final String? nextStopName;
  final bool offRoute;

  /// Off the route with no way back being followed yet.
  final bool canRejoinRoute;

  @override
  bool operator ==(Object other) =>
      other is RideMapCockpitAvailability &&
      other.canSkipNextStop == canSkipNextStop &&
      other.nextStopName == nextStopName &&
      other.offRoute == offRoute &&
      other.canRejoinRoute == canRejoinRoute;

  @override
  int get hashCode =>
      Object.hash(canSkipNextStop, nextStopName, offRoute, canRejoinRoute);
}

/// Connects a projected screen to the map that owns the rider's directions.
///
/// The host keeps one for the ride, passes it to `RideMapFeature`, sends
/// [value] with its snapshot and calls the two actions when the car asks. Both
/// throw a [FormatException] whose message can be shown to the rider, which is
/// what `CarPlayBridge` answers the car with. With no map up, nothing is
/// offered.
class RideMapCockpitBridge extends ChangeNotifier
    implements ValueListenable<RideMapCockpitAvailability> {
  _RideMapScreenState? _map;
  RideMapCockpitAvailability _value = RideMapCockpitAvailability.none;
  bool _announcing = false;
  bool _disposed = false;

  @override
  RideMapCockpitAvailability get value => _value;

  /// Personal directions can diverge from the group's published route.
  ImportedRoute? get route => _map?._route;
  ImportedRoute? get connector => _map?._rejoinRoute;
  NavigationGuidance? get guidance => _map?._navigationGuidance.value.guidance;

  /// Leaves the next stop out of this rider's directions, not the group's.
  Future<void> skipNextStop() async => _refuse(_attached._skipNextStop());

  /// Completes once directions back to the route ahead are ready.
  Future<void> rejoinRoute() async =>
      _refuse(await _attached._rejoinPlannedRoute());

  _RideMapScreenState get _attached =>
      _map ??
      (throw const FormatException(
        'The ride map is not open. When safely parked, open it on your phone.',
      ));

  static void _refuse(String? refusal) {
    if (refusal != null) throw FormatException(refusal);
  }

  void _attach(_RideMapScreenState map) => _map = map;

  /// A new map can be up before the old one goes, and must keep the bridge.
  void _detach(_RideMapScreenState map) {
    if (!identical(_map, map)) return;
    _map = null;
    _set(RideMapCockpitAvailability.none);
  }

  void _publish(
    _RideMapScreenState map,
    RideMapCockpitAvailability availability,
  ) {
    if (identical(_map, map)) _set(availability);
  }

  /// Announced after the current build, which a host may not mark dirty.
  void _set(RideMapCockpitAvailability next) {
    if (_disposed || next == _value) return;
    _value = next;
    if (_announcing) return;
    _announcing = true;
    scheduleMicrotask(() {
      _announcing = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The first stop still ahead that is neither the start nor the destination.
///
/// None on a route drawn with waypoints rather than stopping at them.
@visibleForTesting
({int index, String? name, double progressMeters})? nextIntermediateStop(
  ImportedRoute route, {
  required List<double> waypointProgressMeters,
  required double progressMeters,
}) {
  if (route.waypoints.length > denseWaypointThreshold) return null;
  final last = math.min(route.waypoints.length, waypointProgressMeters.length);
  for (var index = 1; index < last - 1; index += 1) {
    // The same margin the next-stop estimate uses, so both name one stop.
    if (waypointProgressMeters[index] <= progressMeters + 20) continue;
    final waypoint = route.waypoints[index];
    final name = [
      waypoint.name?.trim(),
      waypoint.description?.trim(),
    ].where((text) => text != null && text.isNotEmpty).firstOrNull;
    return (
      index: index,
      name: name,
      progressMeters: waypointProgressMeters[index],
    );
  }
  return null;
}

/// [route] on the same line, without the stop at [index].
///
/// Unlike `removeRouteWaypoint`, which is for a route about to be planned
/// again, the directions and timing stay: this one is being ridden. An arrival
/// that is no longer at a stop is not announced.
@visibleForTesting
ImportedRoute routeWithoutStop(ImportedRoute route, int index) {
  final edited = removeRouteWaypoint(route, index);
  return _routeWith(
    route,
    waypoints: edited.waypoints,
    shapingPoints: edited.shapingPoints,
  );
}

ImportedRoute _routeWith(
  ImportedRoute route, {
  DateTime? importedAt,
  List<RoutePath>? paths,
  List<RouteWaypoint>? waypoints,
  List<RouteShapingPoint>? shapingPoints,
  List<RouteManeuver>? maneuvers,
  Duration? plannedDuration,
}) => ImportedRoute(
  id: route.id,
  name: route.name,
  description: route.description,
  importedAt: importedAt ?? route.importedAt,
  sourceFileName: route.sourceFileName,
  paths: paths ?? route.paths,
  waypoints: waypoints ?? route.waypoints,
  shapingPoints: shapingPoints ?? route.shapingPoints,
  maneuvers: maneuvers ?? route.maneuvers,
  markerReview: route.markerReview,
  preferences: route.preferences,
  plannedDuration: plannedDuration ?? route.plannedDuration,
  sourceRouteId: route.sourceRouteId,
  derivedFromRouteId: route.derivedFromRouteId,
  libraryStatus: route.libraryStatus,
  deletedAt: route.deletedAt,
  organisation: route.organisation,
);

int _primaryRoutePathIndex(ImportedRoute route) {
  var selected = 0;
  var longest = -1.0;
  for (final (index, path) in route.paths.indexed) {
    final length = _lineMeters(path.points);
    if (length > longest) {
      selected = index;
      longest = length;
    }
  }
  return selected;
}

double _lineMeters(List<GeoPoint> points) {
  var total = 0.0;
  for (var index = 1; index < points.length; index += 1) {
    total += _mapDistanceMeters(points[index - 1], points[index]);
  }
  return total;
}

/// The line progress is measured along: the longest of the route's paths.
@visibleForTesting
List<GeoPoint> primaryRoutePoints(ImportedRoute route) => route.paths.isEmpty
    ? const []
    : route.paths[_primaryRoutePathIndex(route)].points;

/// The part of [line] between two distances along it, cut where they fall.
@visibleForTesting
List<GeoPoint> routeSlice(
  List<GeoPoint> line,
  double fromMeters,
  double toMeters,
) {
  final slice = <GeoPoint>[];
  var travelled = 0.0;
  for (var index = 1; index < line.length; index += 1) {
    final start = line[index - 1];
    final end = line[index];
    final length = _mapDistanceMeters(start, end);
    final reached = travelled + length;
    if (length > 0 && reached >= fromMeters && travelled <= toMeters) {
      GeoPoint at(double meters) {
        final fraction = ((meters - travelled) / length).clamp(0.0, 1.0);
        if (fraction == 0) return start;
        if (fraction == 1) return end;
        return GeoPoint(
          latitude: start.latitude + (end.latitude - start.latitude) * fraction,
          longitude:
              start.longitude + (end.longitude - start.longitude) * fraction,
        );
      }

      final first = at(fromMeters);
      if (slice.isEmpty || _pointsDiffer(slice.last, first)) slice.add(first);
      final last = at(toMeters);
      if (_pointsDiffer(slice.last, last)) slice.add(last);
    }
    travelled = reached;
  }
  return slice;
}

/// The stretch of a route around a stop the rider has skipped, and the road
/// that could replace it.
@visibleForTesting
class StopBypass {
  const StopBypass._({
    required this.departureMeters,
    required this.arrivalMeters,
    required this.departure,
    required this.arrival,
    required this.departureBearingDegrees,
    required this.arrivalBearingDegrees,
  });

  final double departureMeters;
  final double arrivalMeters;
  final GeoPoint departure;
  final GeoPoint arrival;

  /// The way the planned line heads as it leaves, and as it is met again.
  final double departureBearingDegrees;
  final double arrivalBearingDegrees;

  static const _bearingProbeMeters = 25.0;
  static const _maximumTurnDegrees = 100.0;
  static const _snapMeters = 75.0;

  /// Null where there is no room for one: the rider is all but there, or the
  /// next stop is.
  static StopBypass? around(
    ImportedRoute route, {
    required double stopProgressMeters,
    required double earliestDepartureMeters,
    required double reachMeters,
  }) {
    final line = primaryRoutePoints(route);
    final total = _lineMeters(line);
    final stops = routeWaypointProgressMeters(route);
    // Never past the stop that is now next, which is still being ridden to.
    final nextStop = stops
        .where((progress) => progress > stopProgressMeters + 20)
        .fold(total, math.min);
    final departure = math.max(
      math.max(0.0, stopProgressMeters - reachMeters),
      earliestDepartureMeters,
    );
    final arrival = math.min(stopProgressMeters + reachMeters, nextStop);
    if (departure > stopProgressMeters - 50 ||
        arrival < stopProgressMeters + 50) {
      return null;
    }
    final leaving = routeSlice(
      line,
      departure,
      departure + _bearingProbeMeters,
    );
    final meeting = routeSlice(line, arrival - _bearingProbeMeters, arrival);
    if (leaving.length < 2 || meeting.length < 2) return null;
    return StopBypass._(
      departureMeters: departure,
      arrivalMeters: arrival,
      departure: leaving.first,
      arrival: meeting.last,
      departureBearingDegrees: _bearingDegrees(leaving.first, leaving.last),
      arrivalBearingDegrees: _bearingDegrees(meeting.first, meeting.last),
    );
  }

  /// [route] with [road] in place of the stretch past the stop, or null where
  /// the planned line is the better one to keep: the road is no shorter, or it
  /// would have the rider turn round to join or leave it.
  ImportedRoute? apply(ImportedRoute route, RoadRouteResult road) {
    final points = road.points;
    if (points.length < 2) return null;
    final replaced = arrivalMeters - departureMeters;
    final roadMeters = _lineMeters(points);
    if (roadMeters < _bearingProbeMeters * 2 ||
        roadMeters > replaced * 0.95 ||
        _mapDistanceMeters(points.first, departure) > _snapMeters ||
        _mapDistanceMeters(points.last, arrival) > _snapMeters) {
      return null;
    }
    final leaving = routeSlice(points, 0, _bearingProbeMeters);
    final meeting = routeSlice(
      points,
      roadMeters - _bearingProbeMeters,
      roadMeters,
    );
    bool turnsRound(List<GeoPoint> line, double bearing) =>
        line.length < 2 ||
        GeoCalculations.bearingDifferenceDegrees(
              _bearingDegrees(line.first, line.last),
              bearing,
            ) >
            _maximumTurnDegrees;
    if (turnsRound(leaving, departureBearingDegrees) ||
        turnsRound(meeting, arrivalBearingDegrees)) {
      return null;
    }

    final primaryIndex = _primaryRoutePathIndex(route);
    final primary = route.paths[primaryIndex];
    final total = _lineMeters(primary.points);
    // Placed in riding order, so a road used twice keeps its turns apart.
    final turns = routeWaypointProgressMeters(
      _routeWith(
        route,
        waypoints: [
          for (final maneuver in route.maneuvers)
            RouteWaypoint(point: maneuver.position),
        ],
      ),
    );
    final duration = route.plannedDuration;
    return _routeWith(
      route,
      // A new line, which everything that follows progress has to notice.
      importedAt: DateTime.now().toUtc(),
      paths: [
        for (final (index, path) in route.paths.indexed)
          index != primaryIndex
              ? path
              : RoutePath(
                  kind: path.kind,
                  name: path.name,
                  points: List.unmodifiable([
                    ...routeSlice(primary.points, 0, departureMeters),
                    ...points,
                    ...routeSlice(primary.points, arrivalMeters, total),
                  ]),
                ),
      ],
      shapingPoints: [
        for (final shaping in route.shapingPoints)
          if (routeRejoinProgress(route, shaping.point, departureMeters)
              case final at?
              when at.progressMeters < departureMeters ||
                  at.progressMeters > arrivalMeters)
            shaping,
      ],
      maneuvers: [
        for (final (index, maneuver) in route.maneuvers.indexed)
          if (index < turns.length && turns[index] < departureMeters) maneuver,
        for (final maneuver in road.maneuvers)
          if (maneuver.type != 'depart' && maneuver.type != 'arrive') maneuver,
        for (final (index, maneuver) in route.maneuvers.indexed)
          if (index < turns.length && turns[index] >= arrivalMeters) maneuver,
      ],
      plannedDuration: duration == null || total <= 0
          ? null
          : duration * ((total - replaced) / total) + road.duration,
    );
  }
}

enum _MapAction {
  rideLibrary,
  planDestination,
  importGpx,
  loadDemo,
  circularRide,
  passports,
  myPlaces,
  saveCurrentSpot,
  discoveryLayers,
  speedLimitDisplay,
  maneuverList,
  markerPlan,

  fitRoute,
  exportRoute,
  groupPip,
  downloadOffline,
  removeRoute,
  clearOfflineTiles,
}

/// Neutral presentation model for hazards, group riders, markers, or other
/// feature-owned map overlays. Callers retain ownership of their domain models.
class MapNavigationPosition {
  const MapNavigationPosition({
    required this.point,
    required this.recordedAt,
    this.speedMetersPerSecond,
    this.headingDegrees,
    this.accuracyMeters,
  });

  final GeoPoint point;
  final DateTime recordedAt;
  final double? speedMetersPerSecond;
  final double? headingDegrees;
  final double? accuracyMeters;

  bool get isMoving => (speedMetersPerSecond ?? 0) >= 2.5;

  @override
  bool operator ==(Object other) =>
      other is MapNavigationPosition &&
      point.latitude == other.point.latitude &&
      point.longitude == other.point.longitude &&
      recordedAt == other.recordedAt &&
      speedMetersPerSecond == other.speedMetersPerSecond &&
      headingDegrees == other.headingDegrees &&
      accuracyMeters == other.accuracyMeters;

  @override
  int get hashCode => Object.hash(
    point.latitude,
    point.longitude,
    recordedAt,
    speedMetersPerSecond,
    headingDegrees,
    accuracyMeters,
  );
}

enum NavigationMapOrientation { northUp, directionOfTravel }

@visibleForTesting
double navigationCameraBearingFor({
  required NavigationMapOrientation orientation,
  required double travelBearingDegrees,
}) =>
    orientation == NavigationMapOrientation.northUp ? 0 : travelBearingDegrees;

/// Converts a clockwise compass bearing into FlutterMap's map rotation.
///
/// MapLibre accepts the compass bearing directly. FlutterMap rotates its map in
/// the opposite direction: an eastbound course needs `-90` degrees to place the
/// road ahead at the top of the screen. Keeping the result nearest the current
/// rotation also prevents a 358 degree spin as the course crosses north.
@visibleForTesting
double flutterMapRotationForBearing({
  required double bearingDegrees,
  required double currentRotationDegrees,
}) {
  final desiredRotation = -normaliseBearingDegrees(bearingDegrees);
  return currentRotationDegrees +
      shortestBearingDeltaDegrees(desiredRotation, currentRotationDegrees);
}

/// Restores a clockwise compass bearing from FlutterMap's opposite rotation.
@visibleForTesting
double compassBearingForFlutterMapRotation(double rotationDegrees) =>
    normaliseBearingDegrees(-rotationDegrees);

enum MapJunctionMarkerStage { waitingForRiders, tecApproaching, readyToRideOff }

/// Presentation data for the automatic second-bike-drop view. It lives beside
/// the map so a marker stop does not have to interrupt navigation with a tab
/// change.
class MapJunctionMarkerOverlay {
  const MapJunctionMarkerOverlay({
    required this.markerPoint,
    required this.markerRiderName,
    required this.isLocalMarker,
    required this.ridersPassed,
    required this.ridersExpected,
    required this.instruction,
    required this.stage,
    this.tecDistanceMeters,
  });

  final GeoPoint markerPoint;
  final String markerRiderName;
  final bool isLocalMarker;
  final int ridersPassed;
  final int ridersExpected;
  final double? tecDistanceMeters;
  final String instruction;
  final MapJunctionMarkerStage stage;
}

/// A ride role that should receive urgent assistance requests.
///
/// [phoneNumber] is null unless that rider has explicitly shared their own
/// number into this ride (#188). It is never derived: not from the roster, not
/// from a location event, not from the device, and emphatically not from an ICE
/// share, which carries a rider's next of kin rather than the rider. A rider's
/// own number arrives through `RideController.receivedRiderContacts`, and their
/// next of kin's through the separate ICE flow (IceShareInboxSheet /
/// shareEmergencyInfo); neither is ever read as the other.
///
/// [phoneNumber] exists so the emergency sheet can dial. It is not a display
/// field: nothing shows it beside a rider's name, because a number is not an
/// identity.
class MapEmergencyContact {
  const MapEmergencyContact({
    required this.riderId,
    required this.displayName,
    required this.role,
    this.phoneNumber,
    this.contactShareEventId,
  });

  final String riderId;
  final String displayName;
  final RideRole role;
  final String? phoneNumber;

  /// The share the number came from, so dialling can mark it used and exempt it
  /// from the ride-end purge.
  final String? contactShareEventId;

  bool get hasPhoneNumber => (phoneNumber ?? '').isNotEmpty;

  String get shortRoleLabel => switch (role) {
    RideRole.lead => 'the leader',
    RideRole.tailEndCharlie => 'the TEC',
    _ => displayName,
  };

  /// "Oliver (leader)". Used at the point of dialling, where the rider needs to
  /// know both who and which role.
  String get roleQualifiedName => switch (role) {
    RideRole.lead => '$displayName (leader)',
    RideRole.tailEndCharlie => '$displayName (TEC)',
    _ => displayName,
  };
}

/// One rider's travelled trail, drawn from recorded position history rather
/// than from any match against the planned route (#100).
class MapOverlayTrace {
  const MapOverlayTrace({
    required this.id,
    required this.points,
    required this.label,
    this.kind = RiderTrailKind.rider,
  });

  final String id;
  final List<GeoPoint> points;
  final String label;
  final RiderTrailKind kind;

  RouteLineStyle get style =>
      RideMapPalette.lineStyle(RouteTrailStyle.lineForTrail(kind))!;
}

/// How one source's arrows are drawn. Carried through the selection untouched.
class _TrailArrowStyle {
  const _TrailArrowStyle({
    required this.color,
    required this.idPrefix,
    required this.semanticLabel,
  });

  final Color color;
  final String idPrefix;
  final String semanticLabel;
}

class _StyledTrailDirectionArrow {
  const _StyledTrailDirectionArrow({
    required this.id,
    required this.arrow,
    required this.color,
    required this.semanticLabel,
  });

  final String id;
  final TrailDirectionArrow arrow;
  final Color color;
  final String semanticLabel;
}

class MapOverlayMarker {
  const MapOverlayMarker({
    required this.id,
    required this.point,
    required this.label,
    this.icon = Icons.warning_amber_rounded,
    this.color = const Color(0xFFFFC857),
    this.motorcycleStyle,
    this.riderSymbol = riderSymbolDefault,
    this.riderDisplayName,
    this.positionFreshness = PresenceFreshness.live,
    this.hazardSymbol,
    this.headingDegrees,
    this.outline = RiderMarkerOutline.circle,
  });

  final double? headingDegrees;

  /// The shape a rider's marker is drawn in on every map: a star for the leader
  /// and the Tail End Charlie, a circle for everyone else (#845). Ignored by a
  /// hazard.
  final RiderMarkerOutline outline;
  final String id;
  final GeoPoint point;
  final String label;

  /// Used for non-rider markers (hazards). Ignored when [motorcycleStyle] is
  /// set, which riders always provide.
  final IconData icon;
  final Color color;
  final MotorcycleIconStyle? motorcycleStyle;
  final RiderSymbol riderSymbol;
  final String? riderDisplayName;

  /// Whether this rider position is recent enough for the compact live view.
  ///
  /// Stale positions remain useful on the main map as last-known locations,
  /// but must not draw or control the camera on the group mini-map (#744).
  final PresenceFreshness positionFreshness;

  /// A reported hazard's decided symbol: shape, glyph, fill and freshness (#135).
  ///
  /// The one field both renderers read for hazard artwork. When it is set, the
  /// MapLibre symbol layer draws a raster of [HazardMapSymbolPainter] and the
  /// flutter_map fallback draws the same painter directly, so the two cannot
  /// disagree about what shipped (#141). Null keeps the older generic
  /// icon-on-a-circle badge, which is what a caller that has no report behind the
  /// marker still gets.
  final HazardMapSymbol? hazardSymbol;
}

/// Rider positions that are recent enough to draw and frame on the mini-map.
///
/// This filter is intentionally applied before [_GroupMiniMap] receives its
/// snapshot, so the same list drives its dots, route window and camera bounds.
List<MapOverlayMarker> groupMiniMapRiders(
  Iterable<MapOverlayMarker> overlays,
) => overlays
    .where((marker) => marker.id.startsWith('rider-'))
    .where((marker) => marker.positionFreshness.isTrackedAsContact)
    .toList(growable: false);

/// One rider on the group overview: where they are and how they are drawn.
///
/// Built once by [groupMiniMapMarkers] and read by every overview renderer, so
/// the colours cannot differ between those renderers or from the main map (#844).
class GroupMiniMapMarker {
  const GroupMiniMapMarker({
    required this.id,
    required this.point,
    required this.fill,
    required this.outlineColor,
    required this.symbol,
    required this.displayName,
    required this.motorcycleStyle,
    required this.isLocal,
    this.outline = RiderMarkerOutline.circle,
    this.headingDegrees,
  });

  final String id;
  final GeoPoint point;

  /// The rider's own identity colour: the same one the main map and the roster
  /// show for them.
  final Color fill;

  /// The colour of the edge of the badge.
  final Color outlineColor;

  /// The shape: a star for the leader and the Tail End Charlie (#845).
  final RiderMarkerOutline outline;
  final RiderSymbol symbol;
  final String displayName;
  final MotorcycleIconStyle motorcycleStyle;
  final bool isLocal;
  final double? headingDegrees;
}

/// Every marker the group overview draws, other riders first and the local
/// rider on top. Colours come from [RideMapPalette], like the main map's.
List<GroupMiniMapMarker> groupMiniMapMarkers({
  required List<MapOverlayMarker> riders,
  required GeoPoint? localPosition,
  required Color localColor,
  required RiderSymbol localSymbol,
  required String localDisplayName,
  required MotorcycleIconStyle localMotorcycleStyle,
  RiderMarkerOutline localOutline = RiderMarkerOutline.circle,
  double? localHeadingDegrees,
}) => [
  for (final rider in riders)
    GroupMiniMapMarker(
      id: rider.id,
      point: rider.point,
      fill: RideMapPalette.riderFill(rider.color),
      outlineColor: RideMapPalette.riderOutline(local: false),
      outline: rider.outline,
      symbol: rider.riderSymbol,
      displayName: rider.riderDisplayName ?? rider.label,
      motorcycleStyle: rider.motorcycleStyle ?? motorcycleIconStyleDefault,
      isLocal: false,
      headingDegrees: rider.headingDegrees,
    ),
  if (localPosition != null)
    GroupMiniMapMarker(
      id: 'mini-local-rider',
      point: localPosition,
      fill: RideMapPalette.riderFill(localColor),
      outlineColor: RideMapPalette.riderOutline(local: true),
      outline: localOutline,
      symbol: localSymbol,
      displayName: localDisplayName,
      motorcycleStyle: localMotorcycleStyle,
      isLocal: true,
      headingDegrees: localHeadingDegrees,
    ),
];

/// The flutter_map marker for one rider on the group overview (iOS draws it with
/// the vector style): the same badge as the main map's, at the overview's size.
Marker groupMiniMapVectorMarker(GroupMiniMapMarker marker) {
  // The local rider's badge is a little larger, as it is on the main map.
  final size = marker.isLocal ? 18.0 : 16.0;
  return Marker(
    point: LatLng(marker.point.latitude, marker.point.longitude),
    width: size + 4,
    height: size + 4,
    child: RiderMarkerBadge(
      mapMarker: true,
      headingDegrees: marker.headingDegrees,
      style: marker.motorcycleStyle,
      symbol: marker.symbol,
      displayName: marker.displayName,
      badgeColor: marker.fill,
      size: size,
      borderColor: marker.outlineColor,
      borderWidth: 1,
      outline: marker.outline,
    ),
  );
}

LatLng _latLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

bool _pointsDiffer(GeoPoint first, GeoPoint second) =>
    (first.latitude - second.latitude).abs() > 1e-7 ||
    (first.longitude - second.longitude).abs() > 1e-7;

bool _sameMapPoint(GeoPoint? first, GeoPoint? second) =>
    identical(first, second) ||
    (first != null &&
        second != null &&
        first.latitude == second.latitude &&
        first.longitude == second.longitude &&
        first.recordedAt == second.recordedAt);

double _bearingDegrees(GeoPoint from, GeoPoint to) {
  final fromLatitude = from.latitude * math.pi / 180;
  final toLatitude = to.latitude * math.pi / 180;
  final longitudeDelta = (to.longitude - from.longitude) * math.pi / 180;
  final y = math.sin(longitudeDelta) * math.cos(toLatitude);
  final x =
      math.cos(fromLatitude) * math.sin(toLatitude) -
      math.sin(fromLatitude) * math.cos(toLatitude) * math.cos(longitudeDelta);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double _mapDistanceMeters(GeoPoint first, GeoPoint second) {
  const earthRadiusMeters = 6371008.8;
  final latitude1 = first.latitude * math.pi / 180;
  final latitude2 = second.latitude * math.pi / 180;
  final latitudeDelta = latitude2 - latitude1;
  final longitudeDelta = (second.longitude - first.longitude) * math.pi / 180;
  final a =
      math.pow(math.sin(latitudeDelta / 2), 2) +
      math.cos(latitude1) *
          math.cos(latitude2) *
          math.pow(math.sin(longitudeDelta / 2), 2);
  return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

GeoPoint _pointAhead(GeoPoint from, double bearingDegrees, double meters) {
  const earthRadiusMeters = 6371008.8;
  final angularDistance = meters / earthRadiusMeters;
  final bearing = bearingDegrees * math.pi / 180;
  final latitude = from.latitude * math.pi / 180;
  final longitude = from.longitude * math.pi / 180;
  final targetLatitude = math.asin(
    math.sin(latitude) * math.cos(angularDistance) +
        math.cos(latitude) * math.sin(angularDistance) * math.cos(bearing),
  );
  final targetLongitude =
      longitude +
      math.atan2(
        math.sin(bearing) * math.sin(angularDistance) * math.cos(latitude),
        math.cos(angularDistance) -
            math.sin(latitude) * math.sin(targetLatitude),
      );
  return GeoPoint(
    latitude: targetLatitude * 180 / math.pi,
    longitude: ((targetLongitude * 180 / math.pi + 540) % 360) - 180,
  );
}

/// Whether MapLibre can be asked to frame this box.
///
/// `animateCamera` with bounds reaches the same throw the follow camera does -
/// `mbgl::LatLng` out of `constrainCameraAndZoomToBounds` - by way of
/// `Transform::flyTo` rather than `easeTo`. A device log from 28 July 2026
/// carries exactly that, so guarding the follow target alone left this half
/// open (#359).
bool _boundsAreUsable(ml.LatLngBounds bounds) =>
    MapCameraCommand.boundsAreUsable(
      south: bounds.southwest.latitude,
      west: bounds.southwest.longitude,
      north: bounds.northeast.latitude,
      east: bounds.northeast.longitude,
    );

ml.LatLngBounds _mapLibreBounds(List<GeoPoint> points) {
  var south = points.first.latitude;
  var north = points.first.latitude;
  var west = points.first.longitude;
  var east = points.first.longitude;
  for (final point in points.skip(1)) {
    south = math.min(south, point.latitude);
    north = math.max(north, point.latitude);
    west = math.min(west, point.longitude);
    east = math.max(east, point.longitude);
  }
  return ml.LatLngBounds(
    southwest: ml.LatLng(south, west),
    northeast: ml.LatLng(north, east),
  );
}

String _hexColor(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

class _CircularRideGenerationOverlay extends StatelessWidget {
  const _CircularRideGenerationOverlay({
    required this.stage,
    required this.onCancel,
  });

  final String stage;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const ModalBarrier(dismissible: false, color: Color(0x99090D12)),
      SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Calculating circular route',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(stage, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(
                        'This usually completes in a few seconds. Difficult '
                        'road constraints may need a second pass.',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton(
                        key: const Key('cancel-circular-ride-generation'),
                        onPressed: onCancel,
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _EmptyRoutePrompt extends StatelessWidget {
  const _EmptyRoutePrompt({
    required this.importing,
    required this.routing,
    required this.onPlanDestination,
    required this.onImport,
    required this.onUseStoredRoute,
    required this.onLoadDemo,
    required this.onDismiss,
  });

  final bool importing;
  final bool routing;
  final VoidCallback onPlanDestination;
  final VoidCallback onImport;
  final VoidCallback onUseStoredRoute;
  final VoidCallback onLoadDemo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.center,
        child: SizedBox(
          width: math.min(392, constraints.maxWidth),
          height: constraints.maxHeight,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 32),
              ),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Choose a route',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'A route is optional. Continue to the live group map '
                          'without navigation, or add directions using a '
                          'destination, saved route or GPX file.',
                          style: TextStyle(color: TecColors.textMuted),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          key: const Key('continue-without-route-button'),
                          onPressed: onDismiss,
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Continue without a route'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('plan-destination-empty-button'),
                          onPressed: routing ? null : onPlanDestination,
                          icon: routing
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.add_road),
                          label: const Text('Enter destination'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('use-stored-route-empty-button'),
                          onPressed: importing ? null : onUseStoredRoute,
                          icon: const Icon(Icons.history),
                          label: const Text('Use a saved route'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: importing ? null : onImport,
                          icon: importing
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.upload_file),
                          label: const Text('Import GPX'),
                        ),
                        TextButton(
                          onPressed: onLoadDemo,
                          child: const Text('Use demo route'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _WaitingForLeaderRoutePrompt extends StatelessWidget {
  const _WaitingForLeaderRoutePrompt({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Center(
    child: Card(
      margin: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Waiting for the leader’s route',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'This ride has no group route yet. It will appear here when '
                'the leader shares one. The leader can also start without a '
                'route.',
                style: TextStyle(color: TecColors.textMuted),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('dismiss-waiting-route-prompt'),
                onPressed: onDismiss,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Continue without a route'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The body a rider sends when they have stopped and need help.
///
/// Top-level and testable because it is the part that matters: the words go to
/// somebody outside the ride who has none of its context, and a position is the
/// one thing they cannot work out for themselves. Six decimal places is about
/// 0.1 m - finer than any phone fix justifies, and short enough to read aloud
/// over a bad line.
///
/// A missing fix says so rather than sending a message that looks complete and
/// locates nobody (#173).
@visibleForTesting
String emergencyMessageBody(GeoPoint? position) {
  const opening = 'Tail End Charlie: I have stopped and need assistance.';
  if (position == null) {
    return '$opening I do not have a GPS position to send.';
  }
  final latitude = position.latitude.toStringAsFixed(6);
  final longitude = position.longitude.toStringAsFixed(6);
  return '$opening I am at $latitude, $longitude '
      '(https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude).';
}

class _EmergencyActionsSheet extends StatefulWidget {
  const _EmergencyActionsSheet({
    required this.contacts,
    required this.stopped,
    required this.onStandDown,
    required this.onSendAgain,
    required this.onIssueSelected,
    required this.onOpenMessages,
    required this.onCallContact,
    required this.onMessageContact,
  });

  final List<MapEmergencyContact> contacts;

  /// Whether the bike is at a standstill, which is all the title claims.
  final bool stopped;

  /// Takes the SOS back. Null where the ride cannot carry the message.
  final Future<void> Function()? onStandDown;
  final Future<void> Function() onSendAgain;
  final Future<void> Function(QuickMessage message) onIssueSelected;
  final Future<void> Function() onOpenMessages;
  final Future<void> Function(MapEmergencyContact contact) onCallContact;
  final Future<void> Function(MapEmergencyContact contact) onMessageContact;

  @override
  State<_EmergencyActionsSheet> createState() => _EmergencyActionsSheetState();
}

class _EmergencyActionsSheetState extends State<_EmergencyActionsSheet> {
  bool _sending = false;

  Future<void> _selectIssue(QuickMessage message) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await widget.onIssueSelected(message);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Closes first, so what [action] reports is said on the map and not under
  /// the sheet.
  Future<void> _closeAfter(Future<void> Function() action) async {
    if (_sending) return;
    Navigator.of(context).pop();
    await action();
  }

  Future<void> _openMessages() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await widget.onOpenMessages();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _dial(
    Future<void> Function(MapEmergencyContact contact) action,
    MapEmergencyContact contact,
  ) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await action(contact);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// One of the four things a stopped rider asks for, in half of a row so that
  /// all four are the same size.
  Widget _issueButton(QuickMessage message) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10),
    ),
    onPressed: _sending ? null : () => unawaited(_selectIssue(message)),
    icon: Icon(quickMessageIcon(message)),
    label: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(message.label, maxLines: 1),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final contacts = widget.contacts;
    final recipientLabel = contacts.isEmpty
        ? 'the ride group'
        : contacts.map((contact) => contact.shortRoleLabel).join(' and ');
    return SafeArea(
      top: false,
      // Scrolls rather than scales. A rider reads and taps this sheet, so
      // shrinking the type is the wrong give: at 390 px of landscape height -
      // any current iPhone held sideways - the fixed content overran the bottom
      // by 58 px and the framework clipped whatever was last (#193).
      //
      // The order puts what matters first: the four issue buttons, then the
      // per-role Call/Message controls (#188), then the contacts-book fallback,
      // then the explanatory note. So the note is what goes below the fold,
      // which is the right thing to lose. Adding the contact rows made this
      // sheet taller again, so the scroll matters more, not less.
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.stopped ? 'You are stopped' : 'SOS sent',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text('The emergency alert has been sent to $recipientLabel.'),
              const SizedBox(height: 16),
              // First, and the biggest thing here. A gloved hand that hit SOS on
              // the way to something else has to be able to undo it at once.
              if (widget.onStandDown case final standDown?) ...[
                FilledButton.icon(
                  key: const Key('emergency-stand-down'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, TecSize.riding),
                    backgroundColor: TecColors.surface3,
                    foregroundColor: TecColors.text,
                  ),
                  onPressed: _sending
                      ? null
                      : () => unawaited(_closeAfter(standDown)),
                  icon: const Icon(Icons.task_alt_rounded),
                  label: const Text("I'm OK, cancel the SOS"),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                key: const Key('emergency-send-again'),
                onPressed: _sending
                    ? null
                    : () => unawaited(_closeAfter(widget.onSendAgain)),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Send the SOS again'),
              ),
              const SizedBox(height: 20),
              Text(
                'What do you need?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: TecSize.gap),
              for (final (index, pair) in const [
                (QuickMessage.mechanical, QuickMessage.assistance),
                (QuickMessage.routeBlocked, QuickMessage.fuel),
              ].indexed) ...[
                if (index > 0) const SizedBox(height: TecSize.gap),
                Row(
                  children: [
                    Expanded(child: _issueButton(pair.$1)),
                    const SizedBox(width: TecSize.gap),
                    Expanded(child: _issueButton(pair.$2)),
                  ],
                ),
              ],
              if (contacts.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Reach them directly',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: TecSize.gap),
                // Every leader and TEC is listed whether or not a number is
                // held: "they have not shared one" is information, and hiding
                // the row would leave a rider guessing whether the app had
                // simply failed to draw it (#188).
                for (final contact in contacts) ...[
                  _EmergencyContactRow(
                    contact: contact,
                    enabled: !_sending,
                    onCall: () =>
                        unawaited(_dial(widget.onCallContact, contact)),
                    onMessage: () =>
                        unawaited(_dial(widget.onMessageContact, contact)),
                  ),
                  const SizedBox(height: TecSize.gap),
                ],
              ] else
                const SizedBox(height: TecSize.gap),
              OutlinedButton.icon(
                key: const Key('emergency-open-messages-button'),
                onPressed: _sending ? null : () => unawaited(_openMessages()),
                icon: const Icon(Icons.sms_outlined),
                // Names the recipient problem in the label, not only in the note
                // below it: a rider who has stopped and needs help does not read
                // 12 px of grey text, and an empty To: field looked like a fault
                // rather than a choice (#173). Still here after #188, because a
                // rider whose leader and TEC have shared nothing needs a route
                // out, and so does one who needs somebody outside the ride.
                label: const Text('Text someone from your contacts'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your position is filled in ready to send. Pick who to text - '
                'the leader and TEC have already had the alert in the app.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TecColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One coordination role in the emergency sheet: who they are, and either the
/// dial controls or the plain fact that there is nothing to dial.
///
/// The number itself is deliberately not rendered. A rider needs to reach the
/// leader, not to read the leader's phone number off a screen, and putting it in
/// the UI would make it a display field — the one thing #188 says it must never
/// be.
class _EmergencyContactRow extends StatelessWidget {
  const _EmergencyContactRow({
    required this.contact,
    required this.enabled,
    required this.onCall,
    required this.onMessage,
  });

  final MapEmergencyContact contact;
  final bool enabled;
  final VoidCallback onCall;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('emergency-contact-${contact.riderId}'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.control),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          contact.roleQualifiedName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (contact.hasPhoneNumber)
          Row(
            children: [
              FilledButton.icon(
                key: Key('emergency-contact-call-${contact.riderId}'),
                onPressed: enabled ? onCall : null,
                icon: const Icon(Icons.call, size: 18),
                label: const Text('Call'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: Key('emergency-contact-message-${contact.riderId}'),
                onPressed: enabled ? onMessage : null,
                icon: const Icon(Icons.sms_outlined, size: 18),
                label: const Text('Message'),
              ),
            ],
          )
        else
          Text(
            '${contact.displayName} has not shared a phone number. '
            'The alert has reached them in the app.',
            style: const TextStyle(color: TecColors.textMuted, fontSize: 12),
          ),
      ],
    ),
  );
}

class _GroupMiniMap extends StatefulWidget {
  const _GroupMiniMap({
    required this.width,
    required this.height,
    required this.routePaths,
    required this.leaderPaths,
    required this.currentPosition,
    this.localHeadingDegrees,
    required this.riders,
    required this.riderCount,
    required this.localMotorcycleStyle,
    required this.localRiderSymbol,
    required this.localDisplayName,
    required this.localColor,
    required this.localOutline,
    required this.onTap,
    required this.distanceUnit,
    required this.renderer,
    required this.mapStyleUrl,
    required this.mapStyleString,
  });

  final double width;
  final double height;
  final List<List<GeoPoint>> routePaths;

  /// The leader's travelled trail, drawn over the route and under the riders.
  final List<List<GeoPoint>> leaderPaths;
  final GeoPoint? currentPosition;
  final double? localHeadingDegrees;
  final List<MapOverlayMarker> riders;
  final int riderCount;
  final MotorcycleIconStyle localMotorcycleStyle;
  final RiderSymbol localRiderSymbol;
  final String localDisplayName;

  /// The local rider's own colour, as the main map draws them.
  final Color localColor;

  /// The local rider's shape: a star while they lead or sweep (#845).
  final RiderMarkerOutline localOutline;
  final VoidCallback? onTap;
  final DistanceUnit distanceUnit;
  final GroupMiniMapRenderer renderer;
  final String mapStyleUrl;
  final String mapStyleString;

  @override
  State<_GroupMiniMap> createState() => _GroupMiniMapState();
}

typedef _MiniMapSnapshot = ({
  List<List<GeoPoint>> routePaths,
  List<List<GeoPoint>> leaderPaths,
  GeoPoint? currentPosition,
  List<MapOverlayMarker> riders,
});

class _GroupMiniMapState extends State<_GroupMiniMap> {
  static const _routeSource = 'ride-relay-mini-route';
  static const _leaderSource = 'ride-relay-mini-leader';
  static const _riderSource = 'ride-relay-mini-riders';

  /// Radius of a rider's badge on the group overview, which is smaller than the
  /// main map's because the whole map is.
  static const _miniBadgeRadius = 7.0;

  /// Left plus right, and top plus bottom, of the fit padding the old bounds
  /// call used. Subtracted before framing so padding can never exceed the box.
  static const _fitHorizontalPadding = 40.0;
  static const _fitVerticalPadding = 40.0;

  ml.MapLibreMapController? _controller;
  final MapControllerImpl _vectorMapController = MapControllerImpl();
  Future<vmt.Style>? _vectorStyle;
  Timer? _refreshTimer;
  DateTime? _lastRefreshAt;
  bool _styleReady = false;
  bool _vectorMapReady = false;
  bool _refreshing = false;

  /// Set when a refresh is asked for while one is running, so the in-flight pass
  /// repeats instead of the request being lost. See [_refreshMap].
  bool _refreshRequestedWhileBusy = false;
  final Set<String> _registeredSymbolImages = {};

  /// Captured once per refresh so the windowed route, rider dots, and camera
  /// fit all agree on the same instant - reading `widget.riders` again after
  /// each awaited platform call let a mid-flight rebuild (new positions
  /// arriving between calls) hand later steps newer data than earlier ones,
  /// which could visually detach a rider's dot from its trimmed route line.
  _MiniMapSnapshot _snapshot() => (
    routePaths: widget.routePaths,
    leaderPaths: widget.leaderPaths,
    currentPosition: widget.currentPosition,
    riders: widget.riders,
  );

  /// Every marker of [snapshot], resolved once for all three renderers.
  List<GroupMiniMapMarker> _markersFor(_MiniMapSnapshot snapshot) =>
      groupMiniMapMarkers(
        riders: snapshot.riders,
        localPosition: snapshot.currentPosition,
        localColor: widget.localColor,
        localOutline: widget.localOutline,
        localSymbol: widget.localRiderSymbol,
        localDisplayName: widget.localDisplayName,
        localMotorcycleStyle: widget.localMotorcycleStyle,
        localHeadingDegrees: widget.localHeadingDegrees,
      );

  @override
  void initState() {
    super.initState();
    _loadVectorStyle();
    _scheduleFit();
  }

  @override
  void didUpdateWidget(_GroupMiniMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.renderer != widget.renderer ||
        oldWidget.mapStyleUrl != widget.mapStyleUrl) {
      _vectorMapReady = false;
      _registeredSymbolImages.clear();
      _loadVectorStyle();
    }
    _scheduleRefresh();
  }

  void _loadVectorStyle() {
    _vectorStyle =
        widget.renderer == GroupMiniMapRenderer.flutterVector &&
            widget.mapStyleUrl.trim().isNotEmpty
        ? readFlutterVectorStyle(
            BasemapConfiguration(
              styleUrl: widget.mapStyleUrl,
              darkStyleUrl: BasemapConfiguration.defaultDarkStyleUrl,
              attribution: 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
            ),
          )
        : null;
  }

  void _scheduleFit() {
    if (widget.renderer == GroupMiniMapRenderer.local) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_fitGroup());
    });
  }

  void _scheduleRefresh() {
    if (widget.renderer == GroupMiniMapRenderer.flutterVector) {
      _scheduleFit();
      return;
    }
    if (widget.renderer != GroupMiniMapRenderer.mapLibre) return;
    final previous = _lastRefreshAt;
    final elapsed = previous == null
        ? const Duration(seconds: 1)
        : DateTime.now().difference(previous);
    if (elapsed >= const Duration(milliseconds: 750)) {
      _lastRefreshAt = DateTime.now();
      unawaited(_refreshMap());
      return;
    }
    _refreshTimer ??= Timer(const Duration(milliseconds: 750) - elapsed, () {
      _refreshTimer = null;
      if (!mounted) return;
      _lastRefreshAt = DateTime.now();
      unawaited(_refreshMap());
    });
  }

  @override
  Widget build(BuildContext context) {
    final riderCount = widget.riderCount;
    final visibleRoutePaths = _visibleRoutePaths(_snapshot());
    // The rider count is in the layout rather than hung 22 pixels below the box
    // by a negative offset. That trick assumed the overview always had rail
    // beneath it to hang into; #133 puts it in a screen corner, where the caption
    // fell off the edge. The key is on the whole footprint so an overlap test
    // measures what is actually on screen, caption included.
    return Semantics(
      key: const Key('group-mini-map'),
      button: widget.onTap != null,
      label: widget.onTap == null
          ? null
          : 'Open ride roster, $riderCount riders',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: DecoratedBox(
          decoration: tecHudPanel,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(TecRadius.card),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMiniMapCanvas(visibleRoutePaths),
                SizedBox(
                  width: widget.width,
                  height: 24,
                  child: Center(
                    child: Text(
                      '$riderCount riders',
                      style: const TextStyle(
                        color: TecColors.text,
                        fontSize: 13,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniMapCanvas(List<List<GeoPoint>> visibleRoutePaths) => Stack(
    children: [
      Container(
        key: const Key('group-mini-map-canvas'),
        width: widget.width,
        height: widget.height,
        color: TecColors.surface2,
        child: ClipRRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: switch (widget.renderer) {
                  GroupMiniMapRenderer.local => _buildLocalOverview(
                    visibleRoutePaths,
                  ),
                  GroupMiniMapRenderer.mapLibre => _buildTileMap(),
                  GroupMiniMapRenderer.flutterVector => _buildFlutterVectorMap(
                    visibleRoutePaths,
                  ),
                },
              ),
              // The primary map retains MapLibre's attribution control. The
              // overview repeats the same licensed map inside that surface, so
              // a second verbose provider banner only obscures group markers.
              if (widget.currentPosition != null)
                Positioned(
                  left: 6,
                  top: 6,
                  child: _MiniMapBadge(
                    key: const Key('mini-map-you-legend'),
                    label: 'YOU',
                    dotColor: RideMapPalette.riderFill(widget.localColor),
                  ),
                ),
              if (widget.renderer != GroupMiniMapRenderer.mapLibre)
                const Positioned(
                  right: 6,
                  top: 6,
                  child: _MiniMapBadge(
                    key: Key('mini-map-north-indicator'),
                    label: 'N ↑',
                  ),
                ),
              // Both variants, not only the untiled one. The tiled iOS mini-map
              // drew no scale at all while Android drew "10 km", and a tester
              // asked for exactly this: something that says at a glance whether
              // the group is spread over half a mile or 195 miles (#172).
              Positioned(
                left: 7,
                bottom: 6,
                child: _MiniMapScaleBar(
                  width: widget.width,
                  distanceUnit: widget.distanceUnit,
                  points: [
                    ?widget.currentPosition,
                    ...widget.riders.map((rider) => rider.point),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _buildLocalOverview(List<List<GeoPoint>> visibleRoutePaths) =>
      CustomPaint(
        key: const Key('group-mini-map-local-fallback'),
        painter: _GroupMiniMapPainter(
          routePaths: visibleRoutePaths,
          leaderPaths: _visibleLeaderPaths(_snapshot()),
          markers: _markersFor(_snapshot()),
          brightness: Theme.of(context).brightness,
        ),
      );

  Widget _buildTileMap() {
    final groupPoints = <GeoPoint?>[
      widget.currentPosition,
      ...widget.riders.map((rider) => rider.point),
    ].nonNulls.toList(growable: false);
    final initial =
        groupPoints.firstOrNull ??
        const GeoPoint(latitude: 54.5, longitude: -3.2);
    return ml.MapLibreMap(
      key: const Key('group-mini-map-tiles'),
      styleString: widget.mapStyleString,
      initialCameraPosition: ml.CameraPosition(
        target: ml.LatLng(initial.latitude, initial.longitude),
        zoom: 13,
      ),
      onMapCreated: (controller) {
        _controller = controller;
        _scheduleFit();
      },
      onStyleLoadedCallback: () => unawaited(_prepareStyle()),
      logoEnabled: false,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      scrollGesturesEnabled: false,
      tiltGesturesEnabled: false,
      zoomGesturesEnabled: false,
      doubleClickZoomEnabled: false,
      // A 300 km group needs a zoom below 5 in this 150 px window. Keeping the
      // native renderer at 5 overrode the tested framing and left iOS showing
      // only the midpoint countryside while Android framed everyone (#172).
      minMaxZoomPreference: const ml.MinMaxZoomPreference(
        GroupMiniMapFraming.minimumZoom,
        16,
      ),
    );
  }

  Widget _buildFlutterVectorMap(List<List<GeoPoint>> visibleRoutePaths) {
    final styleFuture = _vectorStyle;
    if (styleFuture == null) return _buildLocalOverview(visibleRoutePaths);
    return FutureBuilder<vmt.Style>(
      future: styleFuture,
      builder: (context, snapshot) {
        final style = snapshot.data;
        final groupPoints = <GeoPoint?>[
          widget.currentPosition,
          ...widget.riders.map((rider) => rider.point),
        ].nonNulls.toList(growable: false);
        if (style == null || groupPoints.isEmpty) {
          return _buildLocalOverview(visibleRoutePaths);
        }
        final visibleLeaderPaths = _visibleLeaderPaths(_snapshot());
        final framing = GroupMiniMapFraming.forPoints(
          groupPoints,
          width: widget.width - _fitHorizontalPadding,
          height: widget.height - _fitVerticalPadding,
        );
        return Stack(
          children: [
            FlutterMap(
              key: ValueKey(
                'group-mini-map-vector-tiles-${widget.mapStyleUrl}',
              ),
              mapController: _vectorMapController,
              options: MapOptions(
                initialCenter: LatLng(
                  framing.centre.latitude,
                  framing.centre.longitude,
                ),
                initialZoom: framing.zoom,
                minZoom: GroupMiniMapFraming.minimumZoom,
                maxZoom: 16,
                backgroundColor: groupMiniMapBackgroundColor(
                  Theme.of(context).brightness,
                ),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
                onMapReady: () {
                  _vectorMapReady = true;
                  _scheduleFit();
                },
              ),
              children: [
                RideVectorTileLayer(style: style, maximumZoom: 16),
                if (visibleRoutePaths.isNotEmpty)
                  PolylineLayer(
                    polylines: _miniMapPolylines(
                      visibleRoutePaths,
                      RideMapPalette.lineStyle(
                        RideMapLine.remainingRoute,
                        overview: true,
                      )!,
                    ),
                  ),
                // The leader's trail goes over the route and under the riders,
                // the same order as the main map (#842).
                if (visibleLeaderPaths.isNotEmpty)
                  PolylineLayer(
                    polylines: _miniMapPolylines(
                      visibleLeaderPaths,
                      RideMapPalette.lineStyle(
                        RideMapLine.leaderTrail,
                        overview: true,
                      )!,
                    ),
                  ),
                MarkerLayer(
                  markers: [
                    for (final marker in _markersFor(_snapshot()))
                      groupMiniMapVectorMarker(marker),
                  ],
                ),
              ],
            ),
            // The primary map retains the provider attribution control; do not
            // obscure this compact overview with a duplicate banner.
          ],
        );
      },
    );
  }

  List<Polyline> _miniMapPolylines(
    List<List<GeoPoint>> paths,
    RouteLineStyle style,
  ) => [
    for (final path in paths)
      if (path.length >= 2)
        Polyline(
          points: path
              .map((point) => LatLng(point.latitude, point.longitude))
              .toList(growable: false),
          color: style.color,
          strokeWidth: style.widthPixels,
          borderColor: RouteTrailStyle.casing,
          borderStrokeWidth: style.fallbackBorderWidthPixels,
        ),
  ];

  Future<void> _prepareStyle() async {
    final controller = _controller;
    if (controller == null) return;
    _styleReady = false;
    final snapshot = _snapshot();
    // Read before the first await: the symbol layers size their images by it.
    final pixelRatio = _nativeMarkerPixelRatio(context);
    final routeStyle = RideMapPalette.lineStyle(
      RideMapLine.remainingRoute,
      overview: true,
    )!;
    final leaderStyle = RideMapPalette.lineStyle(
      RideMapLine.leaderTrail,
      overview: true,
    )!;
    try {
      await _registerSymbolImages(controller, snapshot);
      await controller.addGeoJsonSource(_routeSource, _routeGeoJson(snapshot));
      await controller.addLineLayer(
        _routeSource,
        'ride-relay-mini-route-border',
        ml.LineLayerProperties(
          lineColor: RouteTrailStyle.casingHex,
          lineWidth: routeStyle.casingWidthPixels,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _routeSource,
        'ride-relay-mini-route-line',
        ml.LineLayerProperties(
          lineColor: _hexColor(routeStyle.color),
          lineWidth: routeStyle.widthPixels,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      // Over the route, under the riders: the main map's order (#842).
      await controller.addGeoJsonSource(
        _leaderSource,
        _leaderGeoJson(snapshot),
      );
      await controller.addLineLayer(
        _leaderSource,
        'ride-relay-mini-leader-border',
        ml.LineLayerProperties(
          lineColor: RouteTrailStyle.casingHex,
          lineWidth: leaderStyle.casingWidthPixels,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _leaderSource,
        'ride-relay-mini-leader-line',
        ml.LineLayerProperties(
          lineColor: _hexColor(leaderStyle.color),
          lineWidth: leaderStyle.widthPixels,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(_riderSource, _riderGeoJson(snapshot));
      await controller.addSymbolLayer(
        _riderSource,
        'ride-relay-mini-rider-circles',
        _RideMapScreenState._riderShapeProperties(
          diameter: _miniBadgeRadius * 2,
          color: ['get', 'color'],
          borderColor: ['get', 'strokeColor'],
        ),
        enableInteraction: false,
      );
      await controller.addSymbolLayer(
        _riderSource,
        'ride-relay-mini-rider-symbols',
        ml.SymbolLayerProperties(
          iconImage: ['get', 'iconImage'],
          iconColor: RouteTrailStyle.markerGlyphHex,
          // The same rule as the main map, at this map's badge size (#259).
          iconSize: _RideMapScreenState._riderIconSize(
            _miniBadgeRadius * 2,
            pixelRatio,
          ),
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
        enableInteraction: false,
      );
      _styleReady = true;
      await _refreshMap();
      await _fitGroup(snapshot);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('Could not prepare group mini-map: $error');
      }
    }
  }

  Future<void> _refreshMap() async {
    final controller = _controller;
    if (!_styleReady || controller == null) return;
    // A refresh arriving mid-refresh is remembered rather than dropped. Each one
    // awaits several platform-channel calls, so on a moving group the updates
    // that used to be discarded here were precisely the ones carrying a rider's
    // first position - leaving the camera at the zoom it chose before anyone else
    // could be placed (#172).
    if (_refreshing) {
      _refreshRequestedWhileBusy = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _refreshRequestedWhileBusy = false;
        final snapshot = _snapshot();
        await _registerSymbolImages(controller, snapshot);
        await controller.setGeoJsonSource(
          _routeSource,
          _routeGeoJson(snapshot),
        );
        await controller.setGeoJsonSource(
          _leaderSource,
          _leaderGeoJson(snapshot),
        );
        await controller.setGeoJsonSource(
          _riderSource,
          _riderGeoJson(snapshot),
        );
        await _fitGroup(snapshot);
      } while (_refreshRequestedWhileBusy && mounted);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint('Could not refresh group mini-map: $error');
      }
    } finally {
      _refreshing = false;
      _refreshRequestedWhileBusy = false;
    }
  }

  Future<void> _fitGroup([_MiniMapSnapshot? snapshot]) async {
    final effective = snapshot ?? _snapshot();
    final points = <GeoPoint?>[
      effective.currentPosition,
      ...effective.riders.map((rider) => rider.point),
    ].nonNulls.toList(growable: false);
    if (points.isEmpty) return;
    // The camera is computed rather than handed to `newLatLngBounds`, so the
    // outcome is testable and does not depend on how a bounds fit behaves in a
    // 150 x 104 box. A rider on the Isle of Man and the rest near Bristol used
    // to leave the mini-map framed on open sea with nobody in it (#172).
    final framing = GroupMiniMapFraming.forPoints(
      points,
      width: widget.width - _fitHorizontalPadding,
      height: widget.height - _fitVerticalPadding,
      // The caption counts the roster; this only receives riders the map can
      // place. When they disagree, someone has joined whose first position has
      // not arrived, and framing at street level would show one rider under a
      // caption saying two (#172).
      awaitingOtherRiders: widget.riderCount > points.length,
    );
    if (widget.renderer == GroupMiniMapRenderer.flutterVector) {
      if (!_vectorMapReady) return;
      try {
        _vectorMapController.move(
          LatLng(framing.centre.latitude, framing.centre.longitude),
          framing.zoom,
        );
      } on StateError {
        // The FutureBuilder can finish before FlutterMap attaches its camera.
      }
      return;
    }
    final controller = _controller;
    if (controller == null) return;
    final centre = ml.LatLng(framing.centre.latitude, framing.centre.longitude);
    final nativeZoom = framing.zoomForTileSize(
      GroupMiniMapFraming.mapLibreNativeTileSize,
    );
    // The mini-map frames the whole group, so one rider reporting a bad
    // position takes the camera - and with it the process - down for everyone
    // watching (#359).
    if (!mapLibreCameraIsUsable(centre, zoom: nativeZoom)) return;
    await controller.animateCamera(
      ml.CameraUpdate.newLatLngZoom(centre, nativeZoom),
      duration: const Duration(milliseconds: 500),
    );
  }

  Map<String, dynamic> _routeGeoJson(_MiniMapSnapshot snapshot) =>
      MapGeoJson.lines(_visibleRoutePaths(snapshot), idPrefix: 'mini-route');

  Map<String, dynamic> _leaderGeoJson(_MiniMapSnapshot snapshot) =>
      MapGeoJson.lines(_visibleLeaderPaths(snapshot), idPrefix: 'mini-leader');

  List<List<GeoPoint>> _visibleRoutePaths(_MiniMapSnapshot snapshot) =>
      _pathsNearGroup(snapshot, snapshot.routePaths);

  List<List<GeoPoint>> _visibleLeaderPaths(_MiniMapSnapshot snapshot) =>
      _pathsNearGroup(snapshot, snapshot.leaderPaths);

  /// The mini-map follows the group, not the entire ride. Rendering a long
  /// route in a tight group viewport creates clipped, disconnected-looking
  /// lines which can be mistaken for an invalid route. Keep only contiguous
  /// segments of [paths] near the currently visible riders.
  List<List<GeoPoint>> _pathsNearGroup(
    _MiniMapSnapshot snapshot,
    List<List<GeoPoint>> paths,
  ) {
    final groupPoints = <GeoPoint?>[
      snapshot.currentPosition,
      ...snapshot.riders.map((rider) => rider.point),
    ].nonNulls.toList(growable: false);
    if (groupPoints.isEmpty) return const [];

    var south = groupPoints.first.latitude;
    var north = south;
    var west = groupPoints.first.longitude;
    var east = west;
    for (final point in groupPoints.skip(1)) {
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
    }

    // Match the min-size and breathing room of the mini-map camera, with a
    // little extra room so the local route does not terminate at an edge.
    final latitudePadding = math.max((north - south) * 0.35, 0.0018);
    final longitudePadding = math.max((east - west) * 0.35, 0.0024);
    south -= latitudePadding;
    north += latitudePadding;
    west -= longitudePadding;
    east += longitudePadding;

    final visiblePaths = <List<GeoPoint>>[];
    for (final path in paths) {
      var segment = <GeoPoint>[];
      for (final point in path) {
        final isVisible =
            point.latitude >= south &&
            point.latitude <= north &&
            point.longitude >= west &&
            point.longitude <= east;
        if (isVisible) {
          segment.add(point);
        } else if (segment.length >= 2) {
          visiblePaths.add(segment);
          segment = <GeoPoint>[];
        } else {
          segment = <GeoPoint>[];
        }
      }
      if (segment.length >= 2) visiblePaths.add(segment);
    }
    return visiblePaths;
  }

  Map<String, dynamic> _riderGeoJson(_MiniMapSnapshot snapshot) =>
      MapGeoJson.points([
        for (final marker in _markersFor(snapshot))
          MapGeoJsonPoint(
            id: marker.id,
            point: marker.point,
            properties: {
              'bearing': ?marker.headingDegrees,
              'color': _hexColor(marker.fill),
              'strokeColor': _hexColor(marker.outlineColor),
              'outline': marker.outline.name,
              'iconImage': marker.symbol.imageName(
                marker.displayName,
                marker.motorcycleStyle,
              ),
              'rasterSymbol': marker.symbol.kind != RiderSymbolKind.motorcycle,
            },
          ),
      ]);

  Future<void> _registerSymbolImages(
    ml.MapLibreMapController controller,
    _MiniMapSnapshot snapshot,
  ) async {
    // Read before the first await, which the build context cannot be used past.
    final pixelRatio = _nativeMarkerPixelRatio(context);
    if (!_registeredSymbolImages.contains(riderDirectionShapeImage)) {
      await _RideMapScreenState._registerRiderMarkerShapes(
        controller,
        pixelRatio,
      );
      _registeredSymbolImages.add(riderDirectionShapeImage);
    }
    final riders = _markersFor(snapshot);
    if (riders.any((rider) => rider.outline == RiderMarkerOutline.star) &&
        _registeredSymbolImages.add(riderStarDirectionShapeImage)) {
      await _RideMapScreenState._registerRiderMarkerShapes(
        controller,
        pixelRatio,
        outline: RiderMarkerOutline.star,
      );
    }
    for (final rider in riders) {
      final imageName = rider.symbol.imageName(
        rider.displayName,
        rider.motorcycleStyle,
      );
      if (!_registeredSymbolImages.add(imageName)) continue;
      final raster = await rasterizeRiderSymbolPng(
        symbol: rider.symbol,
        displayName: rider.displayName,
        motorcycleStyle: rider.motorcycleStyle,
      );
      await controller.addImage(imageName, raster.bytes, raster.sdf);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _vectorMapController.dispose();
    super.dispose();
  }
}

class _MiniMapBadge extends StatelessWidget {
  const _MiniMapBadge({super.key, required this.label, this.dotColor});

  final String label;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xD90D1117),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor case final color?) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 0.8),
              ),
              child: const SizedBox.square(dimension: 7),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Says when the screen it is on is in front again.
///
/// A widget of its own so that a sheet opening over the map rebuilds this and
/// not the map.
class _RouteReturnListener extends StatefulWidget {
  const _RouteReturnListener({required this.onReturned});

  final VoidCallback onReturned;

  @override
  State<_RouteReturnListener> createState() => _RouteReturnListenerState();
}

class _RouteReturnListenerState extends State<_RouteReturnListener> {
  bool _inFront = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inFront = ModalRoute.isCurrentOf(context) ?? true;
    if (inFront && !_inFront) widget.onReturned();
    _inFront = inFront;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _MiniMapScaleBar extends StatelessWidget {
  const _MiniMapScaleBar({
    required this.width,
    required this.distanceUnit,
    required this.points,
  });

  static const _metric = <(String, double)>[
    ('10 m', 10),
    ('20 m', 20),
    ('50 m', 50),
    ('100 m', 100),
    ('200 m', 200),
    ('500 m', 500),
    ('1 km', 1000),
    ('2 km', 2000),
    ('5 km', 5000),
    ('10 km', 10000),
    ('20 km', 20000),
    ('50 km', 50000),
    ('100 km', 100000),
    ('200 km', 200000),
    ('500 km', 500000),
  ];

  /// Yards below half a mile, as every other distance on the map is.
  static const _imperial = <(String, double)>[
    ('10 yd', 9.144),
    ('20 yd', 18.288),
    ('50 yd', 45.72),
    ('100 yd', 91.44),
    ('200 yd', 182.88),
    ('500 yd', 457.2),
    ('0.5 mi', 804.672),
    ('1 mi', 1609.344),
    ('2 mi', 3218.688),
    ('5 mi', 8046.72),
    ('10 mi', 16093.44),
    ('20 mi', 32186.88),
    ('50 mi', 80467.2),
    ('100 mi', 160934.4),
    ('200 mi', 321868.8),
  ];

  final double width;
  final DistanceUnit distanceUnit;
  final List<GeoPoint> points;

  @override
  Widget build(BuildContext context) {
    final scale = _scale();
    return Semantics(
      key: const Key('mini-map-scale'),
      label: 'Map scale ${scale.label}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xD90D1117),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 2, 5, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                scale.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                width: scale.width,
                height: 2,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border.symmetric(
                    vertical: BorderSide(color: Colors.white, width: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ({String label, double width}) _scale() {
    final candidates = distanceUnit == DistanceUnit.miles ? _imperial : _metric;
    if (points.isEmpty) return (label: candidates[2].$1, width: 32);
    var south = points.first.latitude;
    var north = south;
    var west = points.first.longitude;
    var east = west;
    for (final point in points.skip(1)) {
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
    }
    final latitudeCenter = (north + south) / 2;
    final longitudeCenter = (east + west) / 2;
    final longitudeSpan = math.max(east - west, 0.0032) * 1.45;
    west = longitudeCenter - longitudeSpan / 2;
    east = longitudeCenter + longitudeSpan / 2;
    final mapWidthMeters = _mapDistanceMeters(
      GeoPoint(latitude: latitudeCenter, longitude: west),
      GeoPoint(latitude: latitudeCenter, longitude: east),
    );
    final maximumScaleMeters = mapWidthMeters * 0.32;
    final (label, scaleMeters) = candidates.lastWhere(
      (candidate) => candidate.$2 <= maximumScaleMeters,
      orElse: () => candidates.first,
    );
    final barWidth = (width * scaleMeters / mapWidthMeters).clamp(18.0, 58.0);
    return (label: label, width: barWidth);
  }
}

class _GroupMiniMapPainter extends CustomPainter {
  const _GroupMiniMapPainter({
    required this.routePaths,
    required this.leaderPaths,
    required this.markers,
    required this.brightness,
  });

  final List<List<GeoPoint>> routePaths;
  final List<List<GeoPoint>> leaderPaths;
  final List<GroupMiniMapMarker> markers;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    final groupPoints = [for (final marker in markers) marker.point];
    if (groupPoints.isEmpty) return;

    var south = groupPoints.first.latitude;
    var north = groupPoints.first.latitude;
    var west = groupPoints.first.longitude;
    var east = groupPoints.first.longitude;
    for (final point in groupPoints.skip(1)) {
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
    }
    final latitudeCenter = (north + south) / 2;
    final longitudeCenter = (east + west) / 2;
    final latitudeSpan = math.max(north - south, 0.0024) * 1.45;
    final longitudeSpan = math.max(east - west, 0.0032) * 1.45;
    south = latitudeCenter - latitudeSpan / 2;
    north = latitudeCenter + latitudeSpan / 2;
    west = longitudeCenter - longitudeSpan / 2;
    east = longitudeCenter + longitudeSpan / 2;

    Offset project(GeoPoint point) => Offset(
      (point.longitude - west) / (east - west) * size.width,
      (north - point.latitude) / (north - south) * size.height,
    );

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = groupMiniMapBackgroundColor(brightness),
    );
    final gridPaint = Paint()
      ..color = groupMiniMapGridColor(brightness)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      gridPaint,
    );

    // The route, then the leader's trail over it, then the riders (#842).
    void drawLines(List<List<GeoPoint>> lines, RouteLineStyle style) {
      for (final line in lines.where((path) => path.length >= 2)) {
        final path = ui.Path()
          ..moveTo(project(line.first).dx, project(line.first).dy);
        final stride = math.max(1, line.length ~/ 1200);
        for (var index = stride; index < line.length; index += stride) {
          final offset = project(line[index]);
          path.lineTo(offset.dx, offset.dy);
        }
        // Opaque colour over a casing rather than a translucent line, matching
        // the tiled mini-map and the main map's route ahead.
        canvas.drawPath(
          path,
          Paint()
            ..color = RouteTrailStyle.casing
            ..style = PaintingStyle.stroke
            ..strokeWidth = style.casingWidthPixels
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = style.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = style.widthPixels
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    drawLines(
      routePaths,
      RideMapPalette.lineStyle(RideMapLine.remainingRoute, overview: true)!,
    );
    drawLines(
      leaderPaths,
      RideMapPalette.lineStyle(RideMapLine.leaderTrail, overview: true)!,
    );

    void drawRider(Offset offset, GroupMiniMapMarker marker) {
      final radius = marker.isLocal ? 8.0 : 7.0;
      final symbol = marker.symbol;
      canvas.save();
      canvas.translate(offset.dx - radius, offset.dy - radius);
      RiderMarkerShapePainter(
        color: marker.fill,
        borderColor: marker.outlineColor,
        borderWidth: 1,
        headingDegrees: marker.headingDegrees,
        outline: marker.outline,
      ).paint(canvas, Size.square(radius * 2));
      canvas.restore();
      if (symbol.kind == RiderSymbolKind.motorcycle) return;
      final text = symbol.kind == RiderSymbolKind.initials
          ? riderInitials(marker.displayName)
          : symbol.emoji!;
      final painter = TextPainter(
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        text: TextSpan(
          text: text,
          style: TextStyle(
            // The rider's own ink for initials, as on the main map; an emoji
            // brings its own colours.
            color: symbol.kind == RiderSymbolKind.initials
                ? symbol.initialsInk.color
                : RideMapPalette.glyphInk,
            fontSize:
                radius * (symbol.kind == RiderSymbolKind.initials ? 2 : 1.25),
            height: symbol.kind == RiderSymbolKind.initials ? 0.9 : 1,
            fontWeight: FontWeight.w900,
            letterSpacing: symbol.kind == RiderSymbolKind.initials
                ? -0.8
                : null,
          ),
        ),
      )..layout();
      final available = radius * 2 * 0.94;
      final scale = symbol.kind == RiderSymbolKind.initials
          ? math.min(available / painter.width, available / painter.height)
          : 1.0;
      final paintedWidth = painter.width * scale;
      final paintedHeight = painter.height * scale;
      canvas
        ..save()
        ..translate(offset.dx - paintedWidth / 2, offset.dy - paintedHeight / 2)
        ..scale(scale);
      painter.paint(canvas, Offset.zero);
      canvas.restore();
    }

    final placedOffsets = <Offset>[];
    for (var index = 0; index < markers.length; index++) {
      final marker = markers[index];
      var offset = project(marker.point);
      // Riders can briefly share a synthetic GPS fix at a junction. Separate
      // only overlapping dots in this compact overview so the group count is
      // visible at a glance without changing their actual map positions.
      final overlaps = placedOffsets
          .where((placed) => (placed - offset).distance < 13)
          .length;
      if (overlaps > 0) {
        final angle = (index * 2.4) + (overlaps * 0.8);
        final spread = 10.0 + (overlaps * 3.0);
        offset += Offset(math.cos(angle) * spread, math.sin(angle) * spread);
      }
      offset = Offset(
        offset.dx.clamp(7.0, size.width - 7.0),
        offset.dy.clamp(7.0, size.height - 7.0),
      );
      placedOffsets.add(offset);
      drawRider(offset, marker);
    }
  }

  @override
  bool shouldRepaint(_GroupMiniMapPainter oldDelegate) => true;
}

class _JunctionMarkerOverlay extends StatelessWidget {
  const _JunctionMarkerOverlay({
    required this.overlay,
    required this.compact,
    required this.maxWidth,
    required this.distanceUnit,
  });

  final MapJunctionMarkerOverlay overlay;
  final bool compact;
  final double maxWidth;
  final DistanceUnit distanceUnit;

  @override
  Widget build(BuildContext context) {
    final color = switch (overlay.stage) {
      MapJunctionMarkerStage.waitingForRiders => const Color(0xFFFFC857),
      MapJunctionMarkerStage.tecApproaching => const Color(0xFFFFA24C),
      MapJunctionMarkerStage.readyToRideOff => const Color(0xFF6ED89A),
    };
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
        : const EdgeInsets.fromLTRB(16, 13, 16, 12);
    final tecDistance = overlay.tecDistanceMeters;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Card(
        key: const Key('junction-marker-overlay'),
        margin: EdgeInsets.zero,
        color: const Color(0xEE121820),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color.withValues(alpha: 0.9), width: 1.5),
        ),
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.alt_route, color: color),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'JUNCTION MARKER',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  _MarkerStatusPill(label: 'AUTO', color: color),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                overlay.isLocalMarker
                    ? 'You are holding this junction.'
                    : '${overlay.markerRiderName} is holding this junction.',
                style: const TextStyle(
                  color: Color(0xFFD8E0EA),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MarkerMetric(
                    icon: Icons.groups_outlined,
                    label:
                        '${overlay.ridersPassed}/${overlay.ridersExpected} passed',
                  ),
                  if (tecDistance != null)
                    _MarkerMetric(
                      icon: Icons.shield_outlined,
                      label:
                          'TEC ${MeasurementFormatter(distanceUnit).distance(tecDistance)} away',
                      color: const Color(0xFF68A9FF),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                overlay.instruction,
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
              if (overlay.stage == MapJunctionMarkerStage.tecApproaching) ...[
                const SizedBox(height: 7),
                const Text(
                  'GET READY TO RIDE OFF',
                  key: Key('junction-marker-get-ready'),
                  style: TextStyle(
                    color: Color(0xFFFFC857),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkerMetric extends StatelessWidget {
  const _MarkerMetric({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFF202A35),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color ?? const Color(0xFFB7C2CF)),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _MarkerStatusPill extends StatelessWidget {
  const _MarkerStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.17),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: color.withValues(alpha: 0.7)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w900,
        fontSize: 10,
        letterSpacing: 0.8,
      ),
    ),
  );
}

class _SpeedLimitOptInChip extends StatelessWidget {
  const _SpeedLimitOptInChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Mapped speed limits are off',
    child: FilledButton.tonalIcon(
      key: const Key('speed-limit-opt-in-chip'),
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: TecColors.surface1,
        foregroundColor: TecColors.text,
        padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
        elevation: 4,
      ),
      icon: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8993A0), width: 3),
        ),
        child: const Text(
          '–',
          style: TextStyle(
            color: Color(0xFF30343B),
            fontSize: 18,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      label: const Text(
        'Limits off',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// The colours and symbol of one warning, by what it warns about.
///
/// The alert is amber, which is neither the camera's red nor the police's blue
/// and is not the red of SOS either (#849): it says "look out" and nothing more
/// specific. White text on the alert's fill measures 10.3:1.
class _EnforcementAlertPalette {
  const _EnforcementAlertPalette({
    required this.border,
    required this.fill,
    required this.icon,
  });

  final Color border;
  final Color fill;
  final IconData icon;

  static _EnforcementAlertPalette of(HazardType type) =>
      switch (EnforcementAlertKind.forHazard(type)) {
        EnforcementAlertKind.alert => const _EnforcementAlertPalette(
          border: Color(0xFFFFB020),
          fill: Color(0xFF5A3A00),
          icon: Icons.warning_amber_rounded,
        ),
        EnforcementAlertKind.speedCamera => const _EnforcementAlertPalette(
          border: Color(0xFFFF3B30),
          fill: Color(0xFF6E1015),
          icon: Icons.speed_rounded,
        ),
        EnforcementAlertKind.police => const _EnforcementAlertPalette(
          border: Color(0xFF4C9AFF),
          fill: Color(0xFF0F3560),
          icon: Icons.local_police_rounded,
        ),
      };
}

/// The two-part enforcement warning: a bubble, then a border (#446).
///
/// See `enforcement_alert_presentation.dart` for why it is two parts and not one
/// panel. In short: announcing a camera is an event and being on the approach is a
/// state, and the panel was doing both badly because a surface loud enough to
/// announce is too big to hold for a mile.
class _EnforcementAlertLayer extends StatefulWidget {
  const _EnforcementAlertLayer({
    super.key,
    required this.alert,
    required this.distanceUnit,
    required this.topInset,
    required this.onDismiss,
    this.leftInset = 0,
    this.rightInset = 0,
  });

  final EnforcementAlert alert;
  final DistanceUnit distanceUnit;

  /// Safe-area inset, so the bubble follows a notch or Dynamic Island.
  final double topInset;

  /// What the landscape column and the speed sign take from either side.
  final double leftInset;
  final double rightInset;

  final VoidCallback onDismiss;

  @override
  State<_EnforcementAlertLayer> createState() => _EnforcementAlertLayerState();
}

class _EnforcementAlertLayerState extends State<_EnforcementAlertLayer> {
  Timer? _bubbleTimer;
  bool _announced = false;

  @override
  void initState() {
    super.initState();
    // Fixed, and not restarted when the distance changes. The distance updates
    // several times a second on an approach, and a life tied to it would never
    // end — which is how the panel came to own the screen for a whole mile.
    _bubbleTimer = Timer(enforcementBubbleLife, () {
      if (mounted) setState(() => _announced = true);
    });
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    super.dispose();
  }

  EnforcementAlertStage get _stage => enforcementAlertStage(
    armed: true,
    dismissed: false,
    // The widget is rebuilt from scratch for a new hazard, so elapsed time is
    // carried by the timer rather than measured against a stored clock.
    sinceArmed: _announced ? enforcementBubbleLife : Duration.zero,
  );

  @override
  Widget build(BuildContext context) {
    final palette = _EnforcementAlertPalette.of(widget.alert.hazard.type);
    final stage = _stage;
    return Stack(
      children: [
        // The border holds for the whole approach and is the entire warning once
        // the bubble has gone. IgnorePointer because it covers the map: a warning
        // that swallowed a pan would be the full-screen problem again in a
        // thinner disguise.
        Positioned.fill(
          left: enforcementBorderInset,
          top: enforcementBorderInset,
          right: enforcementBorderInset,
          bottom: enforcementBorderInset,
          child: IgnorePointer(
            child: DecoratedBox(
              key: const Key('enforcement-alert-border'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(enforcementBorderRadius),
                border: Border.all(
                  color: palette.border,
                  width: enforcementBorderWidth,
                ),
              ),
            ),
          ),
        ),
        if (stage == EnforcementAlertStage.announcing)
          Positioned(
            left: widget.leftInset,
            right: widget.rightInset,
            top: widget.topInset + 12,
            child: Align(
              alignment: Alignment.topCenter,
              child: _EnforcementAlertBubble(
                alert: widget.alert,
                distanceUnit: widget.distanceUnit,
                onDismiss: widget.onDismiss,
              ),
            ),
          ),
      ],
    );
  }
}

/// The announcement itself: compact, loud, and clear of the rider marker.
///
/// Top-centre keeps it away from the forward-biased current position and the
/// bottom navigation rails. [enforcementBubbleMaxWidth] keeps a landscape phone
/// to a notification rather than a band across the screen.
class _EnforcementAlertBubble extends StatelessWidget {
  const _EnforcementAlertBubble({
    required this.alert,
    required this.distanceUnit,
    required this.onDismiss,
  });

  final EnforcementAlert alert;
  final DistanceUnit distanceUnit;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = _EnforcementAlertPalette.of(alert.hazard.type);
    final title = EnforcementAlertKind.forHazard(alert.hazard.type).title;
    final distance = MeasurementFormatter(
      distanceUnit,
    ).distance(alert.distanceMeters);
    final enforcedLimit = enforcementLimitLabel(alert.hazard.details);
    return Semantics(
      key: const Key('enforcement-alert-overlay'),
      container: true,
      liveRegion: true,
      label: '$title ahead in $distance.',
      button: true,
      onTapHint: 'Dismiss',
      child: GestureDetector(
        onTap: onDismiss,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          constraints: const BoxConstraints(
            maxWidth: enforcementBubbleMaxWidth,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            // Opaque: anything showing through the words competes with them at
            // the moment the rider has least attention to spare (#107).
            color: palette.fill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          // A row, not a column. The stacked column is what made every previous
          // version tall, and height is the only dimension that competes with the
          // map.
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(palette.icon, size: 30, color: Colors.white),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      key: const Key('enforcement-alert-distance'),
                      distance,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              if (enforcedLimit != null) ...[
                const SizedBox(width: 12),
                // The limit is the one number that matters at a camera, so it
                // gets the sign shape rather than a line of text. `VARIABLE` and
                // the rest of the wording come from #418's own label.
                Container(
                  key: const Key('enforcement-alert-limit'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFD71920),
                      width: 4,
                    ),
                  ),
                  child: Text(
                    enforcedLimit,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFF111111),
                      fontSize: 18,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// The badge sits directly on the map without a panel behind it, so every label
// outside the white sign face carries its own shadow for legibility.
const _mapOverlayTextShadows = [
  Shadow(color: Color(0xCC0B0F14), blurRadius: 6),
  Shadow(color: Color(0x990B0F14), blurRadius: 2, offset: Offset(0, 1)),
];

/// Light text drawn over an unknown map background.
///
/// A shadow alone washes out over a light daytime basemap, so the glyphs are
/// painted twice: a dark stroke first, then the fill.
class _MapOverlayLabel extends StatelessWidget {
  const _MapOverlayLabel(
    this.text, {
    required this.style,
    required this.strokeWidth,
    this.fillKey,
  });

  final String text;
  final TextStyle style;
  final double strokeWidth;
  final Key? fillKey;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Text(
        text,
        style: style.copyWith(
          shadows: const [],
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xE60B0F14),
        ),
      ),
      Text(text, key: fillKey, style: style),
    ],
  );
}

/// Tells its child whether an enforcement warning is live (#446).
///
/// A wrapper rather than a flag threaded down, because the alert is a listenable
/// the badge has no business subscribing to itself, and the badge is rebuilt often
/// enough already.
class _EnforcementEmphasis extends StatelessWidget {
  const _EnforcementEmphasis({
    required this.alert,
    required this.dismissedHazardId,
    required this.builder,
  });

  final ValueListenable<EnforcementAlert?>? alert;
  final String? dismissedHazardId;
  final Widget Function(bool emphasised) builder;

  @override
  Widget build(BuildContext context) {
    final listenable = alert;
    // No detector configured at all — most tests, and any build without the
    // provider. Emphasis is then never applied rather than defaulted on.
    if (listenable == null) return builder(false);
    return ValueListenableBuilder<EnforcementAlert?>(
      valueListenable: listenable,
      builder: (context, value, _) => builder(
        enforcementEmphasisApplies(
          armed: value != null,
          dismissed: value != null && value.hazard.id == dismissedHazardId,
        ),
      ),
    );
  }
}

/// The height of the speed tile, and so the least the card beside it may have. A
/// row whose two halves end at different heights looks like a mistake.
const double _speedTileHeight = 102;

/// The opaque tile a riding figure sits on, so it reads the same over a dark
/// forest and a white town.
class _HudTile extends StatelessWidget {
  const _HudTile({required this.child, this.minHeight = 0});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: tecHudPanel,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    ),
  );
}

class _PostedSpeedLimitBadge extends StatelessWidget {
  const _PostedSpeedLimitBadge({
    required this.status,
    required this.outcome,
    required this.limit,
    required this.distanceUnit,
    required this.riderSpeedMetersPerSecond,
    this.riderSpeedIsAgeing = false,
    this.emphasised = false,
  });

  /// Enlarged for the approach to a speed camera (#446).
  ///
  /// This is the one thing allowed to change the surface's width, and it is worth
  /// naming why: #142 fixed the *content* moving the width — a three-digit speed
  /// widening the sign and shoving its left edge across the map — by making the
  /// number give way inside a fixed 58px. That contract still holds. This is a
  /// deliberate, bounded, whole-surface change with a reason a rider can see, not
  /// a length of text leaking into a layout.
  final bool emphasised;

  final SpeedLimitDisplayStatus status;
  final SpeedLimitLookupOutcome? outcome;
  final PostedSpeedLimit? limit;
  final DistanceUnit distanceUnit;
  final double? riderSpeedMetersPerSecond;

  /// True while the number is the last one observed rather than a current
  /// reading. Shown dimmed so a glance can tell the two apart - a held number
  /// presented as current is what #210 was about.
  final bool riderSpeedIsAgeing;

  @override
  Widget build(BuildContext context) {
    // Half again on a camera approach, and exactly 1 otherwise, so an ordinary
    // ride gets byte-identical geometry to before (#446, #142).
    final scale = emphasised ? enforcementEmphasisScale : 1.0;
    final signDiameter = 58 * scale;
    final reading = limit;
    final known = status == SpeedLimitDisplayStatus.known && reading != null;
    final value = known
        ? reading.unlimited
              ? '∞'
              : '${reading.signValue}'
        : '--';
    // The rider-speed readout uses the posted sign's unit. Two units under one
    // sign would invite a dangerous misread.
    final speed = riderSpeedMetersPerSecond;
    final usesKilometresPerHour =
        reading?.usesKilometresPerHour ??
        distanceUnit == DistanceUnit.kilometres;
    final riderSpeed = speed != null && speed.isFinite && speed >= 0
        ? (speed * (usesKilometresPerHour ? 3.6 : 2.236936)).round()
        : null;
    final speedValue = riderSpeed == null ? '–' : '$riderSpeed';
    final limitValue = known && !reading.unlimited ? reading.signValue : null;
    final overspeedDelta = limitValue != null && riderSpeed != null
        ? riderSpeed - limitValue
        : 0;
    final riderSpeedBaseColor = overspeedDelta > 5
        ? const Color(0xFFFF5A5F)
        : overspeedDelta > 0
        ? const Color(0xFFFFB020)
        : const Color(0xFFFFFFFF);
    final checkedAt = known
        ? MaterialLocalizations.of(
            context,
          ).formatTimeOfDay(TimeOfDay.fromDateTime(reading.checkedAt.toLocal()))
        : null;
    final detail = known
        ? reading.isStatutoryDefault
              ? '${reading.statutoryBasis ?? 'National statutory default'} · '
                    'unmapped road · check roadside signs'
              : reading.roadName == null
              ? 'Checked $checkedAt · mapped · not live'
              : '${reading.roadName} · checked $checkedAt · mapped · not live'
        : switch (status) {
            SpeedLimitDisplayStatus.checking => 'Checking mapped road',
            // Named for the condition, and stated rather than left blank (#126).
            SpeedLimitDisplayStatus.unconfirmedRoad => switch (outcome) {
              SpeedLimitLookupOutcome.poorAccuracy => 'GPS accuracy too low',
              SpeedLimitLookupOutcome.poorMatch => 'Road not confirmed',
              // Enabled, first fix not answered yet.
              _ => 'Finding your road',
            },
            _ => switch (outcome) {
              SpeedLimitLookupOutcome.unsupportedRegion =>
                'Speed limits not supported here',
              SpeedLimitLookupOutcome.noTaggedLimit => 'No mapped limit',
              _ => 'Limit unavailable',
            },
          };
    final spokenUnit =
        reading?.spokenSpeedUnit ??
        (usesKilometresPerHour ? 'kilometres per hour' : 'miles per hour');
    final riderSpeedLabel = riderSpeed == null
        ? 'Your speed is unavailable.'
        : 'You are riding at $riderSpeed $spokenUnit by GPS.';
    // Carries what the deleted caption used to say (#125): which number is the
    // sign and which is the rider, that the limit is mapped rather than live,
    // and how stale it is. Removing the caption moved this wording, it did not
    // lose it.
    final semanticLimit = reading?.unlimited == true
        ? 'unrestricted'
        : '${reading?.signValue} $spokenUnit';
    final semanticLabel = known
        ? 'Mapped speed limit $semanticLimit'
              '${reading.roadName == null ? '' : ' on ${reading.roadName}'}. '
              'Looked up at $checkedAt. Mapped, not live. $riderSpeedLabel '
              'Roadside signs apply.'
        : 'Mapped speed limit unavailable: $detail. $riderSpeedLabel '
              'Roadside signs apply.';
    final isMutcd = known && reading.signStyle == SpeedSignStyle.mutcdRectangle;
    final isDefault = known && reading.isStatutoryDefault;
    return Semantics(
      key: const Key('posted-speed-limit-badge'),
      container: true,
      liveRegion: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message:
            '$detail\n$riderSpeedLabel\n© OpenStreetMap contributors via Valhalla; temporary and variable limits may differ. Roadside signs apply.',
        // Exactly the sign's own width, in every state (#142): the readout under
        // it carries one to three digits or a dash, and at large text sizes a
        // three-digit speed was wide enough to widen the whole surface and move
        // its left edge across the map. The number gives way inside the sign's
        // width instead, which is the contract every other variable-length
        // surface in this band keeps.
        child: SizedBox(
          width: signDiameter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: signDiameter,
                height: isMutcd ? signDiameter * 1.18 : signDiameter,
                alignment: Alignment.center,
                padding: isMutcd
                    ? EdgeInsets.symmetric(
                        horizontal: 4 * scale,
                        vertical: 3 * scale,
                      )
                    : EdgeInsets.zero,
                decoration: BoxDecoration(
                  // Only a limit gets a road sign. A dash in a white ringed
                  // disc is "no entry" at a glance.
                  color: known ? Colors.white : TecColors.surface2,
                  shape: isMutcd ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: isMutcd
                      ? BorderRadius.circular(6 * scale)
                      : null,
                  border: Border.all(
                    color: isMutcd
                        ? const Color(0xFF111111)
                        : known
                        ? (isDefault
                              ? const Color(0xFFD97706)
                              : const Color(0xFFD71920))
                        : TecColors.hairline,
                    width:
                        (isMutcd
                            ? 2.5
                            : known
                            ? 6
                            : 2) *
                        scale,
                  ),
                  boxShadow: known
                      ? const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: status == SpeedLimitDisplayStatus.checking
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: TecColors.textMuted,
                        ),
                      )
                    : isMutcd
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'SPEED\nLIMIT',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF111111),
                              fontSize: 7.5 * scale,
                              height: 0.95,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                value,
                                key: const Key('posted-speed-limit-value'),
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  color: const Color(0xFF111111),
                                  fontSize: 25 * scale,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          key: const Key('posted-speed-limit-value'),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: known
                                ? const Color(0xFF111111)
                                : TecColors.textMuted,
                            fontSize: 26 * scale,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              _MapOverlayLabel(
                speedValue,
                fillKey: const Key('posted-speed-limit-rider-speed'),
                strokeWidth: 4,
                style: TextStyle(
                  // Dimmed while the number is held rather than current, so a
                  // glance can tell the difference without a caption to read
                  // (#125 removed the caption; #210 is why the difference has to
                  // be visible at all).
                  color: riderSpeedIsAgeing
                      ? riderSpeedBaseColor.withValues(alpha: 0.55)
                      : riderSpeedBaseColor,
                  // The rider's own speed grows with the sign: the pair is what
                  // the report asked to be readable on the approach, and a
                  // large limit beside a small speed invites reading one for
                  // the other.
                  fontSize: 26 * scale,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  shadows: _mapOverlayTextShadows,
                ),
              ),
              // No caption (#125). A red-ringed road sign over a plain number is
              // already unambiguous, and nine-point text on a moving bike cost
              // glance time without adding meaning. The wording it carried is
              // not lost: [semanticLabel] and the tooltip above still say which
              // number is which, where the limit came from, and how stale it is.
            ],
          ),
        ),
      ),
    );
  }
}

/// A stable, app-owned compass paired with the posted-speed sign.
///
/// MapLibre's native compass has a platform-fixed footprint, so it could be
/// close to the sign or the same size, but not both on every phone. Drawing the
/// camera bearing here makes the two circles one deliberate cluster and keeps
/// the contract identical on iOS, Android and the fallback renderer.
class _RideCompass extends StatelessWidget {
  const _RideCompass({
    required this.bearingDegrees,
    required this.diameter,
    required this.orientation,
    required this.onTap,
  });

  final double bearingDegrees;
  final double diameter;
  final NavigationMapOrientation orientation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    key: const Key('ride-compass-position'),
    label:
        'Map heading ${bearingDegrees.round()} degrees. '
        '${orientation == NavigationMapOrientation.northUp ? 'North up. Tap for direction of travel.' : 'Direction of travel. Tap for north up.'}',
    button: true,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: const BoxDecoration(
          color: TecColors.surface1,
          shape: BoxShape.circle,
          boxShadow: tecHudShadow,
        ),
        child: Transform.rotate(
          angle: -bearingDegrees * math.pi / 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned(
                top: 6,
                child: Text(
                  'N',
                  style: TextStyle(
                    color: TecColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
              Icon(
                Icons.navigation,
                size: diameter * 0.42,
                color: TecColors.dangerText,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RouteStartBanner extends StatelessWidget {
  const _RouteStartBanner({
    required this.distanceMeters,
    required this.distanceUnit,
    required this.routing,
    required this.onNavigate,
  });

  final double distanceMeters;
  final DistanceUnit distanceUnit;
  final bool routing;
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final distance = MeasurementFormatter(
      distanceUnit,
    ).distance(distanceMeters);
    return Semantics(
      key: const Key('route-start-guidance-banner'),
      container: true,
      liveRegion: true,
      label: 'The planned route starts $distance away.',
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: tecHudPanel,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Planned route starts $distance away',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TecColors.text,
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('navigate-to-route-start'),
                  onPressed: onNavigate,
                  icon: routing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.navigation_rounded),
                  label: Text(routing ? 'Planning…' : 'Navigate to start'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How many pixels of a registered image make one logical pixel on the native
/// map, which is what a marker image must be rasterised at to keep its size.
///
/// Both platforms treat an image as a device-density sprite. maplibre_gl decodes
/// iOS bytes with `UIScreen.scale`, and on Android it decodes them with
/// `inDensity = 0`, which leaves the bitmap at `Bitmap.getDefaultDensity()` - the
/// device's density, not 160 - and MapLibre takes `density / 160` as the image's
/// pixel ratio. This used to answer 1 on Android, on the reading that
/// `inDensity = 0` meant one to one, so a rider's badge came out `1 / density` of
/// its size next to a glyph tuned for one phone: a tiny coloured disc under a
/// black bike, at about half the size of iOS (#843).
///
/// The Flutter ratio is the device's own unless the rider has changed Android's
/// display size, which moves it and not the bitmap default; in that case a marker
/// is off by the same factor as the rest of the map's text and symbols.
double _nativeMarkerPixelRatio(BuildContext context) =>
    MediaQuery.devicePixelRatioOf(context);

class NavigationGuidanceBanner extends StatelessWidget {
  const NavigationGuidanceBanner({
    super.key,
    this.displaySize = RidingDisplaySize.small,
    required this.guidance,
    required this.distanceUnit,
    required this.compact,
    this.minHeight = 0,
  });

  /// What stands beside the card, when something does.
  final double minHeight;
  final NavigationGuidance guidance;
  final DistanceUnit distanceUnit;
  final bool compact;
  final RidingDisplaySize displaySize;

  @override
  Widget build(BuildContext context) {
    final scale = displaySize.scale;
    final enlarged = displaySize != RidingDisplaySize.small;
    final formatter = MeasurementFormatter(distanceUnit);
    final distance = formatter.distance(guidance.distanceMeters);
    final instruction = guidance.instruction;
    final arrival = guidance.atArrival
        ? instruction.text.replaceFirst('Arrive at ', 'Arrived at ')
        : null;
    final following = guidance.followingInstruction;
    final showLanes = maneuverLanesAreShowable(instruction.lanes);
    final followingDistance = guidance.followingDistanceMeters == null
        ? null
        : formatter.distance(guidance.followingDistanceMeters!);
    // Spoken rather than seen, so the wording names the junction the symbol
    // shows: standaloneText, not the text drawn beside the symbol.
    final semanticLabel = [
      if (arrival != null)
        '$arrival.'
      else
        '${instruction.standaloneText} in $distance.',
      if (showLanes) maneuverLaneSummary(instruction.lanes),
      if (following != null)
        'Then ${following.standaloneText}'
            '${followingDistance == null ? '' : ' after $followingDistance'}.',
      guidance.roadLabel,
    ].join(' ');
    return Semantics(
      key: const Key('navigation-guidance-banner'),
      container: true,
      liveRegion: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: tecHudPanel,
            child: Row(
              children: [
                ManeuverSymbolView(
                  instruction: instruction,
                  size: (compact ? 48 : 56) * scale,
                  color: TecColors.navigation,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Distance on its own line and dominant, the way Google
                      // Maps and Waze set it, because it is the one value a
                      // rider glances at rather than reads: how long they have.
                      // It used to share a 16pt line with the instruction, so
                      // the whole banner had to be read to get either (#361).
                      //
                      // This costs height, and the portrait band the #105 camera
                      // measures pays for it in forward bias. That is the right
                      // way round: a banner too small to glance at is not worth
                      // any framing.
                      // Counted down rather than stepped (#449). Only the drawn
                      // number is interpolated: `guidance.distanceMeters` — the
                      // value the schedule, the camera detector and the spoken
                      // prompts all use — is untouched, so a smooth display
                      // cannot become a smoothly wrong decision.
                      //
                      // Keyed on the manoeuvre so a new junction starts its own
                      // count instead of gliding down from the last one's.
                      if (arrival == null)
                        SmoothCountdown(
                          key: ValueKey(instruction.maneuver.identity),
                          meters: guidance.distanceMeters,
                          builder: (context, meters) => Text(
                            formatter.distance(meters),
                            maxLines: 1,
                            style: TextStyle(
                              color: TecColors.text,
                              fontSize: (compact ? 32 : 36) * scale,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              // Tight leading: the number is one line and every
                              // point of height here is paid for out of the band
                              // the camera's forward bias has to clear.
                              height: 1.0,
                            ),
                          ),
                        ),
                      Text(
                        arrival ??
                            (enlarged
                                ? _enlargedInstructionText(instruction)
                                : instruction.text),
                        // Never ellipsize the action in an enlarged display.
                        // Long roundabout exit wording can occupy three lines
                        // on a narrow phone with larger accessibility text.
                        maxLines: enlarged ? null : 2,
                        overflow: enlarged
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        softWrap: true,
                        style: TextStyle(
                          color: TecColors.text,
                          fontSize: (compact ? 18 : 20) * scale,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      if (showLanes) ...[
                        const SizedBox(height: 5),
                        ManeuverLaneStrip(
                          lanes: instruction.lanes,
                          compact: compact,
                        ),
                      ],
                      if (following != null) ...[
                        const SizedBox(height: 5),
                        Row(
                          key: const Key('following-maneuver'),
                          children: [
                            ManeuverSymbolView(
                              instruction: following,
                              size: compact ? 20 : 22,
                              color: TecColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Then'
                                '${followingDistance == null ? '' : ' in $followingDistance'} · '
                                '${following.text}',
                                maxLines: enlarged ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: TecColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (guidance.roadLabel.isNotEmpty)
                        Text(
                          guidance.roadLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: TecColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The symbol supplies the junction shape; enlarged text prioritises direction.
/// Roundabouts retain the exit number, and unstated directions stay unstated.
String _enlargedInstructionText(ManeuverInstruction instruction) {
  if (!instruction.direction.isStated ||
      instruction.isRoundabout ||
      instruction.kind == ManeuverKind.arrive) {
    return instruction.text;
  }
  final label = instruction.direction.label;
  return '${label[0].toUpperCase()}${label.substring(1)}';
}

class _NavigationGuidanceStatusBanner extends StatelessWidget {
  const _NavigationGuidanceStatusBanner({
    required this.assessment,
    required this.minHeight,
  });

  final NavigationGuidanceAssessment assessment;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (assessment.state) {
      NavigationGuidanceState.waitingForLocation => (
        Icons.gps_not_fixed_rounded,
        const Color(0xFFFFC857),
      ),
      NavigationGuidanceState.offRoute => (
        Icons.alt_route_rounded,
        const Color(0xFFFFC857),
      ),
      NavigationGuidanceState.complete => (
        Icons.flag_rounded,
        const Color(0xFF72D69C),
      ),
      NavigationGuidanceState.noManeuvers => (
        Icons.directions_off_rounded,
        const Color(0xFFFFC857),
      ),
      // Read as a fault rather than a mode: this route was meant to have
      // directions and does not, which is something the rider can act on.
      NavigationGuidanceState.routingUnfinished => (
        Icons.wrong_location_rounded,
        const Color(0xFFFF8A65),
      ),
      NavigationGuidanceState.noRoute || NavigationGuidanceState.active => (
        Icons.navigation_rounded,
        const Color(0xFF68A9FF),
      ),
    };
    return Semantics(
      key: const Key('navigation-guidance-status-banner'),
      container: true,
      liveRegion: true,
      label: assessment.message,
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            constraints: BoxConstraints(
              minHeight: math.max(TecSize.control, minHeight),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: tecHudPanel,
            child: Row(
              children: [
                Icon(icon, size: 26, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    assessment.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TecColors.text,
                      fontSize: 17,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon for a received quick message.
///
/// Shared with `_EmergencyActionsSheet`'s picker so the kind a rider chose to
/// send and the kind another rider is shown are the same symbol on both phones.
IconData quickMessageIcon(QuickMessage? message) => switch (message) {
  QuickMessage.mechanical => Icons.build_outlined,
  QuickMessage.assistance => Icons.volunteer_activism_outlined,
  QuickMessage.routeBlocked => Icons.block_outlined,
  QuickMessage.fuel => Icons.local_gas_station_outlined,
  QuickMessage.stopped => Icons.pan_tool_outlined,
  QuickMessage.emergencyStop => Icons.emergency_outlined,
  QuickMessage.allPassed => Icons.done_all_rounded,
  QuickMessage.resolved => Icons.task_alt_rounded,
  // The leader's broadcasts (#854). Rounded where an older kind has the outlined
  // glyph of the same thing, so the two are distinct symbols on both phones.
  QuickMessage.wrongWay => Icons.u_turn_left_rounded,
  QuickMessage.stoppedForFuel => Icons.local_gas_station_rounded,
  QuickMessage.pullOver => Icons.local_parking_rounded,
  QuickMessage.regroupNextStop => Icons.groups_rounded,
  // A kind only a newer build knows. The sender's own label still reads, so the
  // row says what they said with a neutral symbol rather than nothing at all.
  null => Icons.campaign_outlined,
};

/// How long ago a message was raised, in the shortest honest form.
String _quickMessageAge(DateTime raisedAt, DateTime now) {
  final age = now.difference(raisedAt);
  if (age.inSeconds < 45) return 'just now';
  if (age.inMinutes < 60) return '${age.inMinutes} min ago';
  return '${age.inHours} h ago';
}

/// Where the sender is, as a rider on a mount can read it in one glance.
///
/// Two forms, and never a third: "1.2 mi back" along the route, or "400 m NE"
/// when a route distance would be a number that means nothing. Says so plainly
/// when the sender has never reported a position, rather than showing a zero.
String describeQuickMessageOrigin(
  QuickMessageOrigin? origin,
  DistanceUnit unit,
) {
  if (origin == null) return 'position not reported';
  final distance = MeasurementFormatter(unit).distance(origin.distanceMeters);
  if (origin.alongRoute) {
    if (origin.distanceMeters < 40) return 'right here';
    return origin.senderIsBehind == true ? '$distance back' : '$distance ahead';
  }
  final compass = origin.compassLabel;
  return compass == null ? distance : '$distance $compass';
}

/// One received quick message, in the bottom band, until it is acknowledged.
///
/// The row a rider who glances away must not lose. It is the whole reason a
/// transient interrupt is not enough on its own: the interrupt says something
/// happened, this says what, who, when, where, and gives the rider the one
/// action that ends it.
///
/// Its footprint is a function of the rail it sits in, never of its own text, so
/// it cannot resize or reflow the targets below it (#142) - the rail is a
/// bottom-anchored [Column] of fixed width, so this grows the band upwards and
/// the action row does not move at all.
class _QuickMessageAlertCard extends StatelessWidget {
  const _QuickMessageAlertCard({
    required this.alert,
    required this.distanceUnit,
    required this.outstandingCount,
    required this.acknowledging,
    required this.onAcknowledge,
    required this.onDismissReceipt,
  });

  final RideQuickMessageAlert alert;
  final DistanceUnit distanceUnit;

  /// How many other riders' messages are outstanding, including this one.
  final int outstandingCount;
  final bool acknowledging;
  final VoidCallback? onAcknowledge;
  final VoidCallback onDismissReceipt;

  @override
  Widget build(BuildContext context) {
    final message = alert.message;
    final receipt = message.raisedFromLocalRider;
    // Red is for the critical band only. Everything else keeps the panel every
    // other notice has, with the icon carrying the urgency instead of the fill:
    // a routine "Need fuel" must read as information, not as an emergency.
    final critical = message.interrupts && !receipt;
    final accent = receipt
        ? TecColors.ok
        : message.isPressing
        ? TecColors.caution
        : TecColors.navigation;
    final headline = receipt
        // Reads correctly whatever the label says: "saw your need fuel alert"
        // does not, and a label can come from a build this one does not know.
        ? '${message.firstAcknowledgement?.displayName ?? 'A rider'} saw: '
              '${message.label}'
        : message.headline;
    final detail = receipt
        ? _quickMessageAge(
            message.firstAcknowledgement?.acknowledgedAt ?? message.raisedAt,
            DateTime.now(),
          )
        : '${describeQuickMessageOrigin(alert.origin, distanceUnit)} · '
              '${_quickMessageAge(message.raisedAt, DateTime.now())}';
    final action = receipt
        ? HudNoticeAction(
            key: const Key('quick-message-receipt-dismiss'),
            label: 'OK',
            onPressed: onDismissReceipt,
          )
        // An embedder with nowhere to record an acknowledgement gets no target
        // rather than a dead one, and the row still says who needs what.
        : onAcknowledge == null
        ? null
        : HudNoticeAction(
            key: const Key('quick-message-acknowledge'),
            label: 'Seen',
            busy: acknowledging,
            onPressed: acknowledging ? null : onAcknowledge,
            emphasised: critical,
          );
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$headline. $detail.',
      child: HudNotice(
        key: const Key('quick-message-alert'),
        icon: receipt
            ? Icons.visibility_rounded
            : quickMessageIcon(message.message),
        accent: accent,
        critical: critical,
        title: headline,
        titleKey: const Key('quick-message-headline'),
        detail: outstandingCount > 1 && !receipt
            // First, because the end of the line is what a narrow phone loses.
            ? '+${outstandingCount - 1} more · $detail'
            : detail,
        detailKey: const Key('quick-message-detail'),
        actions: [?action],
      ),
    );
  }
}

/// The transient interrupt for a critical quick message.
///
/// Reserved for the critical band - an emergency stop or a rider asking for help
/// - because #104 allows a genuinely urgent alert to interrupt provided it is
/// transient and dismissible without fine interaction. Closing it leaves the
/// persistent row in the band, so nothing is lost either way, and acknowledging
/// from here is one large target: the rider who has just been interrupted should
/// not have to find a second control to answer.
class _QuickMessageInterruptOverlay extends StatelessWidget {
  const _QuickMessageInterruptOverlay({
    required this.alert,
    required this.distanceUnit,
    required this.acknowledging,
    required this.onAcknowledge,
    required this.onDismiss,
  });

  final RideQuickMessageAlert alert;
  final DistanceUnit distanceUnit;
  final bool acknowledging;
  final VoidCallback? onAcknowledge;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final message = alert.message;
    final origin = describeQuickMessageOrigin(alert.origin, distanceUnit);
    return Semantics(
      key: const Key('quick-message-interrupt'),
      container: true,
      liveRegion: true,
      label: '${message.headline}, $origin.',
      child: GestureDetector(
        onTap: onDismiss,
        behavior: HitTestBehavior.opaque,
        child: ColoredBox(
          // Fully opaque, like the enforcement warning: anything showing through
          // competes with the alert at the moment the rider has least attention
          // to spare.
          color: const Color(0xFF7A0E1E),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              // Reserving the action band (#177) took height away, and in
              // landscape the fixed icon and type overran what was left. The
              // alert scales into the space it has rather than overflowing it.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      quickMessageIcon(message.message),
                      size: 64,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      child: Text(
                        message.headline.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      child: Text(
                        origin.toUpperCase(),
                        key: const Key('quick-message-interrupt-origin'),
                        style: const TextStyle(
                          // Secondary to the headline, unlike the enforcement
                          // warning where the distance *is* the actionable number.
                          // Here who and what outrank how far.
                          color: Color(0xF2FFFFFF),
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (onAcknowledge != null)
                      SizedBox(
                        height: 62,
                        width: 240,
                        child: FilledButton(
                          key: const Key('quick-message-interrupt-acknowledge'),
                          onPressed: acknowledging ? null : onAcknowledge,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF7A0E1E),
                          ),
                          child: acknowledging
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF7A0E1E),
                                  ),
                                )
                              : const Text(
                                  'I HAVE SEEN THIS',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'TAP ANYWHERE TO DISMISS',
                      style: TextStyle(
                        color: Color(0x99FFFFFF),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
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

class _OffCourseBanner extends StatelessWidget {
  const _OffCourseBanner({required this.alerts, required this.distanceUnit});

  final List<LeaderOffCourseAlert> alerts;
  final DistanceUnit distanceUnit;

  @override
  Widget build(BuildContext context) {
    final first = alerts.first;
    final distance = first.distanceFromRouteMeters;
    final message = alerts.length == 1
        ? '${first.displayName} is clearly off course'
        : '${alerts.length} riders are clearly off course';
    return HudNotice(
      key: const Key('leader-off-course-alert'),
      icon: Icons.warning_rounded,
      critical: true,
      title: message,
      detail: alerts.length == 1 && distance != null
          ? '${MeasurementFormatter(distanceUnit).distance(distance)} from the '
                'planned route'
          : null,
    );
  }
}

/// How the gap to the Tail End Charlie is going, in one word.
///
/// A word and not an arrow or a colour: riders wear tinted visors in direct
/// sunlight - the condition #107 and #143 exist for - some cannot distinguish the
/// colours at all, and an up arrow beside a distance does not say which way is
/// bad. Null while the trend is unknown, so a leader is not told something the
/// app does not know (#181).
String? _trendWord(TecGapTrend trend) => switch (trend) {
  TecGapTrend.unknown => null,
  TecGapTrend.stopped => 'stopped',
  TecGapTrend.closing => 'closing',
  TecGapTrend.holding => 'holding',
  TecGapTrend.opening => 'widening',
};

/// The gap to the Tail End Charlie, as one line of the dock.
class _TecGapLine extends StatelessWidget {
  const _TecGapLine({
    required this.status,
    required this.distanceUnit,
    required this.displaySize,
    this.trend = TecGapTrend.unknown,
  });

  final LeaderRideStatus status;
  final DistanceUnit distanceUnit;
  final RidingDisplaySize displaySize;

  /// Which way the gap is going. A distance alone told a leader almost nothing
  /// - on a fast road 1.2 miles is normal, in town it means the group has split
  /// (#181).
  final TecGapTrend trend;

  @override
  Widget build(BuildContext context) {
    // Only reached once a TEC is registered: the map hides this surface for
    // TecAvailability.none. One branch per remaining state, so a TEC that has
    // never reported a position is never dressed up as a fresh or merely stale
    // one, and no state borrows an age it does not have.
    final formatter = MeasurementFormatter(distanceUnit);
    final distance = status.distanceToTecMeters;
    final eta = status.estimatedTimeToTec;
    final age = status.tecLocationAge;
    final tracking =
        status.tecAvailability == TecAvailability.tracking &&
        distance != null &&
        eta != null;
    final detail = tracking
        ? '${formatter.distance(distance)} · ${_durationLabel(eta)}'
        : status.tecAvailability == TecAvailability.stale && age != null
        ? 'last update ${_ageLabel(age)}'
        : 'waiting for location';
    final word = tracking ? _trendWord(trend) : null;
    final style = TextStyle(
      color: TecColors.textMuted,
      fontSize: 14 * displaySize.scale,
      height: 1.3,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      key: const Key('leader-tec-gap'),
      container: true,
      label:
          '${status.tecName ?? 'Tail End Charlie'}, $detail'
          '${word == null ? '' : ', $word'}',
      excludeSemantics: true,
      child: Wrap(
        spacing: 6,
        children: [
          Text('TEC $detail', style: style),
          if (word != null)
            Text(
              word,
              style: style.copyWith(
                color: trend == TecGapTrend.opening
                    ? TecColors.caution
                    : TecColors.textMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}

String _durationLabel(Duration duration) {
  final minutes = (duration.inSeconds / 60).ceil();
  if (minutes <= 1) return '<1 min';
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}

String _ageLabel(Duration? age) {
  if (age == null || age.inSeconds < 30) return 'just now';
  if (age.inMinutes < 1) return '${age.inSeconds}s ago';
  return '${age.inMinutes} min ago';
}

class _CurrentPositionMarker extends StatelessWidget {
  const _CurrentPositionMarker({
    required this.headingDegrees,
    required this.style,
    required this.symbol,
    required this.displayName,
    required this.badgeColor,
    required this.outline,
  });
  final double? headingDegrees;
  final MotorcycleIconStyle style;
  final RiderSymbol symbol;
  final String displayName;
  final Color badgeColor;
  final RiderMarkerOutline outline;
  @override
  Widget build(BuildContext context) => RiderMarkerBadge(
    mapMarker: true,
    headingDegrees: headingDegrees,
    mapBearingDegrees: -MapCamera.of(context).rotation,
    style: style,
    symbol: symbol,
    displayName: displayName,
    badgeColor: RideMapPalette.riderFill(badgeColor),
    size: 38,
    borderColor: RideMapPalette.localRiderOutline,
    borderWidth: 3,
    outline: outline,
  );
}

/// A white Material icon on a filled colour circle - the non-bike equivalent
/// of [RiderMarkerBadge], used for hazard markers so both marker families
/// read the same way against any basemap.
class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.badgeColor,
    this.size = 34,
  });

  final IconData icon;
  final Color badgeColor;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: badgeColor,
      shape: BoxShape.circle,
      border: Border.all(color: RouteTrailStyle.casing, width: 2),
    ),
    // Dark, not white: see [RouteTrailStyle.markerGlyph]. Every hazard badge
    // fill is light, and the caution yellow measured 1.54:1 behind a white
    // glyph (#133).
    child: Icon(icon, color: RouteTrailStyle.markerGlyph, size: size * 0.56),
  );
}

/// Says what the map is drawing behind the rider's position and trail, and
/// appears only when that is not the map (#281).
///
/// Its absence carries as much as its presence: an empty-looking map with no
/// badge is genuinely empty countryside, which is the distinction the ride map
/// could not previously make. The three fault labels are deliberately
/// different from each other so a screenshot alone identifies which fault
/// occurred — the reason this issue survived three rounds of diagnosis is that
/// every occurrence produced the same uninformative picture.
///
/// A build with no style configured keeps the wording it always had; that one
/// is a statement of design, not a failure.
class _BasemapStatusBadge extends StatelessWidget {
  const _BasemapStatusBadge({required this.status, this.onTap});

  final BasemapStatus status;
  final VoidCallback? onTap;

  /// Route-only is expected and unremarkable; the rest are faults and carry the
  /// caution colour so they read as one at a glance on a moving map.
  bool get _isFailure => status.isFault && status != BasemapStatus.routeOnly;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    // Both halves, so the fault is legible to a screen reader without the
    // rider having to open the message to find out what the label means.
    label: '${status.badgeLabel}. ${status.explanation}',
    excludeSemantics: true,
    child: HudNotice(
      key: const Key('basemap-status-badge'),
      icon: _isFailure ? Icons.layers_clear_outlined : Icons.layers_outlined,
      accent: _isFailure ? TecColors.caution : TecColors.textMuted,
      title: status.badgeLabel,
      onTap: onTap,
    ),
  );
}

/// Shown on the map when a running ride has nobody holding the lead role (#176).
///
/// In the urgent run beside the paused banner rather than only in the roster: a
/// rider does not open the roster to discover a fact nobody told them, and a
/// leader leaving is a ride-wide event. The roster is where the role is taken.
class _NoLeaderBanner extends StatelessWidget {
  const _NoLeaderBanner();

  @override
  Widget build(BuildContext context) => const HudNotice(
    icon: Icons.flag_outlined,
    accent: TecColors.caution,
    title: 'No ride leader',
    titleKey: Key('no-leader-banner'),
  );
}

class _RidePausedBanner extends StatelessWidget {
  const _RidePausedBanner();

  @override
  Widget build(BuildContext context) => const HudNotice(
    icon: Icons.pause_circle_filled,
    accent: TecColors.caution,
    title: 'Group ride paused',
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Could not read the saved route: $error'),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

/// The arrival question, offered in the chrome instead of over the map (#380).
///
/// It used to be a `showDialog`, which put a barrier across the whole surface
/// at the one moment a rider still needed to see where they were going. A
/// tester reported exactly that. This asks the same question in the band the
/// rider already reads, leaves the map alone, and can be waved away.
///
/// Ending for everyone stays behind its confirmation: this is about the
/// suggestion not blocking, not about removing the consequence.
class _RideCompletionSuggestion extends StatelessWidget {
  const _RideCompletionSuggestion({
    required this.assessment,
    this.onEndForEveryone,
    this.onDismiss,
  });

  final RideCompletionAssessment assessment;
  final VoidCallback? onEndForEveryone;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => HudNotice(
    key: const Key('ride-completion-suggestion'),
    icon: Icons.flag_circle_outlined,
    accent: TecColors.ok,
    // The counts the dialog spelled out are the leader's evidence, not the
    // rider's question, and at a glance on a bike the question is the only part
    // that can be read. The detail stays one tap away in the confirmation.
    title: 'All ${assessment.riderCount} riders have finished.',
    actions: [
      HudNoticeAction(
        key: const Key('continue-completed-ride'),
        label: 'Not yet',
        onPressed: onDismiss,
      ),
      HudNoticeAction(
        key: const Key('confirm-completed-ride'),
        label: 'End ride',
        onPressed: onEndForEveryone,
      ),
    ],
  );
}

/// A fuel station or charger on the flutter_map renderer, with its price and
/// the price's age under it (#951).
class _FuelPin extends StatelessWidget {
  const _FuelPin({
    required this.option,
    required this.label,
    required this.onTap,
  });

  final FuelStopOption option;
  final ({String text, bool current})? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final charging = option.station.kind == FuelStationKind.charging;
    final label = this.label;
    return Semantics(
      button: true,
      label: [
        charging ? 'Charger' : 'Fuel station',
        option.label,
        ?label?.text,
      ].join(': '),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              charging ? Icons.ev_station : Icons.local_gas_station,
              color: charging ? chargerLayerColour : fuelStationLayerColour,
              size: 28,
              shadows: const [Shadow(color: Color(0xFF10151C), blurRadius: 4)],
            ),
            if (label != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCC10151C),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  label.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: label.current
                        ? const Color(0xFFF5F7FA)
                        : TecColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The rain radar for the Flutter renderer.
///
/// It keeps one tile provider for as long as it is up. The map above it is
/// rebuilt for every fix, and a provider opens a connection of its own.
class _RainRadarTileLayer extends StatefulWidget {
  const _RainRadarTileLayer({
    super.key,
    required this.urlTemplate,
    required this.opacity,
    required this.maxNativeZoom,
  });

  final String urlTemplate;
  final double opacity;
  final int maxNativeZoom;

  @override
  State<_RainRadarTileLayer> createState() => _RainRadarTileLayerState();
}

class _RainRadarTileLayerState extends State<_RainRadarTileLayer> {
  // Disposed by the TileLayer. A tile that will not load is a gap in the rain,
  // and frames are too short-lived to be worth keeping on the phone.
  final _tiles = NetworkTileProvider(
    silenceExceptions: true,
    cachingProvider: const DisabledMapCachingProvider(),
  );

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: widget.urlTemplate,
    userAgentPackageName: 'me.osholt.ride_relay',
    maxNativeZoom: widget.maxNativeZoom,
    tileProvider: _tiles,
    tileDisplay: TileDisplay.instantaneous(opacity: widget.opacity),
  );
}
