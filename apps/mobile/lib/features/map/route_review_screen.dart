import '../../app/tec_theme.dart';
import '../../controllers/eta_calibration_controller.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/bike_profile.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_coordination_mode.dart';
import '../../domain/ride_plan.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/basemap_configuration.dart';
import '../../services/bike_profile_store.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/discovery_layer_preferences.dart';
import '../../services/motorcycle_discovery.dart';
import '../../services/measurement_formatter.dart';
import '../../services/navigation_export.dart';
import '../../services/navigation_guidance.dart';
import '../../services/ride_plan_router.dart';
import '../../services/road_jurisdiction.dart';
import '../../services/road_routing.dart';
import '../../services/route_marker_plan.dart';
import '../../services/route_preferences_memory.dart';
import '../../services/route_reshape_planner.dart';
import '../../services/route_twistiness.dart';
import '../../services/route_verification.dart';
import '../../services/route_waypoint_editor.dart';
import '../../services/fuel_stop_finder.dart';
import '../../services/fuel_stop_ranking.dart';
import '../../services/gpx_exporter.dart';
import '../../services/group_tank_range.dart';
import '../../services/planned_fuel_stops.dart';
import '../../services/route_progress.dart';
import '../../relay/live_presence.dart';
import '../ride/active_ride_shell.dart' show ActiveRideShell;
import 'fuel_stop_flow.dart';
import 'fuel_stop_sheet.dart';
import 'maneuver_list_screen.dart';
import 'place_memory_panel.dart';
import 'place_search_sheet.dart';
import 'resolved_route_map_preview.dart';
import 'navigation_export_sheet.dart';
import 'ride_plan_panels.dart';
import 'route_insights_panel.dart';
import 'route_preferences_panel.dart';
import 'sheet_close_button.dart';

enum RouteReviewAction { cancel, edit, another, confirm }

/// Routes a plan from wherever the rider is now.
typedef RidePlanRouting =
    Future<RidePlanRoute> Function(RidePlan plan, GeoPoint? currentLocation);

/// What the plan surface needs from the screen that opens it (#847).
///
/// The plan surface is this review screen with the plan's itinerary, route
/// options and, where the host allows it, solo or group on it. Everything the
/// review already did — drawing the route around, cafés and highlights as
/// stops, the marker plan, all turns — is unchanged, so planning a new route,
/// reviewing an imported one and editing a confirmed one happen in one place.
class RidePlanEditing {
  const RidePlanEditing({
    required this.plan,
    required this.route,
    required this.searchService,
    this.currentLocation,
    this.acquireCurrentLocation,
    this.offerCoordinationChoice = false,
    this.confirmLabel = defaultConfirmLabel,
    this.replanOnOpen = false,
    this.preferencesMemory = const RoutePreferencesMemory(),
    this.exportCoordinator = const NavigationExportCoordinator(),
    this.keepRouteUntilEdited = false,
    this.loadStyleAlternatives = false,
  });

  final RidePlan plan;
  final RidePlanRouting route;

  /// The same submit-only geocoder as Home's search
  /// (`docs/geocoder-decision.md`).
  final DestinationSearchService searchService;

  /// Where the rider is, for a start that follows them. Null where the host has
  /// no position at all, in which case "Your location" waits to be chosen.
  final ValueListenable<GeoPoint?>? currentLocation;

  /// Asks for one fix when the start is the rider's location and none is known.
  final Future<GeoPoint?> Function()? acquireCurrentLocation;

  /// Whether the rider chooses solo or group here. Off inside a ride, which
  /// already is one or the other.
  final bool offerCoordinationChoice;

  /// What the confirm button says, which depends on what confirming will do.
  final String Function(RidePlan plan) confirmLabel;

  static String defaultConfirmLabel(RidePlan plan) => 'Confirm';

  /// Whether the route being edited is not this plan, routed, even though it
  /// has the same number of places: a plan trimmed to what is left of a ride
  /// starts somewhere else (#893). Its line is shown until the new one comes.
  final bool replanOnOpen;

  /// Where the confirmed route options are remembered for the next new plan
  /// (#894). Null keeps nothing.
  final RoutePreferencesMemory? preferencesMemory;

  /// Hands the planned route to another navigation app or a GPX file from
  /// beside the confirm button (#895). Null offers no hand-off.
  final NavigationExportCoordinator? exportCoordinator;

  /// Whether the route being reviewed is kept exactly as it is until the plan
  /// is first edited (#892): an imported GPX, a recording, a saved route. Its
  /// line is confirmable as it came, and only a change to the start, a stop,
  /// the destination, the options or the line re-plans it on roads.
  final bool keepRouteUntilEdited;

  /// When true, fetches Direct, Flowing, and Twisty alternatives in parallel so
  /// all three appear as clickable routes on the map and comparison cards.
  final bool loadStyleAlternatives;
}

/// A confirmed plan and the route it was routed to.
class RidePlanOutcome {
  const RidePlanOutcome({required this.plan, required this.route});

  final RidePlan plan;
  final ImportedRoute route;
}

typedef RouteReshapeCallback =
    Future<RouteReshapeResult> Function(
      ImportedRoute route,
      List<RouteShapingPoint> shapingPoints,
    );

class RouteReviewAlternative {
  const RouteReviewAlternative({
    required this.route,
    this.distanceMeters,
    this.duration,
    this.twistinessScore,
    this.warnings = const [],
    this.verification,
  });

  final ImportedRoute route;
  final double? distanceMeters;
  final Duration? duration;
  final double? twistinessScore;
  final List<String> warnings;
  final RouteVerification? verification;
}

typedef RouteAlternativeCallback = Future<RouteReviewAlternative> Function();

class RouteReviewScreen extends StatefulWidget {
  const RouteReviewScreen({
    super.key,
    required this.route,
    required this.distanceUnit,
    required this.basemapConfiguration,
    this.distanceMeters,
    this.duration,
    this.twistinessScore,
    this.warnings = const [],
    this.verification,
    this.bikeProfile,
    this.previousRoute,
    this.comparisonRoute,
    this.canEditStops = false,
    this.canGenerateAlternative = false,
    this.showMarkerPlan = true,
    this.onMarkerReviewChanged,
    this.onReshapeRoute,
    this.onRouteChanged,
    this.onGenerateAlternative,
    this.pointOfInterestLoader,
    this.discoveryLoader,
    this.discoveryPreferencesLoader,
    this.planning,
    this.onPlanChanged,
    this.sharedFuelRanges,
  });

  final ImportedRoute route;
  final DistanceUnit distanceUnit;
  final BasemapConfiguration basemapConfiguration;
  final double? distanceMeters;
  final Duration? duration;

  /// The provider-scored twistiness of this route, when it was planned online.
  /// Falls back to scoring the stored geometry, which is what a route loaded
  /// from a share code or a file has.
  final double? twistinessScore;
  final List<String> warnings;

  /// What checking the planned route against the rider's preferences found.
  /// Kept apart from [warnings] because it describes the route's geometry, and
  /// is replaced when the rider reshapes it or asks for another (#840).
  final RouteVerification? verification;
  final BikeProfile? bikeProfile;
  final ImportedRoute? previousRoute;

  /// A route drawn underneath [route] for an explicit before/after review.
  /// This is separate from [previousRoute], which also drives the material
  /// length-change warning and is used by ordinary route editing flows.
  final ImportedRoute? comparisonRoute;
  final bool canEditStops;
  final bool canGenerateAlternative;
  final bool showMarkerPlan;

  /// Reports each change to the route's marker review so the caller can store
  /// it with the route it belongs to. Assistance only suggests; this is where
  /// the person reviewing says which suggestions they will actually use (#179).
  final ValueChanged<MarkerPlanReview>? onMarkerReviewChanged;
  final RouteReshapeCallback? onReshapeRoute;
  final ValueChanged<ImportedRoute>? onRouteChanged;
  final RouteAlternativeCallback? onGenerateAlternative;
  final Future<BikerPlaceCatalogue> Function()? pointOfInterestLoader;

  /// The motorcycle discovery layers — twisty highlights and the rest — shown
  /// on the review map for the same reason they are shown in free roam: this
  /// is the moment a rider is looking at a whole route and deciding whether to
  /// put something on it (#578).
  final Future<MotorcycleDiscoveryCatalogue> Function()? discoveryLoader;

  /// The rider's existing layer visibility, so the review map shows what free
  /// roam shows rather than inventing a second set of preferences.
  final Future<DiscoveryLayerPreferences> Function()?
  discoveryPreferencesLoader;

  /// Present for the plan surface; null for a plain review (#847).
  final RidePlanEditing? planning;

  /// Reports each change to the plan, so the host can keep the rider's last
  /// word on solo or group and on the itinerary.
  final ValueChanged<RidePlan>? onPlanChanged;
  final List<RiderFuelRange> Function()? sharedFuelRanges;

  // Capture the host before pushing a new Navigator page. Read the current
  // opt-in ranges only when the rider opens the planner.
  static List<RiderFuelRange> Function()? _sharedRanges(BuildContext context) {
    final controller = context
        .findAncestorWidgetOfExactType<ActiveRideShell>()
        ?.rideController;
    if (controller == null) return null;
    return () => [
      if (controller.coordinationMode.isGroup)
        for (final rider in controller.livePresence)
          if (!rider.isLocal &&
              rider.freshness.isTrustworthy &&
              rider.fuelRangeKm != null)
            RiderFuelRange(
              riderName: rider.displayName,
              typicalRangeKm: rider.fuelRangeKm!,
            ),
    ];
  }

  /// Opens the plan surface and returns the confirmed plan and its route, or
  /// null when the rider cancels.
  ///
  /// [route] is the route being edited. Without one the surface opens on the
  /// plan's places alone and routes them straight away.
  static Future<RidePlanOutcome?> showPlan(
    BuildContext context, {
    required RidePlanEditing planning,
    required DistanceUnit distanceUnit,
    required BasemapConfiguration basemapConfiguration,
    ImportedRoute? route,
    List<String> warnings = const [],
    bool showMarkerPlan = false,
    ImportedRoute? previousRoute,
    ImportedRoute? comparisonRoute,
    double? distanceMeters,
    Duration? duration,
    RouteVerification? verification,
    Future<BikerPlaceCatalogue> Function()? pointOfInterestLoader,
    Future<MotorcycleDiscoveryCatalogue> Function()? discoveryLoader,
    Future<DiscoveryLayerPreferences> Function()? discoveryPreferencesLoader,
  }) async {
    final ranges = _sharedRanges(context);
    var plan = planning.plan;
    ImportedRoute? routed = route;
    MarkerPlanReview? markerReview;
    final action = await Navigator.of(context).push<RouteReviewAction>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RouteReviewScreen(
          route:
              route ??
              placeholderPlanRoute(
                plan,
                currentLocation: planning.currentLocation?.value,
              ),
          distanceUnit: distanceUnit,
          basemapConfiguration: basemapConfiguration,
          warnings: warnings,
          previousRoute: previousRoute ?? route,
          comparisonRoute: comparisonRoute,
          distanceMeters: distanceMeters,
          duration: duration,
          verification: verification,
          canEditStops: true,
          showMarkerPlan: showMarkerPlan,
          planning: planning,
          sharedFuelRanges: ranges,
          onPlanChanged: (value) => plan = value,
          onRouteChanged: (value) => routed = value,
          onMarkerReviewChanged: (value) => markerReview = value,
          pointOfInterestLoader: pointOfInterestLoader,
          discoveryLoader: discoveryLoader,
          discoveryPreferencesLoader: discoveryPreferencesLoader,
        ),
      ),
    );
    final confirmed = routed;
    if (action != RouteReviewAction.confirm || confirmed == null) return null;
    // The options a rider confirms are the next new plan's default (#894).
    await planning.preferencesMemory?.remember(plan.preferences);
    return RidePlanOutcome(
      plan: plan,
      route: confirmed.withMarkerReview(markerReview ?? confirmed.markerReview),
    );
  }

  static Future<RouteReviewAction> show(
    BuildContext context, {
    required ImportedRoute route,
    required DistanceUnit distanceUnit,
    required BasemapConfiguration basemapConfiguration,
    double? distanceMeters,
    Duration? duration,
    double? twistinessScore,
    List<String> warnings = const [],
    RouteVerification? verification,
    ImportedRoute? previousRoute,
    ImportedRoute? comparisonRoute,
    bool canEditStops = false,
    bool canGenerateAlternative = false,
    bool showMarkerPlan = true,
    ValueChanged<MarkerPlanReview>? onMarkerReviewChanged,
    RouteReshapeCallback? onReshapeRoute,
    ValueChanged<ImportedRoute>? onRouteChanged,
    RouteAlternativeCallback? onGenerateAlternative,
    Future<BikerPlaceCatalogue> Function()? pointOfInterestLoader,
    Future<MotorcycleDiscoveryCatalogue> Function()? discoveryLoader,
    Future<DiscoveryLayerPreferences> Function()? discoveryPreferencesLoader,
  }) async {
    final ranges = _sharedRanges(context);
    return await Navigator.of(context).push<RouteReviewAction>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => RouteReviewScreen(
              route: route,
              distanceUnit: distanceUnit,
              basemapConfiguration: basemapConfiguration,
              distanceMeters: distanceMeters,
              duration: duration,
              twistinessScore: twistinessScore,
              warnings: warnings,
              verification: verification,
              previousRoute: previousRoute,
              comparisonRoute: comparisonRoute,
              canEditStops: canEditStops,
              sharedFuelRanges: ranges,
              canGenerateAlternative: canGenerateAlternative,
              showMarkerPlan: showMarkerPlan,
              onMarkerReviewChanged: onMarkerReviewChanged,
              onReshapeRoute: onReshapeRoute,
              onRouteChanged: onRouteChanged,
              onGenerateAlternative: onGenerateAlternative,
              pointOfInterestLoader: pointOfInterestLoader,
              discoveryLoader: discoveryLoader,
              discoveryPreferencesLoader: discoveryPreferencesLoader,
            ),
          ),
        ) ??
        RouteReviewAction.cancel;
  }

  @override
  State<RouteReviewScreen> createState() => _RouteReviewScreenState();
}

