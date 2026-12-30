import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/bike_profile.dart';
import '../../domain/distance_unit.dart';
import '../../domain/geo_point.dart' as geo;
import '../../domain/imported_route.dart' as gpx;
import '../../domain/ride_plan.dart';
import '../../domain/route_stop_policy.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/geo_calculations.dart';
import '../../services/gpx_exporter.dart';
import '../../services/group_tank_range.dart';
import '../../services/planned_fuel_stops.dart';
import '../../services/mountain_pass_status_service.dart';
import '../../services/road_jurisdiction.dart';
import '../../services/route_elevation_curvature.dart';
import '../../services/route_marker_plan.dart';
import '../../services/route_progress.dart';
import '../../services/route_verification.dart';
import '../../services/route_weather_service.dart';
import '../../services/solar_times.dart';
import '../../services/trip_eta_calculator.dart';
import 'border_crossing_brief_card.dart';
import 'fuel_stop_sheet.dart';

/// Fetch forecasts and fuel tiles only on request, including after a replan.
class RouteInsightsPanel extends StatefulWidget {
  const RouteInsightsPanel({
    super.key = const Key('route-insights-panel'),
    required this.route,
    this.duration,
    this.countryCodes = const [],
    this.bikeProfile,
    this.sharedFuelRanges,
    this.onAddFuelStops,
    this.distanceUnit = DistanceUnit.kilometres,
    this.weatherService = const RouteWeatherService(),
    this.now = DateTime.now,
  });

  final gpx.ImportedRoute route;
  final Duration? duration;
  final List<String> countryCodes;
  final BikeProfile? bikeProfile;
  final List<RiderFuelRange> Function()? sharedFuelRanges;
  final ValueChanged<PlannedFuelStopPlan>? onAddFuelStops;

  /// Heights follow it: feet with miles, metres with kilometres.
  final DistanceUnit distanceUnit;
  final RouteWeatherService weatherService;
  final DateTime Function() now;

  @override
  State<RouteInsightsPanel> createState() => _RouteInsightsPanelState();
}

