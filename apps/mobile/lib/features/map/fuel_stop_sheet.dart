/// "Navigate to fuel" and "Navigate to charger": the ranked stops, and the
/// rider's choice (#951).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/geo_point.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/fuel_preference.dart';
import '../../services/fuel_prices.dart';
import '../../services/fuel_station_catalogue.dart';
import '../../services/fuel_stop_finder.dart';
import '../../services/fuel_stop_ranking.dart';
import '../../services/group_tank_range.dart';
import '../../services/measurement_formatter.dart';
import '../../services/planned_fuel_stops.dart';
import '../settings/fuel_preference_settings.dart';

/// One line of distance for a candidate: "4.2 mi ahead · 0.6 mi detour", or
/// "3.1 mi away" without a route.
String fuelStopDistanceText(
  FuelStopCandidate candidate,
  MeasurementFormatter formatter,
) {
  if (!candidate.alongRoute) {
    return '${formatter.distance(candidate.reachMetres)} away';
  }
  final ahead = '${formatter.distance(candidate.reachMetres)} ahead';
  // Under a couple of hundred metres there and back is a pull-in, not a
  // detour worth naming.
  if (candidate.detourMetres < 200) return '$ahead · on the route';
  return '$ahead · ${formatter.distance(candidate.detourMetres)} detour';
}

/// A readable title for a fuel or charging candidate, avoiding bare generic
/// "Fuel station" / "Charger" titles by appending brand, power, or route
/// position context when available.
String fuelStopTitle(
  FuelStopCandidate candidate,
  MeasurementFormatter formatter,
) {
  final option = candidate.option;
  final station = option.station;
  final base = option.label.trim();
  final brand = option.priced?.brand?.trim();
  final isGeneric =
      base.isEmpty ||
      base.toLowerCase() == 'fuel station' ||
      base.toLowerCase() == 'charger';

  if (!isGeneric) {
    if (brand != null &&
        brand.isNotEmpty &&
        !base.toLowerCase().contains(brand.toLowerCase())) {
      return '$base · $brand';
    }
    return base;
  }

  if (brand != null && brand.isNotEmpty) {
    return station.kind == FuelStationKind.charging
        ? '$brand charger'
        : '$brand fuel station';
  }
  if (station.kind == FuelStationKind.charging) {
    if (station.maximumKilowatts > 0) {
      return 'Charger · ${station.maximumKilowatts} kW';
    }
    final connectors = ChargerConnector.fromMask(
      station.connectors,
    ).map((connector) => connector.label).toList(growable: false);
    if (connectors.isNotEmpty) {
      return 'Charger · ${connectors.join(', ')}';
    }
    final distance = formatter.distance(candidate.reachMetres);
    return 'Charger · $distance ${candidate.alongRoute ? 'ahead' : 'away'}';
  }
  final distance = formatter.distance(candidate.reachMetres);
  return candidate.alongRoute
      ? 'Fuel station · $distance ahead'
      : 'Fuel station · $distance away';
}

