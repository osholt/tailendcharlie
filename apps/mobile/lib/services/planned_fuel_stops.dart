import 'dart:math' as math;

import '../domain/geo_point.dart';
import 'fuel_preference.dart';
import 'fuel_prices.dart';
import 'fuel_station_catalogue.dart';
import 'fuel_stop_ranking.dart';
import 'group_tank_range.dart';

enum FuelCostStrategy {
  saveMoney(5),
  balanced(3),
  minimumDetour(2);

  const FuelCostStrategy(this.corridorKm);
  final double corridorKm;
}

enum ContingencyRelation {
  beforePrimary,
  withinReserveAfterPrimary,
  nearbyAlternative,
}

class PlannedFuelStation {
  const PlannedFuelStation._({
    required this.option,
    required this.alongRouteKm,
    required this.detourKm,
    required this.price,
    required this.currency,
    required this.reportedAt,
    required this.compatibility,
    required this.available,
  });

  final FuelStopOption option;
  final double alongRouteKm;

  /// Estimated round trip. Half is ridden on each side of a refill.
  final double detourKm;
  final FuelCompatibility compatibility;
  final bool available;

  /// Minor units per litre, or pence per kWh. Never a stale observation.
  final double? price;
  final String? currency;
  final DateTime? reportedAt;

  String get id => option.station.id;
  double get _outboundKm => alongRouteKm - detourKm / 2;
  double get _inboundKm => alongRouteKm + detourKm / 2;
}

class PlannedFuelLeg {
  const PlannedFuelLeg._({
    required this.primaryStop,
    required this.distanceKm,
    required this.contingencyStop,
    required this.contingencyRelation,
    required this.usesReserve,
    required this.cheapestPrice,
    required this.medianPrice,
    required this.highestPrice,
    required this.strategy,
  });

  final PlannedFuelStation primaryStop;
  final double distanceKm;
  final PlannedFuelStation? contingencyStop;
  final ContingencyRelation? contingencyRelation;
  final bool usesReserve;
  final FuelCostStrategy strategy;

  /// Reachable, current quotes in the primary's currency and unit.
  final double? cheapestPrice;
  final double? medianPrice;
  final double? highestPrice;
  bool get usedLivePrices => primaryStop.price != null;
  double? get savingsPerUnit =>
      highestPrice == null || primaryStop.price == null
      ? null
      : highestPrice! - primaryStop.price!;
  bool get _electric =>
      primaryStop.option.station.kind == FuelStationKind.charging;
  double? get savingsPerLitre => _electric ? null : savingsPerUnit;
  double? get comparedToHighestPerLitre => _electric ? null : highestPrice;
  bool get isPriceOptimised =>
      strategy != FuelCostStrategy.minimumDetour && (savingsPerUnit ?? 0) > 0;
  String? get gapWarning => contingencyStop == null
      ? 'No backup station in range on this stretch.'
      : null;
  String? get uncoveredLegWarning => usesReserve
      ? 'This stop needs the reserve. Check the gap before riding.'
      : null;
}

class PlannedFuelStopPlan {
  const PlannedFuelStopPlan._({
    required this.range,
    required this.routeDistanceKm,
    required this.legs,
    required this.finalLegKm,
    required this.preference,
    required this.strategy,
    required this.now,
    required this.attributions,
    required this.reportErrorUrls,
    required this.coverageCaveat,
  });

  final FuelPlanningRange range;
  final double routeDistanceKm;
  final List<PlannedFuelLeg> legs;
  final double finalLegKm;
  final FuelPreference preference;
  final FuelCostStrategy strategy;
  final DateTime now;
  final List<String> attributions;
  final List<Uri> reportErrorUrls;
  final String coverageCaveat;

