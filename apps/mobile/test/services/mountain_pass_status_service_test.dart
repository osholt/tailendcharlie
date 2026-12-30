import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/mountain_pass_status_service.dart';

void main() {
  const galibier = GeoPoint(latitude: 45.0641, longitude: 6.4078);
  const iseran = GeoPoint(latitude: 45.4173, longitude: 7.0308);
  final winter = DateTime.utc(2026, 12, 1);
  final summer = DateTime.utc(2027, 7, 1);
  final relay = Uri.parse('https://relay.example');

  test('offline registry, direction and summer uncertainty', () async {
    final service = MountainPassStatusService(
      baseUri: relay,
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final passes = await service.fetchStatuses();
    expect(passes.length, 38);
    expect(passes.map((p) => p.id).toSet().length, passes.length);
    final hits = service.inspectRoutePasses([
      iseran,
      galibier,
    ], rideDateUtc: winter);
    expect(hits.first.pass.id, 'iseran');
    expect(hits.last.pass.id, 'galibier');
    expect(hits.last.isWarning, isTrue);
    expect(
      hits.last.message,
      'Col du Galibier (2,642 m): Likely seasonal closure',
    );
    expect(hits.last.distanceAlongRouteMeters, greaterThan(50000));
    expect(
      service
          .inspectRoutePasses([galibier], rideDateUtc: summer)
          .single
          .pass
          .status,
      'unknown',
    );
    expect(service.inspectRoutePasses([]), isEmpty);
  });

  test('corridor measures the whole segment, including sparse GPX tracks', () {
    final service = MountainPassStatusService();
    const points = [
      GeoPoint(latitude: 45.07, longitude: 6.36),
      GeoPoint(latitude: 45.07, longitude: 6.46),
    ];
    expect(service.inspectRoutePasses(points).single.pass.id, 'galibier');
    expect(service.inspectRoutePasses(points, corridorMeters: 100), isEmpty);
  });

  test('feed report only applies to current ride date and expires', () async {
    var now = winter;
    final service = MountainPassStatusService(
      baseUri: relay,
      now: () => now,
      client: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://relay.example/api/v1/passes/status',
        );
        return http.Response(
          jsonEncode({
            'passes': [
              {
                'id': 'galibier',
                'name': 'Col du Galibier',
                'country_code': 'FR',
                'latitude': galibier.latitude,
                'longitude': galibier.longitude,
                'elevation_m': 2642,
                'typical_open_month': 6,
                'typical_close_month': 10,
                'status': 'closed',
                'reason': 'Snow',
                'source': 'Road operator',
                'updated_at': winter.toIso8601String(),
              },
            ],
          }),
          200,
        );
      }),
    );
    await service.fetchStatuses();
    final hit = service.inspectRoutePasses([galibier]).single;
    expect(hit.pass.status, 'closed');
    expect(hit.message, contains('Closed — Snow'));
    expect(
      service
          .inspectRoutePasses([galibier], rideDateUtc: summer)
          .single
          .pass
          .status,
      'unknown',
    );
    now = winter.add(const Duration(days: 1));
    expect(
      service.inspectRoutePasses([galibier]).single.pass.status,
      'seasonal_likely_closed',
    );
  });
}
