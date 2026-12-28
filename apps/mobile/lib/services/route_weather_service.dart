import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/geo_point.dart';
import 'geo_calculations.dart';

class RainRadarTileConfig {
  const RainRadarTileConfig({
    required this.urlTemplate,
    required this.frameTimeUtc,
    required this.isNowcast,
  });
  final String urlTemplate;
  final DateTime frameTimeUtc;
  final bool isNowcast;
}

class RainRadarLayerService {
  RainRadarLayerService({this._client, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final http.Client? _client;
  final DateTime Function() _now;
  RainRadarTileConfig? _cached;
  DateTime? _cachedAt;

  Future<RainRadarTileConfig?> fetchLatest() async {
    final fetched = _cachedAt;
    if (fetched != null) {
      final age = _now().difference(fetched);
      if (!age.isNegative && age < const Duration(minutes: 10)) return _cached;
    }
    try {
      final uri = Uri.https('api.rainviewer.com', '/public/weather-maps.json');
      final response = await (_client?.get(uri) ?? http.get(uri)).timeout(
        const Duration(seconds: 8),
      );
      if (response.statusCode != 200) return null;
      final radar = jsonDecode(response.body)['radar'] as Map;
      RainRadarTileConfig? latest;
      // Current public metadata generally contains past frames only.
      for (final kind in ['past', 'nowcast']) {
        final frames = radar[kind];
        if (frames is! List) continue;
        for (final frame in frames.whereType<Map>()) {
          final time = frame['time'];
          final path = frame['path'];
          if (time is! int ||
              time <= 0 ||
              path is! String ||
              !RegExp(r'^/v2/radar/[a-zA-Z0-9_/-]+$').hasMatch(path)) {
            continue;
          }
          final utc = DateTime.fromMillisecondsSinceEpoch(
            time * 1000,
            isUtc: true,
          );
          if (latest != null && !utc.isAfter(latest.frameTimeUtc)) continue;
          latest = RainRadarTileConfig(
            urlTemplate:
                'https://tilecache.rainviewer.com$path/256/{z}/{x}/{y}/2/1_1.png',
            frameTimeUtc: utc,
            isNowcast: kind == 'nowcast',
          );
        }
      }
      if (latest != null) {
        _cached = latest;
        _cachedAt = _now();
      }
      return latest;
    } catch (_) {
      return null;
    }
  }
}

class RouteWeatherSample {
  const RouteWeatherSample({
    required this.point,
    required this.etaUtc,
    required this.tempC,
    required this.precipProbabilityPct,
    required this.precipMm,
    required this.windKmh,
    required this.gustKmh,
    required this.weatherCode,
  });
  final GeoPoint point;
  final DateTime etaUtc;
  final double tempC;
  final int precipProbabilityPct;
  final double precipMm;
  final double windKmh;
  final double gustKmh;
  final int weatherCode;

  String get summaryLabel => switch (weatherCode) {
    0 => 'Clear',
    1 || 2 => 'Partly cloudy',
    3 => 'Overcast',
    45 || 48 => 'Fog',
    51 || 53 || 55 => 'Drizzle',
    56 || 57 || 66 || 67 => 'Freezing rain',
    61 || 63 || 65 || 80 || 81 || 82 => 'Rain',
    71 || 73 || 75 || 77 || 85 || 86 => 'Snow',
    95 || 96 || 99 => 'Thunderstorms',
    _ => 'Unknown',
  };
}

class RouteWeatherSummary {
  RouteWeatherSummary(List<RouteWeatherSample> samples)
    : samples = List.unmodifiable(samples),
      assert(samples.isNotEmpty);

  final List<RouteWeatherSample> samples;
  int get maxRainProbabilityPct =>
      samples.map((s) => s.precipProbabilityPct).reduce(math.max);
  double get minTempC => samples.map((s) => s.tempC).reduce(math.min);
  double get maxWindGustKmh => samples.map((s) => s.gustKmh).reduce(math.max);
  bool get hasHighWindWarning => maxWindGustKmh >= 50;
  bool get hasColdAltitudeWarning => minTempC <= 5;

  String get headline {
    final rain = maxRainProbabilityPct;
    final min = minTempC.round();
    final max = samples.map((s) => s.tempC).reduce(math.max).round();
    final temp = min == max ? '$min°C' : '$min–$max°C';
    final conditions = switch (samples) {
      _ when samples.any((s) => s.weatherCode >= 95) => 'Thunderstorms',
      _ when samples.any((s) => s.summaryLabel == 'Freezing rain') =>
        'Freezing rain',
      _ when samples.any((s) => s.summaryLabel == 'Snow') => 'Snow',
      _ when rain >= 60 => 'Rain likely ($rain%)',
      _
          when rain >= 20 ||
              samples.any((s) => s.precipMm > 0 || s.weatherCode >= 51) =>
        'Rain possible ($rain%)',
      _ when samples.any((s) => s.summaryLabel == 'Fog') => 'Fog',
      _ => 'Dry',
    };
    return [
      conditions,
      if (!hasHighWindWarning || hasColdAltitudeWarning) temp,
      if (hasHighWindWarning) 'Gusts ${maxWindGustKmh.round()} km/h',
    ].join(' · ');
  }
}

class RouteWeatherService {
  const RouteWeatherService({this._client});
  final http.Client? _client;

  /// One batched Open-Meteo request. Never extrapolate missing hours or
  /// report a dry ride if a sample is missing.
  Future<RouteWeatherSummary?> fetchForRoute(
    List<GeoPoint> points, {
    required DateTime departureUtc,
    required Duration totalDuration,
  }) async {
    if (points.isEmpty || totalDuration.isNegative) return null;
    final locations = _sample(points);
    final departure = departureUtc.toUtc();
    final arrival = departure.add(totalDuration);
    String date(DateTime time) => time.toIso8601String().split('T').first;
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': locations.map((p) => p.latitude.toStringAsFixed(5)).join(','),
      'longitude': locations
          .map((p) => p.longitude.toStringAsFixed(5))
          .join(','),
      'hourly':
          'temperature_2m,precipitation_probability,precipitation,wind_speed_10m,wind_gusts_10m,weather_code',
      'timezone': 'GMT',
      'start_date': date(departure),
      'end_date': date(arrival.add(const Duration(minutes: 30))),
    });
    try {
      final response = await (_client?.get(uri) ?? http.get(uri)).timeout(
        const Duration(seconds: 10),
      );
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body);
      final rows = data is List ? data : [data];
      if (rows.length != locations.length) return null;
      final samples = <RouteWeatherSample>[];
      for (var i = 0; i < rows.length; i++) {
        final eta = departure.add(
          totalDuration * (i / math.max(1, rows.length - 1)),
        );
        final hourly = rows[i]['hourly'] as Map;
        final times = hourly['time'] as List;
        var nearest = -1;
        var delta = const Duration(minutes: 30);
        for (var j = 0; j < times.length; j++) {
          final raw = times[j] as String;
          final hour = DateTime.parse(raw.endsWith('Z') ? raw : '${raw}Z');
          final difference = hour.difference(eta).abs();
          if (difference <= delta) {
            nearest = j;
            delta = difference;
          }
        }
        if (nearest < 0) return null;
        double value(String key) => (hourly[key][nearest] as num).toDouble();
        final probability = value('precipitation_probability');
        if (probability < 0 || probability > 100) return null;
        samples.add(
          RouteWeatherSample(
            point: locations[i],
            etaUtc: eta,
            tempC: value('temperature_2m'),
            precipProbabilityPct: probability.round(),
            precipMm: value('precipitation'),
            windKmh: value('wind_speed_10m'),
            gustKmh: value('wind_gusts_10m'),
            weatherCode: value('weather_code').toInt(),
          ),
        );
      }
      return RouteWeatherSummary(samples);
    } catch (_) {
      return null;
    }
  }

  // Equal distance, not equal vertex counts: routing engines put many more
  // vertices on bends than on straights.
  static List<GeoPoint> _sample(List<GeoPoint> points) {
    final distances = [0.0];
    for (var i = 1; i < points.length; i++) {
      distances.add(
        distances.last +
            GeoCalculations.distanceMeters(points[i - 1], points[i]),
      );
    }
    if (distances.last == 0) return [points.first];
    final result = [points.first];
    var index = 1;
    for (var i = 1; i < 4; i++) {
      final target = distances.last * i / 4;
      while (distances[index] < target) {
        index++;
      }
      final a = points[index - 1];
      final b = points[index];
      final fraction =
          (target - distances[index - 1]) /
          (distances[index] - distances[index - 1]);
      final delta = (b.longitude - a.longitude + 540) % 360 - 180;
      result.add(
        GeoPoint(
          latitude: a.latitude + fraction * (b.latitude - a.latitude),
          longitude: (a.longitude + fraction * delta + 540) % 360 - 180,
        ),
      );
    }
    return [...result, points.last];
  }
}
