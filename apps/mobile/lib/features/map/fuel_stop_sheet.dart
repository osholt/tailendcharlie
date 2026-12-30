/// "Navigate to fuel" and "Navigate to charger": the ranked stops, and the
/// rider's choice (#951).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/distance_unit.dart';
import '../../services/fuel_preference.dart';
import '../../services/fuel_prices.dart';
import '../../services/fuel_station_catalogue.dart';
import '../../services/fuel_stop_finder.dart';
import '../../services/fuel_stop_ranking.dart';
import '../../services/measurement_formatter.dart';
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
