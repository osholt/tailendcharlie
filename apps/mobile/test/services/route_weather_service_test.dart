import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/route_weather_service.dart';

void main() {
  final departure = DateTime.utc(2026, 6, 21, 10);
  const start = GeoPoint(latitude: 0, longitude: 0);
  const end = GeoPoint(latitude: 0, longitude: 4);

  test('latest radar frame is cached for exactly ten minutes', () async {
    var now = departure;
    var calls = 0;
    final service = RainRadarLayerService(
      now: () => now,
      client: MockClient((request) async {
        calls++;
        expect(
          request.url.toString(),
          'https://api.rainviewer.com/public/weather-maps.json',
        );
        return http.Response(
          jsonEncode({
            'radar': {
              'past': [
                {'time': 200, 'path': '/v2/radar/200'},
                {'time': 100, 'path': '/v2/radar/100'},
              ],
              if (calls > 1)
                'nowcast': [
                  {'time': 300, 'path': '/v2/radar/forecast'},
                ],
            },
          }),
          200,
        );
      }),
    );
    final config = await service.fetchLatest();
    expect(
      config!.urlTemplate,
      'https://tilecache.rainviewer.com/v2/radar/200/256/{z}/{x}/{y}/2/1_1.png',
    );
    expect(config.frameTimeUtc.millisecondsSinceEpoch, 200000);
    expect(config.isNowcast, isFalse);
    now = departure.add(const Duration(minutes: 9));
    expect(await service.fetchLatest(), same(config));
    now = departure.add(const Duration(minutes: 10));
    expect((await service.fetchLatest())!.isNowcast, isTrue);
    expect(calls, 2);
  });

  Map<String, Object> forecast({bool dry = false}) => {
    'hourly': {
      'time': [for (var i = 10; i <= 14; i++) '2026-06-21T$i:00'],
      'temperature_2m': [14, 15, dry ? 16 : 5, 17, 18],
      'precipitation_probability': [0, 0, 0, dry ? 0 : 70, 0],
      'precipitation': [0, 0, 0, dry ? 0 : 1.2, 0],
      'wind_speed_10m': [5, 6, 7, 8, 9],
      'wind_gusts_10m': [10, 20, 30, 20, dry ? 40 : 50],
      'weather_code': [0, 0, 0, dry ? 0 : 61, 0],
    },
  };

  test(
    'batch uses distance quartiles and ETA hours, including warning thresholds',
    () async {
      final service = RouteWeatherService(
        client: MockClient((request) async {
          expect(request.url.path, '/v1/forecast');
          expect(
            request.url.queryParameters['longitude']!
                .split(',')
                .map(double.parse),
            [0, 1, 2, 3, 4],
          );
          return http.Response(jsonEncode(List.filled(5, forecast())), 200);
        }),
      );
      final summary = await service.fetchForRoute(
        [start, start, const GeoPoint(latitude: 0, longitude: .1), end],
        departureUtc: departure,
        totalDuration: const Duration(hours: 4),
      );
      expect(summary!.samples.map((s) => s.etaUtc.hour), [10, 11, 12, 13, 14]);
      expect(summary.samples[3].summaryLabel, 'Rain');
      expect(summary.samples[3].precipMm, 1.2);
      expect(summary.minTempC, 5);
      expect(summary.hasColdAltitudeWarning, isTrue);
      expect(summary.hasHighWindWarning, isTrue);
      expect(summary.headline, 'Rain likely (70%) · 5–18°C · Gusts 50 km/h');
    },
  );

  test('dry summary and no substitution outside forecast coverage', () async {
    final service = RouteWeatherService(
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode(List.filled(5, forecast(dry: true))), 200),
      ),
    );
    Future<RouteWeatherSummary?> fetch(DateTime date) => service.fetchForRoute(
      [start, end],
      departureUtc: date,
      totalDuration: const Duration(hours: 4),
    );
    expect((await fetch(departure))!.headline, 'Dry · 14–18°C');
    expect(await fetch(departure.add(const Duration(days: 1))), isNull);
  });

  test(
    'offline, invalid and incomplete responses do not invent conditions',
    () async {
      for (final client in [
        MockClient((_) async => throw http.ClientException('offline')),
        MockClient((_) async => http.Response('unavailable', 503)),
        MockClient((_) async => http.Response('{}', 200)),
      ]) {
        expect(
          await RainRadarLayerService(client: client).fetchLatest(),
          isNull,
        );
        expect(
          await RouteWeatherService(client: client).fetchForRoute(
            [start],
            departureUtc: departure,
            totalDuration: Duration.zero,
          ),
          isNull,
        );
      }
    },
  );
}
