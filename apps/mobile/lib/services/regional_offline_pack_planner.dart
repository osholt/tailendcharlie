/// Curated regional offline packs for touring, alongside free corridor downloads.
///
/// Size figures are planning estimates from bounding-box tile counts, not a
/// promise of bytes on disk. Wave 2 can show them before a Pro download.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/geo_point.dart';

/// One curated touring region a rider can download as a Pro pack.
@immutable
class RegionalOfflinePack {
  const RegionalOfflinePack({
    required this.id,
    required this.name,
    required this.bounds,
    required this.countryCodes,
    required this.estimatedVectorTileMb,
    required this.estimatedRoutingTileMb,
  });

  final String id;
  final String name;
  final GeoBounds bounds;
  final List<String> countryCodes;
  final int estimatedVectorTileMb;
  final int estimatedRoutingTileMb;

  int get estimatedTotalMb => estimatedVectorTileMb + estimatedRoutingTileMb;

  /// Free corridor downloads stay available; these packs are the Pro touring set.
  bool get requiresPro => true;

  String get tierLabel => 'Pro touring pack';
}

/// Tile-budget estimate for one pack against a remaining download budget.
@immutable
class RegionalOfflinePackEstimate {
  const RegionalOfflinePackEstimate({
    required this.pack,
    required this.vectorTileCount,
    required this.routingTileCount,
    required this.estimatedVectorTileMb,
    required this.estimatedRoutingTileMb,
    required this.fitsBudget,
    required this.budgetMb,
  });

  final RegionalOfflinePack pack;
  final int vectorTileCount;
  final int routingTileCount;
  final int estimatedVectorTileMb;
  final int estimatedRoutingTileMb;
  final bool fitsBudget;
  final int budgetMb;

  int get estimatedTotalMb => estimatedVectorTileMb + estimatedRoutingTileMb;
}

/// Catalog and tile-budget planner for regional Pro packs.
abstract final class RegionalOfflinePackPlanner {
  static const minimumZoom = 0;
  static const maximumZoom = 14;
  static const bytesPerVectorTile = 18 * 1024;
  static const routingTileDegrees = 0.25;
  static const bytesPerRoutingTile = 900 * 1024;