class _RouteInsightsPanelState extends State<RouteInsightsPanel>
    with AutomaticKeepAliveClientMixin {
  late _RouteFacts _facts;
  Future<RouteWeatherSummary?>? _forecast;
  DateTime? _deadline;
  Timer? _ticker;

  // A long list of waypoints can scroll the entire panel out of the cache.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _facts = _RouteFacts(widget.route, widget.now());
  }

  @override
  void didUpdateWidget(RouteInsightsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.route != oldWidget.route) {
      _facts = _RouteFacts(widget.route, widget.now());
      _ticker?.cancel();
      _deadline = null;
      _forecast = null;
    } else if (widget.duration != oldWidget.duration) {
      _forecast = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  TripEtaSummary _eta() => const TripEtaCalculator().calculate(
    nowUtc: widget.now().toUtc(),
    totalRouteDistanceMeters: _facts.distance,
    currentProgressAlongRouteMeters: 0,
    totalPlannedRidingDuration: widget.duration ?? widget.route.plannedDuration,
    stops: [
      for (final stop in _facts.stops)
        if (stop == _facts.checkIn)
          stop.copyWith(hardDeadlineUtc: _deadline)
        else
          stop,
    ],
  );

  void _setDeadline(DateTime? deadline) {
    _ticker?.cancel();
    setState(() => _deadline = deadline);
    if (deadline != null) {
      _ticker = Timer.periodic(
        const Duration(minutes: 1),
        (_) => setState(() {}),
      );
    }
  }

  Future<void> _pickDeadline(TripEtaSummary eta) async {
    final checkIn = _facts.checkIn!;
    final arrival = eta.stopEstimates
        .firstWhere((e) => e.stop.id == checkIn.id)
        .estimatedArrivalUtc
        .toLocal();
    final suggested = arrival.add(const Duration(minutes: 30));
    final initial =
        _deadline ?? (suggested.day == arrival.day ? suggested : arrival);
    final time = await showTimePicker(
      context: context,
      helpText:
          '${_facts.hasFerry ? 'Check-in' : 'Arrive'} at ${checkIn.name} · ${MaterialLocalizations.of(context).formatShortDate(arrival)}',
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted || checkIn != _facts.checkIn) return;
    _setDeadline(
      DateTime(
        arrival.year,
        arrival.month,
        arrival.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _planFuel() async {
    final facts = _facts;
    final group = GroupTankRangeSummary.compute(
      widget.sharedFuelRanges?.call() ?? const [],
      routeDistanceKm: facts.distance / 1000,
    );
    final plan = await showModalBottomSheet<PlannedFuelStopPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: TecColors.surface1,
      builder: (_) => PlannedFuelStopSheet(
        route: facts.points,
        distanceUnit: widget.distanceUnit,
        group: group,
        canAdd: widget.onAddFuelStops != null,
      ),
    );
    if (!mounted || facts != _facts || plan == null) return;
    widget.onAddFuelStops?.call(plan);
  }

  Widget _weather(Duration duration) => FutureBuilder<RouteWeatherSummary?>(
    future: _forecast,
    builder: (context, snapshot) {
      final waiting = snapshot.connectionState == ConnectionState.waiting;
      final weather = snapshot.data;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            key: const Key('route-weather-check-button'),
            onPressed: waiting
                ? null
                : () {
                    setState(() {
                      _forecast = widget.weatherService.fetchForRoute(
                        _facts.points,
                        departureUtc: widget.now().toUtc(),
                        totalDuration: duration,
                      );
                    });
                  },
            icon: const Icon(Icons.cloud_outlined),
            label: Text(
              waiting ? 'Checking weather…' : 'Check weather along route',
            ),
          ),
          if (snapshot.connectionState == ConnectionState.done) ...[
            const SizedBox(height: TecSize.gap),
            if (weather == null)
              const Text('Forecast unavailable. Try again when online.')
            else ...[
              Text(weather.headline),
              if (weather.hasHighWindWarning || weather.hasColdAltitudeWarning)
                Text(
                  [
                    if (weather.hasHighWindWarning) 'High winds',
                    if (weather.hasColdAltitudeWarning) 'Cold conditions',
                  ].join(' · '),
                  style: _warning,
                ),
            ],
          ],
        ],
      );
    },
  );

  String _height(double meters) => widget.distanceUnit == DistanceUnit.miles
      ? '${(meters * 3.280839895).round()} ft'
      : '${meters.round()} m';

  Widget _countryAdvisories(List<String> countries, String home) {
    final bike = widget.bikeProfile;
    final notices = bike == null
        ? const <String>[]
        : verifyRouteForBikeProfile(bike, countries);
    if (notices.isEmpty) return _borders(countries, home);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('route-bike-advisories'),
          margin: const EdgeInsets.only(top: TecSize.gap),
          padding: const EdgeInsets.all(TecSize.margin),
          decoration: BoxDecoration(
            color: TecColors.surface3,
            borderRadius: BorderRadius.circular(TecRadius.control),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your motorcycle',
                style: _warning.copyWith(fontWeight: FontWeight.w600),
              ),
              for (final notice in notices)
                Padding(
                  padding: const EdgeInsets.only(top: TecSize.gap),
                  child: Text(
                    notice,
                    style: const TextStyle(color: TecColors.text),
                  ),
                ),
            ],
          ),
        ),
        _borders(countries, home),
      ],
    );
  }

  /// Nothing at all, gap included, when the route crosses no border.
  Widget _borders(List<String> countryCodes, String home) =>
      BorderCrossingBrief.forRoute(
        countryCodes: countryCodes,
        homeCountryCode: home,
      ).isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: TecSize.gap),
          child: BorderCrossingBriefCard(
            countryCodes: countryCodes,
            homeCountryCode: home,
          ),
        );

  static const _warning = TextStyle(color: TecColors.caution);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_facts.points.isEmpty) return const SizedBox.shrink();
    final eta = _eta();
    final arrival = eta.destinationArrivalUtc.toLocal();
    final solar = SolarCalculator.forPoint(_facts.points.last, arrival.toUtc());
    final elevation = _facts.elevation;
    final status = eta.mostUrgentDeadline;
    final hasWaypoints = _facts.checkIn != null;
    final intermediate = _facts.stops.length - 1;
    final countries = widget.countryCodes;
    final home =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode ?? 'GB';
    return Container(
      padding: const EdgeInsets.all(TecSize.margin),
      decoration: BoxDecoration(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: TecSize.margin,
            runSpacing: TecSize.gap,
            children: [
              Text(
                formatSunsetEtaNote(
                  arrivalLocal: arrival,
                  solar: solar,
                  use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
                ),
                key: const Key('route-sunset-eta'),
                style: solar.isDarkAt(arrival) ? _warning : null,
              ),
              if (_facts.bends.isNotEmpty)
                Text(_facts.bends, key: const Key('route-curvature-summary')),
              if (elevation != null)
                Text(
                  'High point ${_height(elevation.maxElevationMeters)} · ${_height(elevation.totalAscentMeters)} ascent',
                  key: const Key('route-elevation-summary'),
                  style:
                      elevation.maxElevationMeters >
                          RouteElevationProfile.highAltitudeThresholdMeters
                      ? _warning
                      : null,
                ),
            ],
          ),
          if (_facts.warnings.isNotEmpty) ...[
            const SizedBox(height: TecSize.gap),
            Text(
              _facts.warnings,
              key: const Key('route-pass-advisories'),
              style: _warning,
            ),
          ],
          if (countries.isNotEmpty)
            _countryAdvisories(countries, home)
          else
            FutureBuilder<RoadJurisdictionCatalogue>(
              future: bundledRoadJurisdictions(),
              builder: (context, snapshot) => snapshot.hasData
                  ? _countryAdvisories(
                      _facts.countries(snapshot.requireData),
                      home,
                    )
                  : const SizedBox.shrink(),
            ),
          if (intermediate > 0 || _facts.shapingCount > 0) ...[
            const SizedBox(height: TecSize.gap),
            Text(
              [
                if (intermediate > 0)
                  '$intermediate mandatory stop${intermediate == 1 ? '' : 's'} · ${eta.remainingDwellDuration.inMinutes} min planned',
                if (_facts.shapingCount > 0)
                  '${_facts.shapingCount} shaping point${_facts.shapingCount == 1 ? '' : 's'} auto-skip${_facts.shapingCount == 1 ? 's' : ''}',
              ].join(' · '),
              style: const TextStyle(color: TecColors.textMuted),
            ),
          ],
          if (hasWaypoints) ...[
            const SizedBox(height: TecSize.gap),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: Icon(
                    _facts.hasFerry
                        ? Icons.directions_ferry_outlined
                        : Icons.schedule,
                  ),
                  label: Text(
                    _deadline == null
                        ? _facts.hasFerry
                              ? 'Set ferry / check-in deadline'
                              : 'Add arrival deadline'
                        : '${_facts.checkIn!.name} · ${TimeOfDay.fromDateTime(_deadline!).format(context)}',
                  ),
                  onPressed: () => _pickDeadline(eta),
                ),
                if (_deadline != null)
                  IconButton(
                    tooltip: 'Clear deadline',
                    onPressed: () => _setDeadline(null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ],
          if (status != null) ...[
            const SizedBox(height: TecSize.gap),
            Text(
              _facts.hasFerry
                  ? status.badgeText
                  : status.badgeText.replaceFirst('check-in', 'your deadline'),
              style: status.isOnTime
                  ? const TextStyle(color: TecColors.ok)
                  : _warning,
            ),
          ],
          const SizedBox(height: TecSize.gap),
          _weather(eta.totalRemainingDuration),
          if (_facts.points.length >= 2) ...[
            const SizedBox(height: TecSize.gap),
            OutlinedButton.icon(
              key: const Key('planned-fuel-stops'),
              onPressed: _planFuel,
              icon: const Icon(Icons.local_gas_station_outlined),
              label: Text(context.l10n.plannedFuelStopsTitle),
            ),
            for (final stop in widget.route.waypoints)
              if (fuelBackupFor(stop) case final backup?)
                Text(
                  'Backup for ${stop.name} · ${backup.name}',
                  style: const TextStyle(color: TecColors.textMuted),
                ),
          ],
        ],
      ),
    );
  }
}

