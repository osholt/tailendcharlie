import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/imported_route.dart';

/// A rider-friendly stop published by the same curated catalogue as the web
/// route planner.
class BikerPlace {
  const BikerPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.point,
    required this.source,
    this.sourceUrl,
    this.archived = false,
    this.category = 'cafe',
    this.aliases = const [],
  });

  final String id;
  final String name;
  final String address;
  final GeoPoint point;
  final String source;
  final String? sourceUrl;
  final String category;
  final List<String> aliases;

  double distanceFrom(GeoPoint origin) => _distanceMeters(origin, point);

  final bool archived;

  bool get isCafe => category == 'cafe';

  factory BikerPlace.fromJson(Map<String, Object?> json) {
    final sourceId = json['sourceId'];
    final latitude = (json['latitude'] as num?)?.toDouble();
    final longitude = (json['longitude'] as num?)?.toDouble();
    final name = _requiredString(json, 'name');
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw FormatException('$name has an invalid map position.');
    }
    return BikerPlace(
      id: sourceId == null
          ? '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}'
          : sourceId.toString(),
      name: name,
      address: _optionalString(json['address']) ?? '',
      point: GeoPoint(latitude: latitude, longitude: longitude),
      source: _optionalString(json['source']) ?? 'Biker place catalogue',
      sourceUrl: _optionalString(json['sourceUrl']),
      category: _optionalString(json['category']) ?? 'cafe',
      archived:
          json['archived'] == true ||
          json['source'] == 'Bike + Brew Passport 2026',
      aliases:
          (json['aliases'] as List?)
              ?.map(_optionalString)
              .whereType<String>()
              .toList(growable: false) ??
          const [],
    );
  }
}

class BikerPlaceCatalogue {
  const BikerPlaceCatalogue({
    required this.places,
    this.checkedAt,
    this.sourceUrl,
  });

  static const empty = BikerPlaceCatalogue(places: []);

  final List<BikerPlace> places;
  final String? checkedAt;
  final String? sourceUrl;

  static BikerPlaceCatalogue? _shared;
  static Future<BikerPlaceCatalogue>? _loading;

  /// The already-loaded catalogue, or null before [shared] has resolved.
  static BikerPlaceCatalogue? get cached => _shared;

  /// The bundled catalogue, read once and shared across search surfaces.
  static Future<BikerPlaceCatalogue> shared({AssetBundle? bundle}) async {
    if (_shared case final catalogue?) return catalogue;
    try {
      return _shared = await (_loading ??= loadAsset(bundle: bundle));
    } finally {
      _loading = null;
    }
  }

  @visibleForTesting
  static void debugSetShared(BikerPlaceCatalogue? catalogue) {
    _shared = catalogue;
    _loading = null;
  }

  static Future<BikerPlaceCatalogue> loadAsset({AssetBundle? bundle}) async =>
      BikerPlaceCatalogue.fromJson(
        await (bundle ?? rootBundle).loadString('assets/biker_places.json'),
      );

  // Deliberately outside shared(), search, circular rides and route review.
  static Future<BikerPlaceCatalogue> loadArchive({AssetBundle? bundle}) async =>
      BikerPlaceCatalogue.fromJson(
        await (bundle ?? rootBundle).loadString(
          'assets/bike_and_brew_2026.json',
        ),
      );

