import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/charging_data.dart';
import 'package:ride_relay/services/fuel_preference.dart';
import 'package:ride_relay/services/fuel_prices.dart';
import 'package:ride_relay/services/fuel_station_catalogue.dart';
import 'package:ride_relay/services/planned_fuel_stops.dart';

final now = DateTime.utc(2026, 12, 29, 12);
GeoPoint point(double km, [double off = 0]) =>
    GeoPoint(latitude: km / 111.19508, longitude: off / 111.19508);

FuelStopOption pump(
  String id,
  double km, {
  double off = 0,
  double? price,
  bool stale = false,
  bool closed = false,
  int excludes = 0,
  String currency = 'GBP',
}) {
  final location = point(km, off);
  return FuelStopOption(
    station: FuelStation(
      id: id,
      kind: FuelStationKind.fuel,
      point: location,
      label: id,
      doesNotSell: excludes,
    ),
    priced: PricedFuelStation(
      id: id,
      sourceId: 's',
      point: location,
      prices: const {},
      closed: closed,
    ),
    source: FuelPriceSource(
      id: 's',
      name: 'Test',
      attribution: 'Test',
      currency: currency,
      checkedAt: stale ? now.subtract(const Duration(hours: 2)) : now,
    ),
    quote: price == null
        ? null
        : FuelPriceQuote(minorPerLitre: price, reportedAt: now),
    fetchedAt: now,
  );
}

FuelStopOption charger(
  String id,
  double km,
  String status,
  double price, {
  int age = 0,
}) {
  return FuelStopOption(
    station: FuelStation(
      id: id,
      kind: FuelStationKind.charging,
      point: point(km),
      label: id,
      connectors: 2,
    ),
    charging: ChargerReading(
      id: id,
      name: id,
      point: point(km),
      source: 'network',
      attribution: 'Operator',
      checkedAt: now,
      sockets: [
        ChargerSocket(
          type: 2,
          status: status,
          kilowatts: 50,
          pencePerKwh: price,
          priceCheckedAt: now.subtract(Duration(hours: age)),
        ),
        ChargerSocket(
          type: 1,
          status: 'AVAILABLE',
          kilowatts: 7,
          pencePerKwh: 1,
          priceCheckedAt: now,
        ),
      ],
    ),
  );
}

PlannedFuelStopPlan plan(
  List<FuelStopOption> stations, {
  double distance = 180,
  double full = 125,
  double reserve = 25,
  FuelCostStrategy strategy = FuelCostStrategy.saveMoney,
  double litres = 14,
  bool optional = false,
  FuelPreference preference = const FuelPreference(FuelKind.e10),
  List<GeoPoint>? route,
}) => planFuelStops(
  route: route ?? [point(0), point(distance)],
  limitingRangeKm: full,
  reserveKm: reserve,
  sourceLabel: 'Solo tank',
  preference: preference,
  options: stations,
  now: now,
  strategy: strategy,
  refillLitres: litres,
  includeOptionalStop: optional,
);