// Keep geometry work out of rebuilds from the picker, ticker and weather.
class _RouteFacts {
  _RouteFacts(gpx.ImportedRoute route, DateTime now) {
    final path = RouteMarkerPlanAnalyzer.primaryRiddenPath(route);
    points = [
      for (final p in path.isEmpty ? route.waypoints.map((w) => w.point) : path)
        geo.GeoPoint(latitude: p.latitude, longitude: p.longitude),
    ];
    for (var i = 1; i < points.length; i++) {
      distance += GeoCalculations.distanceMeters(points[i - 1], points[i]);
    }
    final report = RouteCurvatureAnalyzer.analyze(points);
    final hairpins = report.hairpins.length;
    final sharp = report.sharpBends.length;
    bends = [
      if (hairpins > 0) '$hairpins hairpin${hairpins == 1 ? '' : 's'}',
      if (sharp > 0) '$sharp sharp bend${sharp == 1 ? '' : 's'}',
    ].join(' · ');
    elevation = RouteElevationProfile.fromImportedRoute(route);
    warnings = MountainPassStatusService()
        .inspectRoutePasses(points, rideDateUtc: now.toUtc())
        .where((a) => a.isWarning)
        .map((a) => a.message)
        .join('\n');

    final plan = RidePlan.fromRoute(route);
    shapingCount = plan.shapingPoints.length;
    final destination = plan.destination;
    final waypoints = gpx.separateShapingWaypoints(route.waypoints).stops;
    if (destination == null || waypoints.isEmpty) return;
    final progress = plan.stops.isEmpty
        ? const <double>[]
        : routeWaypointProgressMeters(route);
    for (final (i, place) in plan.stops.indexed) {
      final kind = switch (place.symbol?.trim().toLowerCase()) {
        'gas station' || 'fuel' => RouteStopKind.fuel,
        'restaurant' || 'cafe' || 'café' => RouteStopKind.cafe,
        'scenic area' => RouteStopKind.viewpoint,
        'hotel' || 'lodging' => RouteStopKind.hotel,
        _ =>
          _isFerry(place.symbol, place.label)
              ? RouteStopKind.ferryCheckIn
              : RouteStopKind.waypoint,
      };
      final index = route.waypoints.indexOf(waypoints[i + 1]);
      stops.add(
        PlannedRouteStop(
          id: 'stop-$i',
          name: place.label,
          point: place.point,
          kind: kind,
          distanceAlongRouteMeters: progress.isEmpty
              ? GeoCalculations.projectOntoPolyline(
                  geo.GeoPoint(
                    latitude: place.point.latitude,
                    longitude: place.point.longitude,
                  ),
                  points,
                ).distanceAlongRouteMeters
              : progress[index],
        ),
      );
    }
    stops.add(
      PlannedRouteStop(
        id: 'destination',
        name: destination.label,
        point: destination.point,
        // Riding to the boat is the usual way to have one to catch.
        kind: _isFerry(destination.symbol, destination.label)
            ? RouteStopKind.ferryCheckIn
            : RouteStopKind.waypoint,
        distanceAlongRouteMeters: distance,
        plannedDwell: Duration.zero,
      ),
    );
    checkIn = stops.firstWhere(
      (s) => s.kind == RouteStopKind.ferryCheckIn,
      orElse: () => stops.last,
    );
  }