  factory BikerPlaceCatalogue.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Biker place catalogue must be an object.');
    }
    final values = decoded['places'];
    if (values is! List || values.length > 10_000) {
      throw const FormatException('Biker place catalogue list is invalid.');
    }
    final ids = <String>{};
    final places = values
        .map((raw) {
          if (raw is! Map) {
            throw const FormatException('Biker place entry must be an object.');
          }
          final place = BikerPlace.fromJson(Map<String, Object?>.from(raw));
          if (!ids.add(place.id)) {
            throw FormatException('Biker place ${place.id} is duplicated.');
          }
          return place;
        })
        .toList(growable: false);
    return BikerPlaceCatalogue(
      places: List.unmodifiable(places),
      checkedAt: _optionalString(decoded['checkedAt']),
      sourceUrl: _optionalString(decoded['sourceUrl']),
    );
  }

  /// Places in and around the current route viewport.
  ///
  /// The web planner clusters the full catalogue. The embedded mobile preview
  /// deliberately keeps a smaller nearby set so dragging a route never has to
  /// resend hundreds of off-screen pins to the native map view.
  List<BikerPlace> nearRoute(
    Iterable<GeoPoint> routePoints, {
    double paddingDegrees = 0.6,
  }) {
    final iterator = routePoints.iterator;
    if (!iterator.moveNext()) return const [];
    var south = iterator.current.latitude;
    var north = south;
    var west = iterator.current.longitude;
    var east = west;
    while (iterator.moveNext()) {
      final point = iterator.current;
      if (point.latitude < south) south = point.latitude;
      if (point.latitude > north) north = point.latitude;
      if (point.longitude < west) west = point.longitude;
      if (point.longitude > east) east = point.longitude;
    }
    return places
        .where(
          (place) =>
              place.point.latitude >= south - paddingDegrees &&
              place.point.latitude <= north + paddingDegrees &&
              place.point.longitude >= west - paddingDegrees &&
              place.point.longitude <= east + paddingDegrees,
        )
        .toList(growable: false);
  }

  /// Instant local matching over bundled biker cafés and meeting spots.
  ///
  /// Matches against name, aliases and address with zero network traffic,
  /// ranking name/alias prefix and substring matches ahead of address matches
  /// and breaking ties by proximity to [near] when known.
  List<BikerPlace> search(String query, {int limit = 5, GeoPoint? near}) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty || limit <= 0 || places.isEmpty) return const [];
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return const [];

    final scored = <({BikerPlace place, int tier, double distance})>[];
    for (final place in places) {
      final nameLower = place.name.toLowerCase();
      final aliasesLower = place.aliases
          .map((alias) => alias.toLowerCase())
          .toList(growable: false);
      final addressLower = place.address.toLowerCase();
      final haystack = '$nameLower ${aliasesLower.join(' ')} $addressLower';
      if (!tokens.every(haystack.contains)) continue;

      final int tier;
      if (nameLower.startsWith(normalized) ||
          aliasesLower.any((alias) => alias.startsWith(normalized))) {
        tier = 0;
      } else if (nameLower.contains(normalized) ||
          aliasesLower.any((alias) => alias.contains(normalized))) {
        tier = 1;
      } else if (tokens.every(
        (token) =>
            nameLower.contains(token) ||
            aliasesLower.any((alias) => alias.contains(token)),
      )) {
        tier = 2;
      } else {
        tier = 3;
      }
      final distance = near == null ? 0.0 : _distanceMeters(near, place.point);
      scored.add((place: place, tier: tier, distance: distance));
    }

    scored.sort((first, second) {
      final byTier = first.tier.compareTo(second.tier);
      if (byTier != 0) return byTier;
      if (near != null) {
        final byDistance = first.distance.compareTo(second.distance);
        if (byDistance != 0) return byDistance;
      }
      return first.place.name.toLowerCase().compareTo(
        second.place.name.toLowerCase(),
      );
    });
    return scored
        .take(limit)
        .map((entry) => entry.place)
        .toList(growable: false);
  }
}

double _distanceMeters(GeoPoint first, GeoPoint second) {
  const earthRadius = 6371000.0;
  final lat1 = first.latitude * math.pi / 180;
  final lat2 = second.latitude * math.pi / 180;
  final dLat = lat2 - lat1;
  final dLon = (second.longitude - first.longitude) * math.pi / 180;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * earthRadius * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = _optionalString(json[key]);
  if (value == null) throw FormatException('Biker place $key is missing.');
  return value;
}

String? _optionalString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
