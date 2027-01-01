/// Finding a fuel stop: the bundled stations, the relay's prices where it has
/// them, and the ranking (#951).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/geo_point.dart';
import 'fuel_preference.dart';
import 'charging.dart';
import 'charging_data.dart';
import 'fuel_prices.dart';
import 'fuel_station_catalogue.dart';
import 'fuel_stop_ranking.dart';
import 'group_tank_range.dart';
import 'planned_fuel_stops.dart';

/// Where to look: along the route still to ride, or around the rider.
@immutable
class FuelStopQuery {
  const FuelStopQuery({this.routeAhead, this.origin});

  /// The route still to ride, rider first. Fewer than two points means none.
  final List<GeoPoint>? routeAhead;
  final GeoPoint? origin;

  bool get hasRoute => (routeAhead?.length ?? 0) >= 2;
}

@immutable
class FuelStopSearchResult {
  const FuelStopSearchResult({
    required this.preference,
    required this.candidates,
    required this.prices,
    required this.attributions,
    required this.alongRoute,
    this.reportErrorUrls = const [],
    this.coverageCaveat = '',
  });

  final FuelPreference preference;
  final List<FuelStopCandidate> candidates;
  final FuelPriceAvailability prices;

  /// Every source the rider is shown data from, map and prices both.
  final List<String> attributions;
  final List<Uri> reportErrorUrls;
  final String coverageCaveat;
  final bool alongRoute;
}

typedef FuelStationCatalogueLoader = Future<FuelStationCatalogue> Function();
typedef FuelPriceFetch = Future<FuelPriceResult> Function(List<FuelPriceTile>);

class FuelStopFinder {
  FuelStopFinder({
    required this.catalogue,
    required this.preference,
    required this.fetchPrices,
    this.fetchChargers,
    DateTime Function()? clock,
    this.rules = const FuelStopRankingRules(),
  }) : _clock = clock ?? DateTime.now;

  /// The app's finder: the bundled layer, the saved preference and the relay.
  static Future<FuelStopFinder> shared() async => FuelStopFinder(
    catalogue: FuelStationCatalogue.shared,
    preference: await FuelPreferenceController.shared(),
    fetchPrices: RelayFuelPriceClient.shared().fetch,
    fetchChargers: RelayChargingClient.shared().fetch,
  );

  final FuelStationCatalogueLoader catalogue;
  final FuelPreferenceController preference;
  final FuelPriceFetch fetchPrices;
  final Future<List<ChargerReading>> Function(List<FuelPriceTile>)?
  fetchChargers;
  final FuelStopRankingRules rules;
  final DateTime Function() _clock;

  /// Load the entire offline corridor. The relay clients cache fixed tiles
  /// and read them serially. Charging accepts only eight per call.
  Future<PlannedFuelStopPlan> planForRoute({
    required List<GeoPoint> route,
    required FuelPlanningRange range,
    FuelCostStrategy strategy = FuelCostStrategy.saveMoney,
    double? corridorKm,
    double minimumSpacingFraction = 0.45,
    double refillLitres = 14,
    double chargeKwh = 12,
    bool includeOptionalStop = false,
  }) async {
    final wanted = preference.value;
    final corridor = FuelRouteCorridor(
      route,
      corridorKm ?? strategy.corridorKm,
    );
    final credits = <String>{};
    final reports = <Uri>{};
    final notes = <String>[];
    PlannedFuelStopPlan plan(Iterable<FuelStopOption> options) => planFuelStops(
      route: route,
      limitingRangeKm: range.limitingRangeKm,
      reserveKm: range.reserveKm,
      sourceLabel: range.sourceLabel,
      preference: wanted,
      options: options,
      strategy: strategy,
      corridorKm: corridorKm,
      minimumSpacingFraction: minimumSpacingFraction,
      refillLitres: refillLitres,
      chargeKwh: chargeKwh,
      includeOptionalStop: includeOptionalStop,
      now: _clock(),
      attributions: credits.toList(),
      reportErrorUrls: reports.toList(),
      coverageCaveat: notes.join(' '),
    );
    if (corridor.distanceKm <= range.safeRangeKm && !includeOptionalStop) {
      return plan(const []);
    }
    final layer = await catalogue();
    if (layer.attribution.isNotEmpty) credits.add(layer.attribution);
    if (layer.coverageCaveat.isNotEmpty) {
      notes.add(
        layer.coverageCaveat.contains('carry no tariff or live availability')
            ? 'Map coverage is incomplete. Check opening hours before riding.'
            : layer.coverageCaveat,
      );
    }
    final stations = <String, FuelStation>{};
    final tiles = <FuelPriceTile>{};
    for (final box in corridor.boxes) {
      for (final station in layer.within(
        west: box.west,
        south: box.south,
        east: box.east,
        north: box.north,
        kind: wanted.isElectric
            ? FuelStationKind.charging
            : FuelStationKind.fuel,
      )) {
        stations[station.id] = station;
      }
      tiles.addAll(
        fuelPriceTiles(
          west: box.west.clamp(-180, 180),
          south: box.south.clamp(-90, 90),
          east: box.east.clamp(-180, 180),
          north: box.north.clamp(-90, 90),
          limit: 16,
        ),
      );
    }
    // For exceptionally long journeys spread the live budget along the whole
    // ride. The bundled layer always covers every box, even after a timeout.
    const maxTiles = 32;
    final all = tiles.toList();
    final selected = all.length <= maxTiles
        ? all
        : [
            for (var i = 0; i < maxTiles; i++)
              all[(i * (all.length - 1) / (maxTiles - 1)).round()],
          ];
    if (tiles.length > maxTiles) {
      notes.add('Live coverage sampled along this long route.');
    }
    final readings = <String, ChargerReading>{};
    FuelPriceSnapshot? snapshot;
    final elapsed = Stopwatch()..start();
    for (var i = 0; i < selected.length; i += 8) {
      final batch = selected.skip(i).take(8).toList();
      final remaining = const Duration(seconds: 15) - elapsed.elapsed;
      try {
        if (remaining.isNegative) {
          throw TimeoutException('Fuel search timed out');
        }
        if (wanted.isElectric) {
          if (fetchChargers == null) break;
          for (final reading in await fetchChargers!(
            batch,
          ).timeout(remaining)) {
            readings[reading.id] = reading;
          }
        } else {
          final result = await fetchPrices(batch).timeout(remaining);
          if (result.availability == FuelPriceAvailability.notOffered) break;
          if (result.availability == FuelPriceAvailability.unavailable) {
            notes.add('Live prices unavailable for part of the route.');
            break;
          }
          if (result.snapshot.stations.isNotEmpty) {
            snapshot = snapshot?.merge(result.snapshot) ?? result.snapshot;
          }
        }
      } on Exception {
        notes.add('Live data unavailable for part of the route.');
        break;
      }
    }
    for (final source
        in snapshot?.sources.values ?? const <FuelPriceSource>[]) {
      if (source.attribution.isNotEmpty) credits.add(source.attribution);
      if (source.reportErrorUrl case final url?) reports.add(url);
    }
    for (final reading in readings.values) {
      if (reading.attribution.isNotEmpty) credits.add(reading.attribution);
    }
    final options = wanted.isElectric
        ? attachChargers(
            stations: stations.values,
            readings: readings.values.toList(),
            preference: wanted,
          )
        : attachFuelPrices(
            stations: stations.values,
            snapshot: snapshot ?? FuelPriceSnapshot.empty,
            preference: wanted,
          );
    return plan(options);
  }