class _RouteReviewScreenState extends State<RouteReviewScreen> {
  static const _analyzer = RouteMarkerPlanAnalyzer();
  static const _reshapePreviewDelay = Duration(milliseconds: 450);

  late MarkerPlanReview _markerReview = widget.route.markerReview;
  late ImportedRoute _route = widget.route;
  late ImportedRoute _lastSuccessfulRoute = widget.route;
  late double? _distanceMeters = widget.distanceMeters;
  late Duration? _duration = widget.duration;
  late double? _twistinessScore = widget.twistinessScore;
  late List<String> _warnings = List.of(widget.warnings);
  late RouteVerification? _verification = widget.verification;
  BikeProfile? _storedBike;
  late final Future<void> _bikeReady;
  BikeProfile? get _bike => widget.bikeProfile ?? _storedBike;

  Future<void> _loadBike() async {
    if (widget.bikeProfile != null) return;
    try {
      final store = await BikeProfileStore.load();
      if (mounted && store.hasProfile) {
        setState(() => _storedBike = store.profile);
      }
    } on Object {
      // Missing local storage must not prevent reviewing an imported route.
    }
  }

  /// Apply local constraints to each routing request, keeping the rider's own
  /// switches separate so a country-specific exclusion isn't remembered abroad.
  Future<RidePlanRoute> _routePlan(
    RidePlanEditing planning,
    RidePlan plan,
    GeoPoint? location,
  ) async {
    await _bikeReady;
    if (!mounted) throw StateError('Route review closed.');
    final bike = _bike;
    if (bike == null) return planning.route(plan, location);
    final base = plan.preferences.withBikeProfile(bike);
    if (base.avoidMotorways) {
      return planning.route(plan.withPreferences(base), location);
    }
    final points =
        plan.controls(currentLocation: location)?.points ?? const <GeoPoint>[];
    final catalogue = await bundledRoadJurisdictions();
    if (!mounted) throw StateError('Route review closed.');
    final countries = {
      ...?_verification?.countryCodes,
      for (final point in points)
        ?catalogue
            .resolve(latitude: point.latitude, longitude: point.longitude)
            ?.countryCode,
    };
    final preferences = countries.any(bike.mustAvoidMotorwaysInCountry)
        ? base.copyWith(avoidMotorways: true)
        : base;
    return planning.route(plan.withPreferences(preferences), location);
  }

  final List<List<RouteShapingPoint>> _reshapeHistory = [];
  Timer? _reshapeTimer;
  int _reshapeGeneration = 0;
  String? _activeShapingPointId;
  String? _reshapeError;
  late bool _reshapeEnabled;
  bool _reshapeQueued = false;
  bool _reshaping = false;
  bool _generatingAlternative = false;
  int _shapeSequence = 0;
  BikerPlaceCatalogue _pointOfInterests = BikerPlaceCatalogue.empty;
  MotorcycleDiscoveryCatalogue _discoveries =
      const MotorcycleDiscoveryCatalogue([]);
  List<MotorcycleDiscoveryFeature> _nearbyDiscoveries = const [];
  Set<MotorcycleDiscoveryCategory> _enabledDiscoveryCategories = const {};
  bool _showDiscoveries = true;
  List<BikerPlace> _nearbyPointsOfInterest = const [];
  bool _showPointsOfInterest = true;
  bool _loadingPointsOfInterest = false;
  String? _pointOfInterestError;

  /// The plan on screen, in plan mode (#847). Null for a plain review.
  late RidePlan? _plan = widget.planning?.plan;

  /// Whether [_route] is the plan, routed. False while the plan still has to
  /// be routed or the last attempt failed, and confirming waits until it is.
  bool _planRouted = false;
  String? _planError;

  /// Whether the line on screen is still the route as it came, untouched by
  /// any edit (#892). The first edit re-plans it on roads.
  late bool _lineIsOriginal = widget.planning?.keepRouteUntilEdited ?? false;

  static const _coreAlternativeStyles = [
    RouteStyle.quickest,
    RouteStyle.flowing,
    RouteStyle.twisty,
  ];
  final Map<RouteStyle, RidePlanRoute> _styleAlternatives = {};
  final Set<RouteStyle> _loadingStyles = {};
  String? _alternativesFingerprint;
  int _alternativesGeneration = 0;

  String _fingerprintFor(RidePlan plan, GeoPoint? location) {
    final controls = plan.controls(currentLocation: location);
    final coords = controls == null
        ? 'unroutable'
        : [
            for (final p in controls.points)
              '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}',
          ].join(';');
    final prefs = plan.preferences;
    return '$coords|m:${prefs.avoidMotorways}|maj:${prefs.avoidMajorRoads}|'
        't:${prefs.avoidTolls}|f:${prefs.avoidFerries}|'
        'b:${prefs.bywaySurface.apiValue}|r:${prefs.roadSuitability.name}|'
        'u:${prefs.stayOnMainUrbanRoads}|bc:${_bike?.displacementClass.name}';
  }

  void _resetStyleAlternativesIfNeeded(String fingerprint) {
    if (_alternativesFingerprint == fingerprint) return;
    _alternativesFingerprint = fingerprint;
    _alternativesGeneration += 1;
    _styleAlternatives.clear();
    _loadingStyles.clear();
  }

  RidePlanRoute _currentAsPlanRoute() => RidePlanRoute(
    route: _route,
    distanceMeters: _distanceMeters ?? routeLengthMeters(_route),
    duration: _duration ?? _route.plannedDuration ?? Duration.zero,
    twistinessScore: _twistinessScore,
    warnings: _warnings,
    verification: _verification,
  );

  void _prefetchStyleAlternatives(
    RidePlan plan,
    GeoPoint? location,
    String fingerprint,
  ) {
    final planning = widget.planning;
    if (planning == null ||
        !planning.loadStyleAlternatives ||
        _lineIsOriginal ||
        plan.controls(currentLocation: location) == null) {
      return;
    }
    final generation = _alternativesGeneration;
    final missing = [
      for (final style in _coreAlternativeStyles)
        if (!_styleAlternatives.containsKey(style) &&
            !_loadingStyles.contains(style))
          style,
    ];
    if (missing.isEmpty) return;
    setState(() => _loadingStyles.addAll(missing));
    for (final style in missing) {
      unawaited(
        _routePlan(
              planning,
              plan.withPreferences(plan.preferences.copyWith(style: style)),
              location,
            )
            .then((result) {
              if (!mounted ||
                  generation != _alternativesGeneration ||
                  _alternativesFingerprint != fingerprint) {
                return;
              }
              setState(() {
                _styleAlternatives[style] = result;
                _loadingStyles.remove(style);
              });
            })
            .catchError((Object _) {
              if (!mounted || generation != _alternativesGeneration) return;
              setState(() => _loadingStyles.remove(style));
            }),
      );
    }
  }

  /// The other styles were routed without the line just drawn, so they are
  /// routed again through it.
  void _refreshStyleAlternativesAfterReshape(
    RidePlan plan,
    GeoPoint? location,
  ) {
    if (!(widget.planning?.loadStyleAlternatives ?? false)) return;
    final fingerprint = _fingerprintFor(plan, location);
    setState(() {
      _resetStyleAlternativesIfNeeded(fingerprint);
      _styleAlternatives[plan.preferences.style] = _currentAsPlanRoute();
      _loadingStyles.remove(plan.preferences.style);
    });
    _prefetchStyleAlternatives(plan, location, fingerprint);
  }

  void _selectRouteStyle(RouteStyle style) {
    final plan = _plan;
    if (plan == null || _reshapeQueued || _generatingAlternative) return;
    if (plan.preferences.style == style && _planRouted && !_lineIsOriginal) {
      return;
    }
    final updatedPlan = plan.withPreferences(
      plan.preferences.copyWith(style: style),
    );
    final fingerprint = _fingerprintFor(updatedPlan, _currentLocation);
    final cached = _alternativesFingerprint == fingerprint
        ? _styleAlternatives[style]
        : null;
    if (cached != null) {
      _reshapeTimer?.cancel();
      _reshapeGeneration += 1;
      setState(() {
        _plan = updatedPlan;
        _route = cached.route.withMarkerReview(_markerReview);
        _lastSuccessfulRoute = _route;
        _distanceMeters = cached.distanceMeters;
        _duration = cached.duration;
        _twistinessScore = cached.twistinessScore;
        _warnings = {...widget.warnings, ...cached.warnings}.toList();
        _verification = cached.verification;
        _planRouted = true;
        _reshaping = false;
        _planError = null;
        _lineIsOriginal = false;
        _nearbyPointsOfInterest = _pointOfInterests.nearRoute(_route.allPoints);
        _nearbyDiscoveries = _discoveriesNearRoute(
          _discoveries,
          _enabledDiscoveryCategories,
        );
      });
      widget.onPlanChanged?.call(updatedPlan);
      widget.onRouteChanged?.call(_route);
      return;
    }
    unawaited(_replan(updatedPlan));
  }

  void _selectRouteStyleById(String id) {
    final style = RouteStyle.values
        .where((candidate) => candidate.name == id)
        .firstOrNull;
    if (style != null) _selectRouteStyle(style);
  }

  /// A named place whose pin is being dragged on the map, and where it is now
  /// (#891). Counted as the plan's places are: start, stops, destination.
  ({int index, GeoPoint point})? _draggedPlace;

  /// A fix the host fetched on request, for a host whose position does not
  /// update on its own.
  GeoPoint? _acquiredLocation;

  /// The rider's position, for a start that follows them.
  GeoPoint? get _currentLocation =>
      widget.planning?.currentLocation?.value ?? _acquiredLocation;

  /// Asks the host for one fix, and plans from it when it comes.
  Future<void> _acquireLocation() async {
    final acquire = widget.planning?.acquireCurrentLocation;
    if (acquire == null) return;
    final point = await acquire();
    if (!mounted || point == null) return;
    _acquiredLocation = point;
    _onCurrentLocationChanged();
  }

  DistanceUnit get distanceUnit => widget.distanceUnit;
  BasemapConfiguration get basemapConfiguration => widget.basemapConfiguration;
  double? get distanceMeters => _distanceMeters;
  Duration? get duration => _duration;
  double? get twistinessScore => _twistinessScore;
  List<String> get warnings => _warnings;
  ImportedRoute? get previousRoute => widget.previousRoute;
  ImportedRoute? get comparisonRoute => widget.comparisonRoute;
  bool get canEditStops => widget.canEditStops || widget.planning != null;

  /// The route as reviewed so far. Everything downstream - the plan, the pins,
  /// the counts - reads this, so the map and the list can never disagree about
  /// which positions are still suggested.
  ImportedRoute get route => _route.withMarkerReview(_markerReview);

