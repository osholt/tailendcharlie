import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/geo_point.dart';
import 'geo_calculations.dart';

class MountainPassStatus {
  const MountainPassStatus({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.point,
    required this.elevationM,
    required this.typicalOpenMonth,
    required this.typicalCloseMonth,
    required this.status,
    required this.reason,
    required this.source,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String countryCode;
  final GeoPoint point;
  final int elevationM;
  final int typicalOpenMonth;
  final int typicalCloseMonth;
  final String status;
  final String reason;
  final String source;
  final DateTime updatedAt;

  factory MountainPassStatus.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as String;
    final open = json['typical_open_month'] as int;
    final close = json['typical_close_month'] as int;
    final updated = DateTime.parse(json['updated_at'] as String);
    final latitude = (json['latitude'] as num).toDouble();
    final longitude = (json['longitude'] as num).toDouble();
    if (!const {
          'open',
          'closed',
          'caution',
          'seasonal_likely_closed',
          'unknown',
        }.contains(status) ||
        open < 1 ||
        close > 12 ||
        close < open ||
        !updated.isUtc ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw const FormatException('Invalid pass status');
    }
    return MountainPassStatus(
      id: json['id'] as String,
      name: json['name'] as String,
      countryCode: json['country_code'] as String,
      point: GeoPoint(latitude: latitude, longitude: longitude),
      elevationM: json['elevation_m'] as int,
      typicalOpenMonth: open,
      typicalCloseMonth: close,
      status: status,
      reason: json['reason'] as String,
      source: json['source'] as String,
      updatedAt: updated,
    );
  }

  MountainPassStatus _forRide(DateTime ride, DateTime now) {
    final age = now.difference(updatedAt);
    if (source != 'seasonal' &&
        status != 'seasonal_likely_closed' &&
        ride.year == now.year &&
        ride.month == now.month &&
        ride.day == now.day &&
        !age.isNegative &&
        age < const Duration(hours: 24)) {
      return this;
    }
    final winter =
        ride.month < typicalOpenMonth || ride.month > typicalCloseMonth;
    return MountainPassStatus(
      id: id,
      name: name,
      countryCode: countryCode,
      point: point,
      elevationM: elevationM,
      typicalOpenMonth: typicalOpenMonth,
      typicalCloseMonth: typicalCloseMonth,
      status: winter ? 'seasonal_likely_closed' : 'unknown',
      reason: winter
          ? 'Likely seasonal closure. Check local road notices.'
          : 'No current report. Check local road notices.',
      source: 'seasonal',
      updatedAt: now,
    );
  }
}

class MountainPassAdvisory {
  const MountainPassAdvisory({
    required this.pass,
    required this.distanceAlongRouteMeters,
    required this.distanceFromRouteMeters,
  });
  final MountainPassStatus pass;
  final double distanceAlongRouteMeters;
  final double distanceFromRouteMeters;

  bool get isWarning => const {
    'closed',
    'caution',
    'seasonal_likely_closed',
  }.contains(pass.status);

