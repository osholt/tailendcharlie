import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/charging_data.dart';
import 'package:ride_relay/services/fuel_preference.dart';
import 'package:ride_relay/services/fuel_prices.dart';
import 'package:ride_relay/services/fuel_station_catalogue.dart';
import 'package:ride_relay/services/fuel_stop_finder.dart';
import 'package:ride_relay/services/group_tank_range.dart';

const range = FuelPlanningRange(
  limitingRangeKm: 150,
  reserveKm: 25,
  sourceLabel: 'Group shortest (Jo)',
);
final now = DateTime.utc(2026, 12, 30);
GeoPoint point(double degrees) =>
    GeoPoint(latitude: 50 + degrees, longitude: -1.1);
final route = [point(0), point(4.4)];
final layer = FuelStationCatalogue(
  stations: [
    for (var i = 1; i <= 4; i++)
      FuelStation(
        id: 'p$i',
        kind: FuelStationKind.fuel,
        point: point(i.toDouble()),
        label: 'Pump $i',
      ),
  ],
  attribution: 'Map data',
  extractDate: '',
  boundedRegion: '',
  coverageCaveat: 'Check access.',
);

bool tileContains(FuelPriceTile tile, GeoPoint p) =>
    p.latitude >= tile.south &&
    p.latitude < tile.north &&
    p.longitude >= tile.west &&
    p.longitude < tile.east;

void main() {
  test(
    '300 mile ride fetches the full corridor once and merges late quotes',
    () async {
      final seen = <FuelPriceTile>[];
      final url = Uri.parse('https://example.org/report');
      final finder = FuelStopFinder(
        catalogue: () async => layer,
        preference: FuelPreferenceController.inMemory(),
        clock: () => now,
        fetchPrices: (tiles) async {
          expect(tiles.length, lessThanOrEqualTo(8));
          seen.addAll(tiles);
          return FuelPriceResult(
            FuelPriceAvailability.available,
            FuelPriceSnapshot(
              sources: {
                's': FuelPriceSource(
                  id: 's',
                  name: 'source',
                  attribution: 'OGL',
                  currency: 'GBP',
                  checkedAt: now,
                  reportErrorUrl: url,
                ),
              },
              stations: [
                for (final station in layer.stations)
                  if (tiles.any((tile) => tileContains(tile, station.point)))
                    PricedFuelStation(
                      id: station.id,
                      sourceId: 's',
                      point: station.point,
                      prices: {
                        FuelKind.e10: FuelPriceQuote(
                          minorPerLitre: 140,
                          reportedAt: now,
                        ),
                      },
                    ),
              ],
              fetchedAt: now,
            ),
          );
        },
      );
      final result = await finder.planForRoute(route: route, range: range);
      expect(seen.toSet(), hasLength(seen.length));
      expect(seen.length, inInclusiveRange(9, 32));
      for (var i = 0; i <= 44; i++) {
        expect(seen.any((tile) => tileContains(tile, point(i / 10))), isTrue);
      }
      expect(result.legs, hasLength(4));
      expect(result.legs.last.primaryStop.price, 140);
      expect(result.attributions, ['Map data', 'OGL']);
      expect(result.reportErrorUrls, [url]);
      expect(result.coverageCaveat, 'Check access.');
      expect(result.range.sourceLabel, 'Group shortest (Jo)');
    },
  );

  test(
    'relay outage keeps late offline stops and explains missing coverage',
    () async {
      final finder = FuelStopFinder(
        catalogue: () async => layer,
        preference: FuelPreferenceController.inMemory(),
        fetchPrices: (_) async => throw TimeoutException('offline'),
      );
      final plan = await finder.planForRoute(route: route, range: range);
      expect(plan.legs.last.primaryStop.id, 'p4');
      expect(plan.usedLivePrices, isFalse);
      expect(plan.coverageCaveat, contains('unavailable'));
      expect(plan.uncoveredLegWarning, isNull);
    },
  );

  test(
    'EV queries use charger batches and deduplicate overlapping readings',
    () async {
      final seen = <FuelPriceTile>[];
      final finder = FuelStopFinder(
        catalogue: () async => layer,
        preference: FuelPreferenceController.inMemory(
          const FuelPreference(FuelKind.electric),
        ),
        fetchPrices: (_) async => fail('No liquid fuel queries'),
        clock: () => now,
        fetchChargers: (tiles) async {
          expect(tiles.length, lessThanOrEqualTo(8));
          seen.addAll(tiles);
          return [
            for (final station in layer.stations)
              if (tiles.any((tile) => tileContains(tile, station.point)))
                for (var repeat = 0; repeat < 2; repeat++)
                  ChargerReading(
                    id: station.id,
                    name: 'Charge',
                    point: station.point,
                    source: 'live',
                    attribution: 'Charge network',
                    checkedAt: now,
                    sockets: [
                      ChargerSocket(
                        type: 2,
                        status: 'AVAILABLE',
                        kilowatts: 30,
                        pencePerKwh: 55,
                        priceCheckedAt: now,
                      ),
                    ],
                  ),
          ];
        },
      );
      final plan = await finder.planForRoute(route: route, range: range);
      expect(seen.length, greaterThan(8));
      expect(seen.toSet(), hasLength(seen.length));
      expect(plan.legs.last.primaryStop.id, 'live:p4');
      expect(plan.legs.last.primaryStop.price, 55);
      expect(plan.attributions, ['Map data', 'Charge network']);
      expect(plan.legs.last.gapWarning, isNotNull);
    },
  );

  test('long rides cap live work while sampling both ends', () async {
    final seen = <FuelPriceTile>[];
    final finder = FuelStopFinder(
      catalogue: () async => layer,
      preference: FuelPreferenceController.inMemory(),
      fetchPrices: (tiles) async {
        seen.addAll(tiles);
        return FuelPriceResult(
          FuelPriceAvailability.available,
          FuelPriceSnapshot.empty,
        );
      },
    );
    final plan = await finder.planForRoute(
      route: [point(0), point(20.2)],
      range: range,
    );
    expect(seen, hasLength(32));
    expect(seen.any((t) => tileContains(t, point(20.2))), isTrue);
    expect(plan.coverageCaveat, contains('sampled'));
    expect(plan.uncoveredLegWarning, isNotNull);
  });

  test('no tile or catalogue access when one tank covers the ride', () async {
    final finder = FuelStopFinder(
      catalogue: () async => fail('unexpected catalogue'),
      preference: FuelPreferenceController.inMemory(),
      fetchPrices: (_) async => fail('unexpected network'),
    );
    final plan = await finder.planForRoute(
      route: [point(0), point(0.5)],
      range: range,
    );
    expect(plan.needsFuelStop, isFalse);
  });
}
