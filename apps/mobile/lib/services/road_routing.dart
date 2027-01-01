import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../domain/distance_unit.dart';
import '../domain/imported_route.dart';
import 'bike_profile_store.dart';
import 'measurement_formatter.dart';
import 'navigation_language.dart';
import 'road_jurisdiction.dart';
import 'route_origin_bearing.dart';
import 'route_twistiness.dart';
import 'route_verification.dart';
import 'routing_service_endpoints.dart';

class RoutingConfiguration {
  const RoutingConfiguration({
    required this.routingBaseUrl,
    required this.geocodingBaseUrl,
    required this.motorcycleRoutingUrl,
    required this.trackMatchingUrl,
    this.geocoderApi = GeocoderApi.nominatim,
  });

  /// Every endpoint from one resolved set, so map matching, route checks and
  /// the motorcycle router are always the same Valhalla deployment.
  factory RoutingConfiguration.fromEndpoints(
    RoutingServiceEndpoints endpoints,
  ) => RoutingConfiguration(
    routingBaseUrl: endpoints.osrmBaseUrl,
    geocodingBaseUrl: endpoints.geocoderBaseUrl,
    geocoderApi: endpoints.geocoderApi,
    // The same Valhalla motorcycle service the web planner uses for the
    // exclusions OSRM's driving profile cannot express, so the two surfaces ask
    // the same engine the same question.
    motorcycleRoutingUrl: endpoints.valhallaRouteUrl,
    // Map matching for imported tracks, on the same Valhalla deployment. It is
    // *not* the OSRM service: that one's `/match` accepts ten trace
    // coordinates, so every import ever attempted returned 400 (#575).
    trackMatchingUrl: endpoints.valhallaTraceRouteUrl,
  );

  /// The endpoints in force now: a build-time override, else what the relay
  /// advertised, else the public services (#917). See [RoutingServices].
  factory RoutingConfiguration.fromEnvironment() =>
      RoutingConfiguration.fromEndpoints(RoutingServices.current);

  final Uri routingBaseUrl;
  final Uri geocodingBaseUrl;
  final GeocoderApi geocoderApi;
  final Uri motorcycleRoutingUrl;

  /// Valhalla `trace_route`, used to turn an imported GPX track into road
  /// geometry with real manoeuvres. See [ValhallaImportedTrackMatcher].
  final Uri trackMatchingUrl;

  /// Valhalla `trace_attributes`, which says what a planned route is made of:
  /// the way, its use, its surface and its road class (#840).
  ///
  /// Derived from the motorcycle route URL rather than configured separately,
  /// for the same reason as [trackMatchingUrl]: a self-hosted deployment cannot
  /// end up checking routes on one host and planning them on another.
  Uri get routeAttributesUrl {
    final segments = motorcycleRoutingUrl.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    return motorcycleRoutingUrl.replace(
      pathSegments: [
        ...segments.take(math.max(0, segments.length - 1)),
        'trace_attributes',
      ],
    );
  }
}

class RoadRouteResult {
  const RoadRouteResult({
    required this.points,
    required this.distanceMeters,
    required this.duration,
    this.maneuvers = const [],
    this.twistinessScore,
    this.preferences,
    this.verification,
  });

  final List<GeoPoint> points;
  final double distanceMeters;
  final Duration duration;
  final List<RoadRouteManeuver> maneuvers;

  /// Degrees of useful heading change per kilometre, as scored by
  /// [RouteTwistiness]. Null when the caller asked for no score.
  final double? twistinessScore;

  /// What the route was actually planned for. Null when the caller asked for
  /// nothing in particular.
  final RoutePreferences? preferences;

  /// What checking this route against [preferences] found. Null when the route
  /// was not checked, which is the case for every route an engine returns; it
  /// is set by `VerifiedRoadRoutingService`.
  final RouteVerification? verification;

  RoadRouteResult withVerification(RouteVerification? verification) =>
      RoadRouteResult(
        points: points,
        distanceMeters: distanceMeters,
        duration: duration,
        maneuvers: maneuvers,
        twistinessScore: twistinessScore,
        preferences: preferences,
        verification: verification,
      );
}

/// A routing-provider failure with enough structure for a planner to explain
/// what the rider can change, rather than exposing a bare HTTP status code.
class RoadRoutingException extends FormatException {
  const RoadRoutingException(
    super.message, {
    this.statusCode,
    this.providerCode,
    this.routeNotFound = false,
  });

  final int? statusCode;
  final String? providerCode;
  final bool routeNotFound;
}

/// A decision reported by the routing engine or restored from reviewed mapped
/// junction data rather than inferred from a bend in recorded GPS geometry.
/// These are the points where a second rider may need to mark a junction.
class RoadRouteManeuver extends RouteManeuver {
  const RoadRouteManeuver({
    required super.position,
    required super.type,
    this.localizedInstruction,
    super.modifier,
    super.name,
    super.ref,
    super.exitNumber,
    super.drivingSide,
    super.trafficSideConfirmed,
    super.bearingBeforeDegrees,
    super.bearingAfterDegrees,
    super.lanes,
    super.junction,
  });

  /// Live provider text is specific to the requesting rider's language. Keep
  /// shared route data and the manoeuvre's stable identity language-neutral.
  final ({String language, String text, String? verbal})? localizedInstruction;

  /// OSRM does not expose UK give-way signage, but these manoeuvres are the
  /// routing decisions where the group leaves its current road or must
  /// negotiate a junction. A traffic-sign data source can add further points.
  bool get requiresSecondBikeDrop => const {
    'turn',
    'fork',
    'end of road',
    'roundabout',
    'rotary',
    'roundabout turn',
    'merge',
    'on ramp',
    'off ramp',
  }.contains(type);

  factory RoadRouteManeuver.fromJson(Map<String, Object?> json) {
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    final type = json['type'];
    if (latitude is! num || longitude is! num || type is! String) {
      throw const FormatException('Route manoeuvre is invalid.');
    }
    return RoadRouteManeuver(
      position: GeoPoint(
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
      ),
      type: type,
      modifier: json['modifier'] as String?,
      name: json['name'] as String?,
      ref: json['ref'] as String?,
      exitNumber: (json['exitNumber'] as num?)?.toInt(),
      drivingSide: json['drivingSide'] as String?,
      trafficSideConfirmed: json['trafficSideConfirmed'] == true,
      bearingBeforeDegrees: (json['bearingBeforeDegrees'] as num?)?.toDouble(),
      bearingAfterDegrees: (json['bearingAfterDegrees'] as num?)?.toDouble(),
      lanes:
          (json['lanes'] as List?)
              ?.whereType<Map>()
              .map(
                (lane) => RouteLane.fromJson(Map<String, Object?>.from(lane)),
              )
              .toList(growable: false) ??
          const [],
      junction: RouteJunction.fromJson(json['junction']),
    );
  }
}

/// Which way traffic goes round, where OpenStreetMap says so.
enum MiniRoundaboutRotation { clockwise, anticlockwise }

/// One `highway=mini_roundabout` node from OpenStreetMap.
///
/// Position and, where the map states it, rotation. Nothing else: this used to
/// be a hand-reviewed catalogue carrying hand-measured arm bearings for two
/// named junctions, which only ever helped those two and could not be checked
/// against anything.
class MappedMiniRoundabout {
  const MappedMiniRoundabout({
    required this.position,
    this.osmId,
    this.rotation,
  });

  final GeoPoint position;
  final String? osmId;

  /// Null where the map does not say. The app's own default then applies,
  /// rather than this layer asserting a rotation the extract did not carry.
  final MiniRoundaboutRotation? rotation;
}

/// The bundled mini-roundabout layer, generated from OpenStreetMap.
///
/// OSRM and Valhalla both route through `highway=mini_roundabout` nodes without
/// necessarily emitting a manoeuvre, so a rider gets no instruction at a
/// junction they have to give way at. This restores one.
///
/// It states the direction through the junction and **does not claim an exit
/// number**. Counting exits needs the bearing of every arm, which this layer
/// does not carry; the catalogue this replaced carried them for two junctions
/// by hand. Saying "mini roundabout, turn right" from data that supports it
/// beats saying "third exit" from data that does not.
class MappedMiniRoundaboutCatalogue {
  const MappedMiniRoundaboutCatalogue(this.roundabouts);

  static const assetKey = 'assets/mini_roundabouts.geojson';

  static const empty = MappedMiniRoundaboutCatalogue([]);

  static const routeMatchToleranceMeters = 12.0;
  static const duplicateManeuverToleranceMeters = 20.0;
  static const bearingSampleDistanceMeters = 12.0;

  final List<MappedMiniRoundabout> roundabouts;

  static Future<MappedMiniRoundaboutCatalogue> load({
    AssetBundle? bundle,
  }) async => parse(await (bundle ?? rootBundle).loadString(assetKey));