void main() {
  test('a full tank covers short trips, an optional stop is opt-in', () {
    final options = [pump('optional', 40)];
    final short = plan(options, distance: 80);
    expect(short.needsFuelStop, isFalse);
    expect(short.legs, isEmpty);
    expect(short.uncoveredLegWarning, isNull);
    expect(
      plan(options, distance: 80, optional: true).legs.single.primaryStop.id,
      'optional',
    );
    expect(plan([], distance: 0).legs, isEmpty);
  });

  test(
    'an expensive alternative on a later leg cannot inflate total savings',
    () {
      final result = plan([
        pump('earlier', 85, price: 140),
        pump('later', 99, price: 145),
        pump('shared refill', 183, price: 160),
        pump('expensive alternative', 195, price: 190),
      ], distance: 278);
      expect(result.legs.map((leg) => leg.primaryStop.id), [
        'earlier',
        'shared refill',
      ]);
      expect(result.legs.first.savingsPerLitre, 5);
      expect(result.legs.last.savingsPerLitre, 0);
    },
  );

  test('18p/L is worth a 1.5 km diversion and an earlier stop for 14 L', () {
    final options = [
      pump('on route', 99, price: 165),
      pump('earlier', 84, off: 1.5, price: 147),
      pump('other', 87, price: 157),
      pump('closed', 94, price: 130, closed: true),
      pump('wrong grade', 92, price: 100, excludes: 1),
      pump('remote', 86, off: 6, price: 10),
    ];
    final leg = plan(options).legs.single;
    expect(leg.primaryStop.id, 'earlier');
    expect(leg.primaryStop.detourKm, closeTo(3.9, 0.01));
    expect(leg.isPriceOptimised, isTrue);
    expect(leg.savingsPerLitre, 18);
    expect(leg.comparedToHighestPerLitre, 165);
    expect(leg.medianPrice, 157);
    expect(leg.cheapestPrice, 147);
    expect(leg.contingencyStop!.id, 'other');
    expect(leg.primaryStop.reportedAt, now);
    expect(
      plan(options.reversed.toList()).legs.single.primaryStop.id,
      'earlier',
    );
    expect(plan(options, litres: 1).legs.single.primaryStop.id, 'other');
    expect(
      plan(
        options,
        strategy: FuelCostStrategy.minimumDetour,
      ).legs.single.primaryStop.id,
      'on route',
    );
  });

  test(
    'never trades reserve for a lower price or ignores the return detour',
    () {
      final result = plan([
        pump('expensive', 95, price: 180),
        pump('too far', 99, off: 2, price: 130),
        pump('cannot finish safely', 82, off: 3, price: 125),
      ]);
      expect(result.legs.single.primaryStop.id, 'expensive');
      expect(result.uncoveredLegWarning, isNull);
      expect(result.finalLegKm, lessThan(100));
    },
  );

  test(
    'optimises the chain, with reachable and distinct backups on every leg',
    () {
      final result = plan([
        pump('too early', 65, price: 100),
        pump('A', 94, price: 140),
        pump('B', 184, price: 145),
        pump('B backup', 195, price: 160),
        pump('A backup', 92, price: 170),
        pump('C', 279, price: 145),
        pump('C backup', 293, price: 160),
      ], distance: 370);
      expect(result.legs.map((l) => l.primaryStop.id), ['A', 'B', 'C']);
      expect(
        result.legs.first.contingencyRelation,
        ContingencyRelation.beforePrimary,
      );
      var start = 0.0;
      for (final leg in result.legs) {
        expect(leg.distanceKm, lessThanOrEqualTo(result.safeRangeKm));
        final backup = leg.contingencyStop!;
        expect(backup.id, isNot(leg.primaryStop.id));
        expect(
          backup.alongRouteKm - start + backup.detourKm / 2,
          lessThanOrEqualTo(125),
        );
        start = leg.primaryStop.alongRouteKm - leg.primaryStop.detourKm / 2;
      }
      expect(result.finalLegKm, lessThanOrEqualTo(result.safeRangeKm));
      expect(result.uncoveredLegWarning, isNull);
    },
  );

  test('after-primary contingency accounts for the failed primary detour', () {
    final result = plan([pump('A', 88, off: 2), pump('later', 110)]);
    expect(
      result.legs.single.contingencyRelation,
      ContingencyRelation.withinReserveAfterPrimary,
    );
    final far = plan([pump('A', 88, off: 2), pump('too late', 122)]);
    expect(far.legs.single.contingencyStop, isNull);
    expect(far.legs.single.gapWarning, isNotNull);
  });

  test('stale data cannot create a saving or override placement', () {
    final result = plan([
      pump('unknown', 97),
      pump('stale', 88, price: 100, stale: true),
    ]);
    expect(result.legs.single.primaryStop.id, 'unknown');
    expect(result.usedLivePrices, isFalse);
    expect(result.legs.single.savingsPerLitre, isNull);
    expect(result.legs.single.medianPrice, isNull);
    expect(result.legs.single.contingencyStop!.price, isNull);
  });

  test(
    'no invented FX comparison and no alternative at the same forecourt',
    () {
      final result = plan([
        pump('GBP', 95, price: 149),
        pump('EUR', 84, price: 190, currency: 'EUR'),
        pump('same', 95, price: 149),
      ]);
      expect(result.legs.single.savingsPerLitre, 0);
      expect(result.legs.single.isPriceOptimised, isFalse);
      expect(result.legs.single.contingencyStop!.id, 'EUR');
    },
  );

  test(
    'reserve-only stop and finish are explicit, impossible gap stays visible',
    () {
      final emergency = plan([pump('remote', 115)]);
      expect(emergency.legs.single.usesReserve, isTrue);
      expect(emergency.legs.single.uncoveredLegWarning, isNotNull);
      expect(emergency.uncoveredLegWarning, isNotNull);
      expect(plan([], distance: 110).uncoveredLegWarning, contains('finish'));
      final gap = plan([
        pump('last', 95),
        pump('unreachable', 230),
      ], distance: 330);
      expect(gap.legs.single.primaryStop.id, 'last');
      expect(gap.canReachFinish, isFalse);
      expect(gap.uncoveredLegWarning, contains('no reachable station'));
      expect(plan([], reserve: 150).safeRangeKm, 1);
    },
  );

  test('uses a short leg when it is the only safe connection', () {
    final result = plan([pump('early', 30), pump('later', 128)], distance: 215);
    expect(result.legs.map((l) => l.primaryStop.id), ['early', 'later']);
    expect(result.uncoveredLegWarning, isNull);
  });

  test('out and back can use different passes of a single station', () {
    final result = plan(
      [pump('both', 92)],
      route: [point(0), point(140), point(0)],
    );
    expect(result.legs, hasLength(2));
    expect(result.legs.last.primaryStop.alongRouteKm, closeTo(188, 0.01));
    expect(result.legs.last.contingencyStop, isNull);
    expect(result.uncoveredLegWarning, isNull);
  });

  test(
    'EV uses current matching tariffs and availability, excluding broken plugs',
    () {
      const ev = FuelPreference(
        FuelKind.electric,
        connectors: {ChargerConnector.ccs},
      );
      final result = plan([
        charger('broken', 97, 'BLOCKED', 1),
        charger('occupied', 95, 'CHARGING', 5),
        charger('cheap', 89, 'AVAILABLE', 35),
        charger('dear', 98, 'AVAILABLE', 75),
        charger('stale', 85, 'AVAILABLE', 9, age: 25),
        pump('diesel', 93, price: 2),
      ], preference: ev);
      final leg = result.legs.single;
      expect(leg.primaryStop.id, 'cheap');
      expect(leg.primaryStop.price, 35);
      expect(leg.savingsPerUnit, 40);
      expect(leg.savingsPerLitre, isNull);
      expect(leg.cheapestPrice, 5);
      expect(leg.primaryStop.available, isTrue);
    },
  );
}