  String get message {
    final label = switch (pass.status) {
      'closed' => 'Closed — ${pass.reason}',
      'caution' => 'Caution — ${pass.reason}',
      'seasonal_likely_closed' => 'Likely seasonal closure',
      'open' => 'Reported open',
      _ => 'Status unknown',
    };
    final height = pass.elevationM.toString().replaceFirstMapped(
      RegExp(r'^(\d+)(\d{3})$'),
      (m) => '${m[1]},${m[2]}',
    );
    return '${pass.name} ($height m): $label';
  }
}

class MountainPassStatusService {
  MountainPassStatusService({
    this.baseUri,
    this._client,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Uri? baseUri;
  final http.Client? _client;
  final DateTime Function() _now;
  List<MountainPassStatus> _registry = _offline;

  /// Fetch the small full registry, keeping route coordinates on the device.
  /// Call before [inspectRoutePasses] for reports. Inspection also works offline.
  Future<List<MountainPassStatus>> fetchStatuses() async {
    final uri = baseUri?.resolve('/api/v1/passes/status');
    if (uri != null) {
      try {
        final response = await (_client?.get(uri) ?? http.get(uri)).timeout(
          const Duration(seconds: 8),
        );
        if (response.statusCode == 200) {
          final rows =
              jsonDecode(utf8.decode(response.bodyBytes))['passes'] as List;
          final passes = {for (final p in _offline) p.id: p};
          for (final row in rows) {
            final pass = MountainPassStatus.fromJson(row);
            passes[pass.id] = pass;
          }
          _registry = passes.values.toList(growable: false);
        }
      } catch (_) {
        // Keep any still-fresh reports. Expiry is checked on every inspection.
      }
    }
    final now = _now().toUtc();
    return [for (final pass in _registry) pass._forRide(now, now)];
  }

  List<MountainPassAdvisory> inspectRoutePasses(
    List<GeoPoint> points, {
    DateTime? rideDateUtc,
    double corridorMeters = 1500,
  }) {
    if (points.isEmpty) return const [];
    final now = _now().toUtc();
    final ride = rideDateUtc?.toUtc() ?? now;
    final advisories = <MountainPassAdvisory>[];
    for (final pass in _registry) {
      final projection = GeoCalculations.projectOntoPolyline(
        pass.point,
        points,
      );
      if (projection.distanceFromRouteMeters > corridorMeters) continue;
      advisories.add(
        MountainPassAdvisory(
          pass: pass._forRide(ride, now),
          distanceAlongRouteMeters: projection.distanceAlongRouteMeters,
          distanceFromRouteMeters: projection.distanceFromRouteMeters,
        ),
      );
    }
    return advisories..sort(
      (a, b) =>
          a.distanceAlongRouteMeters.compareTo(b.distanceAlongRouteMeters),
    );
  }
}

// Mirrors apps/server/src/ride_relay_server/passes.py. Inclusive month range.
MountainPassStatus _pass(
  String id,
  String name,
  String country,
  double lat,
  double lon,
  int elevation,
  int open,
  int close,
) => MountainPassStatus(
  id: id,
  name: name,
  countryCode: country,
  point: GeoPoint(latitude: lat, longitude: lon),
  elevationM: elevation,
  typicalOpenMonth: open,
  typicalCloseMonth: close,
  status: 'unknown',
  reason: 'No current report.',
  source: 'seasonal',
  updatedAt: DateTime.utc(1970),
);

final _offline = [
  _pass("galibier", "Col du Galibier", "FR", 45.0641, 6.4078, 2642, 6, 10),
  _pass("iseran", "Col de l'Iseran", "FR", 45.4173, 7.0308, 2764, 6, 10),
  _pass("izoard", "Col d'Izoard", "FR", 44.8197, 6.7353, 2360, 5, 10),
  _pass("bonette", "Col de la Bonette", "FR", 44.3264, 6.8077, 2715, 6, 10),
  _pass("vars", "Col de Vars", "FR", 44.5386, 6.7028, 2108, 1, 12),
  _pass(
    "croix-de-fer",
    "Col de la Croix de Fer",
    "FR",
    45.2273,
    6.2037,
    2067,
    5,
    10,
  ),
  _pass("glandon", "Col du Glandon", "FR", 45.2395, 6.1754, 1924, 5, 10),
  _pass("allos", "Col d'Allos", "FR", 44.2974, 6.5942, 2247, 5, 10),
  _pass("cayolle", "Col de la Cayolle", "FR", 44.2591, 6.7444, 2326, 5, 10),
  _pass("madeleine", "Col de la Madeleine", "FR", 45.4356, 6.3751, 1993, 5, 10),
  _pass(
    "petit-saint-bernard",
    "Col du Petit-Saint-Bernard",
    "FR",
    45.6804,
    6.8835,
    2188,
    5,
    10,
  ),
  _pass("furka", "Furka Pass", "CH", 46.5725, 8.4151, 2429, 6, 10),
  _pass("grimsel", "Grimsel Pass", "CH", 46.5613, 8.3362, 2164, 5, 10),
  _pass("susten", "Susten Pass", "CH", 46.7295, 8.4497, 2224, 6, 10),
  _pass("nufenen", "Nufenen Pass", "CH", 46.4776, 8.3874, 2478, 6, 10),
  _pass("gotthard", "Gotthard Pass", "CH", 46.5589, 8.5611, 2106, 5, 11),
  _pass("klausen", "Klausen Pass", "CH", 46.8681, 8.8553, 1948, 5, 10),
  _pass(
    "great-st-bernard",
    "Great St Bernard Pass",
    "CH",
    45.8691,
    7.1709,
    2469,
    6,
    10,
  ),
  _pass("albula", "Albula Pass", "CH", 46.5824, 9.8379, 2312, 5, 11),
  _pass("stelvio", "Passo dello Stelvio", "IT", 46.5286, 10.4531, 2757, 5, 10),
  _pass("gavia", "Passo di Gavia", "IT", 46.3436, 10.4875, 2621, 6, 10),
  _pass(
    "rombo",
    "Passo del Rombo (Timmelsjoch)",
    "AT",
    46.9056,
    11.0974,
    2474,
    5,
    10,
  ),
  _pass("staller-sattel", "Staller Sattel", "AT", 46.8881, 12.2, 2052, 5, 10),
  _pass(
    "grossglockner",
    "Grossglockner (Hochtor)",
    "AT",
    47.0816,
    12.8425,
    2504,
    5,
    11,
  ),
  _pass(
    "silvretta",
    "Silvretta (Bielerhöhe)",
    "AT",
    46.9183,
    10.0953,
    2032,
    6,
    10,
  ),
  _pass("agnello", "Colle dell'Agnello", "IT", 44.6847, 6.9797, 2744, 6, 10),
  _pass("tourmalet", "Col du Tourmalet", "FR", 42.9089, 0.1453, 2115, 5, 11),
  _pass("aubisque", "Col d'Aubisque", "FR", 42.9764, -0.3396, 1709, 5, 11),
  _pass("bonaigua", "Port de la Bonaigua", "ES", 42.6639, 0.9819, 2072, 1, 12),
  _pass("envalira", "Port d'Envalira", "AD", 42.54, 1.721, 2408, 1, 12),
  _pass(
    "san-glorio",
    "Puerto de San Glorio",
    "ES",
    43.0669,
    -4.7659,
    1609,
    1,
    12,
  ),
  _pass("trollstigen", "Trollstigen", "NO", 62.4536, 7.6649, 858, 5, 11),
  _pass("sognefjellet", "Sognefjellet", "NO", 61.5646, 8.0168, 1434, 4, 11),
  _pass(
    "independence",
    "Independence Pass",
    "US",
    39.1083,
    -106.564,
    3687,
    5,
    10,
  ),
  _pass("beartooth", "Beartooth Pass", "US", 44.969, -109.4713, 3337, 5, 10),
  _pass(
    "trail-ridge",
    "Trail Ridge Road",
    "US",
    40.4284,
    -105.759,
    3713,
    5,
    10,
  ),
  _pass("tioga", "Tioga Pass", "US", 37.9108, -119.2578, 3031, 5, 11),
  _pass("bealach-na-ba", "Bealach na Bà", "GB", 57.4114, -5.7016, 626, 1, 12),
];