/// What a rider reads about the station's fuel, apart from distance.
String? fuelStopDetailText(
  FuelStopCandidate candidate,
  FuelPreference preference,
  DateTime now,
) {
  final station = candidate.option.station;
  final parts = <String>[
    if (station.kind == FuelStationKind.charging) ...[
      station.chargerSummary,
      candidate.option.chargingText(now),
    ] else if (candidate.option.priceText(now) case final price?)
      price
    else if (candidate.compatibility == FuelCompatibility.unrecorded &&
        !preference.kind.commonlyStocked)
      'Grades sold not recorded',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

class FuelStopSheet extends StatefulWidget {
  const FuelStopSheet({
    super.key,
    required this.search,
    required this.distanceUnit,
    required this.actionLabel,
    this.preference,
    this.onSearchWider,
    this.onOpenSettings,
    this.clock,
  });

  final Future<FuelStopSearchResult> search;
  final DistanceUnit distanceUnit;

  /// What choosing one does, in words: "Add as a stop" or "Go there".
  final String actionLabel;

  /// Known fuel preference while [search] is still running, so the loading
  /// header immediately says "Finding chargers…" for electric riders.
  final FuelPreference? preference;

  /// Optional wider-area retry offered in the empty state.
  final Future<FuelStopSearchResult> Function()? onSearchWider;

  /// Optional override for the empty-state "Adjust fuel in Settings" action.
  /// When omitted, opens [FuelPreferenceSheet] directly.
  final VoidCallback? onOpenSettings;
  final DateTime Function()? clock;

  static Future<FuelStopOption?> show(
    BuildContext context, {
    required Future<FuelStopSearchResult> search,
    required DistanceUnit distanceUnit,
    required String actionLabel,
    FuelPreference? preference,
    Future<FuelStopSearchResult> Function()? onSearchWider,
    VoidCallback? onOpenSettings,
  }) => showModalBottomSheet<FuelStopOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => FuelStopSheet(
      search: search,
      distanceUnit: distanceUnit,
      actionLabel: actionLabel,
      preference: preference,
      onSearchWider: onSearchWider,
      onOpenSettings: onOpenSettings,
    ),
  );

  @override
  State<FuelStopSheet> createState() => _FuelStopSheetState();
}

class _FuelStopSheetState extends State<FuelStopSheet> {
  FuelStopSearchResult? _result;
  FuelPreference? _preference;
  Object? _error;
  bool _searchedWider = false;

  @override
  void initState() {
    super.initState();
    _preference = widget.preference;
    if (_preference == null) {
      unawaited(
        FuelPreferenceController.shared().then((controller) {
          if (mounted && _preference == null) {
            setState(() => _preference = controller.value);
          }
        }, onError: (Object _) {}),
      );
    }
    unawaited(_load(widget.search));
  }

  Future<void> _load(Future<FuelStopSearchResult> search) async {
    try {
      final result = await search;
      if (mounted) {
        setState(() {
          _result = result;
          _preference = result.preference;
          _error = null;
        });
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _searchWider() async {
    final wider = widget.onSearchWider;
    if (wider == null || _searchedWider) return;
    setState(() {
      _searchedWider = true;
      _result = null;
      _error = null;
    });
    await _load(wider());
  }

  Future<void> _openFuelSettings() async {
    if (widget.onOpenSettings case final callback?) {
      callback();
      return;
    }
    try {
      final controller = await FuelPreferenceController.shared();
      if (!mounted) return;
      await FuelPreferenceSheet.show(context, controller);
    } on Object {
      // Ignore if preferences are unavailable in an isolated widget harness.
    }
  }

  String _loadingTitle() {
    final preference = _preference;
    if (preference == null) return 'Finding stops…';
    return preference.isElectric ? 'Finding chargers…' : 'Finding fuel…';
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final theme = Theme.of(context);
    final formatter = MeasurementFormatter(widget.distanceUnit);
    final now = (widget.clock ?? DateTime.now)();
    final electric = result?.preference.isElectric ?? false;
    final caveat = result == null ? '' : _coverageCaveat(result);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            result == null
                ? _loadingTitle()
                : (electric ? 'Chargers' : 'Fuel') +
                      (result.alongRoute
                          ? ' ahead on your route'
                          : ' near you'),
            style: theme.textTheme.titleLarge,
          ),
        ),
        if (result != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              key: const Key('fuel-stop-preference'),
              'For ${result.preference.summary}. Change it in Settings.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (_error != null)
          const Padding(
            key: Key('fuel-stop-error'),
            padding: EdgeInsets.all(16),
            child: Text('Could not read the fuel station map on this phone.'),
          )
        else if (result == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (_priceNote(result) case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                key: const Key('fuel-stop-price-note'),
                note,
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (result.candidates.isEmpty)
            Padding(
              key: const Key('fuel-stop-empty'),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.alongRoute
                        ? 'No ${electric ? 'charger' : 'fuel station'} is mapped '
                              'within 3 km of the next 80 km of your route.'
                        : 'No ${electric ? 'charger' : 'fuel station'} is mapped '
                              'within 25 km of you.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (widget.onSearchWider != null && !_searchedWider)
                        OutlinedButton.icon(
                          key: const Key('fuel-stop-search-wider'),
                          onPressed: () => unawaited(_searchWider()),
                          icon: const Icon(Icons.radar),
                          label: const Text('Search wider area'),
                        ),
                      OutlinedButton.icon(
                        key: const Key('fuel-stop-adjust-fuel'),
                        onPressed: () => unawaited(_openFuelSettings()),
                        icon: const Icon(Icons.tune),
                        label: const Text('Adjust fuel in Settings'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (index, candidate) in result.candidates.indexed)
                  _CandidateTile(
                    key: Key('fuel-stop-candidate-$index'),
                    candidate: candidate,
                    preference: result.preference,
                    formatter: formatter,
                    now: now,
                    actionLabel: widget.actionLabel,
                    onChoose: () => Navigator.of(context).pop(candidate.option),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (caveat.isNotEmpty)
                  Text(
                    caveat,
                    key: const Key('fuel-stop-coverage-caveat'),
                    style: theme.textTheme.bodySmall,
                  ),
                for (final (index, attribution) in result.attributions.indexed)
                  Text(
                    attribution,
                    key: Key('fuel-stop-attribution-$index'),
                    style: theme.textTheme.bodySmall,
                  ),
                for (final (index, url) in result.reportErrorUrls.indexed)
                  TextButton(
                    key: Key('fuel-stop-report-error-$index'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => unawaited(
                      launchUrl(url, mode: LaunchMode.externalApplication),
                    ),
                    child: const Text('Report a wrong price'),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _coverageCaveat(FuelStopSearchResult result) {
    final raw = result.coverageCaveat.trim();
    if (raw.isEmpty) return '';
    // Replace the legacy bundled-asset caveat that claimed chargers never carry
    // tariff or live availability now that live feeds are supported.
    if (raw.contains('carry no tariff or live availability')) {
      return result.preference.isElectric
          ? 'Stations and chargers mapped in OpenStreetMap. Not every stop is '
                'mapped and opening hours are not checked. Live connector '
                'status and tariffs are shown where reported.'
          : 'Fuel stations mapped in OpenStreetMap. Not every station is '
                'mapped and opening hours are not checked. Live prices are '
                'shown where reported.';
    }
    return raw;
  }

  static String? _priceNote(FuelStopSearchResult result) {
    if (result.preference.isElectric) {
      final hasLiveReadings = result.candidates.any(
        (candidate) => candidate.option.charging != null,
      );
      return hasLiveReadings
          ? 'Live availability and tariffs shown where reported by supported '
                'networks. Check status before travelling.'
          : 'Limited live network coverage. Recent available connectors are '
                'preferred where reported; check status before travelling.';
    }
    return switch (result.prices) {
      FuelPriceAvailability.available => null,
      // Said once, plainly: prices are simply not switched on yet.
      FuelPriceAvailability.notOffered =>
        'Prices are not available yet. Stations are ranked by distance.',
      FuelPriceAvailability.unavailable =>
        'Prices could not be fetched just now. Stations are ranked by '
            'distance.',
    };
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    super.key,
    required this.candidate,
    required this.preference,
    required this.formatter,
    required this.now,
    required this.actionLabel,
    required this.onChoose,
  });

  final FuelStopCandidate candidate;
  final FuelPreference preference;
  final MeasurementFormatter formatter;
  final DateTime now;
  final String actionLabel;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final station = candidate.option.station;
    final freshness = candidate.option.freshness(now);
    final detail = fuelStopDetailText(candidate, preference, now);
    final dim = freshness != null && freshness != FuelPriceFreshness.current;
    return ListTile(
      leading: Icon(
        station.kind == FuelStationKind.charging
            ? Icons.ev_station_outlined
            : Icons.local_gas_station_outlined,
      ),
      title: Text(fuelStopTitle(candidate, formatter)),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: fuelStopDistanceText(candidate, formatter)),
            if (detail != null)
              TextSpan(
                text: '\n$detail',
                style: dim
                    ? TextStyle(color: Theme.of(context).disabledColor)
                    : null,
              ),
          ],
        ),
      ),
      isThreeLine: detail != null,
      trailing: TextButton(onPressed: onChoose, child: Text(actionLabel)),
      onTap: onChoose,
    );
  }
}

/// "Navigate to fuel" or "Navigate to charger" as a button, worded from the
/// rider's saved preference. Loads the shared preference itself so a surface
/// can offer it without plumbing.
class FuelStopButton extends StatefulWidget {
  const FuelStopButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  State<FuelStopButton> createState() => _FuelStopButtonState();
}

class _FuelStopButtonState extends State<FuelStopButton> {
  FuelPreferenceController? _preference;

  @override
  void initState() {
    super.initState();
    unawaited(
      FuelPreferenceController.shared().then((preference) {
        if (mounted) setState(() => _preference = preference);
      }, onError: (Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preference = _preference;
    Widget button(FuelPreference value) => OutlinedButton.icon(
      key: const Key('fuel-stop-button'),
      onPressed: widget.onPressed,
      icon: Icon(
        value.isElectric
            ? Icons.ev_station_outlined
            : Icons.local_gas_station_outlined,
      ),
      label: Text(value.searchLabel),
    );
    if (preference == null) {
      return button(FuelPreferenceController.defaultPreference);
    }
    return ListenableBuilder(
      listenable: preference,
      builder: (context, _) => button(preference.value),
    );
  }
}

/// Opening this sheet is the rider's explicit request for corridor data.
class PlannedFuelStopSheet extends StatefulWidget {
  const PlannedFuelStopSheet({
    super.key,
    required this.route,
    required this.distanceUnit,
    required this.canAdd,
    this.group,
  });

  final List<GeoPoint> route;
  final DistanceUnit distanceUnit;
  final bool canAdd;
  final GroupTankRangeSummary? group;

  @override
  State<PlannedFuelStopSheet> createState() => _PlannedFuelStopSheetState();
}

class _PlannedFuelStopSheetState extends State<PlannedFuelStopSheet> {
  FuelCostStrategy _strategy = FuelCostStrategy.saveMoney;
  FuelPlanningRange? _range;
  FuelStopFinder? _finder;
  PlannedFuelStopPlan? _plan;
  bool _loading = true;
  bool _optional = false;
  String? _error;
  String _input = '';
  Timer? _expiry;

  bool get _miles => widget.distanceUnit == DistanceUnit.miles;
  String _distance(double km) =>
      MeasurementFormatter(widget.distanceUnit).distance(km * 1000);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _expiry?.cancel();
    setState(() {
      _error = null;
      _plan = null;
      _loading = true;
    });
    try {
      _finder ??= await FuelStopFinder.shared();
      _range ??= FuelPlanningRange.resolve(
        solo: await BikeFuelRangeProfile.load(),
        group: widget.group,
      );
      final range = _range;
      if (range == null || !mounted) return;
      _plan = await _finder!.planForRoute(
        route: widget.route,
        range: range,
        strategy: _strategy,
        includeOptionalStop: _optional,
      );
      if (!mounted) return;
      if (_plan!.legs.isNotEmpty) {
        _expiry = Timer(
          _plan!.preference.isElectric
              ? const Duration(minutes: 2)
              : fuelPriceClientCacheFor,
          () {
            if (!mounted) return;
            setState(() {
              _plan = null;
              _error =
                  'Refresh the plan to check current prices and availability.';
            });
          },
        );
      }
    } on Object {
      _error = 'Could not plan fuel stops. Try again.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setRange() {
    final value = double.tryParse(_input.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value <= 0 || value > 2000) {
      setState(() => _error = 'Enter a range above zero and up to 2000.');
      return;
    }
    FocusScope.of(context).unfocus();
    final km = value * (_miles ? 1.609344 : 1);
    _range = FuelPlanningRange(
      limitingRangeKm: km,
      reserveKm: km * 0.15,
      sourceLabel: 'This ride',
    );
    unawaited(_load());
  }

  static const _warning = TextStyle(color: TecColors.caution);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final range = _range;
    final plan = _plan;
    final theme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.plannedFuelStopsTitle, style: theme.titleLarge),
              const SizedBox(height: 8),
              if (_finder case final finder?)
                Text(finder.preference.value.summary),
              if (range != null) ...[
                Text(
                  '${range.sourceLabel} · ${_distance(range.limitingRangeKm)} full',
                ),
                Text(
                  '${_distance(range.safeRangeKm)} safe range · ${_distance(range.reserveKm)} reserve',
                ),
                if (range.reserveKm >= range.limitingRangeKm)
                  const Text(
                    'Reserve exceeds usable range. Check your saved tank settings.',
                    style: _warning,
                  ),
              ] else if (!_loading && _finder != null) ...[
                const Text(
                  'Enter your full range or the shortest in your group. '
                  'This ride keeps 15% in reserve.',
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('planned-fuel-range'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Full range (${_miles ? 'mi' : 'km'})',
                  ),
                  onChanged: (text) => _input = text,
                  onSubmitted: (_) => _setRange(),
                ),
                FilledButton(
                  onPressed: _setRange,
                  child: const Text('Plan stops'),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final strategy in FuelCostStrategy.values)
                    ChoiceChip(
                      label: Text(switch (strategy) {
                        FuelCostStrategy.saveMoney => l10n.saveOnFuelStrategy,
                        FuelCostStrategy.balanced => l10n.balancedFuelStrategy,
                        FuelCostStrategy.minimumDetour =>
                          l10n.minDetourStrategy,
                      }),
                      selected: strategy == _strategy,
                      onSelected: _loading
                          ? null
                          : (selected) {
                              if (!selected) return;
                              setState(() => _strategy = strategy);
                              if (_range != null) unawaited(_load());
                            },
                    ),
                ],
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_error case final message?) ...[
                Text(message, style: _warning),
                if (range != null || _finder == null)
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Refresh plan'),
                  ),
              ],
              if (plan != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Start full · ${_distance(plan.routeDistanceKm)} route. '
                  'Detours are estimates. Check access and opening hours.',
                ),
                if (plan.uncoveredLegWarning case final warning?)
                  Text(warning, style: _warning),
                if (!plan.needsFuelStop && plan.legs.isEmpty) ...[
                  const Text('Within safe range on one tank.'),
                  if (_optional)
                    const Text('No optional stop found within range.')
                  else
                    OutlinedButton(
                      onPressed: () {
                        _optional = true;
                        unawaited(_load());
                      },
                      child: const Text('Find an optional stop'),
                    ),
                ],
                for (final (i, leg) in plan.legs.indexed)
                  _legCard(i, leg, plan),
                if (plan.needsFuelStop || plan.legs.isNotEmpty)
                  Text(
                    '${_distance(plan.finalLegKm)} to finish',
                    style: plan.finalLegKm > plan.safeRangeKm
                        ? _warning
                        : theme.titleMedium,
                  ),
                if (plan.legs.isNotEmpty &&
                    plan.canReachFinish &&
                    widget.canAdd) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('add-planned-fuel'),
                    onPressed: () => Navigator.of(context).pop(plan),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(l10n.addFuelStopsToRoute),
                  ),
                  const Text(
                    'Only primary stops change the route. Backups are optional GPX pins.',
                  ),
                ],
                const SizedBox(height: 8),
                if (plan.coverageCaveat.isNotEmpty)
                  Text(plan.coverageCaveat, style: theme.bodySmall),
                for (final credit in plan.attributions)
                  Text(credit, style: theme.bodySmall),
                for (final url in plan.reportErrorUrls)
                  TextButton(
                    onPressed: () => unawaited(
                      launchUrl(url, mode: LaunchMode.externalApplication),
                    ),
                    child: const Text('Report a wrong price'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _legCard(int index, PlannedFuelLeg leg, PlannedFuelStopPlan plan) {
    final primary = leg.primaryStop;
    final backup = leg.contingencyStop;
    final savings = leg.savingsPerUnit;
    final unit = plan.preference.isElectric ? 'kWh' : 'L';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(TecSize.margin),
      decoration: BoxDecoration(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Leg ${index + 1} · ${_distance(leg.distanceKm)}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          if (leg.uncoveredLegWarning case final warning?)
            Text(warning, style: _warning),
          _station('Primary', primary, plan),
          if (leg.isPriceOptimised && savings != null && savings >= 0.1)
            Text(
              '~${_unitPrice(savings, primary.currency!, unit)} cheaper than corridor max',
              style: const TextStyle(color: TecColors.ok),
            ),
          const Divider(),
          if (backup != null) ...[
            _station('Contingency backup', backup, plan),
            Text(switch (leg.contingencyRelation!) {
              ContingencyRelation.beforePrimary =>
                'Before the primary — decide in advance.',
              ContingencyRelation.withinReserveAfterPrimary =>
                'After the primary · uses reserve.',
              ContingencyRelation.nearbyAlternative => 'Nearby alternative.',
            }, style: _warning),
          ] else
            Text(leg.gapWarning!, style: _warning),
        ],
      ),
    );
  }

  String _unitPrice(double price, String currency, String unit) {
    final text = formatFuelPrice(price, currency);
    return currency == 'USD' ? text : '$text/$unit';
  }

  Widget _station(
    String label,
    PlannedFuelStation station,
    PlannedFuelStopPlan plan,
  ) {
    final price = station.price;
    final electric = plan.preference.isElectric;
    final time = station.reportedAt?.toLocal();
    final local = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label · ${station.option.label}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          '${_distance(station.alongRouteKm)} along route · ${_distance(station.detourKm)} detour',
        ),
        if (price != null && time != null)
          Text(
            '${_unitPrice(price, station.currency!, electric ? 'kWh' : 'L')} · '
            '${local.formatShortDate(time)} ${TimeOfDay.fromDateTime(time).format(context)}',
          )
        else
          const Text('No live price — placed by range'),
        if (electric)
          Text(
            station.available
                ? 'Compatible connector observed available'
                : 'Check connector availability before riding.',
          )
        else if (station.compatibility == FuelCompatibility.unrecorded &&
            !plan.preference.kind.commonlyStocked &&
            price == null)
          const Text('Grade unconfirmed', style: _warning),
      ],
    );
  }
}