  static MappedMiniRoundaboutCatalogue parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Mini-roundabout layer is not a GeoJSON object.',
      );
    }
    final features = decoded['features'];
    final roundabouts = <MappedMiniRoundabout>[];
    if (features is List) {
      for (final feature in features) {
        final roundabout = _roundabout(feature);
        if (roundabout != null) roundabouts.add(roundabout);
      }
    }
    return MappedMiniRoundaboutCatalogue(List.unmodifiable(roundabouts));
  }

  static MappedMiniRoundabout? _roundabout(Object? feature) {
    if (feature is! Map<String, dynamic>) return null;
    final geometry = feature['geometry'];
    if (geometry is! Map<String, dynamic>) return null;
    if (geometry['type'] != 'Point') return null;
    final coordinates = geometry['coordinates'];
    if (coordinates is! List || coordinates.length < 2) return null;
    final longitude = (coordinates[0] as num?)?.toDouble();
    final latitude = (coordinates[1] as num?)?.toDouble();
    if (longitude == null || latitude == null) return null;
    final properties = feature['properties'];
    final tags = properties is Map<String, dynamic>
        ? properties
        : const <String, dynamic>{};
    return MappedMiniRoundabout(
      position: GeoPoint(latitude: latitude, longitude: longitude),
      osmId: tags['osmId'] as String?,
      rotation: switch (tags['rotation']) {
        'clockwise' => MiniRoundaboutRotation.clockwise,
        'anticlockwise' => MiniRoundaboutRotation.anticlockwise,
        _ => null,
      },
    );
  }

  /// Nodes near enough to the route to be worth projecting onto it.
  ///
  /// A whole-country layer is tens of thousands of nodes and projecting every
  /// one onto every route would be felt on the way into a ride. The bounding
  /// box is a cheap comparison that discards almost all of them.
  List<MappedMiniRoundabout> _candidates(List<GeoPoint> route) {
    var minLatitude = route.first.latitude;
    var maxLatitude = route.first.latitude;
    var minLongitude = route.first.longitude;
    var maxLongitude = route.first.longitude;
    for (final point in route) {
      if (point.latitude < minLatitude) minLatitude = point.latitude;
      if (point.latitude > maxLatitude) maxLatitude = point.latitude;
      if (point.longitude < minLongitude) minLongitude = point.longitude;
      if (point.longitude > maxLongitude) maxLongitude = point.longitude;
    }
    const metersPerDegreeLatitude = 111320.0;
    final latitudePad = routeMatchToleranceMeters / metersPerDegreeLatitude;
    final widest = maxLatitude.abs() > minLatitude.abs()
        ? maxLatitude
        : minLatitude;
    final longitudeScale =
        metersPerDegreeLatitude * math.cos(widest * math.pi / 180);
    final longitudePad = longitudeScale <= 1
        ? 180.0
        : routeMatchToleranceMeters / longitudeScale;
    return [
      for (final roundabout in roundabouts)
        if (roundabout.position.latitude >= minLatitude - latitudePad &&
            roundabout.position.latitude <= maxLatitude + latitudePad &&
            roundabout.position.longitude >= minLongitude - longitudePad &&
            roundabout.position.longitude <= maxLongitude + longitudePad)
          roundabout,
    ];
  }

  List<RoadRouteManeuver> enrich({
    required List<GeoPoint> route,
    required List<RoadRouteManeuver> maneuvers,
  }) {
    if (route.length < 2 || roundabouts.isEmpty) return maneuvers;
    final additions =
        <({double progressMeters, List<RoadRouteManeuver> maneuvers})>[];
    for (final roundabout in _candidates(route)) {
      final projection = _projectOntoRoute(roundabout.position, route);
      if (projection.distanceMeters > routeMatchToleranceMeters ||
          maneuvers.any(
            (maneuver) =>
                _isRoundaboutManeuver(maneuver.type) &&
                _distanceMeters(maneuver.position, roundabout.position) <=
                    duplicateManeuverToleranceMeters,
          )) {
        continue;
      }
      final before = _pointAtRouteProgress(
        route,
        projection.progressMeters - bearingSampleDistanceMeters,
      );
      final after = _pointAtRouteProgress(
        route,
        projection.progressMeters + bearingSampleDistanceMeters,
      );
      final approachBearing = _bearingDegrees(before, projection.point);
      final departureBearing = _bearingDegrees(projection.point, after);
      // Stated only where the map states it. Left null otherwise, so the
      // renderer's own default decides rather than this layer asserting a
      // rotation the extract did not carry.
      final drivingSide = switch (roundabout.rotation) {
        MiniRoundaboutRotation.clockwise => 'left',
        MiniRoundaboutRotation.anticlockwise => 'right',
        null => null,
      };
      additions.add((
        progressMeters: projection.progressMeters,
        maneuvers: [
          RoadRouteManeuver(
            position: roundabout.position,
            type: 'roundabout',
            drivingSide: drivingSide,
            trafficSideConfirmed: drivingSide != null,
            bearingBeforeDegrees: approachBearing,
          ),
          RoadRouteManeuver(
            position: roundabout.position,
            type: 'exit roundabout',
            drivingSide: drivingSide,
            trafficSideConfirmed: drivingSide != null,
            bearingAfterDegrees: departureBearing,
          ),
        ],
      ));
    }
    if (additions.isEmpty) return maneuvers;
    additions.sort(
      (first, second) => first.progressMeters.compareTo(second.progressMeters),
    );
    final enriched = maneuvers.toList();
    for (final addition in additions) {
      final insertAt = enriched.indexWhere(
        (maneuver) =>
            _projectOntoRoute(maneuver.position, route).progressMeters >
            addition.progressMeters,
      );
      enriched.insertAll(
        insertAt < 0 ? enriched.length : insertAt,
        addition.maneuvers,
      );
    }
    return List.unmodifiable(enriched);
  }
}

/// The bundled layer, read once per process.
///
/// Memoised because every route and every road match wants the same 16,000-odd
/// nodes, and because a failed read must not retry on every route: an
/// unreadable asset degrades guidance at mini-roundabouts, which is not a
/// reason to fail the ride.
Future<MappedMiniRoundaboutCatalogue>? _bundledMiniRoundabouts;

Future<MappedMiniRoundaboutCatalogue> bundledMiniRoundabouts() =>
    _bundledMiniRoundabouts ??= MappedMiniRoundaboutCatalogue.load().catchError(
      (Object error) => MappedMiniRoundaboutCatalogue.empty,
    );

abstract interface class RoadRoutingService {
  /// Routes through [waypoints].
  ///
  /// [preferences] is what the rider asked the route to be like. Null means
  /// "whatever this service does by default", which is what an internal caller
  /// such as an off-route rejoin wants: a rejoin leg is not a planning decision
  /// and must not silently acquire the exclusions of the route it rejoins.
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,

    /// Which way the rider is pointing at the first waypoint, in degrees (#444).
    ///
    /// A position on a two-way road is ambiguous, and an engine that guesses
    /// wrong returns a first instruction that only makes sense facing the other
    /// way. Null means "no usable heading" — see `route_origin_bearing.dart` for
    /// when that is the honest answer.
    double? originBearingDegrees,
  });
}

/// Which provider path a shaping-point request must use.
///
/// [preferred] applies the normal preference-aware dispatch. The two explicit
/// values let a planner make an honest fallback without losing the distinction
/// between Valhalla's motorcycle costing and OSRM's standard driving profile.
enum RoadRoutingCosting { preferred, motorcycle, standard }

/// Optional support for route controls that influence geometry without acting
/// like destinations.
///
/// Circular planners need this distinction: routing every control as a stop
/// creates artificial arrivals, independent section snaps and dead-end
/// reversals. Providers that support this capability can calculate the whole
/// loop atomically while preserving real planned stops as ordinary waypoints.
abstract interface class ShapingPointRoadRoutingService {
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  });
}

/// Routes through [waypoints], where [shapingPointIndexes] mark controls that
/// bend the route without being stops (#839).
///
/// Routing every control as a stop makes each one a leg end, and the engine
/// reports an arrival at every leg end: a reshaped route or an imported GPX
/// route was told "Arrive at the destination" in the middle of a road. Engines
/// that support it are asked to pass through a shaping control (OSRM's
/// `waypoints=`, Valhalla's `through`), which the circular planner already
/// does. An engine that cannot be asked still has the arrival and departure it
/// reports at a shaping control removed, so no caller depends on which kind it
/// was given.
Future<RoadRouteResult> routeThroughWithShaping(
  RoadRoutingService service,
  List<GeoPoint> waypoints, {
  required Set<int> shapingPointIndexes,
  RoutePreferences? preferences,
}) async {
  if (shapingPointIndexes.isEmpty) {
    return service.routeThrough(waypoints, preferences: preferences);
  }
  if (service is ShapingPointRoadRoutingService) {
    return (service as ShapingPointRoadRoutingService)
        .routeThroughShapingPoints(
          waypoints,
          shapingPointIndexes: shapingPointIndexes,
          preferences: preferences,
        );
  }
  final result = await service.routeThrough(
    waypoints,
    preferences: preferences,
  );
  return RoadRouteResult(
    points: result.points,
    distanceMeters: result.distanceMeters,
    duration: result.duration,
    maneuvers: withoutShapingLegEnds(result.maneuvers, shapingPointIndexes),
    twistinessScore: result.twistinessScore,
    preferences: result.preferences,
    // A checking service reports what it found on the route it returned; the
    // shaping arrivals removed above do not change that route (#840).
    verification: result.verification,
  );
}

/// [maneuvers] without the arrival and departure an engine reports where a leg
/// ends at one of [shapingPointIndexes] (#839).
///
/// Each leg runs from one control to the next, so the n-th arrival reported
/// ends at control n. Counting legs rather than matching positions means a
/// control the engine snapped some distance onto a road is still recognised.
List<RoadRouteManeuver> withoutShapingLegEnds(
  List<RoadRouteManeuver> maneuvers,
  Set<int> shapingPointIndexes,
) {
  final kept = <RoadRouteManeuver>[];
  var control = 0;
  var dropNextDeparture = false;
  for (final maneuver in maneuvers) {
    switch (maneuver.type.trim().toLowerCase()) {
      case 'depart' when dropNextDeparture:
        dropNextDeparture = false;
        continue;
      case 'arrive':
        control += 1;
        if (shapingPointIndexes.contains(control)) {
          dropNextDeparture = true;
          continue;
        }
    }
    kept.add(maneuver);
  }
  return List.unmodifiable(kept);
}

/// Optional capability for callers that must keep motorcycle costing while
/// relaxing one of its preferences.
///
/// A normal [PreferenceAwareRoadRoutingService] call may switch back to OSRM
/// once the final motorcycle-only preference is removed. Circular-route
/// fallback must instead ask the same engine the same question with only the
/// motorway exclusion changed, so any other motorcycle costing choices remain
/// intact.
abstract interface class MotorcycleCostingRoadRoutingService {
  Future<RoadRouteResult> routeThroughMotorcycle(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  });
}

/// Optional capability for callers that can recover from a motorcycle-router
/// outage with ordinary road routing.
///
/// The caller must make any motorcycle-only preferences honest before using
/// this method. In particular, OSRM cannot guarantee the hard exclusions that
/// select Valhalla in [PreferenceAwareRoadRoutingService].
abstract interface class StandardCostingRoadRoutingService {
  Future<RoadRouteResult> routeThroughStandard(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  });
}

/// Optional capability for a service that can be told which roads not to use.
///
/// A planned route is checked against what the rider asked for, and a stretch
/// that breaks it is excluded by position and the route asked for again (#840).
/// Only Valhalla can do that (`exclude_locations`); OSRM's public instance has
/// no equivalent, so a service without this capability can only report.
abstract interface class ExclusionRoadRoutingService {
  /// Routes through [waypoints] without using the edges at [excludeLocations].
  ///
  /// Each location excludes the single road edge nearest to it. Everything else
  /// is as for [RoadRoutingService.routeThrough] and
  /// [ShapingPointRoadRoutingService.routeThroughShapingPoints].
  Future<RoadRouteResult> routeThroughExcluding(
    List<GeoPoint> waypoints, {
    required List<GeoPoint> excludeLocations,
    Set<int>? shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    double? originBearingDegrees,
  });
}