  @override
  void initState() {
    super.initState();
    _bikeReady = _loadBike();
    // Navigation is the default. Drawing places an opaque gesture surface over
    // the native map, so opening editable reviews in that mode made ordinary
    // drag-to-pan and pinch-to-zoom gestures appear broken.
    _reshapeEnabled = false;
    if (canEditStops && _reshapeCallback != null) {
      unawaited(_loadPointsOfInterest());
    }
    final planning = widget.planning;
    final plan = _plan;
    if (planning != null && plan != null) {
      planning.currentLocation?.addListener(_onCurrentLocationChanged);
      // A route that is already this plan, routed, can be confirmed as it is.
      // Anything else — a new plan, or a route whose waypoints are not the
      // plan's places — is routed now, so the line, the list and the drawn
      // adjustments all describe the same legs.
      _planRouted =
          planning.keepRouteUntilEdited ||
          (!planning.replanOnOpen && isRoutedPlan(widget.route, plan));
      if (!_planRouted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_replan(plan));
        });
      } else if (planning.loadStyleAlternatives && !_lineIsOriginal) {
        final fingerprint = _fingerprintFor(plan, _currentLocation);
        _alternativesFingerprint = fingerprint;
        _styleAlternatives[plan.preferences.style] = _currentAsPlanRoute();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _prefetchStyleAlternatives(plan, _currentLocation, fingerprint);
          }
        });
      }
    }
  }

  /// A fix arriving for a plan that was waiting for one.
  void _onCurrentLocationChanged() {
    final plan = _plan;
    if (!mounted ||
        plan == null ||
        _planRouted ||
        _reshaping ||
        !plan.startsAtCurrentLocation ||
        _currentLocation == null) {
      return;
    }
    unawaited(_replan(plan));
  }

  /// Routes [plan] and shows it, ignoring any answer a later edit overtakes.
  Future<void> _replan(RidePlan plan) async {
    final planning = widget.planning;
    if (planning == null) return;
    _reshapeTimer?.cancel();
    final generation = ++_reshapeGeneration;
    final location = _currentLocation;
    final fingerprint = _fingerprintFor(plan, location);
    _resetStyleAlternativesIfNeeded(fingerprint);
    final routable = plan.controls(currentLocation: location) != null;
    setState(() {
      _plan = plan;
      _activeShapingPointId = null;
      _reshapeQueued = false;
      _reshapeError = null;
      _planError = null;
      _planRouted = false;
      _reshaping = routable;
      _lineIsOriginal = false;
    });
    widget.onPlanChanged?.call(plan);
    if (!routable) {
      // An edit that starts from "your location" needs a fix to re-plan from;
      // ask for one, and plan when it comes.
      if (plan.startsAtCurrentLocation && _currentLocation == null) {
        unawaited(_acquireLocation());
      }
      return;
    }
    try {
      final result = await _routePlan(planning, plan, location);
      if (!mounted || generation != _reshapeGeneration) return;
      setState(() {
        _route = result.route.withMarkerReview(_markerReview);
        _lastSuccessfulRoute = _route;
        _distanceMeters = result.distanceMeters;
        _duration = result.duration;
        _twistinessScore = result.twistinessScore;
        _warnings = {...widget.warnings, ...result.warnings}.toList();
        // The geometry on screen is what was checked (#840).
        _verification = result.verification;
        _planRouted = true;
        if (_alternativesFingerprint == fingerprint) {
          _styleAlternatives[plan.preferences.style] = result;
          _loadingStyles.remove(plan.preferences.style);
        }
        _nearbyPointsOfInterest = _pointOfInterests.nearRoute(_route.allPoints);
        _nearbyDiscoveries = _discoveriesNearRoute(
          _discoveries,
          _enabledDiscoveryCategories,
        );
      });
      widget.onRouteChanged?.call(_route);
      _prefetchStyleAlternatives(plan, location, fingerprint);
    } on Object catch (error) {
      if (!mounted || generation != _reshapeGeneration) return;
      setState(() {
        _planError =
            'This plan could not be routed. '
            '${error is FormatException ? error.message : '$error'}';
      });
    } finally {
      if (mounted && generation == _reshapeGeneration) {
        setState(() => _reshaping = false);
      }
    }
  }

  bool _exporting = false;

  /// "Open route with": the plan's route, as it is on screen, to another
  /// navigation app or a GPX file (#895). It used to be reachable only after
  /// confirming, from the map's "Navigate or export route".
  Future<void> _openRouteWith() async {
    final coordinator = widget.planning?.exportCoordinator;
    if (coordinator == null || _exporting) return;
    final target = await NavigationExportSheet.show(context);
    if (target == null || !mounted) return;
    setState(() => _exporting = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final renderObject = context.findRenderObject();
    final origin = renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
    try {
      final result = await coordinator.export(
        target,
        route,
        sharePositionOrigin: origin,
      );
      messenger?.showSnackBar(SnackBar(content: Text(result.message)));
    } on Object catch (error) {
      messenger?.showSnackBar(
        SnackBar(content: Text('Could not open the route: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _setCoordinationMode(RidePlan plan, RideCoordinationMode mode) {
    final updated = plan.withCoordinationMode(mode);
    setState(() => _plan = updated);
    widget.onPlanChanged?.call(updated);
  }

  Future<void> _changeStart(RidePlan plan) async {
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: widget.planning!.searchService,
      title: 'Start from',
      offerCurrentLocation: true,
      currentLocationKnown: _currentLocation != null,
      currentPoint: _currentLocation,
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case PlaceSearchCurrentLocation():
        await _replan(plan.withStart(const CurrentLocationStart()));
      case PlaceSearchPlace(:final place):
        await _replan(plan.withStart(PlaceStart(place)));
    }
  }

  Future<void> _changeDestination(RidePlan plan) async {
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: widget.planning!.searchService,
      title: 'Where to?',
      currentPoint: _currentLocation,
    );
    if (choice is! PlaceSearchPlace || !mounted) return;
    await _replan(plan.withDestination(choice.place));
  }

  /// Saves a place on the plan - a stop, the destination, a start the rider
  /// chose, or a pin they dropped by dragging - as Home, Work or a name of their
  /// own (#937). Stays on the phone.
  Future<void> _savePlace(RidePlanPlace place) async {
    final saved = await PlaceMemoryActions.saveOnce(context, place);
    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Saved as ${saved.name}')));
  }

  Future<void> _addStop(RidePlan plan) async {
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: widget.planning!.searchService,
      title: 'Add a stop',
      currentPoint: _currentLocation,
    );
    if (choice is! PlaceSearchPlace || !mounted) return;
    await _replan(
      plan.addStop(choice.place, currentLocation: _currentLocation),
    );
  }

  /// "Navigate to fuel" on the plan (#951): stations for the rider's fuel
  /// along this route, ahead of the rider if they are on it, and the chosen
  /// one added on the leg nearest it, like a café added on the map.
  Future<void> _addFuelStop() async {
    final query = fuelStopQueryFor(
      routePath: RouteMarkerPlanAnalyzer.primaryRiddenPath(route),
      rider: _currentLocation,
    );
    if (query == null) return;
    final finder = await FuelStopFinder.shared();
    if (!mounted) return;
    final widerFinder = FuelStopFinder(
      catalogue: finder.catalogue,
      preference: finder.preference,
      fetchPrices: finder.fetchPrices,
      fetchChargers: finder.fetchChargers,
      rules: const FuelStopRankingRules(
        corridorMetres: 10000,
        lookAheadMetres: 160000,
        radiusMetres: 60000,
      ),
    );
    final chosen = await FuelStopSheet.show(
      context,
      search: finder.find(query),
      distanceUnit: distanceUnit,
      actionLabel: 'Add stop',
      preference: finder.preference.value,
      onSearchWider: () => widerFinder.find(query),
    );
    if (chosen == null || !mounted) return;
    await _recalculateEditedRoute(
      insertRouteWaypoint(route, fuelStopWaypoint(chosen)),
      failurePrefix: 'Could not route via ${chosen.label}.',
    );
  }

  Future<void> _addPlannedFuel(PlannedFuelStopPlan plan) async {
    if (_reshaping || _reshapeQueued || _generatingAlternative) return;
    final candidate = insertPlannedFuelStops(route, plan);
    await _recalculateEditedRoute(
      candidate,
      failurePrefix: 'Could not route via the planned fuel stops.',
    );
    if (!mounted || _planError != null || _reshapeError != null) return;
    // Actual road access can be much longer than the estimated detour.
    final progress = routeWaypointProgressMeters(_route);
    var previous = 0.0;
    for (var i = 1; i < progress.length; i++) {
      if (i < progress.length - 1 &&
          _route.waypoints[i].symbol != fuelStopSymbol) {
        continue;
      }
      if (progress[i] - previous > plan.safeRangeKm * 1000) {
        setState(
          () => _warnings = [
            ..._warnings,
            'The recalculated route exceeds the safe range between fuel stops. Review the fuel plan before riding.',
          ],
        );
        break;
      }
      previous = progress[i];
    }
  }

  /// The plan with [candidate]'s stops and adjustments: what a café or
  /// highlight added on the map becomes. The ends stay the plan's own, so a
  /// start that follows the rider keeps following them.
  RidePlan _planAdopting(RidePlan plan, ImportedRoute candidate) {
    final waypoints = candidate.waypoints;
    return plan.copyWith(
      stops: [
        for (final (index, waypoint)
            in waypoints.sublist(1, waypoints.length - 1).indexed)
          RidePlanPlace.fromWaypoint(
            waypoint,
            fallbackLabel: 'Stop ${index + 1}',
          ),
      ],
      shapingPoints: candidate.shapingPoints,
    );
  }

  /// Plan mode routes drawn adjustments through the plan, so they go to the
  /// router as non-stopping controls with the plan's stops and preferences.
  RouteReshapeCallback? get _reshapeCallback {
    final planning = widget.planning;
    if (planning == null) return widget.onReshapeRoute;
    return (candidate, shapingPoints) async {
      final plan = _plan!.withShapingPoints(shapingPoints);
      final result = await _routePlan(planning, plan, _currentLocation);
      return RouteReshapeResult(
        route: result.route,
        distanceMeters: result.distanceMeters,
        duration: result.duration,
        twistinessScore: result.twistinessScore,
        verification: result.verification,
      );
    };
  }

  /// Keeps the plan's adjustments with the route that is now on screen.
  void _adoptRouteShapingPoints(ImportedRoute route) {
    final plan = _plan;
    if (plan == null) return;
    final updated = plan.withShapingPoints(route.shapingPoints);
    _plan = updated;
    widget.onPlanChanged?.call(updated);
  }

  Future<void> _loadPointsOfInterest() async {
    setState(() {
      _loadingPointsOfInterest = true;
      _pointOfInterestError = null;
    });
    try {
      final catalogue =
          await (widget.pointOfInterestLoader?.call() ??
              BikerPlaceCatalogue.loadAsset());
      if (!mounted) return;
      setState(() {
        _pointOfInterests = catalogue;
        _nearbyPointsOfInterest = catalogue.nearRoute(route.allPoints);
      });
      // Loaded separately from the cafés on purpose. `_loadDiscoveryCatalogue`
      // in the map feature puts three loads in one `Future.wait`, so a failed
      // asset read takes the other two silently down with it; there is no
      // reason to repeat that here.
      await _loadDiscoveries();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _pointOfInterestError =
            'Points of interest could not be loaded. Route drawing still works. $error';
      });
    } finally {
      if (mounted) setState(() => _loadingPointsOfInterest = false);
    }
  }

  void _applyReview(MarkerPlanReview review) {
    setState(() => _markerReview = review);
    widget.onMarkerReviewChanged?.call(review);
  }

  Future<void> _generateAlternative() async {
    if (_reshapeQueued || _reshaping || _generatingAlternative) return;
    final callback = widget.onGenerateAlternative;
    if (callback == null) return;
    setState(() {
      _generatingAlternative = true;
      _reshapeError = null;
    });
    try {
      final alternative = await callback();
      if (!mounted) return;
      final updatedRoute = alternative.route;
      final updatedReview = updatedRoute.markerReview;
      setState(() {
        _route = updatedRoute;
        _lastSuccessfulRoute = updatedRoute;
        _markerReview = updatedReview;
        _distanceMeters = alternative.distanceMeters;
        _duration = alternative.duration;
        _twistinessScore = alternative.twistinessScore;
        _warnings = List.of(alternative.warnings);
        _verification = alternative.verification;
        _reshapeHistory.clear();
        _activeShapingPointId = null;
        _nearbyPointsOfInterest = _pointOfInterests.nearRoute(
          updatedRoute.allPoints,
        );
        _nearbyDiscoveries = _discoveriesNearRoute(
          _discoveries,
          _enabledDiscoveryCategories,
        );
      });
      widget.onMarkerReviewChanged?.call(updatedReview);
      widget.onRouteChanged?.call(updatedRoute);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            'Could not create another route. The current route is unchanged. '
            '$error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingAlternative = false);
    }
  }

  @override
  void dispose() {
    _reshapeTimer?.cancel();
    _reshapeGeneration += 1;
    widget.planning?.currentLocation?.removeListener(_onCurrentLocationChanged);
    super.dispose();
  }

  void _beginRouteReshape(RoutePreviewReshapeStart start) {
    if (_reshapeCallback == null) return;
    // A plan still waiting for its first route has no line to drag.
    if (_plan != null && !_planRouted) return;
    if (start.draggedPin case final pin?) {
      // A named place moves with the finger and is routed when it is let go;
      // the line under it is left alone (#891).
      final index = planPlacePinIndex(pin);
      if (_plan != null && index != null) {
        setState(() {
          _draggedPlace = (index: index, point: start.point);
          _reshapeError = null;
        });
      }
      return;
    }
    final current = route.shapingPoints;
    _reshapeHistory.add(List.unmodifiable(current));
    if (_reshapeHistory.length > 20) _reshapeHistory.removeAt(0);
    final existingIndex = start.shapingPointIndex;
    final updated =
        existingIndex != null &&
            existingIndex >= 0 &&
            existingIndex < current.length
        ? current
        : insertRouteShapingPoint(
            route,
            current,
            start.point,
            id: 'shape-${DateTime.now().microsecondsSinceEpoch}-${_shapeSequence++}',
          );
    final activeIndex =
        existingIndex ??
        updated.indexWhere(
          (point) => !current.any((existing) => existing.id == point.id),
        );
    if (activeIndex < 0 || activeIndex >= updated.length) return;
    setState(() {
      _activeShapingPointId = updated[activeIndex].id;
      _route = _route.withShapingPoints(updated);
      _reshapeError = null;
    });
  }

  void _updateRouteReshape(GeoPoint point) {
    if (_draggedPlace case final dragged?) {
      setState(() => _draggedPlace = (index: dragged.index, point: point));
      return;
    }
    final activeId = _activeShapingPointId;
    if (activeId == null) return;
    final updated = [
      for (final shapingPoint in route.shapingPoints)
        shapingPoint.id == activeId
            ? shapingPoint.movedTo(point)
            : shapingPoint,
    ];
    setState(() => _route = _route.withShapingPoints(updated));
    _queueReshape();
  }

  void _endRouteReshape() {
    if (_draggedPlace case final dragged?) {
      _draggedPlace = null;
      final plan = _plan;
      if (plan == null) return;
      // The places keep their order, so every drawn adjustment stays on the
      // leg it was drawn on.
      unawaited(
        _replan(
          plan.withPlaceMoved(
            dragged.index,
            dragged.point,
            currentLocation: _currentLocation,
          ),
        ),
      );
      return;
    }
    if (_activeShapingPointId == null) return;
    _activeShapingPointId = null;
    _queueReshape(immediate: true);
  }

  void _removeShapingPoint(String id) {
    _reshapeHistory.add(List.unmodifiable(route.shapingPoints));
    final updated = route.shapingPoints
        .where((point) => point.id != id)
        .toList(growable: false);
    setState(() {
      _route = _route.withShapingPoints(updated);
      _reshapeError = null;
    });
    _queueReshape(immediate: true);
  }

  void _undoReshape() {
    if (_reshapeHistory.isEmpty) return;
    final previous = _reshapeHistory.removeLast();
    setState(() {
      _route = _route.withShapingPoints(previous);
      _reshapeError = null;
    });
    _queueReshape(immediate: true);
  }

  void _queueReshape({bool immediate = false}) {
    final callback = _reshapeCallback;
    if (callback == null) return;
    _reshapeTimer?.cancel();
    final generation = ++_reshapeGeneration;
    setState(() => _reshapeQueued = true);
    _reshapeTimer = Timer(
      immediate ? Duration.zero : _reshapePreviewDelay,
      () async {
        _reshapeTimer = null;
        if (!mounted || generation != _reshapeGeneration) return;
        setState(() {
          _reshapeQueued = false;
          _reshaping = true;
          _reshapeError = null;
        });
        try {
          final location = _currentLocation;
          final result = await callback(route, route.shapingPoints);
          if (!mounted || generation != _reshapeGeneration) return;
          setState(() {
            _route = result.route.withMarkerReview(_markerReview);
            _lastSuccessfulRoute = _route;
            _nearbyPointsOfInterest = _pointOfInterests.nearRoute(
              _route.allPoints,
            );
            _distanceMeters = result.distanceMeters;
            _duration = result.duration;
            _twistinessScore = result.twistinessScore;
            if (_plan != null) {
              _adoptRouteShapingPoints(result.route);
              _planRouted = true;
              _lineIsOriginal = false;
            }
            _verification = result.verification;
          });
          widget.onRouteChanged?.call(_route);
          if (_plan case final plan?) {
            _refreshStyleAlternativesAfterReshape(plan, location);
          }
        } on Object catch (error) {
          if (!mounted || generation != _reshapeGeneration) return;
          setState(() {
            _route = _lastSuccessfulRoute;
            if (_plan != null) _adoptRouteShapingPoints(_lastSuccessfulRoute);
            _reshapeError =
                'The route could not be reshaped. The last road route is still '
                'shown and unchanged. $error';
          });
        } finally {
          if (mounted && generation == _reshapeGeneration) {
            setState(() => _reshaping = false);
          }
        }
      },
    );
  }

  /// The discovery layers, filtered to the rider's enabled categories and to
  /// the corridor of the route being reviewed.
  Future<void> _loadDiscoveries() async {
    try {
      final catalogue =
          await (widget.discoveryLoader?.call() ??
              MotorcycleDiscoveryCatalogue.loadAsset());
      final preferences =
          await (widget.discoveryPreferencesLoader?.call() ??
              DiscoveryLayerPreferences.load());
      if (!mounted) return;
      setState(() {
        _discoveries = catalogue;
        _enabledDiscoveryCategories = {...preferences.categories};
        _nearbyDiscoveries = _discoveriesNearRoute(
          catalogue,
          _enabledDiscoveryCategories,
        );
      });
    } on Object catch (error) {
      if (!mounted) return;
      // Said, not swallowed. The cafés and the route drawing are unaffected.
      setState(() {
        _pointOfInterestError =
            'Discovery layers could not be loaded. Route drawing still works. '
            '$error';
      });
    }
  }

  List<MotorcycleDiscoveryFeature> _discoveriesNearRoute(
    MotorcycleDiscoveryCatalogue catalogue,
    Set<MotorcycleDiscoveryCategory> categories,
  ) {
    final points = route.allPoints;
    if (points.isEmpty || categories.isEmpty) {
      return const <MotorcycleDiscoveryFeature>[];
    }
    var west = points.first.longitude;
    var east = west;
    var south = points.first.latitude;
    var north = south;
    for (final point in points.skip(1)) {
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
    }
    // The same padding free roam uses, so the two surfaces show the same
    // features for the same route rather than differing at the edges.
    const paddingDegrees = 0.6;
    return catalogue.visible(
      categories: categories,
      west: west - paddingDegrees,
      south: south - paddingDegrees,
      east: east + paddingDegrees,
      north: north + paddingDegrees,
    );
  }

  Future<void> _showPointOfInterest(BikerPlace place) async {
    if (_reshaping || _reshapeQueued || _reshapeCallback == null) return;
    final alreadyAdded = route.waypoints.any(
      (waypoint) => _sameMapPoint(waypoint.point, place.point),
    );
    final add = await showModalBottomSheet<bool>(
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3, right: 12),
                    child: Icon(Icons.local_cafe, color: Color(0xFFF97316)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: Theme.of(sheetContext).textTheme.titleLarge,
                        ),
                        if (place.address.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(place.address),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          place.source,
                          style: const TextStyle(
                            color: TecColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // A way out that is not "act on it" (#592).
                  const SheetCloseButton(),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: Key('add-point-of-interest-${place.id}'),
                onPressed: alreadyAdded
                    ? null
                    : () => Navigator.of(sheetContext).pop(true),
                icon: Icon(
                  alreadyAdded ? Icons.check : Icons.add_location_alt_outlined,
                ),
                label: Text(
                  alreadyAdded ? 'Already on this route' : 'Add as waypoint',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (add != true || !mounted) return;
    final candidate = insertRouteWaypoint(
      route,
      RouteWaypoint(
        point: place.point,
        name: place.name,
        description: [
          if (place.address.isNotEmpty) place.address,
          place.source,
        ].join(' · '),
        symbol: 'Restaurant',
      ),
    );
    await _recalculateEditedRoute(
      candidate,
      failurePrefix: 'Could not route via ${place.name}.',
    );
  }

  /// Adds a discovery highlight as an ordered stop, the same way a café is
  /// added — the point of showing the layers here is that this is where a stop
  /// gets chosen (#578).
  Future<void> _showDiscoveryFeature(MotorcycleDiscoveryFeature feature) async {
    if (_reshaping || _reshapeQueued || _reshapeCallback == null) return;
    final add = await showModalBottomSheet<bool>(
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3, right: 12),
                    child: Icon(Icons.route, color: Color(0xFF8CD98C)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature.name,
                          style: Theme.of(sheetContext).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(feature.category.label),
                        const SizedBox(height: 4),
                        // Carried through rather than dropped: a highlight is
                        // a suggestion with a caveat, and the caveat is the
                        // half a rider needs before routing through it.
                        Text(
                          feature.warning,
                          style: const TextStyle(
                            color: TecColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // A way out that is not "act on it" (#592).
                  const SheetCloseButton(),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: Key('review-add-discovery-${feature.id}'),
                onPressed: () => Navigator.of(sheetContext).pop(true),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add as a stop'),
              ),
            ],
          ),
        ),
      ),
    );
    if (add != true || !mounted) return;
    final candidate = insertRouteWaypoint(
      route,
      RouteWaypoint(
        point: feature.anchor,
        name: feature.name,
        description: '${feature.category.label} · ${feature.warning}',
        symbol: 'Scenic Area',
      ),
    );
    await _recalculateEditedRoute(
      candidate,
      failurePrefix: 'Could not route via ${feature.name}.',
    );
  }

  Future<void> _removeWaypoint(int index) async {
    if (_reshaping || _reshapeQueued || _reshapeCallback == null) return;
    final waypoint = route.waypoints[index];
    final candidate = removeRouteWaypoint(route, index);
    await _recalculateEditedRoute(
      candidate,
      failurePrefix: 'Could not remove ${waypoint.name ?? 'that waypoint'}.',
    );
  }

  Future<void> _recalculateEditedRoute(
    ImportedRoute candidate, {
    required String failurePrefix,
  }) async {
    // On the plan surface a stop added on the map is a plan edit like any
    // other: the plan takes the stop and its leg, and is routed as a whole.
    if (_plan case final plan?) {
      await _replan(_planAdopting(plan, candidate));
      return;
    }
    final callback = widget.onReshapeRoute;
    if (callback == null) return;
    _reshapeTimer?.cancel();
    _reshapeGeneration += 1;
    final previous = route;
    setState(() {
      _activeShapingPointId = null;
      _route = candidate;
      _reshaping = true;
      _reshapeQueued = false;
      _reshapeError = null;
    });
    try {
      final result = await callback(candidate, candidate.shapingPoints);
      if (!mounted) return;
      setState(() {
        _route = result.route.withMarkerReview(_markerReview);
        _lastSuccessfulRoute = _route;
        _nearbyPointsOfInterest = _pointOfInterests.nearRoute(_route.allPoints);
        _distanceMeters = result.distanceMeters;
        _duration = result.duration;
        _twistinessScore = result.twistinessScore;
        _verification = result.verification;
      });
      widget.onRouteChanged?.call(_route);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _route = previous;
        _reshapeError =
            '$failurePrefix The previous route is unchanged. $error';
      });
    } finally {
      if (mounted) setState(() => _reshaping = false);
    }
  }

  BikerPlace? _pointOfInterestForPin(RoutePreviewPin pin) {
    final id = pin.id;
    if (id == null) return null;
    return _pointOfInterests.places
        .where((place) => 'poi-${place.id}' == id)
        .firstOrNull;
  }

  MotorcycleDiscoveryFeature? _discoveryForPin(RoutePreviewPin pin) {
    final id = pin.id;
    if (id == null) return null;
    return _discoveries.features
        .where((feature) => 'discovery-${feature.id}' == id)
        .firstOrNull;
  }

  void _reject(MarkerPlanPoint point) =>
      _applyReview(_markerReview.rejecting(point.toReviewPoint()));

  void _restore(String id) => _applyReview(_markerReview.restoring(id));

  Future<void> _addMissedJunction() async {
    final candidates = _analyzer.candidates(route);
    if (candidates.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'No further junctions were found on this route to add.',
          ),
        ),
      );
      return;
    }
    final chosen = await showModalBottomSheet<MarkerPlanCandidate>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          key: const Key('marker-plan-candidates'),
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              'Add a marking position',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Junctions on this route the detector did not suggest. Adding one '
              'does not start marker mode; it only offers the position.',
              style: TextStyle(color: TecColors.textMuted),
            ),
            const SizedBox(height: 6),
            for (final candidate in candidates)
              ListTile(
                key: Key('marker-plan-add-${candidate.id}'),
                dense: true,
                leading: const Icon(Icons.add_location_alt_outlined),
                title: Text(candidate.label),
                onTap: () => Navigator.of(sheetContext).pop(candidate),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    _applyReview(_markerReview.adding(chosen.toReviewPoint()));
  }

  @override
  Widget build(BuildContext context) {
    final route = this.route;
    final previewPaths = route.paths
        .map((path) => path.points)
        .where((points) => points.isNotEmpty)
        .toList(growable: false);
    final routeSegments = route.paths
        .map((path) => path.points.map(_latLng).toList(growable: false))
        .where((points) => points.isNotEmpty)
        .toList(growable: false);
    final comparisonPreviewPaths = comparisonRoute?.paths
        .map((path) => path.points)
        .where((points) => points.isNotEmpty)
        .toList(growable: false);
    final comparisonSegments = comparisonRoute?.paths
        .map((path) => path.points.map(_latLng).toList(growable: false))
        .where((points) => points.isNotEmpty)
        .toList(growable: false);
    final reviewWaypoints = _reviewWaypoints(route);
    final backups = route.waypoints.map(fuelBackupFor).nonNulls.toList();
    final plan = _plan;
    // On the plan surface the pins are the plan's places, so a dragged or
    // added stop is where the rider put it while its route is calculated.
    final placePinPoints =
        plan
            ?.controls(currentLocation: _currentLocation)
            ?.namedPlaces
            .map((place) => place.point)
            .toList(growable: false) ??
        reviewWaypoints
            .map((waypoint) => waypoint.point)
            .toList(growable: false);
    // A drop-off group's leader plans marker positions, wherever the route
    // came from; choosing that mode on the plan surface brings the plan in.
    final showMarkerPlan =
        widget.showMarkerPlan ||
        (plan?.coordinationMode.usesSecondBikeDropOff ?? false);
    final markerPlan = showMarkerPlan
        ? _analyzer.analyze(route)
        : const RouteMarkerPlan(points: []);
    final visiblePointsOfInterest = canEditStops && _showPointsOfInterest
        ? _nearbyPointsOfInterest
        : const <BikerPlace>[];
    final pointOfInterestPins = visiblePointsOfInterest
        .map(
          (place) => RoutePreviewPin(
            id: 'poi-${place.id}',
            label: place.name,
            point: place.point,
            kind: 'poi',
            interactive: true,
            includeInFraming: false,
          ),
        )
        .toList(growable: false);
    final visibleDiscoveries = canEditStops && _showDiscoveries
        ? _nearbyDiscoveries
        : const <MotorcycleDiscoveryFeature>[];
    final discoveryPins = visibleDiscoveries
        .map(
          (feature) => RoutePreviewPin(
            id: 'discovery-${feature.id}',
            label: feature.name,
            point: feature.anchor,
            kind: 'discovery',
            interactive: true,
            includeInFraming: false,
          ),
        )
        .toList(growable: false);
    final allPoints = [
      ...?comparisonSegments?.expand((points) => points),
      ...routeSegments.expand((points) => points),
      ...reviewWaypoints.map((waypoint) => _latLng(waypoint.point)),
    ];
    final effectiveDistance = distanceMeters ?? routeLengthMeters(route);
    final materialWarning = materialRouteChangeWarning(
      previousRoute,
      route,
      distanceUnit,
    );
    final visibleWarnings = [
      ...warnings.where((warning) => warning.trim().isNotEmpty),
      ...?_verification?.notices(distanceUnit),
      ?materialWarning,
    ];
    final formatter = MeasurementFormatter(distanceUnit);
    final maneuverCount = const NavigationGuidancePlanner()
        .instructions(route)
        .length;

    final ridingDuration = duration ?? _route.plannedDuration;
    final calibratedDuration = ridingDuration == null
        ? null
        : ridingDuration *
              (EtaCalibrationScope.of(context)?.factorFor(_route) ?? 1);

    // The answer to "is this the ride I want", and then the button that says yes.
    // Together, at the bottom, where a thumb is: the button used to be a small
    // word at the end of a row of small words at the top.
    final summary = plan != null && !_planRouted
        ? null
        : Wrap(
            key: const Key('route-review-summary-strip'),
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SummaryItem(
                icon: Icons.route,
                label: formatter.distance(effectiveDistance),
              ),
              if (duration != null && calibratedDuration != null)
                _SummaryItem(
                  icon: Icons.schedule,
                  label: _durationLabel(calibratedDuration),
                ),
              // The same score and thresholds the web planner uses for the same
              // geometry (#46, #182), in words only: degrees per kilometre
              // means nothing to a rider choosing a road.
              // The same score and thresholds the web planner uses for the same
              // geometry (#46, #182), in words only on the summary strip; the
              // side-by-side Direct / Flowing / Twisty cards show °/km metrics.
              _SummaryItem(
                icon: Icons.moving,
                label: _twistinessWordLabel(
                  twistinessScore ??
                      RouteTwistiness.score(
                        previewPaths
                            .expand((points) => points)
                            .toList(growable: false),
                        distanceMeters: effectiveDistance,
                      ),
                ),
              ),
            ],
          );
    final confirm = FilledButton.icon(
      key: const Key('confirm-reviewed-route'),
      onPressed:
          _reshapeQueued ||
              _reshaping ||
              _generatingAlternative ||
              (plan != null && !_planRouted)
          ? null
          : () => Navigator.of(context).pop(RouteReviewAction.confirm),
      icon: const Icon(Icons.check),
      label: Text(
        plan == null ? 'Confirm' : widget.planning!.confirmLabel(plan),
      ),
    );
    final calibrationFactor =
        EtaCalibrationScope.of(context)?.factorFor(_route) ?? 1.0;
    final alternativeMapLines = _buildAlternativeMapLines(
      context,
      plan,
      calibrationFactor,
    );
    Widget styleChoices(RidePlan plan) => _RouteStyleAlternativesStrip(
      selectedStyle: plan.preferences.style,
      alternatives: _styleAlternatives,
      hasMapAlternatives: alternativeMapLines.length > 1,
      loadingStyles: _loadingStyles,
      currentRoute: _planRouted ? _currentAsPlanRoute() : null,
      distanceUnit: distanceUnit,
      calibrationFactor: calibrationFactor,
      enabled: !_reshapeQueued && !_generatingAlternative,
      onSelectStyle: _selectRouteStyle,
    );

    final allAlternativePoints = [
      for (final alt in alternativeMapLines)
        if (!alt.selected)
          for (final seg in alt.paths)
            for (final point in seg) _latLng(point),
    ];
    final combinedBoundsPoints = [...allPoints, ...allAlternativePoints];
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    // A phone held sideways has no height to share between the map and the
    // details. A tablet does.
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final sideBySide = landscape && viewportHeight < 500;
    final alternativesAboveItinerary =
        (widget.planning?.loadStyleAlternatives ?? false) &&
        viewportHeight >= 640;
    final hasSecondaryActions =
        widget.canGenerateAlternative ||
        (canEditStops && plan == null) ||
        (plan != null && widget.planning!.exportCoordinator != null);

    return Scaffold(
      bottomNavigationBar: Material(
        color: TecColors.surface1,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: landscape
                ? Row(
                    children: [
                      Expanded(child: summary ?? const SizedBox.shrink()),
                      const SizedBox(width: 16),
                      confirm,
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (summary != null) ...[
                        summary,
                        const SizedBox(height: 12),
                      ],
                      confirm,
                    ],
                  ),
          ),
        ),
      ),
      appBar: AppBar(
        title: Tooltip(
          message: route.name,
          child: Text(
            route.name,
            key: const Key('route-review-title'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        leading: IconButton(
          key: const Key('cancel-reviewed-route'),
          tooltip: 'Cancel route review',
          onPressed: () => Navigator.of(context).pop(RouteReviewAction.cancel),
          icon: const Icon(Icons.close),
        ),
        bottom: !hasSecondaryActions
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: SizedBox(
                  key: const Key('route-review-actions'),
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (widget.canGenerateAlternative)
                        TextButton.icon(
                          key: const Key('generate-another-route'),
                          onPressed:
                              _reshapeQueued ||
                                  _reshaping ||
                                  _generatingAlternative ||
                                  widget.onGenerateAlternative == null
                              ? null
                              : _generateAlternative,
                          icon: _generatingAlternative
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: Text(
                            _generatingAlternative ? 'Creating…' : 'Another',
                          ),
                        ),
                      // The plan surface edits its stops in place; returning to a
                      // form to do it lost everything drawn on the map (#847).
                      if (canEditStops && plan == null)
                        TextButton.icon(
                          key: const Key('edit-reviewed-route'),
                          onPressed: _generatingAlternative
                              ? null
                              : () => Navigator.of(
                                  context,
                                ).pop(RouteReviewAction.edit),
                          icon: const Icon(Icons.edit_location_alt_outlined),
                          label: const Text('Change loop'),
                        ),
                      // Another app or a GPX file, straight from the plan (#895).
                      // It hands over the route on screen and leaves the plan open,
                      // so the rider can still confirm it here, or not.
                      if (plan != null &&
                          widget.planning!.exportCoordinator != null)
                        TextButton.icon(
                          key: const Key('ride-plan-open-with'),
                          onPressed:
                              _reshapeQueued ||
                                  _reshaping ||
                                  _generatingAlternative ||
                                  _exporting ||
                                  !_planRouted
                              ? null
                              : () => unawaited(_openRouteWith()),
                          icon: _exporting
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.ios_share_outlined),
                          label: const Text('Open with'),
                        ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
      ),
      body: SafeArea(
        // A Flex that turns rather than a Row or a Column, so that the map is
        // not built again when the phone is.
        child: Flex(
          key: const Key('route-review-body'),
          direction: sideBySide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: TecColors.background,
                      child: allPoints.isEmpty
                          ? const Center(child: Text('No route to review yet.'))
                          : basemapConfiguration.usesMapLibre
                          ? ResolvedRouteMapPreview(
                              key: const Key('route-review-map'),
                              paths: previewPaths,
                              referencePaths:
                                  comparisonPreviewPaths ?? const [],
                              alternativeLines: alternativeMapLines,
                              onAlternativeTap: plan == null
                                  ? null
                                  : _selectRouteStyleById,
                              pins: placePinPoints.indexed
                                  .map(
                                    (entry) => RoutePreviewPin(
                                      id: plan == null
                                          ? null
                                          : '$planPlacePinPrefix${entry.$1}',
                                      point: _draggedPlace?.index == entry.$1
                                          ? _draggedPlace!.point
                                          : entry.$2,
                                      kind: entry.$1 == 0
                                          ? 'start'
                                          : 'waypoint',
                                      // A plan's start, stops and destination can
                                      // be dragged while drawing (#891).
                                      draggable: plan != null,
                                    ),
                                  )
                                  .followedBy(
                                    markerPlan.points.map(
                                      (point) => RoutePreviewPin(
                                        point: point.position,
                                        kind: switch (point.kind) {
                                          MarkerPlanPointKind.likelyMarker =>
                                            'marker',
                                          MarkerPlanPointKind.safetyReview =>
                                            'safety',
                                          MarkerPlanPointKind.musterPoint =>
                                            'muster',
                                        },
                                      ),
                                    ),
                                  )
                                  .followedBy(
                                    route.shapingPoints.map(
                                      (point) => RoutePreviewPin(
                                        point: point.point,
                                        kind: 'shape',
                                      ),
                                    ),
                                  )
                                  .followedBy(
                                    backups.map(
                                      (backup) => RoutePreviewPin(
                                        point: backup.point,
                                        kind: 'fuel-backup',
                                        label: 'Backup · ${backup.name}',
                                        interactive: true,
                                      ),
                                    ),
                                  )
                                  .followedBy(pointOfInterestPins)
                                  .followedBy(discoveryPins)
                                  .toList(growable: false),
                              basemapConfiguration: basemapConfiguration,
                              fitPadding: routeReviewMapFitPadding,
                              reshapeEnabled: _reshapeEnabled,
                              onPinTap: (pin) {
                                if (pin.kind == 'fuel-backup') {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(pin.label!)),
                                  );
                                  return;
                                }
                                final place = _pointOfInterestForPin(pin);
                                if (place != null) {
                                  unawaited(_showPointOfInterest(place));
                                  return;
                                }
                                final feature = _discoveryForPin(pin);
                                if (feature != null) {
                                  unawaited(_showDiscoveryFeature(feature));
                                }
                              },
                              onReshapeStart: _beginRouteReshape,
                              onReshapeUpdate: _updateRouteReshape,
                              onReshapeEnd: _endRouteReshape,
                            )
                          : FlutterMap(
                              key: const Key('route-review-map'),
                              options: MapOptions(
                                initialCameraFit:
                                    combinedBoundsPoints.length > 1
                                    ? CameraFit.bounds(
                                        bounds: LatLngBounds.fromPoints(
                                          combinedBoundsPoints,
                                        ),
                                        padding: routeReviewMapFitPadding,
                                      )
                                    : null,
                                initialCenter: combinedBoundsPoints.first,
                                initialZoom: combinedBoundsPoints.length > 1
                                    ? 12
                                    : 15,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.all,
                                ),
                              ),
                              children: [
                                if (basemapConfiguration.usesLegacyRaster)
                                  TileLayer(
                                    urlTemplate:
                                        basemapConfiguration.urlTemplate,
                                    userAgentPackageName:
                                        'me.osholt.ride_relay',
                                    maxNativeZoom:
                                        basemapConfiguration.maximumNativeZoom,
                                  ),
                                if (comparisonSegments?.any(
                                      (points) => points.length >= 2,
                                    ) ??
                                    false)
                                  PolylineLayer(
                                    key: const Key(
                                      'route-review-original-line',
                                    ),
                                    polylines: [
                                      for (final points in comparisonSegments!)
                                        if (points.length >= 2)
                                          Polyline(
                                            points: points,
                                            color: const Color(0xFFB8C0CC),
                                            strokeWidth: 5,
                                            pattern: StrokePattern.dashed(
                                              segments: const [10, 8],
                                            ),
                                          ),
                                    ],
                                  ),
                                if (alternativeMapLines.any(
                                  (alt) => !alt.selected,
                                ))
                                  PolylineLayer(
                                    key: const Key(
                                      'route-review-alternative-lines',
                                    ),
                                    polylines: [
                                      for (final alt in alternativeMapLines)
                                        if (!alt.selected)
                                          for (final seg in alt.paths)
                                            if (seg.length >= 2)
                                              Polyline(
                                                points: seg
                                                    .map(_latLng)
                                                    .toList(growable: false),
                                                color: const Color(0xCC7A8A9E),
                                                strokeWidth: 4.5,
                                                borderColor: const Color(
                                                  0xFF10151C,
                                                ),
                                                borderStrokeWidth: 1.5,
                                              ),
                                    ],
                                  ),
                                if (routeSegments.any(
                                  (points) => points.length >= 2,
                                ))
                                  PolylineLayer(
                                    polylines: [
                                      for (final points in routeSegments)
                                        if (points.length >= 2)
                                          Polyline(
                                            points: points,
                                            color: const Color(0xFF3478F6),
                                            strokeWidth: 6,
                                            borderColor: const Color(
                                              0xFF10151C,
                                            ),
                                            borderStrokeWidth: 2,
                                          ),
                                    ],
                                  ),
                                if (backups.isNotEmpty)
                                  MarkerLayer(
                                    markers: [
                                      for (final backup in backups)
                                        Marker(
                                          point: _latLng(backup.point),
                                          child: Tooltip(
                                            message: 'Backup · ${backup.name}',
                                            child: const Icon(
                                              Icons.local_gas_station,
                                              color: TecColors.caution,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                if (reviewWaypoints.isNotEmpty)
                                  MarkerLayer(
                                    key: const Key('route-review-waypoints'),
                                    // Upright however the map is turned; the number
                                    // inside the pin must stay readable (#935).
                                    rotate: true,
                                    markers: reviewWaypoints.indexed
                                        .map(
                                          (entry) => Marker(
                                            point: _latLng(entry.$2.point),
                                            width: 42,
                                            height: 42,
                                            child: Semantics(
                                              label: _waypointLabel(
                                                entry.$1,
                                                reviewWaypoints.length,
                                                entry.$2,
                                              ),
                                              child: Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  const Icon(
                                                    Icons.location_on,
                                                    color: Color(0xFFFFC857),
                                                    size: 40,
                                                  ),
                                                  Positioned(
                                                    top: 8,
                                                    child: Text(
                                                      '${entry.$1 + 1}',
                                                      style: const TextStyle(
                                                        color: Color(
                                                          0xFF10151C,
                                                        ),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                  ),
                                Builder(
                                  builder: (context) {
                                    final camera = MapCamera.of(context);
                                    final bounds = camera.visibleBounds;
                                    final pins = visibleRoutePreviewPins(
                                      [
                                        ...pointOfInterestPins,
                                        ...discoveryPins,
                                      ],
                                      zoom: camera.zoom,
                                      tileSize: 256,
                                      viewport: [
                                        GeoPoint(
                                          latitude: bounds.south,
                                          longitude: bounds.west,
                                        ),
                                        GeoPoint(
                                          latitude: bounds.north,
                                          longitude: bounds.east,
                                        ),
                                      ],
                                    );
                                    return MarkerLayer(
                                      key: const Key(
                                        'route-review-points-of-interest',
                                      ),
                                      markers: pins
                                          .map(
                                            (pin) => Marker(
                                              point: _latLng(pin.point),
                                              width: 40,
                                              height: 40,
                                              child: Semantics(
                                                button: true,
                                                label:
                                                    'Add ${pin.label} as a waypoint',
                                                child: GestureDetector(
                                                  key: Key(
                                                    pin.kind == 'poi'
                                                        ? 'route-point-of-interest-${pin.id!.substring(4)}'
                                                        : 'route-${pin.id}',
                                                  ),
                                                  onTap: () {
                                                    final place =
                                                        _pointOfInterestForPin(
                                                          pin,
                                                        );
                                                    if (place != null) {
                                                      unawaited(
                                                        _showPointOfInterest(
                                                          place,
                                                        ),
                                                      );
                                                    }
                                                    final feature =
                                                        _discoveryForPin(pin);
                                                    if (feature != null) {
                                                      unawaited(
                                                        _showDiscoveryFeature(
                                                          feature,
                                                        ),
                                                      );
                                                    }
                                                  },
                                                  child: Tooltip(
                                                    message: pin.label ?? '',
                                                    child: Icon(
                                                      pin.kind == 'poi'
                                                          ? Icons.local_cafe
                                                          : Icons.route,
                                                      color: const Color(
                                                        0xFFF97316,
                                                      ),
                                                      size: 30,
                                                      shadows: const [
                                                        Shadow(
                                                          color: Color(
                                                            0xFF10151C,
                                                          ),
                                                          blurRadius: 4,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(growable: false),
                                    );
                                  },
                                ),
                                if (markerPlan.points.isNotEmpty)
                                  MarkerLayer(
                                    key: const Key('route-review-marker-plan'),
                                    markers: markerPlan.points
                                        .take(500)
                                        .map(
                                          (point) => Marker(
                                            point: _latLng(point.position),
                                            width: 38,
                                            height: 38,
                                            child: Tooltip(
                                              message: point.label,
                                              child: Icon(
                                                _markerPlanIcon(point),
                                                color: _markerPlanColor(
                                                  point.kind,
                                                ),
                                                size: 32,
                                                shadows: const [
                                                  Shadow(
                                                    color: Color(0xFF10151C),
                                                    blurRadius: 4,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                  ),
                                if (alternativeMapLines.length > 1)
                                  MarkerLayer(
                                    key: const Key(
                                      'route-review-alternative-pills',
                                    ),
                                    rotate: true,
                                    markers: [
                                      for (final alt in alternativeMapLines)
                                        if (alt.anchorPoint case final anchor?)
                                          Marker(
                                            point: _latLng(anchor),
                                            width: 132,
                                            height: 32,
                                            child: Center(
                                              child: Material(
                                                key: Key(
                                                  'map-alternative-pill-${alt.id}',
                                                ),
                                                color: alt.selected
                                                    ? const Color(0xF23478F6)
                                                    : const Color(0xE6182029),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                  side: BorderSide(
                                                    color: alt.selected
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF7A8A9E,
                                                          ),
                                                    width: alt.selected
                                                        ? 1.5
                                                        : 1,
                                                  ),
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: InkWell(
                                                  onTap: () =>
                                                      _selectRouteStyleById(
                                                        alt.id,
                                                      ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    child: Text(
                                                      alt.label,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: alt.selected
                                                            ? Colors.white
                                                            : TecColors.text,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                    ],
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  if (plan != null) ...[
                    if (alternativesAboveItinerary) ...[
                      styleChoices(plan),
                      const SizedBox(height: 10),
                    ],
                    RidePlanItinerary(
                      plan: plan,
                      lineIsOriginal: _lineIsOriginal,
                      currentLocationKnown: _currentLocation != null,
                      // Edits stay possible while a route is calculated: the
                      // newest edit wins and an overtaken answer is dropped.
                      busy: _reshapeQueued || _generatingAlternative,
                      onChangeStart: () => unawaited(_changeStart(plan)),
                      onChangeDestination: () =>
                          unawaited(_changeDestination(plan)),
                      onAddStop: () => unawaited(_addStop(plan)),
                      onSavePlace: (place) => unawaited(_savePlace(place)),
                      onMoveStop: (from, to) => unawaited(
                        _replan(
                          plan.moveStop(
                            from,
                            to,
                            currentLocation: _currentLocation,
                          ),
                        ),
                      ),
                      onRemoveStop: (index) =>
                          unawaited(_replan(plan.removeStop(index))),
                    ),
                    if (_planError case final error?) ...[
                      const SizedBox(height: 8),
                      _WarningCard(warning: error),
                    ],
                    if (widget.planning!.offerCoordinationChoice) ...[
                      const SizedBox(height: 10),
                      RidePlanPartySelector(
                        mode: plan.coordinationMode,
                        onChanged: (mode) => _setCoordinationMode(plan, mode),
                      ),
                    ],
                    if (!alternativesAboveItinerary) ...[
                      const SizedBox(height: 10),
                      styleChoices(plan),
                    ],
                    const SizedBox(height: 10),
                    Material(
                      color: TecColors.surface1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(TecRadius.card),
                        side: const BorderSide(color: TecColors.hairline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          key: const Key('ride-plan-preferences'),
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            14,
                            0,
                            14,
                            14,
                          ),
                          title: Text(
                            'Route options',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Text(
                            plan.preferences.summary,
                            style: const TextStyle(color: TecColors.textMuted),
                          ),
                          children: [
                            RoutePreferencesPanel(
                              preferences: plan.preferences,
                              showStyleField: false,
                              enabled:
                                  !_reshapeQueued && !_generatingAlternative,
                              onChanged: (preferences) => unawaited(
                                _replan(plan.withPreferences(preferences)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // A fuel stop or charger along this route (#951). Hidden
                    // when the destination itself is already a fuel or charging
                    // stop.
                    if (!isFuelOrChargerDestination(plan.destination)) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FuelStopButton(
                          onPressed: _reshapeQueued || _generatingAlternative
                              ? null
                              : () => unawaited(_addFuelStop()),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                  if (plan == null || _planRouted)
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        // "2 route points" under a curvy line read as two
                        // points of geometry (#626). The plan says what it means.
                        _SummaryItem(
                          icon: Icons.pin_drop_outlined,
                          label: plan == null
                              ? '${reviewWaypoints.length} route point${reviewWaypoints.length == 1 ? '' : 's'}'
                              : plan.stops.isEmpty
                              ? 'No stops'
                              : '${plan.stops.length} stop${plan.stops.length == 1 ? '' : 's'}',
                        ),
                        if (maneuverCount > 0)
                          _SummaryItem(
                            icon: Icons.turn_slight_right,
                            label:
                                '$maneuverCount turn '
                                'instruction${maneuverCount == 1 ? '' : 's'}',
                          ),
                        // Never "0": a solo ride has no markers to place.
                        if (markerPlan.likelyMarkers.isNotEmpty)
                          _SummaryItem(
                            icon: Icons.person_pin_circle_outlined,
                            label:
                                '${markerPlan.likelyMarkers.length} likely marker '
                                'position${markerPlan.likelyMarkers.length == 1 ? '' : 's'}',
                          ),
                        if (markerPlan.safetyReviews.isNotEmpty)
                          _SummaryItem(
                            icon: Icons.warning_amber_rounded,
                            label:
                                '${markerPlan.safetyReviews.length} junction '
                                'safety review${markerPlan.safetyReviews.length == 1 ? '' : 's'}',
                          ),
                        if (markerPlan.musterPoints.isNotEmpty)
                          _SummaryItem(
                            icon: Icons.groups_2_outlined,
                            label:
                                '${markerPlan.musterPoints.length} muster '
                                'point${markerPlan.musterPoints.length == 1 ? '' : 's'}',
                          ),
                      ],
                    ),
                  if (route.preferences case final preferences?
                      when plan == null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Planned with: ${preferences.summary}',
                      style: const TextStyle(color: TecColors.textMuted),
                    ),
                  ],
                  if (!basemapConfiguration.usesMapLibre &&
                      !basemapConfiguration.usesLegacyRaster) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'No background map here. The route and its pins are still shown.',
                      style: TextStyle(color: TecColors.textMuted),
                    ),
                  ],
                  if (visibleWarnings.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    for (final warning in visibleWarnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _WarningCard(warning: warning),
                      ),
                  ],
                  if (_reshapeError case final error?) ...[
                    const SizedBox(height: 8),
                    _WarningCard(warning: error),
                  ],
                  if (_pointOfInterestError case final error?) ...[
                    const SizedBox(height: 8),
                    _WarningCard(warning: error),
                  ],
                  if (_reshaping || _reshapeQueued) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(
                      key: Key('route-reshape-progress'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Recalculating the road route…',
                      style: TextStyle(color: TecColors.textMuted),
                    ),
                  ],
                  if (_reshapeCallback != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('toggle-route-reshape'),
                          selected: _reshapeEnabled,
                          avatar: Icon(
                            Icons.gesture,
                            color: _chipIconColor(_reshapeEnabled),
                          ),
                          label: Text(
                            _reshapeEnabled
                                ? 'Finish drawing'
                                : 'Edit route line',
                          ),
                          onSelected: (selected) =>
                              setState(() => _reshapeEnabled = selected),
                        ),
                        if (_reshapeHistory.isNotEmpty)
                          ActionChip(
                            key: const Key('undo-route-reshape'),
                            avatar: const Icon(Icons.undo),
                            label: const Text('Undo adjustment'),
                            onPressed: _undoReshape,
                          ),
                        if (canEditStops && _nearbyDiscoveries.isNotEmpty)
                          FilterChip(
                            key: const Key('toggle-route-discovery-layers'),
                            selected: _showDiscoveries,
                            avatar: Icon(
                              Icons.route,
                              color: _chipIconColor(_showDiscoveries),
                            ),
                            label: Text(
                              'Good roads (${_nearbyDiscoveries.length})',
                            ),
                            onSelected: (selected) =>
                                setState(() => _showDiscoveries = selected),
                          ),
                        if (canEditStops)
                          FilterChip(
                            key: const Key('toggle-route-points-of-interest'),
                            selected: _showPointsOfInterest,
                            avatar: Icon(
                              _loadingPointsOfInterest
                                  ? Icons.hourglass_top
                                  : Icons.local_cafe,
                              color: _chipIconColor(_showPointsOfInterest),
                            ),
                            label: Text(
                              _pointOfInterests.places.isEmpty
                                  ? 'Points of interest'
                                  : 'Nearby places (${_nearbyPointsOfInterest.length})',
                            ),
                            onSelected: (selected) => setState(
                              () => _showPointsOfInterest = selected,
                            ),
                          ),
                      ],
                    ),
                    if (_reshapeEnabled) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Drag the blue line to change the route.',
                        style: TextStyle(color: TecColors.textMuted),
                      ),
                    ],
                    if (route.shapingPoints.isNotEmpty) ...[
                      const SizedBox(height: TecSize.gap),
                      Wrap(
                        spacing: TecSize.gap,
                        runSpacing: TecSize.gap,
                        children: [
                          if (plan != null)
                            const SizedBox(
                              width: double.infinity,
                              child: Text(
                                'Route adjustments (not stops)',
                                key: Key('ride-plan-adjustments-heading'),
                                style: TextStyle(
                                  color: TecColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          for (final entry in route.shapingPoints.indexed)
                            InputChip(
                              key: Key('route-shaping-point-${entry.$2.id}'),
                              avatar: const Icon(
                                Icons.adjust,
                                size: 16,
                                color: Color(0xFFB37CFF),
                              ),
                              label: Text('Adjustment ${entry.$1 + 1}'),
                              tooltip:
                                  'Route shaping point. This is not a stop.',
                              onDeleted: () => _removeShapingPoint(entry.$2.id),
                            ),
                        ],
                      ),
                    ],
                  ],
                  if (showMarkerPlan &&
                      (markerPlan.points.isNotEmpty ||
                          markerPlan.rejectedPoints.isNotEmpty ||
                          route.maneuvers.isNotEmpty)) ...[
                    const SizedBox(height: 8),
                    ExpansionTile(
                      key: const Key('marker-plan-review-section'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      initiallyExpanded:
                          markerPlan.points.length +
                              markerPlan.rejectedPoints.length <=
                          8,
                      title: Text(
                        'Marker plan (${markerPlan.points.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Tap to review, reject or add marking positions.',
                      ),
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Advisory only. The leader must choose a visible, '
                            'legal place away from live traffic lanes. Reject '
                            'any position the group does not need; the rejection '
                            'stays with this route.',
                            style: TextStyle(color: TecColors.textMuted),
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final point in markerPlan.points)
                          ListTile(
                            key: Key('marker-plan-${point.id}'),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              _markerPlanIcon(point),
                              color: _markerPlanColor(point.kind),
                            ),
                            title: Text(point.label),
                            subtitle: point.detail == null
                                ? null
                                : Text(point.detail!),
                            trailing: IconButton(
                              key: Key('marker-plan-reject-${point.id}'),
                              tooltip:
                                  point.source == MarkerPlanPointSource.manual
                                  ? 'Remove this added position'
                                  : 'Not needed — reject this suggestion',
                              onPressed: () =>
                                  point.source == MarkerPlanPointSource.manual
                                  ? _restore(point.id)
                                  : _reject(point),
                              icon: const Icon(Icons.block_outlined),
                            ),
                          ),
                        if (markerPlan.rejectedPoints.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Rejected for this route',
                              style: TextStyle(color: TecColors.textMuted),
                            ),
                          ),
                          for (final point in markerPlan.rejectedPoints)
                            ListTile(
                              key: Key('marker-plan-rejected-${point.id}'),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.block_outlined,
                                color: TecColors.textMuted,
                              ),
                              title: Text(
                                point.label,
                                style: const TextStyle(
                                  color: TecColors.textMuted,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              trailing: IconButton(
                                key: Key('marker-plan-restore-${point.id}'),
                                tooltip: 'Restore this suggestion',
                                onPressed: () => _restore(point.id),
                                icon: const Icon(Icons.undo),
                              ),
                            ),
                        ],
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          key: const Key('marker-plan-add'),
                          onPressed: _addMissedJunction,
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: const Text('Add a missed junction'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  // The plan surface's itinerary replaces this read-only list.
                  if (plan == null)
                    ExpansionTile(
                      key: const Key('route-review-points-section'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      initiallyExpanded: reviewWaypoints.length <= 8,
                      title: Text(
                        'Route points (${reviewWaypoints.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        reviewWaypoints.length > 8
                            ? 'Tap to review the full ordered list.'
                            : 'Start, stops and destination in order.',
                      ),
                      children: [
                        if (reviewWaypoints.isEmpty)
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'This imported route has no named stops.',
                              style: TextStyle(color: TecColors.textMuted),
                            ),
                          )
                        else
                          for (final entry in reviewWaypoints.indexed)
                            ListTile(
                              key: Key('route-review-waypoint-${entry.$1}'),
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                child: Text('${entry.$1 + 1}'),
                              ),
                              title: Text(
                                _waypointLabel(
                                  entry.$1,
                                  reviewWaypoints.length,
                                  entry.$2,
                                ),
                              ),
                              subtitle: entry.$2.description == null
                                  ? null
                                  : Text(entry.$2.description!),
                              trailing:
                                  canEditStops &&
                                      entry.$1 > 0 &&
                                      entry.$1 < reviewWaypoints.length - 1
                                  ? IconButton(
                                      key: Key(
                                        'remove-reviewed-waypoint-${entry.$1}',
                                      ),
                                      tooltip: 'Remove this waypoint',
                                      onPressed: _reshaping || _reshapeQueued
                                          ? null
                                          : () => unawaited(
                                              _removeWaypoint(entry.$1),
                                            ),
                                      icon: const Icon(Icons.delete_outline),
                                    )
                                  : null,
                            ),
                      ],
                    ),
                  if (plan == null || _planRouted) ...[
                    const SizedBox(height: TecSize.gap),
                    RouteInsightsPanel(
                      route: _route,
                      sharedFuelRanges: widget.sharedFuelRanges,
                      onAddFuelStops:
                          canEditStops &&
                              _reshapeCallback != null &&
                              !_reshaping &&
                              !_reshapeQueued &&
                              !_generatingAlternative
                          ? (plan) => unawaited(_addPlannedFuel(plan))
                          : null,
                      duration: calibratedDuration,
                      countryCodes: _verification?.countryCodes ?? const [],
                      bikeProfile: _bike,
                      distanceUnit: distanceUnit,
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (maneuverCount > 0) ...[
                    OutlinedButton.icon(
                      key: const Key('review-maneuver-list'),
                      onPressed: () => ManeuverListScreen.show(
                        context,
                        route: route,
                        distanceUnit: distanceUnit,
                      ),
                      icon: const Icon(Icons.list_alt),
                      label: Text('All turns ($maneuverCount)'),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<RoutePreviewAlternativeLine> _buildAlternativeMapLines(
    BuildContext context,
    RidePlan? plan,
    double calibrationFactor,
  ) {
    if (plan == null || _lineIsOriginal || _styleAlternatives.length <= 1) {
      return const [];
    }
    final activeStyle = plan.preferences.style;
    final orderedStyles = [
      for (final style in _coreAlternativeStyles)
        if (_styleAlternatives.containsKey(style) && style != activeStyle)
          style,
      if (_styleAlternatives.containsKey(activeStyle)) activeStyle,
    ];
    if (orderedStyles.length <= 1) return const [];
    final l10n = context.l10n;
    final anchors = <GeoPoint>[];
    final lines = <RoutePreviewAlternativeLine>[];
    // A short trip can follow exactly the same roads for several styles.
    // Give the selected style first claim on the label, then draw it last.
    for (final style in orderedStyles.reversed) {
      final alt = _styleAlternatives[style]!;
      final paths = alt.route.paths
          .map((path) => path.points)
          .where((points) => points.length >= 2)
          .toList(growable: false);
      if (paths.isEmpty || lines.any((line) => line.hasSamePaths(paths))) {
        continue;
      }
      final anchor = alternativeAnchorPoint(paths, avoidPoints: anchors);
      if (anchor != null) anchors.add(anchor);
      final name = _shortStyleLabel(l10n, style);
      final dur = _durationLabel(alt.duration * calibrationFactor);
      lines.add(
        RoutePreviewAlternativeLine(
          id: style.name,
          label: '$name · $dur',
          paths: paths,
          anchorPoint: anchor,
          selected: style == activeStyle,
        ),
      );
    }
    // The base preview already draws the selected route.
    return lines.length > 1 ? lines.reversed.toList(growable: false) : const [];
  }
}

String _shortStyleLabel(dynamic l10n, RouteStyle style) => switch (style) {
  RouteStyle.quickest => l10n.routeStyleDirect as String,
  RouteStyle.flowing => l10n.routeStyleFlowing as String,
  RouteStyle.twisty => l10n.routeStyleTwisty as String,
  RouteStyle.veryTwisty => l10n.routeStyleVeryTwisty as String,
};

String _twistinessWordLabel(double score) =>
    score.isFinite && score >= 0 ? RouteTwistiness.label(score) : '—';

/// Prominent Direct / Flowing / Twisty comparison cards shown right below the
/// route map so riders can compare time, distance, and bendiness at a glance.
class _RouteStyleAlternativesStrip extends StatelessWidget {
  const _RouteStyleAlternativesStrip({
    required this.selectedStyle,
    required this.alternatives,
    required this.hasMapAlternatives,
    required this.loadingStyles,
    required this.currentRoute,
    required this.distanceUnit,
    required this.calibrationFactor,
    required this.enabled,
    required this.onSelectStyle,
  });

  final RouteStyle selectedStyle;
  final Map<RouteStyle, RidePlanRoute> alternatives;
  final bool hasMapAlternatives;
  final Set<RouteStyle> loadingStyles;
  final RidePlanRoute? currentRoute;
  final DistanceUnit distanceUnit;
  final double calibrationFactor;
  final bool enabled;
  final ValueChanged<RouteStyle> onSelectStyle;

  static const _cards = [
    RouteStyle.quickest,
    RouteStyle.flowing,
    RouteStyle.twisty,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formatter = MeasurementFormatter(distanceUnit);
    final directRoute =
        alternatives[RouteStyle.quickest] ??
        (selectedStyle == RouteStyle.quickest ? currentRoute : null);
    final directMinutes = directRoute == null
        ? null
        : ((directRoute.duration * calibrationFactor).inSeconds / 60).round();
    final veryTwistyRoute =
        alternatives[RouteStyle.veryTwisty] ??
        (selectedStyle == RouteStyle.veryTwisty ? currentRoute : null);
    final veryTwistySelected = selectedStyle == RouteStyle.veryTwisty;

    return Column(
      key: const Key('route-style-alternatives-strip'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _cards.length; i += 1) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _StyleAlternativeCard(
                  key: Key('route-style-card-${_cards[i].name}'),
                  style: _cards[i],
                  title: _shortStyleLabel(l10n, _cards[i]),
                  selected: selectedStyle == _cards[i],
                  loading: loadingStyles.contains(_cards[i]),
                  route:
                      alternatives[_cards[i]] ??
                      (selectedStyle == _cards[i] ? currentRoute : null),
                  directMinutes: directMinutes,
                  formatter: formatter,
                  calibrationFactor: calibrationFactor,
                  enabled: enabled,
                  onTap: () => onSelectStyle(_cards[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ChoiceChip(
              key: const Key('route-style-card-veryTwisty'),
              selected: veryTwistySelected,
              onSelected: enabled
                  ? (_) => onSelectStyle(RouteStyle.veryTwisty)
                  : null,
              avatar: Icon(
                Icons.route,
                size: 16,
                color: veryTwistySelected
                    ? TecColors.background
                    : TecColors.brand,
              ),
              label: Text(
                veryTwistyRoute == null
                    ? l10n.routeStyleVeryTwisty
                    : '${l10n.routeStyleVeryTwisty} · ${_durationLabel(veryTwistyRoute.duration * calibrationFactor)}',
              ),
            ),
            if (hasMapAlternatives) ...[
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tap a card or route line on the map to switch',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: TecColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StyleAlternativeCard extends StatelessWidget {
  const _StyleAlternativeCard({
    super.key,
    required this.style,
    required this.title,
    required this.selected,
    required this.loading,
    required this.route,
    required this.directMinutes,
    required this.formatter,
    required this.calibrationFactor,
    required this.enabled,
    required this.onTap,
  });

  final RouteStyle style;
  final String title;
  final bool selected;
  final bool loading;
  final RidePlanRoute? route;
  final int? directMinutes;
  final MeasurementFormatter formatter;
  final double calibrationFactor;
  final bool enabled;
  final VoidCallback onTap;

  double? _score(RidePlanRoute alt) {
    if (alt.twistinessScore case final score?
        when score.isFinite && score >= 0) {
      return score;
    }
    final points = alt.route.paths
        .expand((p) => p.points)
        .toList(growable: false);
    if (points.length < 2) return null;
    final computed = RouteTwistiness.score(
      points,
      distanceMeters: alt.distanceMeters,
    );
    return computed.isFinite && computed >= 0 ? computed : null;
  }

  int _bendLevel(double score) {
    if (score >= 55) return 4;
    if (score >= 32) return 3;
    if (score >= 16) return 2;
    return 1;
  }

  Color _bendColor(int level) => switch (level) {
    4 => TecColors.brand,
    3 => const Color(0xFFF59E0B),
    2 => const Color(0xFF6ED89A),
    _ => TecColors.textMuted,
  };

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: enabled,
    child: _buildCard(),
  );

  Widget _buildCard() {
    final alt = route;
    final calibrated = alt == null ? null : alt.duration * calibrationFactor;
    final minutes = calibrated == null
        ? null
        : (calibrated.inSeconds / 60).round();
    final delta =
        style != RouteStyle.quickest && minutes != null && directMinutes != null
        ? minutes - directMinutes!
        : null;
    final score = alt == null ? null : _score(alt);
    final level = score == null ? 0 : _bendLevel(score);
    final accent = score == null ? TecColors.textMuted : _bendColor(level);

    return Material(
      color: selected ? TecColors.surface3 : TecColors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TecRadius.control),
        side: BorderSide(
          color: selected ? TecColors.brand : TecColors.hairline,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? TecColors.brand : TecColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (delta != null && delta > 0)
                    Text(
                      '+${delta}m',
                      style: const TextStyle(
                        color: TecColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              if (alt != null && calibrated != null) ...[
                Text(
                  _durationLabel(calibrated),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TecColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  formatter.distance(alt.distanceMeters),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                if (score != null) ...[
                  Text(
                    '${RouteTwistiness.label(score)} · ${score.round()}°/km',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      for (var tick = 1; tick <= 4; tick += 1) ...[
                        if (tick > 1) const SizedBox(width: 3),
                        Expanded(
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: tick <= level
                                  ? accent
                                  : TecColors.hairline,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ] else if (loading) ...[
                const SizedBox(height: 6),
                const LinearProgressIndicator(minHeight: 2),
                const SizedBox(height: 6),
                const Text(
                  'Checking…',
                  style: TextStyle(color: TecColors.textMuted, fontSize: 11),
                ),
              ] else ...[
                const SizedBox(height: 4),
                Text(
                  style == RouteStyle.quickest ? 'Fastest' : 'Tap to preview',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 12,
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

/// edge so the floating `-` zoom control does not cover the destination pin.
const routeReviewMapFitPadding = EdgeInsets.fromLTRB(64, 40, 72, 40);

/// Whether [destination] is already a fuel station or charger stop, in which
/// case offering "Navigate to fuel" / "Navigate to charger" is redundant.
bool isFuelOrChargerDestination(RidePlanPlace? destination) {
  if (destination == null) return false;
  if (destination.symbol?.trim().toLowerCase() ==
      fuelStopSymbol.toLowerCase()) {
    return true;
  }
  final description = destination.description?.trim().toLowerCase() ?? '';
  return description == 'fuel station' ||
      description == 'charger' ||
      description.startsWith('charger ·');
}

IconData _markerPlanIcon(MarkerPlanPoint point) =>
    point.source == MarkerPlanPointSource.manual
    ? Icons.add_location_alt_outlined
    : switch (point.kind) {
        MarkerPlanPointKind.likelyMarker => Icons.person_pin_circle_outlined,
        MarkerPlanPointKind.safetyReview => Icons.warning_amber_rounded,
        MarkerPlanPointKind.musterPoint => Icons.groups_2_outlined,
      };

Color _markerPlanColor(MarkerPlanPointKind kind) => switch (kind) {
  MarkerPlanPointKind.likelyMarker => const Color(0xFF6ED89A),
  MarkerPlanPointKind.safetyReview => const Color(0xFFFF8A4C),
  MarkerPlanPointKind.musterPoint => const Color(0xFF68A9FF),
};

bool _sameMapPoint(GeoPoint first, GeoPoint second) {
  final latitude = first.latitude - second.latitude;
  final longitude = first.longitude - second.longitude;
  return latitude * latitude + longitude * longitude < 1e-10;
}

/// How far the rider will actually travel: the length of the path that will be
/// ridden and tracked, not the sum of every path in the file.
///
/// Summing them reported a 23.4 mi MyRoute-app route as 47.4 mi, because that
/// export carries the journey twice - a dense calculated track and the sparse
/// waypoint route it came from (#180). The importer now drops a duplicate
/// representation, so in practice there is one path; this measures the primary
/// one regardless, because a file with two genuinely different paths must not
/// add them together either. A rider reads one number and rides one route.
///
/// "Primary" is the longest path, the same choice `RouteProgressTracker` makes,
/// so the distance shown and the distance progress is measured against cannot
/// disagree.
double routeLengthMeters(ImportedRoute route) {
  var longest = 0.0;
  for (final path in route.paths) {
    final length = _pathLengthMeters(path.points);
    if (length > longest) longest = length;
  }
  return longest;
}

double _pathLengthMeters(List<GeoPoint> points) {
  const distance = Distance();
  var total = 0.0;
  for (var index = 1; index < points.length; index += 1) {
    total += distance.as(
      LengthUnit.Meter,
      _latLng(points[index - 1]),
      _latLng(points[index]),
    );
  }
  return total;
}

String? materialRouteChangeWarning(
  ImportedRoute? previous,
  ImportedRoute candidate,
  DistanceUnit distanceUnit,
) {
  if (previous == null) return null;
  final previousDistance = routeLengthMeters(previous);
  final candidateDistance = routeLengthMeters(candidate);
  if (previousDistance < 1000 || candidateDistance < 1000) return null;
  final change =
      (candidateDistance - previousDistance).abs() / previousDistance;
  if (change < 0.2) return null;
  final formatter = MeasurementFormatter(distanceUnit);
  return 'This route is ${(change * 100).round()}% '
      '${candidateDistance > previousDistance ? 'longer' : 'shorter'} than the current route '
      '(${formatter.distance(previousDistance)} → ${formatter.distance(candidateDistance)}).';
}

LatLng _latLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

/// What the plan surface shows before its first route arrives: the plan's
/// places as pins, and no line yet.
@visibleForTesting
ImportedRoute placeholderPlanRoute(RidePlan plan, {GeoPoint? currentLocation}) {
  final start = plan.resolvedStart(currentLocation: currentLocation);
  final destination = plan.destination;
  return ImportedRoute(
    id: 'ride-plan-preview',
    name: destination == null ? 'New route' : RidePlan.nameFor(destination),
    importedAt: DateTime.now().toUtc(),
    sourceFileName: 'ride-plan-preview',
    paths: const [],
    waypoints: [
      ?start?.toWaypoint(defaultSymbol: RidePlanRouter.startSymbol),
      for (final stop in plan.stops)
        stop.toWaypoint(defaultSymbol: RidePlanRouter.stopSymbol),
      ?destination?.toWaypoint(defaultSymbol: RidePlanRouter.destinationSymbol),
    ],
    preferences: plan.preferences,
  );
}

/// Whether [route] already is [plan], routed: a line, and the plan's named
/// places and nothing else as its waypoints. Anything else is routed when the
/// plan surface opens, so the list, the line and the drawn adjustments agree
/// about which legs there are.
@visibleForTesting
/// The id prefix of a plan place's map pin; the rest is its index among the
/// plan's start, stops and destination.
const planPlacePinPrefix = 'plan-place-';

/// Which of the plan's places [pin] is, or null when it is none of them.
int? planPlacePinIndex(RoutePreviewPin pin) {
  final id = pin.id;
  if (!pin.draggable || id == null || !id.startsWith(planPlacePinPrefix)) {
    return null;
  }
  return int.tryParse(id.substring(planPlacePinPrefix.length));
}

bool isRoutedPlan(ImportedRoute route, RidePlan plan) =>
    !plan.derivedFromGeometry &&
    route.paths.any((path) => path.points.length >= 2) &&
    route.waypoints.length == plan.stops.length + 2;

List<RouteWaypoint> _reviewWaypoints(ImportedRoute route) {
  if (route.waypoints.isNotEmpty) return route.waypoints;
  final geometry = route.paths
      .expand((path) => path.points)
      .toList(growable: false);
  if (geometry.isEmpty) return const [];
  final first = geometry.first;
  final last = geometry.last;
  if (first.latitude == last.latitude && first.longitude == last.longitude) {
    return [
      RouteWaypoint(
        point: first,
        description: 'Taken from the imported route line.',
      ),
    ];
  }
  return [
    RouteWaypoint(
      point: first,
      description: 'Taken from the imported route line.',
    ),
    RouteWaypoint(
      point: last,
      description: 'Taken from the imported route line.',
    ),
  ];
}

String _durationLabel(Duration duration) {
  final minutes = (duration.inSeconds / 60).round();
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}

String _waypointRole(int index, int count) {
  if (index == 0) return 'Start';
  if (index == count - 1) return 'Destination';
  return 'Stop $index';
}

String _waypointLabel(int index, int count, RouteWaypoint waypoint) {
  final role = _waypointRole(index, count);
  final name = waypoint.name?.trim();
  return name == null || name.isEmpty ? role : '$role: $name';
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  // Not a Chip: these are facts, and a chip looks like something to press.
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 20, color: TecColors.textMuted),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(
            color: TecColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

/// A chip is white when it is on, so its picture has to turn dark with it.
Color _chipIconColor(bool selected) =>
    selected ? TecColors.background : TecColors.text;

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.warning});

  final String warning;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(TecSize.margin),
    decoration: BoxDecoration(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.card),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.warning_amber, color: TecColors.caution),
        const SizedBox(width: 10),
        Expanded(
          child: Text(warning, style: const TextStyle(color: TecColors.text)),
        ),
      ],
    ),
  );
}