  Future<FuelStopSearchResult> find(FuelStopQuery query) async {
    final wanted = preference.value;
    final bounds = fuelSearchBounds(
      routeAhead: query.routeAhead,
      origin: query.origin,
      rules: rules,
    );
    final layer = await catalogue();
    if (bounds == null) {
      return FuelStopSearchResult(
        preference: wanted,
        candidates: const [],
        prices: FuelPriceAvailability.notOffered,
        attributions: [if (layer.attribution.isNotEmpty) layer.attribution],
        alongRoute: query.hasRoute,
        coverageCaveat: layer.coverageCaveat,
      );
    }
    final stations = layer
        .within(
          west: bounds.west,
          south: bounds.south,
          east: bounds.east,
          north: bounds.north,
          kind: wanted.isElectric
              ? FuelStationKind.charging
              : FuelStationKind.fuel,
        )
        .toList(growable: false);
    var prices = FuelPriceResult(
      FuelPriceAvailability.notOffered,
      FuelPriceSnapshot.empty,
    );
    // Liquid fuel uses its separate price service.
    if (!wanted.isElectric) {
      prices = await fetchPrices(
        fuelPriceTiles(
          west: bounds.west,
          south: bounds.south,
          east: bounds.east,
          north: bounds.north,
        ),
      );
    }
    var options = attachFuelPrices(
      stations: stations,
      snapshot: prices.snapshot,
      preference: wanted,
    );
    if (wanted.isElectric && fetchChargers != null) {
      final readings = await fetchChargers!(
        fuelPriceTiles(
          west: bounds.west,
          south: bounds.south,
          east: bounds.east,
          north: bounds.north,
        ),
      );
      options = attachChargers(
        stations: stations,
        readings: readings,
        preference: wanted,
      );
    }
    final candidates = rankFuelStops(
      options: options,
      preference: wanted,
      now: _clock(),
      routeAhead: query.routeAhead,
      origin: query.origin,
      rules: rules,
    );
    final usedSources = {
      for (final candidate in candidates) ?candidate.option.source,
    };
    return FuelStopSearchResult(
      preference: wanted,
      candidates: candidates,
      prices: prices.availability,
      attributions: [
        if (layer.attribution.isNotEmpty) layer.attribution,
        for (final source in usedSources) source.attribution,
        ...{
          for (final candidate in candidates)
            if (candidate.option.charging != null)
              candidate.option.charging!.attribution,
        },
      ],
      reportErrorUrls: [
        for (final source in usedSources) ?source.reportErrorUrl,
      ],
      alongRoute: query.hasRoute,
      coverageCaveat: layer.coverageCaveat,
    );
  }
}