class OsrmRoadRoutingService
    implements RoadRoutingService, ShapingPointRoadRoutingService {
  const OsrmRoadRoutingService({
    required this.client,
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.maximumResponseBytes = 5 * 1024 * 1024,
    this.readMiniRoundabouts = bundledMiniRoundabouts,
    this.readRoadJurisdictions = bundledRoadJurisdictions,
  });

  /// Alternatives asked of OSRM when a bendier style has to choose between
  /// them. The web planner asks for the same three.
  static const alternativeCount = 3;

  final http.Client client;
  final Uri baseUrl;
  final Duration timeout;
  final int maximumResponseBytes;

  /// Reads the bundled mini-roundabout layer.
  ///
  /// A function rather than the catalogue itself so the asset is read lazily,
  /// off the path that builds a route, and only once per process.
  final Future<MappedMiniRoundaboutCatalogue> Function() readMiniRoundabouts;
  final Future<RoadJurisdictionCatalogue> Function() readRoadJurisdictions;

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => _routeThrough(
    waypoints,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  @override
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  }) => _routeThrough(
    waypoints,
    shapingPointIndexes: shapingPointIndexes,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  Future<RoadRouteResult> _routeThrough(
    List<GeoPoint> waypoints, {
    Set<int>? shapingPointIndexes,
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    if (waypoints.length < 2) {
      throw const FormatException('At least two route points are required.');
    }
    if (waypoints.length > 100) {
      throw const FormatException(
        'A maximum of 100 route points is supported.',
      );
    }
    _requireHttps(baseUrl, 'Routing');
    final style = preferences?.style ?? RouteStyle.quickest;
    final coordinates = waypoints
        .map((point) => '${point.longitude},${point.latitude}')
        .join(';');
    final path = '${_basePath(baseUrl)}/route/v1/driving/$coordinates';
    final uri = baseUrl.replace(
      path: path,
      queryParameters: {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'true',
        // OSRM still routes through every coordinate, but only indexes named
        // here split the response into legs. Omitting silent shaping controls
        // prevents fake arrival/departure prompts at circular-route controls.
        if (shapingPointIndexes != null)
          'waypoints': [
            for (var index = 0; index < waypoints.length; index += 1)
              if (!shapingPointIndexes.contains(index)) index,
          ].join(';'),
        // Only asked for when a style has to choose. The quickest route needs
        // no alternatives, and not asking keeps the default request identical
        // to the one this client has always sent.
        if (style.prefersBends) 'alternatives': '$alternativeCount',
        // Constrains only the origin, so the rejoin point and the target may be
        // approached however the engine likes (#444).
        'bearings': ?osrmBearings(
          originBearingDegrees: originBearingDegrees,
          waypointCount: waypoints.length,
        ),
        // A usable moving bearing means a U-turn at departure is specifically
        // the wrong answer. Ask OSRM to continue in that direction as well as
        // snapping to the matching carriageway.
        if (originBearingDegrees != null) 'continue_straight': 'true',
      },
    );
    final response = await client
        .get(uri, headers: _requestHeaders)
        .timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _routingFailure(
        response,
        serviceName: 'Road routing',
        errorKeys: const ['message', 'error'],
        codeKeys: const ['code', 'error_code'],
      );
    }
    if (response.bodyBytes.length > maximumResponseBytes) {
      throw const FormatException('Road routing response is too large.');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map || decoded['code'] != 'Ok') {
      final message = decoded is Map ? decoded['message'] : null;
      final detail = message is String && message.trim().isNotEmpty
          ? message.trim()
          : 'No road route was found.';
      final providerCode = decoded is Map ? decoded['code'] : null;
      throw RoadRoutingException(
        detail,
        providerCode: providerCode?.toString(),
        routeNotFound: _providerSaysNoRoute(providerCode, detail),
      );
    }
    final routes = decoded['routes'];
    if (routes is! List || routes.isEmpty || routes.first is! Map) {
      throw const FormatException('Road routing returned no route.');
    }
    final parsed = routes
        .whereType<Map>()
        .map((route) => parseRoute(Map<String, dynamic>.from(route)))
        .toList(growable: false);
    final chosen =
        RouteTwistiness.chooseWithinDetour(
          parsed,
          style: style,
          duration: (candidate) =>
              candidate.duration.inMilliseconds.toDouble() / 1000,
          twistiness: (candidate) => candidate.twistinessScore ?? 0,
        ) ??
        parsed.first;
    final (miniRoundabouts, jurisdictions) = await (
      readMiniRoundabouts(),
      readRoadJurisdictions(),
    ).wait;
    final enriched = miniRoundabouts.enrich(
      route: chosen.points,
      maneuvers: chosen.maneuvers,
    );
    return RoadRouteResult(
      points: chosen.points,
      distanceMeters: chosen.distanceMeters,
      duration: chosen.duration,
      maneuvers: confirmTrafficSides(enriched, jurisdictions),
      twistinessScore: chosen.twistinessScore,
      preferences: preferences,
    );
  }

  /// Parses the standard OSRM Route object shared by the route and match
  /// services. Keeping one parser means imported-track matching cannot drift
  /// from ordinary destination routing in geometry or manoeuvre handling.
  static RoadRouteResult parseRoute(Map<String, dynamic> route) {
    final geometry = route['geometry'];
    if (geometry is! Map || geometry['coordinates'] is! List) {
      throw const FormatException('Road routing geometry is invalid.');
    }
    final points = (geometry['coordinates'] as List)
        .map((coordinate) {
          if (coordinate is! List || coordinate.length < 2) {
            throw const FormatException('Road routing coordinate is invalid.');
          }
          final longitude = coordinate[0];
          final latitude = coordinate[1];
          if (longitude is! num || latitude is! num) {
            throw const FormatException('Road routing coordinate is invalid.');
          }
          return GeoPoint(
            latitude: latitude.toDouble(),
            longitude: longitude.toDouble(),
          );
        })
        .toList(growable: false);
    if (points.length < 2) {
      throw const FormatException(
        'Road routing returned insufficient geometry.',
      );
    }
    final distance = route['distance'];
    final duration = route['duration'];
    if (distance is! num || duration is! num) {
      throw const FormatException('Road routing summary is invalid.');
    }
    return RoadRouteResult(
      points: points,
      distanceMeters: distance.toDouble(),
      duration: Duration(milliseconds: (duration.toDouble() * 1000).round()),
      maneuvers: parseManeuvers(route['legs']),
      twistinessScore: RouteTwistiness.score(
        points,
        distanceMeters: distance.toDouble(),
      ),
    );
  }

  static List<RoadRouteManeuver> parseManeuvers(Object? rawLegs) {
    if (rawLegs is! List) return const [];
    final maneuvers = <RoadRouteManeuver>[];
    for (final rawLeg in rawLegs) {
      if (rawLeg is! Map || rawLeg['steps'] is! List) continue;
      final rawSteps = (rawLeg['steps'] as List).whereType<Map>().toList(
        growable: false,
      );
      var approachingLanes = const <RouteLane>[];
      for (var index = 0; index < rawSteps.length; index += 1) {
        final rawStep = rawSteps[index];
        if (rawStep['maneuver'] is! Map) continue;
        final step = Map<String, Object?>.from(rawStep);
        final rawManeuver = Map<String, Object?>.from(
          rawStep['maneuver'] as Map,
        );
        final location = rawManeuver['location'];
        final type = rawManeuver['type'];
        if (location is! List ||
            location.length < 2 ||
            location[0] is! num ||
            location[1] is! num ||
            type is! String) {
          continue;
        }
        final maneuverPosition = GeoPoint(
          latitude: (location[1] as num).toDouble(),
          longitude: (location[0] as num).toDouble(),
        );
        final lanesAtManeuver = _parseLanesAtManeuver(
          step['intersections'],
          maneuverPosition,
        );
        maneuvers.add(
          RoadRouteManeuver(
            position: maneuverPosition,
            type: type,
            modifier: rawManeuver['modifier'] as String?,
            name: step['name'] as String?,
            ref: step['ref'] as String?,
            // OSRM documents `exit` as the roundabout/rotary exit count only.
            exitNumber: (rawManeuver['exit'] as num?)?.toInt(),
            drivingSide: step['driving_side'] as String?,
            bearingBeforeDegrees: _bearing(rawManeuver['bearing_before']),
            bearingAfterDegrees: _bearing(rawManeuver['bearing_after']),
            // OSRM can put advance lane markings near the end of the previous
            // step and another, topological set on the manoeuvre itself. The
            // former is what the rider sees on approach. Assigning every lane
            // found in a step to that step's *starting* manoeuvre both showed it
            // at the wrong junction and discarded it at the junction it was
            // painted for (#657).
            lanes: approachingLanes.isNotEmpty
                ? approachingLanes
                : lanesAtManeuver,
            junction: _maneuverJunction(step['intersections']),
          ),
        );
        // A fork the engine left silent, where nothing says which way the road
        // goes. Surfaced without any claim about right of way (#774, #851).
        if (type != 'roundabout' && type != 'rotary') {
          maneuvers.addAll(
            _ambiguousStraightJunctions(
              step,
              start: maneuverPosition,
              end: index + 1 < rawSteps.length
                  ? _maneuverPosition(rawSteps[index + 1])
                  : null,
            ),
          );
        }
        approachingLanes = index + 1 < rawSteps.length
            ? _parseApproachingLanes(
                step['intersections'],
                currentManeuver: maneuverPosition,
                nextManeuver: _maneuverPosition(rawSteps[index + 1]),
              )
            : const <RouteLane>[];
      }
    }
    return List.unmodifiable(maneuvers);
  }

  /// Forks the engine left silent that a rider cannot read from the road
  /// (#774, #851).
  ///
  /// OSRM gives no instruction where it judges the way on obvious, and #774
  /// found junctions in France where that judgement left a rider guessing.
  /// The first answer restored a fork wherever another legal road left within
  /// 60 degrees of straight ahead. That is every motorway exit slip and most
  /// field gates on a B road: the 4 Oct ride heard "At the fork, continue
  /// straight on" at the Aust services exits and at M48 J1, and the B4235 out
  /// of Usk alone had ten of them (#851).
  ///
  /// A road that carries a number or a name through the junction is the way
  /// on — that is OSRM's reason for its silence, and a UK rider follows the
  /// major road without being told. So a fork is only restored here where the
  /// step has neither, and where the choice is real: another legal road
  /// leaves within [RouteJunction.divergeBranchDegrees] of the branch taken,
  /// so the two look alike from the saddle. The junction is kept with the
  /// manoeuvre and guidance reads the side to keep from it.
  static Iterable<RoadRouteManeuver> _ambiguousStraightJunctions(
    Map<String, Object?> step, {
    required GeoPoint start,
    GeoPoint? end,
  }) sync* {
    final intersections = step['intersections'];
    if (intersections is! List) return;
    if (_hasRoadIdentity(step['name']) || _hasRoadIdentity(step['ref'])) return;
    GeoPoint? previous;
    for (final raw in intersections.whereType<Map>()) {
      final location = raw['location'];
      if (location is! List ||
          location.length != 2 ||
          location.any((value) => value is! num || !value.isFinite)) {
        continue;
      }
      final junction = RouteJunction.fromJson(raw);
      final turn = junction?.takenTurnDegrees;
      if (junction == null ||
          turn == null ||
          !junction.enterable[junction.takenIndex]) {
        continue;
      }
      final point = GeoPoint(
        latitude: (location[1] as num).toDouble(),
        longitude: (location[0] as num).toDouble(),
      );
      if (point.latitude.abs() > 90 ||
          point.longitude.abs() > 180 ||
          _distanceMeters(start, point) < 25 ||
          (end != null && _distanceMeters(end, point) < 25) ||
          (previous != null && _distanceMeters(previous, point) < 35)) {
        continue;
      }
      // A branch roughly ahead with another legal road beside it is a choice.
      // A lone bend, a side road at right angles or an incoming-only split
      // carriageway is not.
      if (turn.abs() > RouteJunction.divergeBranchDegrees ||
          junction.branchOffsetsBesideTakenDegrees.isEmpty) {
        continue;
      }
      yield RoadRouteManeuver(
        position: point,
        type: 'fork',
        modifier: 'straight',
        drivingSide: step['driving_side'] as String?,
        bearingBeforeDegrees: junction.approachHeadingDegrees,
        bearingAfterDegrees: junction.takenBearingDegrees,
        lanes: _parseIntersectionLanes(raw),
        junction: junction,
      );
      previous = point;
    }
  }

  static bool _hasRoadIdentity(Object? value) =>
      value is String && value.trim().isNotEmpty;

  /// The roads meeting at a step's own manoeuvre (#853).
  ///
  /// OSRM documents a step's first intersection as the one its manoeuvre
  /// happens at. These are the branches `bearing_before` and `bearing_after`
  /// leave out, and without them a shallow diverge cannot be told from a bend.
  /// The stored form keeps OSRM's own field names, so it is read the same way.
  static RouteJunction? _maneuverJunction(Object? rawIntersections) {
    if (rawIntersections is! List || rawIntersections.isEmpty) return null;
    return RouteJunction.fromJson(rawIntersections.first);
  }

  /// OSRM reports `bearing_before`/`bearing_after` in whole degrees clockwise
  /// from true north. They are the manoeuvre's own geometry and are what the
  /// app uses to state a direction, rather than the driving side.
  static double? _bearing(Object? value) {
    if (value is! num || !value.isFinite) return null;
    return (value.toDouble() % 360 + 360) % 360;
  }

  static const _maneuverLaneRadiusMeters = 30.0;
  static const _approachLaneLookaheadMeters = 300.0;

  static GeoPoint? _maneuverPosition(Map rawStep) {
    final maneuver = rawStep['maneuver'];
    if (maneuver is! Map) return null;
    final location = maneuver['location'];
    if (location is! List ||
        location.length < 2 ||
        location[0] is! num ||
        location[1] is! num) {
      return null;
    }
    return GeoPoint(
      latitude: (location[1] as num).toDouble(),
      longitude: (location[0] as num).toDouble(),
    );
  }

  static List<RouteLane> _parseLanesAtManeuver(
    Object? rawIntersections,
    GeoPoint maneuver,
  ) {
    if (rawIntersections is! List) return const [];
    for (final rawIntersection in rawIntersections) {
      if (rawIntersection is! Map) continue;
      final lanes = _parseIntersectionLanes(rawIntersection);
      if (lanes.isEmpty) continue;
      final position = _intersectionPosition(rawIntersection);
      // Some fixtures and providers omit intersection coordinates. Before
      // approach-lane reassignment those lanes belonged to this manoeuvre, and
      // without a coordinate there is no evidence to move them elsewhere.
      if (position == null ||
          _routePointDistanceMeters(position, maneuver) <=
              _maneuverLaneRadiusMeters) {
        return lanes;
      }
    }
    return const [];
  }

  static List<RouteLane> _parseApproachingLanes(
    Object? rawIntersections, {
    required GeoPoint currentManeuver,
    required GeoPoint? nextManeuver,
  }) {
    if (rawIntersections is! List || nextManeuver == null) return const [];
    for (final rawIntersection in rawIntersections) {
      if (rawIntersection is! Map) continue;
      final lanes = _parseIntersectionLanes(rawIntersection);
      final position = _intersectionPosition(rawIntersection);
      if (lanes.isEmpty || position == null) continue;
      if (_routePointDistanceMeters(position, currentManeuver) <=
          _maneuverLaneRadiusMeters) {
        continue;
      }
      if (_routePointDistanceMeters(position, nextManeuver) <=
          _approachLaneLookaheadMeters) {
        return lanes;
      }
    }
    return const [];
  }

  static GeoPoint? _intersectionPosition(Map rawIntersection) {
    final location = rawIntersection['location'];
    if (location is! List ||
        location.length < 2 ||
        location[0] is! num ||
        location[1] is! num) {
      return null;
    }
    return GeoPoint(
      latitude: (location[1] as num).toDouble(),
      longitude: (location[0] as num).toDouble(),
    );
  }

  static List<RouteLane> _parseIntersectionLanes(Map rawIntersection) {
    if (rawIntersection['lanes'] is! List) return const [];
    final lanes = <RouteLane>[];
    for (final rawLane in rawIntersection['lanes'] as List) {
      if (rawLane is! Map) continue;
      final indications =
          (rawLane['indications'] as List?)
              ?.whereType<String>()
              .map((value) => value.trim().toLowerCase())
              .where((value) => value.isNotEmpty)
              .toList(growable: false) ??
          const <String>[];
      lanes.add(
        RouteLane(indications: indications, valid: rawLane['valid'] == true),
      );
    }
    return lanes.isEmpty ? const [] : List.unmodifiable(lanes);
  }

  static double _routePointDistanceMeters(GeoPoint first, GeoPoint second) {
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
}

/// Valhalla motorcycle routing, for the exclusions OSRM cannot express.
///
/// It sends the same request the web planner sends: `costing: motorcycle`,
/// `costing_options.motorcycle` from
/// [RoutePreferences.valhallaMotorcycleCostingOptions], and kilometre units. The
/// two surfaces therefore ask one engine one question and get one answer.
///
/// It deliberately reports no general engine manoeuvres. Valhalla numbers its
/// manoeuvre types where OSRM names them, and this app turns a manoeuvre into a
/// spoken instruction and a second-bike marker drop, so a mapping invented
/// without a verified fixture could state the wrong direction at a junction.
/// Reviewed mapped mini-roundabouts may still be added from route geometry; the
/// rest falls back to geometry-derived decision points, and
/// [PreferenceAwareRoadRoutingService] says so out loud.
class ValhallaMotorcycleRoutingService
    implements
        RoadRoutingService,
        MotorcycleCostingRoadRoutingService,
        ShapingPointRoadRoutingService,
        ExclusionRoadRoutingService {
  const ValhallaMotorcycleRoutingService({
    required this.client,
    required this.routeUrl,
    this.languageLocaleProvider,
    this.timeout = const Duration(seconds: 20),
    this.maximumResponseBytes = 5 * 1024 * 1024,
    this.readMiniRoundabouts = bundledMiniRoundabouts,
    this.readRoadJurisdictions = bundledRoadJurisdictions,
  });

  final http.Client client;
  final Uri routeUrl;
  final Locale? Function()? languageLocaleProvider;
  final Duration timeout;
  final int maximumResponseBytes;

  /// Reads the bundled mini-roundabout layer.
  ///
  /// A function rather than the catalogue itself so the asset is read lazily,
  /// off the path that builds a route, and only once per process.
  final Future<MappedMiniRoundaboutCatalogue> Function() readMiniRoundabouts;
  final Future<RoadJurisdictionCatalogue> Function() readRoadJurisdictions;

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => _routeThrough(
    waypoints,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  @override
  Future<RoadRouteResult> routeThroughMotorcycle(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => routeThrough(
    waypoints,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  @override
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  }) => _routeThrough(
    waypoints,
    shapingPointIndexes: shapingPointIndexes,
    shapingPointSearchRadiusMeters: shapingPointSearchRadiusMeters,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  @override
  Future<RoadRouteResult> routeThroughExcluding(
    List<GeoPoint> waypoints, {
    required List<GeoPoint> excludeLocations,
    Set<int>? shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => _routeThrough(
    waypoints,
    shapingPointIndexes: shapingPointIndexes,
    shapingPointSearchRadiusMeters: shapingPointSearchRadiusMeters,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
    excludeLocations: excludeLocations,
  );

  Future<RoadRouteResult> _routeThrough(
    List<GeoPoint> waypoints, {
    Set<int>? shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    double? originBearingDegrees,
    List<GeoPoint> excludeLocations = const [],
  }) async {
    if (waypoints.length < 2) {
      throw const FormatException('At least two route points are required.');
    }
    if (waypoints.length > 100) {
      throw const FormatException(
        'A maximum of 100 route points is supported.',
      );
    }
    _requireHttps(routeUrl, 'Motorcycle routing');
    final resolved = preferences ?? RoutePreferences.defaults;
    final language = valhallaLanguageForLocale(
      languageLocaleProvider?.call() ?? NavigationLanguage.currentLocale,
    );
    final request = {
      'locations': [
        for (final (index, point) in waypoints.indexed)
          {
            'lat': point.latitude,
            'lon': point.longitude,
            // `through` is Valhalla's non-stopping control and, unlike a
            // `break`, disallows a U-turn at that point.
            'type': shapingPointIndexes?.contains(index) ?? false
                ? 'through'
                : 'break',
            if ((shapingPointIndexes?.contains(index) ?? false) &&
                shapingPointSearchRadiusMeters > 0)
              'radius': shapingPointSearchRadiusMeters.round(),
            if ((shapingPointIndexes?.contains(index) ?? false) &&
                shapingPointSearchRadiusMeters > 0)
              'rank_candidates': false,
          },
      ],
      'costing': 'motorcycle',
      'costing_options': {
        'motorcycle': resolved.valhallaMotorcycleCostingOptions(),
      },
      // Valhalla excludes the one edge nearest each location. A stretch a
      // planned route was found to use against the rider's preferences is asked
      // for again without it (#840).
      if (excludeLocations.isNotEmpty)
        'exclude_locations': [
          for (final location in excludeLocations)
            {'lat': location.latitude, 'lon': location.longitude},
        ],
      'units': 'kilometers',
      'directions_options': {'units': 'kilometers', 'language': language},
    };
    final response = await client
        .get(
          routeUrl.replace(
            queryParameters: {
              ...routeUrl.queryParameters,
              'json': jsonEncode(request),
            },
          ),
          headers: _requestHeaders,
        )
        .timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _routingFailure(
        response,
        serviceName: 'Motorcycle routing',
        errorKeys: const ['error', 'message'],
        codeKeys: const ['error_code', 'code'],
      );
    }
    if (response.bodyBytes.length > maximumResponseBytes) {
      throw const FormatException('Motorcycle routing response is too large.');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final trip = decoded is Map ? decoded['trip'] : null;
    if (trip is! Map || trip['legs'] is! List) {
      final error = decoded is Map ? decoded['error'] : null;
      final providerCode = decoded is Map ? decoded['error_code'] : null;
      final detail = error is String && error.trim().isNotEmpty
          ? error.trim()
          : 'No road route was found for those stops.';
      throw RoadRoutingException(
        detail,
        providerCode: providerCode?.toString(),
        routeNotFound: _providerSaysNoRoute(providerCode, detail),
      );
    }
    final points = <GeoPoint>[];
    // Each leg's shape repeats the previous leg's last point, so a leg's own
    // shape index maps into the combined line at this offset. Recorded as the
    // legs are joined because it is the only place the two indexings meet.
    final legShapeOffsets = <int>[];
    final rawLegManeuvers = <List<Object?>>[];
    for (final leg in trip['legs'] as List) {
      if (leg is! Map) continue;
      final shape = decodeValhallaShape(leg['shape']);
      legShapeOffsets.add(points.isEmpty ? 0 : points.length - 1);
      rawLegManeuvers.add(
        leg['maneuvers'] is List ? leg['maneuvers'] as List : const [],
      );
      points.addAll(points.isEmpty ? shape : shape.skip(1));
    }
    if (points.length < 2) {
      throw const FormatException(
        'Motorcycle routing returned insufficient geometry.',
      );
    }
    final summary = trip['summary'];
    // Valhalla reports `length` in the requested units and `time` in seconds.
    final lengthKm = summary is Map ? summary['length'] : null;
    final seconds = summary is Map ? summary['time'] : null;
    if (lengthKm is! num || seconds is! num) {
      throw const FormatException('Motorcycle routing summary is invalid.');
    }
    final distanceMeters = lengthKm.toDouble() * 1000;
    final (miniRoundabouts, jurisdictions) = await (
      readMiniRoundabouts(),
      readRoadJurisdictions(),
    ).wait;
    final enriched = miniRoundabouts.enrich(
      route: points,
      maneuvers: parseManeuvers(
        route: points,
        legManeuvers: rawLegManeuvers,
        legShapeOffsets: legShapeOffsets,
        language: language,
      ),
    );
    return RoadRouteResult(
      points: List.unmodifiable(points),
      distanceMeters: distanceMeters,
      duration: Duration(milliseconds: (seconds.toDouble() * 1000).round()),
      maneuvers: confirmTrafficSides(enriched, jurisdictions),
      twistinessScore: RouteTwistiness.score(
        points,
        distanceMeters: distanceMeters,
      ),
      preferences: resolved,
    );
  }

  /// How far either side of a manoeuvre the approach and departure headings are
  /// measured.
  ///
  /// Valhalla states a manoeuvre's direction in its `type`, so this only feeds
  /// the roundabout instruction, which is derived from geometry because neither
  /// of a roundabout's own modifiers describes the direction through the
  /// junction. 20 m is chosen against that: a mini-roundabout is 10–25 m
  /// across, so it reaches the approach and exit roads rather than sampling the
  /// ring itself, while staying short enough that the next bend along is not
  /// mistaken for part of the turn.
  static const maneuverBearingSampleMeters = 20.0;

  /// Valhalla's manoeuvres, translated into the same shape the OSRM path
  /// produces.
  ///
  /// This used to be `const []`. Every route planned with a motorcycle
  /// preference — avoid motorways, prefer twisty roads (#182) — therefore
  /// arrived with **no turn instructions at all**, which is why navigation
  /// "sometimes worked and sometimes didn't" (#303): whether a rider got turn
  /// guidance depended on whether they had set a preference. Valhalla does
  /// return manoeuvres; they were simply never read.
  ///
  /// Exposed for tests so the mapping can be asserted against a real response
  /// body rather than through a mock client.
  static List<RoadRouteManeuver> parseManeuvers({
    required List<GeoPoint> route,
    required List<List<Object?>> legManeuvers,
    required List<int> legShapeOffsets,
    String language = 'en-GB',
  }) {
    final maneuvers = <RoadRouteManeuver>[];
    for (final (legIndex, raw) in legManeuvers.indexed) {
      final offset = legIndex < legShapeOffsets.length
          ? legShapeOffsets[legIndex]
          : 0;
      for (var rawIndex = 0; rawIndex < raw.length; rawIndex += 1) {
        final rawManeuver = raw[rawIndex];
        if (rawManeuver is! Map) continue;
        final type = rawManeuver['type'];
        if (type is! num) continue;
        final mapped = _valhallaManeuverType(type.toInt());
        if (mapped == null) continue;
        final beginIndex = rawManeuver['begin_shape_index'];
        if (beginIndex is! num) continue;
        final index = (offset + beginIndex.toInt()).clamp(0, route.length - 1);
        final position = route[index];
        final isRingEntry = mapped.type == 'roundabout';
        final isRingExit = mapped.type == 'exit roundabout';
        final streetInfo = _valhallaStreetInfo(
          rawManeuver['street_names'],
          fallback: rawManeuver['begin_street_names'],
        );

        if (isRingEntry) {
          final nextRaw = rawIndex + 1 < raw.length ? raw[rawIndex + 1] : null;
          final pairedExit =
              nextRaw is Map && (nextRaw['type'] as num?)?.toInt() == 27
              ? nextRaw
              : null;
          final exitCount =
              _positiveInt(rawManeuver['roundabout_exit_count']) ??
              (pairedExit != null
                  ? _positiveInt(pairedExit['roundabout_exit_count'])
                  : null);
          final approachBearing =
              _bearingApproaching(route, index) ??
              OsrmRoadRoutingService._bearing(rawManeuver['bearing_before']);
          double? exitBearing;
          int? exitIndex;
          if (pairedExit != null && pairedExit['begin_shape_index'] is num) {
            exitIndex =
                (offset + (pairedExit['begin_shape_index'] as num).toInt())
                    .clamp(0, route.length - 1);
            exitBearing =
                _bearingLeaving(route, exitIndex) ??
                OsrmRoadRoutingService._bearing(pairedExit['bearing_after']);
          }
          final exitModifier = approachBearing != null && exitBearing != null
              ? _roundaboutExitModifier(approachBearing, exitBearing)
              : null;

          maneuvers.add(
            RoadRouteManeuver(
              position: position,
              type: mapped.type,
              localizedInstruction: _instruction(rawManeuver, language),
              modifier: exitModifier,
              name: streetInfo.name,
              ref: streetInfo.ref,
              // Valhalla counts roundabout exits on the manoeuvre that enters
              // the ring, which is the same place OSRM reports `exit`.
              exitNumber: exitCount,
              bearingBeforeDegrees: approachBearing,
            ),
          );

          if (pairedExit != null && exitIndex != null) {
            final exitStreetInfo = _valhallaStreetInfo(
              pairedExit['street_names'],
              fallback: pairedExit['begin_street_names'],
            );
            maneuvers.add(
              RoadRouteManeuver(
                position: route[exitIndex],
                type: 'exit roundabout',
                localizedInstruction: _instruction(pairedExit, language),
                modifier: exitModifier,
                name: exitStreetInfo.name,
                ref: exitStreetInfo.ref,
                bearingAfterDegrees: exitBearing,
              ),
            );
            rawIndex += 1;
          }
          continue;
        }

        maneuvers.add(
          RoadRouteManeuver(
            position: position,
            type: mapped.type,
            localizedInstruction: _instruction(rawManeuver, language),
            modifier: mapped.modifier,
            name: streetInfo.name,
            ref: streetInfo.ref,
            bearingAfterDegrees: isRingExit
                ? (_bearingLeaving(route, index) ??
                      OsrmRoadRoutingService._bearing(
                        rawManeuver['bearing_after'],
                      ))
                : null,
          ),
        );
      }
    }
    return List.unmodifiable(maneuvers);
  }

  /// Valhalla's `DirectionsLeg.Maneuver.Type` as the app's own step type and
  /// modifier, or null for a manoeuvre this app has nothing to say about.
  ///
  /// The strings on the right are the OSRM vocabulary the rest of the app
  /// already speaks — `navigation_guidance.dart` maps them to a kind and a
  /// direction — so both engines converge before anything downstream sees them.
  static ({String type, String? modifier})? _valhallaManeuverType(int type) =>
      switch (type) {
        1 || 2 || 3 => (type: 'depart', modifier: null),
        4 || 5 || 6 => (type: 'arrive', modifier: null),
        7 => (type: 'new name', modifier: null),
        8 => (type: 'continue', modifier: 'straight'),
        9 => (type: 'turn', modifier: 'slight right'),
        10 => (type: 'turn', modifier: 'right'),
        11 => (type: 'turn', modifier: 'sharp right'),
        // Valhalla distinguishes which way round a U-turn is ridden; the app
        // deliberately never names a side for one, because that depends on the
        // driving side rather than on the route.
        12 || 13 => (type: 'turn', modifier: 'uturn'),
        14 => (type: 'turn', modifier: 'sharp left'),
        15 => (type: 'turn', modifier: 'left'),
        16 => (type: 'turn', modifier: 'slight left'),
        17 => (type: 'on ramp', modifier: 'straight'),
        18 => (type: 'on ramp', modifier: 'right'),
        19 => (type: 'on ramp', modifier: 'left'),
        20 => (type: 'off ramp', modifier: 'right'),
        21 => (type: 'off ramp', modifier: 'left'),
        22 => (type: 'fork', modifier: 'straight'),
        23 => (type: 'fork', modifier: 'right'),
        24 => (type: 'fork', modifier: 'left'),
        25 => (type: 'merge', modifier: null),
        26 => (type: 'roundabout', modifier: null),
        27 => (type: 'exit roundabout', modifier: null),
        37 => (type: 'merge', modifier: 'right'),
        38 => (type: 'merge', modifier: 'left'),
        // Ferries, transit, lifts and building entrances are not steps a
        // motorcycle route can act on, and inventing a direction for one would
        // be worse than leaving it out.
        _ => null,
      };

  static final _roadRefPattern = RegExp(
    r'^[A-Z]{1,3}[\s-]?\d+[A-Z]?$',
    caseSensitive: false,
  );

  static ({String language, String text, String? verbal})? _instruction(
    Map maneuver,
    String language,
  ) {
    final text = maneuver['instruction'];
    if (text is! String || text.trim().isEmpty) return null;
    final verbal = maneuver['verbal_pre_transition_instruction'];
    return (
      language: language,
      text: text.trim(),
      verbal: verbal is String && verbal.trim().isNotEmpty
          ? verbal.trim()
          : null,
    );
  }

  static ({String? name, String? ref}) _valhallaStreetInfo(
    Object? streetNames, {
    Object? fallback,
  }) {
    final list = _nonEmptyStrings(streetNames).isNotEmpty
        ? _nonEmptyStrings(streetNames)
        : _nonEmptyStrings(fallback);
    if (list.isEmpty) return (name: null, ref: null);
    final primary = list.first;
    String? ref;
    for (final candidate in list.skip(1)) {
      if (_roadRefPattern.hasMatch(candidate)) {
        ref = candidate;
        break;
      }
    }
    return (name: primary, ref: ref);
  }

  static List<String> _nonEmptyStrings(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }

  static int? _positiveInt(Object? raw) {
    if (raw is! num) return null;
    final value = raw.toInt();
    return value > 0 ? value : null;
  }

  static String _roundaboutExitModifier(
    double approachBearing,
    double exitBearing,
  ) {
    final delta = ((exitBearing - approachBearing + 540) % 360) - 180;
    final magnitude = delta.abs();
    if (magnitude <= 38) return 'straight';
    if (magnitude > 160) return 'uturn';
    final right = delta > 0;
    if (magnitude <= 60) return right ? 'slight right' : 'slight left';
    if (magnitude <= 120) return right ? 'right' : 'left';
    return right ? 'sharp right' : 'sharp left';
  }

  /// Heading on the way in, measured back along the route.
  static double? _bearingApproaching(List<GeoPoint> route, int index) {
    final from = _pointBackFrom(route, index, maneuverBearingSampleMeters);
    if (from == null || _distanceMeters(from, route[index]) < 1.0) return null;
    return _bearingDegrees(from, route[index]);
  }

  /// Heading on the way out, measured forward along the route.
  static double? _bearingLeaving(List<GeoPoint> route, int index) {
    final to = _pointForwardFrom(route, index, maneuverBearingSampleMeters);
    if (to == null || _distanceMeters(route[index], to) < 1.0) return null;
    return _bearingDegrees(route[index], to);
  }

  static GeoPoint? _pointBackFrom(
    List<GeoPoint> route,
    int index,
    double meters,
  ) {
    var remaining = meters;
    for (var i = index; i > 0; i -= 1) {
      remaining -= _distanceMeters(route[i - 1], route[i]);
      if (remaining <= 0) return route[i - 1];
    }
    return index > 0 ? route.first : null;
  }

  static GeoPoint? _pointForwardFrom(
    List<GeoPoint> route,
    int index,
    double meters,
  ) {
    var remaining = meters;
    for (var i = index; i < route.length - 1; i += 1) {
      remaining -= _distanceMeters(route[i], route[i + 1]);
      if (remaining <= 0) return route[i + 1];
    }
    return index < route.length - 1 ? route.last : null;
  }

  /// Valhalla encodes leg shapes as a precision-6 encoded polyline.
  static List<GeoPoint> decodeValhallaShape(Object? encoded) {
    if (encoded is! String || encoded.isEmpty) return const [];
    const factor = 1000000.0;
    final points = <GeoPoint>[];
    var index = 0;
    var latitude = 0;
    var longitude = 0;
    int readValue() {
      var result = 0;
      var shift = 0;
      int byte;
      do {
        if (index >= encoded.length) {
          throw const FormatException(
            'Motorcycle routing returned an invalid route shape.',
          );
        }
        byte = encoded.codeUnitAt(index) - 63;
        index += 1;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);
      return result.isOdd ? ~(result >> 1) : result >> 1;
    }

    while (index < encoded.length) {
      latitude += readValue();
      longitude += readValue();
      points.add(
        GeoPoint(latitude: latitude / factor, longitude: longitude / factor),
      );
    }
    return points;
  }
}

/// Sends a request to whichever engine can honour the rider's preferences.
///
/// The dispatch rule is [RoutePreferences.requiresMotorcycleCosting], which is
/// the web planner's `requestRoadRoute` rule. Same rule, same engine, same
/// options, same route.
class PreferenceAwareRoadRoutingService
    implements
        RoadRoutingService,
        MotorcycleCostingRoadRoutingService,
        StandardCostingRoadRoutingService,
        ShapingPointRoadRoutingService,
        ExclusionRoadRoutingService {
  const PreferenceAwareRoadRoutingService({
    required this.osrm,
    required this._motorcycle,
    this.languageLocaleProvider,
  });

  /// Warning shown when a planned route came back with no turn instructions.
  ///
  /// It used to say the motorcycle router "does not return turn instructions",
  /// and to be shown on every preference-routed plan. Both halves were wrong:
  /// Valhalla does return manoeuvres — they were being discarded — and nothing
  /// in the app ever worked ordinary junctions out from the route shape, so the
  /// sentence described a fallback that did not exist. A rider setting "avoid
  /// motorways" was silently choosing a route with no turn guidance (#303).
  ///
  /// It is kept, because a route with no manoeuvres is still possible and must
  /// still be said out loud, but it is now raised on the fact rather than on
  /// the engine.
  static const motorcycleManeuverWarning =
      'This route came back with no turn instructions, so the app will not '
      'announce junctions on it. The line on the map is still the route to '
      'follow.';

  final RoadRoutingService osrm;
  final RoadRoutingService _motorcycle;
  final Locale? Function()? languageLocaleProvider;

  RoadRoutingService get motorcycle {
    final service = _motorcycle;
    if (service is! ValhallaMotorcycleRoutingService ||
        languageLocaleProvider == null) {
      return service;
    }
    return ValhallaMotorcycleRoutingService(
      client: service.client,
      routeUrl: service.routeUrl,
      languageLocaleProvider: languageLocaleProvider,
      timeout: service.timeout,
      maximumResponseBytes: service.maximumResponseBytes,
      readMiniRoundabouts: service.readMiniRoundabouts,
      readRoadJurisdictions: service.readRoadJurisdictions,
    );
  }

  bool usesMotorcycleCosting(RoutePreferences? preferences) =>
      preferences?.requiresMotorcycleCosting ?? false;

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => usesMotorcycleCosting(preferences)
      ? motorcycle.routeThrough(
          waypoints,
          preferences: preferences,
          originBearingDegrees: originBearingDegrees,
        )
      : osrm.routeThrough(
          waypoints,
          preferences: preferences,
          originBearingDegrees: originBearingDegrees,
        );

  @override
  Future<RoadRouteResult> routeThroughMotorcycle(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => motorcycle.routeThrough(
    waypoints,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  @override
  Future<RoadRouteResult> routeThroughStandard(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) => osrm.routeThrough(
    waypoints,
    preferences: preferences,
    originBearingDegrees: originBearingDegrees,
  );

  /// Always Valhalla: OSRM cannot be told which roads not to use.
  @override
  Future<RoadRouteResult> routeThroughExcluding(
    List<GeoPoint> waypoints, {
    required List<GeoPoint> excludeLocations,
    Set<int>? shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) {
    final service = motorcycle;
    if (service is! ExclusionRoadRoutingService) {
      throw const RoadRoutingException(
        'This motorcycle router cannot exclude roads.',
      );
    }
    return (service as ExclusionRoadRoutingService).routeThroughExcluding(
      waypoints,
      excludeLocations: excludeLocations,
      shapingPointIndexes: shapingPointIndexes,
      shapingPointSearchRadiusMeters: shapingPointSearchRadiusMeters,
      preferences: preferences,
      originBearingDegrees: originBearingDegrees,
    );
  }

  @override
  Future<RoadRouteResult> routeThroughShapingPoints(
    List<GeoPoint> waypoints, {
    required Set<int> shapingPointIndexes,
    double shapingPointSearchRadiusMeters = 0,
    RoutePreferences? preferences,
    RoadRoutingCosting costing = RoadRoutingCosting.preferred,
    double? originBearingDegrees,
  }) {
    final selected = switch (costing) {
      RoadRoutingCosting.preferred =>
        usesMotorcycleCosting(preferences) ? motorcycle : osrm,
      RoadRoutingCosting.motorcycle => motorcycle,
      RoadRoutingCosting.standard => osrm,
    };
    return selected is ShapingPointRoadRoutingService
        ? (selected as ShapingPointRoadRoutingService)
              .routeThroughShapingPoints(
                waypoints,
                shapingPointIndexes: shapingPointIndexes,
                shapingPointSearchRadiusMeters: shapingPointSearchRadiusMeters,
                preferences: preferences,
                originBearingDegrees: originBearingDegrees,
              )
        : selected.routeThrough(
            waypoints,
            preferences: preferences,
            originBearingDegrees: originBearingDegrees,
          );
  }
}

class DestinationMatch {
  const DestinationMatch({required this.label, required this.point});

  final String label;
  final GeoPoint point;
}

abstract interface class DestinationSearchService {
  Future<List<DestinationMatch>> search(String query);
}

/// Optional capability for geocoders that can bias results toward a rider's
/// location (or the UK default) without restricting global searches.
abstract interface class LocationBiasedDestinationSearchService {
  Future<List<DestinationMatch>> searchNear(String query, {GeoPoint? near});
}

/// Searches with location bias when [service] supports it, falling back to
/// plain [DestinationSearchService.search] otherwise.
Future<List<DestinationMatch>> searchDestination(
  DestinationSearchService service,
  String query, {
  GeoPoint? near,
}) => service is LocationBiasedDestinationSearchService
    ? (service as LocationBiasedDestinationSearchService).searchNear(
        query,
        near: near,
      )
    : service.search(query);

/// UK & Ireland default viewport for Nominatim location bias (west, north,
/// east, south). Used only when no rider position is supplied, and always
/// without `bounded=1`, so global searches still work anywhere in the world.
const _ukDefaultBiasCenter = GeoPoint(latitude: 53.5, longitude: -2.0);
const _ukBiasWest = -8.7;
const _ukBiasNorth = 60.9;
const _ukBiasEast = 1.8;
const _ukBiasSouth = 49.8;

/// Half-span in degrees (~111 km N/S) for a location-biased Nominatim viewbox
/// centered on a known rider position anywhere in the world.
const _nearViewboxHalfSpanDegrees = 1.0;

String _nominatimViewboxFor(GeoPoint? near) {
  if (near == null) {
    return '${_ukBiasWest.toStringAsFixed(2)},${_ukBiasNorth.toStringAsFixed(2)},'
        '${_ukBiasEast.toStringAsFixed(2)},${_ukBiasSouth.toStringAsFixed(2)}';
  }
  final west = (near.longitude - _nearViewboxHalfSpanDegrees).clamp(
    -180.0,
    180.0,
  );
  final north = (near.latitude + _nearViewboxHalfSpanDegrees).clamp(
    -90.0,
    90.0,
  );
  final east = (near.longitude + _nearViewboxHalfSpanDegrees).clamp(
    -180.0,
    180.0,
  );
  final south = (near.latitude - _nearViewboxHalfSpanDegrees).clamp(
    -90.0,
    90.0,
  );
  return '${west.toStringAsFixed(2)},${north.toStringAsFixed(2)},'
      '${east.toStringAsFixed(2)},${south.toStringAsFixed(2)}';
}

List<DestinationMatch> _rankMatchesByProximity(
  List<DestinationMatch> matches,
  GeoPoint reference,
) {
  if (matches.length <= 1) return List<DestinationMatch>.unmodifiable(matches);
  final indexed = matches.indexed.toList(growable: false)
    ..sort((first, second) {
      final byDistance = _distanceMeters(
        reference,
        first.$2.point,
      ).compareTo(_distanceMeters(reference, second.$2.point));
      return byDistance != 0 ? byDistance : first.$1.compareTo(second.$1);
    });
  return List<DestinationMatch>.unmodifiable(indexed.map((entry) => entry.$2));
}

String _biasedCacheKey(String normalizedQuery, GeoPoint? near) => near == null
    ? normalizedQuery
    : '$normalizedQuery@${(near.latitude * 10).round()},${(near.longitude * 10).round()}';

class NominatimDestinationSearchService
    implements
        DestinationSearchService,
        LocationBiasedDestinationSearchService {
  NominatimDestinationSearchService({
    required this.client,
    required this.baseUrl,
    this.timeout = const Duration(seconds: 10),
    this.biasPoint,
  });

  final http.Client client;
  final Uri baseUrl;
  final Duration timeout;
  final GeoPoint? Function()? biasPoint;
  final Map<String, List<DestinationMatch>> _cache = {};

  @override
  Future<List<DestinationMatch>> search(String query) =>
      searchNear(query, near: biasPoint?.call());

  @override
  Future<List<DestinationMatch>> searchNear(
    String query, {
    GeoPoint? near,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Enter a destination.');
    }
    final coordinates = _parseCoordinates(trimmed);
    if (coordinates != null) {
      return [DestinationMatch(label: trimmed, point: coordinates)];
    }
    final effectiveNear = near ?? biasPoint?.call();
    final cacheKey = _biasedCacheKey(trimmed.toLowerCase(), effectiveNear);
    final cached = _cache[cacheKey];
    if (cached != null) return cached;
    _requireHttps(baseUrl, 'Destination search');
    final uri = baseUrl.replace(
      path: '${_basePath(baseUrl)}/search',
      queryParameters: {
        'q': trimmed,
        'format': 'jsonv2',
        'limit': '5',
        'addressdetails': '0',
        // Bias toward the rider's area (or UK default) without `bounded=1`,
        // so worldwide destinations remain searchable.
        'viewbox': _nominatimViewboxFor(effectiveNear),
      },
    );
    final response = await client
        .get(uri, headers: _requestHeaders)
        .timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FormatException(
        'Destination search failed (${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Destination search response is invalid.');
    }
    final matches = <DestinationMatch>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final latitude = double.tryParse('${item['lat'] ?? ''}');
      final longitude = double.tryParse('${item['lon'] ?? ''}');
      final label = item['display_name'];
      if (latitude == null ||
          longitude == null ||
          label is! String ||
          label.trim().isEmpty) {
        continue;
      }
      matches.add(
        DestinationMatch(
          label: label.trim(),
          point: GeoPoint(latitude: latitude, longitude: longitude),
        ),
      );
    }
    if (matches.isEmpty) {
      throw FormatException('No destination matched "$trimmed".');
    }
    final result = _rankMatchesByProximity(
      matches,
      effectiveNear ?? _ukDefaultBiasCenter,
    );
    _cache[cacheKey] = result;
    return result;
  }
}

/// Destination search against Photon, the geocoder the self-hosted routing
/// service runs (#917). Same contract as [NominatimDestinationSearchService]:
/// one request per submitted query, five results, coordinates parsed locally,
/// location bias when a rider position is known, and an in-memory cache.
class PhotonDestinationSearchService
    implements
        DestinationSearchService,
        LocationBiasedDestinationSearchService {
  PhotonDestinationSearchService({
    required this.client,
    required this.baseUrl,
    this.timeout = const Duration(seconds: 10),
    this.biasPoint,
  });

  final http.Client client;
  final Uri baseUrl;
  final Duration timeout;
  final GeoPoint? Function()? biasPoint;
  final Map<String, List<DestinationMatch>> _cache = {};

  @override
  Future<List<DestinationMatch>> search(String query) =>
      searchNear(query, near: biasPoint?.call());

  @override
  Future<List<DestinationMatch>> searchNear(
    String query, {
    GeoPoint? near,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Enter a destination.');
    }
    final coordinates = _parseCoordinates(trimmed);
    if (coordinates != null) {
      return [DestinationMatch(label: trimmed, point: coordinates)];
    }
    final effectiveNear = near ?? biasPoint?.call();
    final cacheKey = _biasedCacheKey(trimmed.toLowerCase(), effectiveNear);
    final cached = _cache[cacheKey];
    if (cached != null) return cached;
    _requireHttps(baseUrl, 'Destination search');
    final uri = baseUrl.replace(
      path: '${_basePath(baseUrl)}/api',
      queryParameters: {
        'q': trimmed,
        'limit': '5',
        if (effectiveNear != null) ...{
          'lat': effectiveNear.latitude.toStringAsFixed(4),
          'lon': effectiveNear.longitude.toStringAsFixed(4),
        },
      },
    );
    final response = await client
        .get(uri, headers: _requestHeaders)
        .timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FormatException(
        'Destination search failed (${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final features = decoded is Map ? decoded['features'] : null;
    if (features is! List) {
      throw const FormatException('Destination search response is invalid.');
    }
    final matches = <DestinationMatch>[];
    for (final feature in features) {
      if (feature is! Map) continue;
      final geometry = feature['geometry'];
      final position = geometry is Map ? geometry['coordinates'] : null;
      final properties = feature['properties'];
      if (position is! List ||
          position.length < 2 ||
          position[0] is! num ||
          position[1] is! num ||
          properties is! Map) {
        continue;
      }
      // GeoJSON order: longitude first.
      final longitude = (position[0] as num).toDouble();
      final latitude = (position[1] as num).toDouble();
      final label = photonLabel(properties);
      if (label.isEmpty ||
          latitude.abs() > 90 ||
          longitude.abs() > 180 ||
          !latitude.isFinite ||
          !longitude.isFinite) {
        continue;
      }
      matches.add(
        DestinationMatch(
          label: label,
          point: GeoPoint(latitude: latitude, longitude: longitude),
        ),
      );
    }
    if (matches.isEmpty) {
      throw FormatException('No destination matched "$trimmed".');
    }
    final result = effectiveNear != null
        ? _rankMatchesByProximity(matches, effectiveNear)
        : List<DestinationMatch>.unmodifiable(matches);
    _cache[cacheKey] = result;
    return result;
  }

  /// A one-line label in the shape Nominatim's `display_name` has: the place,
  /// its street address, then the wider areas, without repeating a part.
  static String photonLabel(Map<dynamic, dynamic> properties) {
    String? text(String key) {
      final value = properties[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    final street = text('street');
    final number = text('housenumber');
    final parts = <String>[
      ?text('name'),
      if (street != null) number == null ? street : '$number $street',
      ?text('district'),
      ?(text('city') ?? text('locality')),
      ?text('county'),
      ?text('postcode'),
      ?text('country'),
    ];
    final seen = <String>{};
    return parts.where((part) => seen.add(part.toLowerCase())).join(', ');
  }
}

/// The destination search the resolved geocoder speaks.
DestinationSearchService buildDestinationSearchService({
  required http.Client client,
  required RoutingConfiguration configuration,
}) => switch (configuration.geocoderApi) {
  GeocoderApi.photon => PhotonDestinationSearchService(
    client: client,
    baseUrl: configuration.geocodingBaseUrl,
  ),
  GeocoderApi.nominatim => NominatimDestinationSearchService(
    client: client,
    baseUrl: configuration.geocodingBaseUrl,
  ),
};

class DestinationRoutePlanner {
  DestinationRoutePlanner({
    this.loadBikeProfile,
    required this.searchService,
    required this.routingService,
    String Function()? idFactory,
    DateTime Function()? clock,
  }) : _idFactory = idFactory ?? const Uuid().v4,
       _clock = clock ?? DateTime.now;

  final Future<BikeProfileStore> Function()? loadBikeProfile;
  final DestinationSearchService searchService;
  final RoadRoutingService routingService;
  final String Function() _idFactory;
  final DateTime Function() _clock;

  Future<DestinationRoutePlan> planForReview({
    GeoPoint? origin,
    String? originQuery,
    List<String> stopQueries = const [],
    required String query,
    DestinationMatch? selectedDestination,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    RoutePreferences preferences = RoutePreferences.defaults,
  }) async {
    final warnings = <String>[];
    final GeoPoint resolvedOrigin;
    String originLabel;
    if (originQuery != null && originQuery.trim().isNotEmpty) {
      final originMatches = await searchDestination(
        searchService,
        originQuery,
        near: origin,
      );
      if (originMatches.length > 1) {
        warnings.add(
          'The start location had ${originMatches.length} possible matches. '
          'Check the selected pin before confirming.',
        );
      }
      resolvedOrigin = originMatches.first.point;
      originLabel = originMatches.first.label;
    } else if (origin != null) {
      resolvedOrigin = origin;
      originLabel = 'Current location';
    } else {
      throw const FormatException(
        'A start location or current position is required.',
      );
    }

    final resolvedStops = <DestinationMatch>[];
    for (var index = 0; index < stopQueries.length; index += 1) {
      final value = stopQueries[index].trim();
      if (value.isEmpty) continue;
      final matches = await searchDestination(
        searchService,
        value,
        near: resolvedOrigin,
      );
      if (matches.length > 1) {
        warnings.add(
          'Stop ${index + 1} had ${matches.length} possible matches. '
          'Check the selected pin before confirming.',
        );
      }
      resolvedStops.add(matches.first);
    }

    final destinationMatches = selectedDestination == null
        ? await searchDestination(searchService, query, near: resolvedOrigin)
        : [selectedDestination];
    if (selectedDestination == null && destinationMatches.length > 1) {
      warnings.add(
        'The destination had ${destinationMatches.length} possible matches. '
        'Check the selected pin before confirming.',
      );
    }
    final destination = destinationMatches.first;
    final points = [
      resolvedOrigin,
      ...resolvedStops.map((stop) => stop.point),
      destination.point,
    ];
    final store = await loadBikeProfile?.call();
    if (store != null && store.hasProfile) {
      final bike = store.profile;
      preferences = preferences.withBikeProfile(bike);
      if (!preferences.avoidMotorways) {
        final catalogue = await bundledRoadJurisdictions();
        if (points.any(
          (point) => bike.mustAvoidMotorwaysInCountry(
            catalogue
                .resolve(latitude: point.latitude, longitude: point.longitude)
                ?.countryCode,
          ),
        )) {
          preferences = preferences.copyWith(avoidMotorways: true);
        }
      }
    }
    final roadRoute = await routingService.routeThrough(
      points,
      preferences: preferences,
    );
    // Raised on what came back, not on which engine was asked. Warning every
    // preference-routed plan was how a real absence of turn guidance stayed
    // invisible: it was indistinguishable from the standing notice (#303).
    if (roadRoute.maneuvers.isEmpty) {
      warnings.add(PreferenceAwareRoadRoutingService.motorcycleManeuverWarning);
    }
    final id = _idFactory();
    final route = ImportedRoute(
      id: id,
      name: 'To ${_shortLabel(destination.label)}',
      description:
          'Road route generated by Tail End Charlie. '
          '${MeasurementFormatter(distanceUnit).distance(roadRoute.distanceMeters)}, '
          '${_durationLabel(roadRoute.duration)}. '
          '${preferences.summary}',
      importedAt: _clock().toUtc(),
      sourceFileName: 'ride-relay-destination-$id.gpx',
      paths: [
        RoutePath(
          kind: RoutePathKind.track,
          name: 'Road route to ${_shortLabel(destination.label)}',
          points: roadRoute.points,
        ),
      ],
      waypoints: [
        RouteWaypoint(
          point: resolvedOrigin,
          name: originLabel == 'Current location'
              ? 'Start'
              : _shortLabel(originLabel),
          description: originLabel,
          symbol: 'Flag, Blue',
        ),
        for (var index = 0; index < resolvedStops.length; index += 1)
          RouteWaypoint(
            point: resolvedStops[index].point,
            name: _shortLabel(resolvedStops[index].label),
            description: resolvedStops[index].label,
            symbol: 'Flag, Green',
          ),
        RouteWaypoint(
          point: destination.point,
          name: _shortLabel(destination.label),
          description: destination.label,
          symbol: 'Flag, Red',
        ),
      ],
      maneuvers: roadRoute.maneuvers,
      preferences: preferences,
      plannedDuration: roadRoute.duration,
    );
    return DestinationRoutePlan(
      route: route,
      distanceMeters: roadRoute.distanceMeters,
      duration: roadRoute.duration,
      twistinessScore: roadRoute.twistinessScore,
      warnings: List.unmodifiable(warnings),
      verification: roadRoute.verification,
    );
  }

  /// [originQuery] is geocoded the same way [query] (the destination)
  /// already is, and takes priority when given - the route need not start
  /// from the rider's current location. [origin] is the fallback used only
  /// when there is no [originQuery]; at least one of the two is required.
  Future<ImportedRoute> plan({
    GeoPoint? origin,
    String? originQuery,
    List<String> stopQueries = const [],
    required String query,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    RoutePreferences preferences = RoutePreferences.defaults,
  }) async {
    return (await planForReview(
      origin: origin,
      originQuery: originQuery,
      stopQueries: stopQueries,
      query: query,
      distanceUnit: distanceUnit,
      preferences: preferences,
    )).route;
  }
}

class DestinationRoutePlan {
  const DestinationRoutePlan({
    required this.route,
    required this.distanceMeters,
    required this.duration,
    this.twistinessScore,
    this.warnings = const [],
    this.verification,
  });

  final ImportedRoute route;
  final double distanceMeters;
  final Duration duration;

  /// The route's own twistiness, so the app can show the same number the web
  /// planner shows for the same geometry.
  final double? twistinessScore;
  final List<String> warnings;

  /// What checking the route against the rider's preferences found, or null
  /// when it was not checked. Kept apart from [warnings] so the review can
  /// replace it when the route changes under it (#840).
  final RouteVerification? verification;
}

/// Replaces an engine's per-step traffic-side claim with the country fact.
///
/// This is deliberately applied to every route provider. OSRM once returned
/// `right` for a UK roundabout; Valhalla returns no traffic side at all. The
/// same offline country layer fixes both without special-casing a junction or
/// assuming the phone locale is where the route will be ridden.
List<RoadRouteManeuver> confirmTrafficSides(
  List<RoadRouteManeuver> maneuvers,
  RoadJurisdictionCatalogue jurisdictions,
) => List.unmodifiable([
  for (final maneuver in maneuvers)
    if (jurisdictions.resolve(
          latitude: maneuver.position.latitude,
          longitude: maneuver.position.longitude,
        )
        case final jurisdiction?)
      RoadRouteManeuver(
        position: maneuver.position,
        type: maneuver.type,
        localizedInstruction: maneuver.localizedInstruction,
        modifier: maneuver.modifier,
        name: maneuver.name,
        ref: maneuver.ref,
        exitNumber: maneuver.exitNumber,
        drivingSide: jurisdiction.drivingSide.name,
        trafficSideConfirmed: true,
        bearingBeforeDegrees: maneuver.bearingBeforeDegrees,
        bearingAfterDegrees: maneuver.bearingAfterDegrees,
        lanes: maneuver.lanes,
        junction: maneuver.junction,
      )
    else
      maneuver,
]);

({GeoPoint point, double progressMeters, double distanceMeters})
_projectOntoRoute(GeoPoint point, List<GeoPoint> route) {
  const earthRadius = 6371000.0;
  final referenceLatitude = point.latitude * math.pi / 180;
  var travelled = 0.0;
  var bestDistance = double.infinity;
  var bestProgress = 0.0;
  var bestPoint = route.first;
  for (var index = 0; index < route.length - 1; index += 1) {
    final start = route[index];
    final end = route[index + 1];
    final startX =
        (start.longitude - point.longitude) *
        math.pi /
        180 *
        math.cos(referenceLatitude) *
        earthRadius;
    final startY =
        (start.latitude - point.latitude) * math.pi / 180 * earthRadius;
    final endX =
        (end.longitude - point.longitude) *
        math.pi /
        180 *
        math.cos(referenceLatitude) *
        earthRadius;
    final endY = (end.latitude - point.latitude) * math.pi / 180 * earthRadius;
    final deltaX = endX - startX;
    final deltaY = endY - startY;
    final lengthSquared = deltaX * deltaX + deltaY * deltaY;
    final fraction = lengthSquared <= 0
        ? 0.0
        : (-(startX * deltaX + startY * deltaY) / lengthSquared).clamp(
            0.0,
            1.0,
          );
    final nearestX = startX + deltaX * fraction;
    final nearestY = startY + deltaY * fraction;
    final distance = math.sqrt(nearestX * nearestX + nearestY * nearestY);
    final segmentLength = _distanceMeters(start, end);
    if (distance < bestDistance) {
      bestDistance = distance;
      bestProgress = travelled + segmentLength * fraction;
      bestPoint = GeoPoint(
        latitude: start.latitude + (end.latitude - start.latitude) * fraction,
        longitude:
            start.longitude + (end.longitude - start.longitude) * fraction,
      );
    }
    travelled += segmentLength;
  }
  return (
    point: bestPoint,
    progressMeters: bestProgress,
    distanceMeters: bestDistance,
  );
}

GeoPoint _pointAtRouteProgress(List<GeoPoint> route, double progressMeters) {
  if (progressMeters <= 0) return route.first;
  var travelled = 0.0;
  for (var index = 0; index < route.length - 1; index += 1) {
    final start = route[index];
    final end = route[index + 1];
    final segmentLength = _distanceMeters(start, end);
    if (segmentLength > 0 && travelled + segmentLength >= progressMeters) {
      final fraction = (progressMeters - travelled) / segmentLength;
      return GeoPoint(
        latitude: start.latitude + (end.latitude - start.latitude) * fraction,
        longitude:
            start.longitude + (end.longitude - start.longitude) * fraction,
      );
    }
    travelled += segmentLength;
  }
  return route.last;
}

double _distanceMeters(GeoPoint first, GeoPoint second) {
  const earthRadius = 6371000.0;
  final firstLatitude = first.latitude * math.pi / 180;
  final secondLatitude = second.latitude * math.pi / 180;
  final deltaLatitude = (second.latitude - first.latitude) * math.pi / 180;
  final deltaLongitude = (second.longitude - first.longitude) * math.pi / 180;
  final a =
      math.sin(deltaLatitude / 2) * math.sin(deltaLatitude / 2) +
      math.cos(firstLatitude) *
          math.cos(secondLatitude) *
          math.sin(deltaLongitude / 2) *
          math.sin(deltaLongitude / 2);
  return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _bearingDegrees(GeoPoint first, GeoPoint second) {
  final firstLatitude = first.latitude * math.pi / 180;
  final secondLatitude = second.latitude * math.pi / 180;
  final deltaLongitude = (second.longitude - first.longitude) * math.pi / 180;
  final y = math.sin(deltaLongitude) * math.cos(secondLatitude);
  final x =
      math.cos(firstLatitude) * math.sin(secondLatitude) -
      math.sin(firstLatitude) *
          math.cos(secondLatitude) *
          math.cos(deltaLongitude);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

bool _isRoundaboutManeuver(String type) => const {
  'roundabout',
  'rotary',
  'roundabout turn',
  'exit roundabout',
  'exit rotary',
}.contains(type.trim().toLowerCase());

RoadRoutingException _routingFailure(
  http.Response response, {
  required String serviceName,
  required List<String> errorKeys,
  required List<String> codeKeys,
}) {
  String? detail;
  Object? providerCode;
  try {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map) {
      for (final key in errorKeys) {
        final value = decoded[key];
        if (value is String && value.trim().isNotEmpty) {
          detail = value.trim();
          break;
        }
      }
      for (final key in codeKeys) {
        final value = decoded[key];
        if (value != null) {
          providerCode = value;
          break;
        }
      }
    }
  } on Object {
    // A non-JSON failure still has its HTTP status as a safe fallback.
  }
  return RoadRoutingException(
    detail == null
        ? '$serviceName failed (${response.statusCode}).'
        : '$serviceName failed: $detail',
    statusCode: response.statusCode,
    providerCode: providerCode?.toString(),
    routeNotFound: _providerSaysNoRoute(providerCode, detail),
  );
}

bool _providerSaysNoRoute(Object? code, String? detail) {
  final normalizedCode = code?.toString().trim().toLowerCase();
  final normalizedDetail = detail?.trim().toLowerCase() ?? '';
  return normalizedCode == '442' ||
      normalizedCode == 'noroute' ||
      normalizedDetail.contains('no path could be found') ||
      normalizedDetail.contains('no road route') ||
      normalizedDetail.contains('no suitable edges');
}

const _requestHeaders = {
  'Accept': 'application/json',
  'User-Agent': 'TailEndCharlie/1.0 (https://github.com/osholt/tailendcharlie)',
  'X-Client-Id': routingClientId,
};

String _basePath(Uri base) {
  final path = base.path.endsWith('/')
      ? base.path.substring(0, base.path.length - 1)
      : base.path;
  return path == '/' ? '' : path;
}

void _requireHttps(Uri uri, String service) {
  if (uri.scheme != 'https' || uri.host.isEmpty) {
    throw FormatException('$service must use a configured HTTPS service.');
  }
}

GeoPoint? _parseCoordinates(String value) {
  final match = RegExp(
    r'^\s*(-?\d+(?:\.\d+)?)\s*[, ]\s*(-?\d+(?:\.\d+)?)\s*$',
  ).firstMatch(value);
  if (match == null) return null;
  final latitude = double.tryParse(match.group(1)!);
  final longitude = double.tryParse(match.group(2)!);
  if (latitude == null ||
      longitude == null ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    throw const FormatException('Destination coordinates are invalid.');
  }
  return GeoPoint(latitude: latitude, longitude: longitude);
}

String _shortLabel(String label) => label.split(',').first.trim();

String _durationLabel(Duration duration) {
  final minutes = (duration.inSeconds / 60).round();
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}
