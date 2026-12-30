/// Between the map's route types and the fuel stop search (#951).
///
/// The fuel services work in `domain/geo_point.dart`; the map and the plan
/// surface work in the route model's points. This is the one place the two
/// meet, so neither large file has to import both and rename one.
library;

import '../../domain/geo_point.dart' as geo;
import '../../domain/imported_route.dart';
import '../../domain/ride_plan.dart';
import '../../services/fuel_prices.dart';
import '../../services/fuel_station_catalogue.dart';
import '../../services/fuel_stop_finder.dart';
import '../../services/fuel_stop_ranking.dart';
import '../../services/geo_calculations.dart';
import '../../services/gpx_exporter.dart';
import '../../services/planned_fuel_stops.dart';
import '../../services/route_marker_plan.dart';
import '../../services/route_progress.dart';

/// The GPX symbol a fuel stop is saved with, so other navigation apps draw a
/// pump rather than a flag.
const fuelStopSymbol = 'Gas Station';

geo.GeoPoint _geo(GeoPoint point) =>
    geo.GeoPoint(latitude: point.latitude, longitude: point.longitude);

/// Where to search, from what the map knows.
///
/// [remainingPaths] is the route still to ride while navigating; it wins when
/// it has a line. Otherwise [routePath] is cut at the rider if they are on it,
/// or taken whole if they are not (a plan made from somewhere else). Without a
/// route, the search is around [rider]. Null when there is neither.
FuelStopQuery? fuelStopQueryFor({
  List<GeoPoint>? routePath,
  List<List<GeoPoint>>? remainingPaths,
  GeoPoint? rider,
}) {
  final origin = rider == null ? null : _geo(rider);
  final remaining = [
    for (final path in remainingPaths ?? const <List<GeoPoint>>[])
      for (final point in path) _geo(point),
  ];
  if (remaining.length >= 2) {
    return FuelStopQuery(routeAhead: remaining, origin: origin);
  }
  final path = [
    for (final point in routePath ?? const <GeoPoint>[]) _geo(point),
  ];
  if (path.length >= 2) {
    final ahead = origin == null ? null : routeAheadOf(path, origin);
    return FuelStopQuery(routeAhead: ahead ?? path, origin: origin);
  }
  if (origin == null) return null;
  return FuelStopQuery(origin: origin);
}

String _description(FuelStopOption option) {
  final station = option.station;
  return station.kind == FuelStationKind.charging
      ? 'Charger · ${station.chargerSummary}'
      : 'Fuel station';
}

/// The chosen station as a stop on a plan.
RidePlanPlace fuelStopPlace(FuelStopOption option) => RidePlanPlace(
  point: GeoPoint(
    latitude: option.station.point.latitude,
    longitude: option.station.point.longitude,
  ),
  label: option.label,
  description: _description(option),
  symbol: fuelStopSymbol,
);

/// The chosen station as a waypoint on a route being edited.
RouteWaypoint fuelStopWaypoint(FuelStopOption option) =>
    fuelStopPlace(option).toWaypoint(defaultSymbol: fuelStopSymbol);

/// Merge all primaries before requesting one road replan. The solver's pass
/// distance distinguishes a return visit from the same pump on the way out.
ImportedRoute insertPlannedFuelStops(
  ImportedRoute route,
  PlannedFuelStopPlan plan,
) {
  if (plan.legs.isEmpty || !plan.canReachFinish) return route;
  final original = RidePlan.fromRoute(route);
  final line = RouteMarkerPlanAnalyzer.primaryRiddenPath(route);
  final named = separateShapingWaypoints(route.waypoints).stops;
  final points = original.derivedFromGeometry && line.length >= 2
      ? [
          RouteWaypoint(point: line.first, name: 'Start', symbol: 'Flag, Blue'),
          RouteWaypoint(
            point: line.last,
            name: 'Destination',
            symbol: 'Flag, Red',
          ),
        ]
      : named;
  if (points.length < 2) return route;
  final progress = routeWaypointProgressMeters(route);
  final stops = <RouteWaypoint>[points.first];
  final shapes = <RouteShapingPoint>[];
  var from = 0.0;
  var next = 0;
  for (var i = 0; i < points.length - 1; i++) {
    final end = points[i + 1];
    final to = i == points.length - 2
        ? plan.routeDistanceKm * 1000
        : progress.isEmpty
        ? from + _geoDistance(points[i].point, end.point)
        : progress[route.waypoints.indexOf(end)];
    final firstLeg = stops.length - 1;
    final splits = <double>[];
    var waypoint = end;
    while (next < plan.legs.length &&
        plan.legs[next].primaryStop.alongRouteKm * 1000 <= to + 0.01) {
      final leg = plan.legs[next++];
      final primary = fuelStopWaypoint(leg.primaryStop.option);
      final backup = leg.contingencyStop;
      final stop = backup == null
          ? primary
          : withFuelBackup(primary, fuelStopWaypoint(backup.option));
      if (_geoDistance(end.point, primary.point) < 1 &&
          (to - leg.primaryStop.alongRouteKm * 1000).abs() < 10) {
        if (end.symbol == fuelStopSymbol) waypoint = stop;
        continue;
      }
      splits.add(leg.primaryStop.alongRouteKm * 1000);
      stops.add(stop);
    }
    for (final shape in original.shapingPoints.where((s) => s.legIndex == i)) {
      final at =
          routeRejoinProgress(route, shape.point, from)?.progressMeters ?? from;
      shapes.add(
        RouteShapingPoint(
          id: shape.id,
          point: shape.point,
          legIndex: firstLeg + splits.where((split) => split < at).length,
        ),
      );
    }
    stops.add(waypoint);
    from = to;
  }
  return ImportedRoute(
    id: route.id,
    sourceRouteId: route.sourceRouteId ?? route.id,
    organisation: route.organisation,
    derivedFromRouteId: route.derivedFromRouteId,
    name: route.name,
    description: route.description,
    importedAt: route.importedAt,
    sourceFileName: route.sourceFileName,
    paths: route.paths,
    waypoints: stops,
    shapingPoints: shapes,
    markerReview: route.markerReview,
    preferences: route.preferences,
  );
}

double _geoDistance(GeoPoint a, GeoPoint b) =>
    GeoCalculations.distanceMeters(_geo(a), _geo(b));