  late final List<geo.GeoPoint> points;
  late final RouteElevationProfile? elevation;
  late final String bends;
  late final String warnings;
  late final int shapingCount;
  double distance = 0;
  final stops = <PlannedRouteStop>[];
  PlannedRouteStop? checkIn;

  /// By its symbol in a GPX, or by name for a place found by searching. "Ferry"
  /// alone is not enough of a name: it is also a road and a pub.
  static bool _isFerry(String? symbol, String name) =>
      const {
        'ferry',
        'ferry terminal',
      }.contains(symbol?.trim().toLowerCase()) ||
      RegExp(
        r'\bferry (terminal|port|check-in)\b',
        caseSensitive: false,
      ).hasMatch(name);

  /// Whether the deadline is a boat to catch rather than a time to be there.
  bool get hasFerry => checkIn?.kind == RouteStopKind.ferryCheckIn;
  List<String>? _countries;

  List<String> countries(RoadJurisdictionCatalogue catalogue) {
    // Bound polygon lookups on dense tracks, always including the destination.
    final step = (points.length / 256).ceil();
    return _countries ??= {
      for (var i = 0; i < points.length; i += step)
        ?catalogue
            .resolve(
              latitude: points[i].latitude,
              longitude: points[i].longitude,
            )
            ?.countryCode,
      ?catalogue
          .resolve(
            latitude: points.last.latitude,
            longitude: points.last.longitude,
          )
          ?.countryCode,
    }.toList();
  }
}