  double get safeRangeKm => range.safeRangeKm;
  bool get needsFuelStop => routeDistanceKm > safeRangeKm;
  bool get usedLivePrices => legs.any((leg) => leg.usedLivePrices);
  bool get canReachFinish => finalLegKm <= range.limitingRangeKm;
  String? get uncoveredLegWarning {
    if (!canReachFinish) {
      return 'Fuel gap — no reachable station before the tank runs out. '
          'Change the route or arrange fuel.';
    }
    if (finalLegKm > safeRangeKm) {
      return 'Fuel gap — reaching the finish needs the reserve.';
    }
    if (legs.any((leg) => leg.usesReserve)) {
      return 'Fuel gap — one or more stops need the reserve.';
    }
    return null;
  }
}

/// Plans from a full tank. The spacing preference gives way to coverage on
/// sparse roads. No network, clock reads, supplier names or price estimates.
PlannedFuelStopPlan planFuelStops({
  required List<GeoPoint> route,
  required double limitingRangeKm,
  required double reserveKm,
  String sourceLabel = 'Solo tank',
  required FuelPreference preference,
  required Iterable<FuelStopOption> options,
  required DateTime now,
  FuelCostStrategy strategy = FuelCostStrategy.saveMoney,
  double? corridorKm,
  double minimumSpacingFraction = 0.45,
  double refillLitres = 14,
  double chargeKwh = 12,
  bool includeOptionalStop = false,
  List<String> attributions = const [],
  List<Uri> reportErrorUrls = const [],
  String coverageCaveat = '',
}) {
  final range = FuelPlanningRange(
    limitingRangeKm: limitingRangeKm,
    reserveKm: reserveKm,
    sourceLabel: sourceLabel,
  );
  final safe = range.safeRangeKm;
  final units = preference.isElectric ? chargeKwh : refillLitres;
  if (!units.isFinite ||
      units <= 0 ||
      !minimumSpacingFraction.isFinite ||
      minimumSpacingFraction < 0 ||
      minimumSpacingFraction > 1) {
    throw ArgumentError('Invalid refill quantity or spacing fraction.');
  }
  final corridor = FuelRouteCorridor(route, corridorKm ?? strategy.corridorKm);
  final total = corridor.distanceKm;
  final stops = <PlannedFuelStation>[];
  final seen = <String>{};
  if (total > safe || includeOptionalStop) {
    for (final option in options) {
      final station = option.station;
      final compatibility = station.compatibilityWith(preference);
      if (option.closed ||
          compatibility == FuelCompatibility.incompatible ||
          option.charging?.unusable(preference, now) == true ||
          !seen.add(station.id)) {
        continue;
      }
      final quote = _currentQuote(option, preference, now);
      for (final pass in corridor.passes(station.point)) {
        if (pass.alongKm <= 0 || pass.alongKm >= total) continue;
        stops.add(
          PlannedFuelStation._(
            option: option,
            alongRouteKm: pass.alongKm,
            detourKm: pass.offKm < 1e-6
                ? 0
                : pass.offKm * 2 * const FuelStopRankingRules().roadFactor,
            price: quote?.price,
            currency: quote?.currency,
            reportedAt: quote?.time,
            compatibility: compatibility,
            available: option.charging?.available(preference, now) ?? false,
          ),
        );
      }
    }
  }
  stops.sort((a, b) {
    final order = a.alongRouteKm.compareTo(b.alongRouteKm);
    return order == 0 ? a.id.compareTo(b.id) : order;
  });

  final path = _solve(
    stops,
    total,
    range,
    strategy,
    preference,
    units,
    minimumSpacingFraction,
    includeOptionalStop,
  );
  final primaries = <PlannedFuelStation>[];
  for (var step = path; step.next != null; step = step.next!) {
    primaries.add(step.stop!);
  }
  final primaryIds = primaries.map((s) => s.id).toSet();
  final legs = <PlannedFuelLeg>[];
  var start = 0.0;
  var previousPass = 0.0;
  for (final primary in primaries) {
    final distance = primary._inboundKm - start;
    final limit = distance > safe ? limitingRangeKm : safe;
    final quotes = <String, double>{};
    PlannedFuelStation? backup;
    var best = double.infinity;
    for (final station in stops) {
      if (station.alongRouteKm <= previousPass) continue;
      final reach = station._inboundKm - start;
      if (reach > limitingRangeKm) continue;
      if (reach <= limit &&
          station.currency == primary.currency &&
          station.price != null) {
        quotes[station.id] = station.price!;
      }
      if (primaryIds.contains(station.id) ||
          station.option.station.point == primary.option.station.point) {
        continue;
      }
      final delta = station.alongRouteKm - primary.alongRouteKm;
      // After a failed visit the rider has already ridden the primary detour.
      if (delta >= 0 && reach + primary.detourKm > limitingRangeKm) continue;
      final preferred = delta >= 0 || reach >= safe * 0.75;
      final score =
          delta.abs() + station.detourKm + (preferred ? 0 : safe * 0.25);
      if (score < best) {
        best = score;
        backup = station;
      }
    }
    final prices = quotes.values.toList()..sort();
    final middle = prices.length ~/ 2;
    legs.add(
      PlannedFuelLeg._(
        primaryStop: primary,
        distanceKm: distance,
        usesReserve: distance > safe,
        contingencyStop: backup,
        contingencyRelation: backup == null
            ? null
            : backup.alongRouteKm < primary.alongRouteKm
            ? ContingencyRelation.beforePrimary
            : backup._inboundKm - start + primary.detourKm > safe
            ? ContingencyRelation.withinReserveAfterPrimary
            : ContingencyRelation.nearbyAlternative,
        cheapestPrice: prices.firstOrNull,
        highestPrice: prices.lastOrNull,
        medianPrice: prices.isEmpty
            ? null
            : (prices[middle] + prices[(prices.length - 1) ~/ 2]) / 2,
        strategy: strategy,
      ),
    );
    start = primary._outboundKm;
    previousPass = primary.alongRouteKm;
  }
  return PlannedFuelStopPlan._(
    range: range,
    routeDistanceKm: total,
    legs: List.unmodifiable(legs),
    finalLegKm: total - start,
    preference: preference,
    strategy: strategy,
    now: now,
    attributions: List.unmodifiable(attributions),
    reportErrorUrls: List.unmodifiable(reportErrorUrls),
    coverageCaveat: coverageCaveat,
  );
}

