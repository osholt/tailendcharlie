import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/regional_offline_pack_planner.dart';

void main() {
  test('catalogues the seven Pro touring packs', () {
    expect(RegionalOfflinePackPlanner.packs, hasLength(7));
    expect(RegionalOfflinePackPlanner.packs.map((pack) => pack.name), [
      'UK & Ireland',
      'Scottish Highlands & NC500',
      'Alps (FR/CH/IT/AT)',
      'Pyrenees & Picos (ES/FR/AD)',
      'Black Forest & Dolomites',
      'Colorado Rockies',
      'Pacific Coast & Sierra',
    ]);
    for (final pack in RegionalOfflinePackPlanner.packs) {
      expect(pack.requiresPro, isTrue);
      expect(pack.tierLabel, 'Pro touring pack');
      expect(pack.estimatedTotalMb, greaterThan(0));
      expect(pack.countryCodes, isNotEmpty);
    }
  });

  test('looks up packs by id and country', () {
    expect(
      RegionalOfflinePackPlanner.lookup('alps')?.name,
      'Alps (FR/CH/IT/AT)',
    );
    final swiss = RegionalOfflinePackPlanner.packsForCountries(const ['CH']);
    expect(
      swiss.map((pack) => pack.id),
      containsAll(['alps', 'black-forest-dolomites']),
    );
    expect(
      RegionalOfflinePackPlanner.packsForCountries(const [
        'US',
      ]).map((pack) => pack.id),
      containsAll(['colorado-rockies', 'pacific-coast-sierra']),
    );
  });

  test('estimates tile counts and budget fit', () {
    final pack = RegionalOfflinePackPlanner.lookup('scottish-highlands-nc500')!;
    final estimate = RegionalOfflinePackPlanner.estimate(pack, budgetMb: 1024);
    expect(estimate.vectorTileCount, greaterThan(0));
    expect(estimate.routingTileCount, greaterThan(0));
    expect(
      estimate.estimatedTotalMb,
      greaterThanOrEqualTo(pack.estimatedTotalMb),
    );
    expect(estimate.fitsBudget, isTrue);

    final tight = RegionalOfflinePackPlanner.estimate(pack, budgetMb: 1);
    expect(tight.fitsBudget, isFalse);
  });

  test('packs intersecting a Highland box include NC500', () {
    const highlands = GeoBounds(
      southWest: GeoPoint(latitude: 57.2, longitude: -5.5),
      northEast: GeoPoint(latitude: 57.6, longitude: -4.8),
    );
    final hits = RegionalOfflinePackPlanner.packsIntersecting(highlands);
    expect(hits.map((pack) => pack.id), contains('scottish-highlands-nc500'));
    expect(hits.map((pack) => pack.id), contains('uk-ireland'));
  });

  test('vector tile count grows with zoom span', () {
    const bounds = GeoBounds(
      southWest: GeoPoint(latitude: 56.7, longitude: -7.7),
      northEast: GeoPoint(latitude: 58.7, longitude: -3.0),
    );
    final low = RegionalOfflinePackPlanner.countVectorTiles(
      bounds,
      minZoom: 0,
      maxZoom: 8,
    );
    final high = RegionalOfflinePackPlanner.countVectorTiles(bounds);
    expect(high, greaterThan(low));
  });
}