  static const packs = <RegionalOfflinePack>[
    RegionalOfflinePack(
      id: 'uk-ireland',
      name: 'UK & Ireland',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 49.8, longitude: -10.7),
        northEast: GeoPoint(latitude: 60.9, longitude: 1.8),
      ),
      countryCodes: ['GB', 'IE', 'IM', 'JE', 'GG'],
      estimatedVectorTileMb: 420,
      estimatedRoutingTileMb: 280,
    ),
    RegionalOfflinePack(
      id: 'scottish-highlands-nc500',
      name: 'Scottish Highlands & NC500',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 56.7, longitude: -7.7),
        northEast: GeoPoint(latitude: 58.7, longitude: -3.0),
      ),
      countryCodes: ['GB'],
      estimatedVectorTileMb: 95,
      estimatedRoutingTileMb: 70,
    ),
    RegionalOfflinePack(
      id: 'alps',
      name: 'Alps (FR/CH/IT/AT)',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 43.7, longitude: 5.0),
        northEast: GeoPoint(latitude: 48.3, longitude: 16.0),
      ),
      countryCodes: ['FR', 'CH', 'IT', 'AT', 'LI', 'MC'],
      estimatedVectorTileMb: 510,
      estimatedRoutingTileMb: 340,
    ),
    RegionalOfflinePack(
      id: 'pyrenees-picos',
      name: 'Pyrenees & Picos (ES/FR/AD)',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 42.0, longitude: -6.5),
        northEast: GeoPoint(latitude: 43.8, longitude: 3.3),
      ),
      countryCodes: ['ES', 'FR', 'AD'],
      estimatedVectorTileMb: 180,
      estimatedRoutingTileMb: 120,
    ),
    RegionalOfflinePack(
      id: 'black-forest-dolomites',
      name: 'Black Forest & Dolomites',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 46.0, longitude: 7.5),
        northEast: GeoPoint(latitude: 48.8, longitude: 12.5),
      ),
      countryCodes: ['DE', 'AT', 'IT', 'CH'],
      estimatedVectorTileMb: 210,
      estimatedRoutingTileMb: 145,
    ),
    RegionalOfflinePack(
      id: 'colorado-rockies',
      name: 'Colorado Rockies',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 37.0, longitude: -109.1),
        northEast: GeoPoint(latitude: 41.0, longitude: -104.9),
      ),
      countryCodes: ['US'],
      estimatedVectorTileMb: 160,
      estimatedRoutingTileMb: 110,
    ),
    RegionalOfflinePack(
      id: 'pacific-coast-sierra',
      name: 'Pacific Coast & Sierra',
      bounds: GeoBounds(
        southWest: GeoPoint(latitude: 35.0, longitude: -124.5),
        northEast: GeoPoint(latitude: 42.0, longitude: -118.0),
      ),
      countryCodes: ['US'],
      estimatedVectorTileMb: 240,
      estimatedRoutingTileMb: 165,
    ),
  ];

  static RegionalOfflinePack? lookup(String id) {
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  /// Packs whose country list intersects [countryCodes].
  static List<RegionalOfflinePack> packsForCountries(
    Iterable<String> countryCodes,
  ) {
    final wanted = {for (final code in countryCodes) code.trim().toUpperCase()};
    return [
      for (final pack in packs)
        if (pack.countryCodes.any(wanted.contains)) pack,
    ];
  }

  /// Packs whose bounding box overlaps [bounds].
  static List<RegionalOfflinePack> packsIntersecting(GeoBounds bounds) => [
    for (final pack in packs)
      if (_overlaps(pack.bounds, bounds)) pack,
  ];

  /// Estimates vector-tile and Valhalla routing-tile cost for [pack].
  static RegionalOfflinePackEstimate estimate(
    RegionalOfflinePack pack, {
    int budgetMb = 1024,
  }) {
    if (budgetMb < 1) {
      throw ArgumentError.value(budgetMb, 'budgetMb', 'Must be positive.');
    }
    final vectorTiles = countVectorTiles(pack.bounds);
    final routingTiles = countRoutingTiles(pack.bounds);
    final vectorMb = math.max(
      pack.estimatedVectorTileMb,
      _bytesToMb(vectorTiles * bytesPerVectorTile),
    );
    final routingMb = math.max(
      pack.estimatedRoutingTileMb,
      _bytesToMb(routingTiles * bytesPerRoutingTile),
    );
    return RegionalOfflinePackEstimate(
      pack: pack,
      vectorTileCount: vectorTiles,
      routingTileCount: routingTiles,
      estimatedVectorTileMb: vectorMb,
      estimatedRoutingTileMb: routingMb,
      fitsBudget: vectorMb + routingMb <= budgetMb,
      budgetMb: budgetMb,
    );
  }

  static int countVectorTiles(
    GeoBounds bounds, {
    int minZoom = minimumZoom,
    int maxZoom = maximumZoom,
  }) {
    var count = 0;
    for (var zoom = minZoom; zoom <= maxZoom; zoom += 1) {
      final nw = _project(
        bounds.northEast.latitude,
        bounds.southWest.longitude,
        zoom,
      );
      final se = _project(
        bounds.southWest.latitude,
        bounds.northEast.longitude,
        zoom,
      );
      final width = (se.$1 - nw.$1).abs() + 1;
      final height = (se.$2 - nw.$2).abs() + 1;
      count += width * height;
    }
    return count;
  }

  static int countRoutingTiles(GeoBounds bounds) {
    final latSpan = (bounds.northEast.latitude - bounds.southWest.latitude)
        .abs();
    final lonSpan = (bounds.northEast.longitude - bounds.southWest.longitude)
        .abs();
    final rows = math.max(1, (latSpan / routingTileDegrees).ceil());
    final cols = math.max(1, (lonSpan / routingTileDegrees).ceil());
    return rows * cols;
  }

  static (int, int) _project(double latitude, double longitude, int zoom) {
    final count = 1 << zoom;
    final x = ((longitude + 180) / 360 * count).floor().clamp(0, count - 1);
    final clampedLat = latitude.clamp(-85.05112878, 85.05112878);
    final latitudeRadians = clampedLat * math.pi / 180;
    final y =
        ((1 -
                    math.log(
                          math.tan(latitudeRadians) +
                              (1 / math.cos(latitudeRadians)),
                        ) /
                        math.pi) /
                2 *
                count)
            .floor()
            .clamp(0, count - 1);
    return (x, y);
  }

  static int _bytesToMb(int bytes) =>
      math.max(1, (bytes / (1024 * 1024)).ceil());

  static bool _overlaps(GeoBounds a, GeoBounds b) {
    final latOverlap =
        a.southWest.latitude <= b.northEast.latitude &&
        a.northEast.latitude >= b.southWest.latitude;
    final lonOverlap =
        a.southWest.longitude <= b.northEast.longitude &&
        a.northEast.longitude >= b.southWest.longitude;
    return latOverlap && lonOverlap;
  }
}