({double price, String currency, DateTime time})? _currentQuote(
  FuelStopOption option,
  FuelPreference preference,
  DateTime now,
) {
  if (preference.isElectric) {
    final reading = option.charging;
    if (reading == null) return null;
    final sockets = reading.matching(preference);
    final available = reading.available(preference, now);
    double? best;
    DateTime? time;
    for (final socket in sockets) {
      if (reading.fresh(now) &&
          (available
              ? socket.status != 'AVAILABLE'
              : const {
                  'INOPERATIVE',
                  'OUTOFORDER',
                  'BLOCKED',
                }.contains(socket.status))) {
        continue;
      }
      final price = socket.pencePerKwh;
      final checked = socket.priceCheckedAt;
      if (price == null ||
          !price.isFinite ||
          price < 0 ||
          checked == null ||
          checked.isAfter(now) ||
          now.difference(checked) > const Duration(hours: 24)) {
        continue;
      }
      if (best == null || price < best) {
        best = price;
        time = checked;
      }
    }
    return best == null ? null : (price: best, currency: 'GBP', time: time!);
  }
  final price = option.currentPrice(now);
  final source = option.source;
  if (price == null ||
      !price.isFinite ||
      price <= 0 ||
      source == null ||
      source.currency.isEmpty ||
      source.currency == '999' ||
      source.checkedAt!.isAfter(now) ||
      option.fetchedAt!.isAfter(now) ||
      option.quote?.reportedAt?.isAfter(now) == true ||
      option.quote?.effectiveAt?.isAfter(now) == true) {
    return null;
  }
  return (
    price: price,
    currency: source.currency,
    time:
        option.quote?.reportedAt ??
        option.quote?.effectiveAt ??
        source.checkedAt!,
  );
}

/// Best continuation starting at an already filled tank. A truncated plan
/// records how far it can get, so a cheap dead end cannot beat a complete trip.
class _Path {
  const _Path(
    this.reach, {
    this.stop,
    this.next,
    this.emergencies = 0,
    this.count = 0,
    this.shortLegs = 0,
    this.cost = 0,
  });

  final double reach, cost;
  final int emergencies, count, shortLegs;
  final PlannedFuelStation? stop;
  final _Path? next;

  bool betterThan(_Path other) {
    if (reach != other.reach) return reach > other.reach;
    if (emergencies != other.emergencies) {
      return emergencies < other.emergencies;
    }
    if (count != other.count) return count < other.count;
    if (shortLegs != other.shortLegs) return shortLegs < other.shortLegs;
    if ((cost - other.cost).abs() > 1e-9) return cost < other.cost;
    return (stop?.alongRouteKm ?? 0) > (other.stop?.alongRouteKm ?? 0);
  }
}

/// Backward dynamic programming over passes, including the trip back to the
/// road after filling up. Each state scans only its next tankful of stations.
_Path _solve(
  List<PlannedFuelStation> stops,
  double total,
  FuelPlanningRange range,
  FuelCostStrategy strategy,
  FuelPreference preference,
  double units,
  double minimumSpacingFraction,
  bool includeOptionalStop,
) {
  final full = range.limitingRangeKm;
  final safe = range.safeRangeKm;
  // Use a single reference per currency across all continuations. Otherwise
  // the same later refill would have different costs depending on which
  // expensive stations were reachable from the previous stop. A discount
  // (price difference × quantity) divided by this reference is expressed in
  // equivalent litres/kWh, avoiding an assumed exchange rate. Unknown prices
  // earn no discount. The displayed comparison is always local to the leg.
  final highs = <String, double>{};
  for (final stop in stops) {
    if (stop.price case final price?) {
      highs[stop.currency!] = math.max(highs[stop.currency] ?? 0, price);
    }
  }
  final paths = List<_Path>.filled(stops.length + 1, const _Path(0));
  for (var i = stops.length; i >= 0; i--) {
    final previous = i == 0 ? null : stops[i - 1];
    final start = previous?._outboundKm ?? 0.0;
    final remaining = total - start;
    final optional = i == 0 && includeOptionalStop && remaining <= safe;
    if (remaining <= safe && !optional) {
      paths[i] = _Path(total);
      continue;
    }

    _Path? best;
    for (var j = i; j < stops.length; j++) {
      final stop = stops[j];
      if (stop.alongRouteKm - start > full) break;
      final distance = stop._inboundKm - start;
      if (stop.alongRouteKm <= (previous?.alongRouteKm ?? 0) ||
          stop._outboundKm <= start ||
          distance > full) {
        continue;
      }
      final tail = paths[j + 1];
      if (optional && (distance > safe || total - stop._outboundKm > safe)) {
        continue;
      }
      final high = highs[stop.currency];
      final ratio = high == null || high == 0 ? 1.0 : stop.price! / high;
      final saving = units * (1 - ratio);
      final detourFuel = stop.detourKm * units / full * ratio;
      final detourTime =
          stop.detourKm *
          (strategy == FuelCostStrategy.saveMoney ? 0.10 : 0.40);
      final cost = strategy == FuelCostStrategy.minimumDetour
          ? stop.detourKm
          : detourTime + detourFuel - saving;
      // Availability matters before tariff. Keep unknown grades/connectors
      // as a fallback and favour later placement for otherwise equal stops.
      final uncertainty = preference.isElectric && !stop.available
          ? units
          : stop.compatibility == FuelCompatibility.unrecorded &&
                !preference.kind.commonlyStocked
          ? 1.0
          : 0.0;
      final candidate = _Path(
        tail.reach,
        stop: stop,
        next: tail,
        emergencies: tail.emergencies + (distance > safe ? 1 : 0),
        count: tail.count + 1,
        shortLegs:
            tail.shortLegs + (distance < safe * minimumSpacingFraction ? 1 : 0),
        cost: tail.cost + cost + uncertainty,
      );
      if (best == null || candidate.betterThan(best)) best = candidate;
    }
    paths[i] =
        best ??
        _Path(
          math.min(total, start + full),
          emergencies: remaining > safe ? 1 : 0,
        );
  }
  return paths.first;
}
