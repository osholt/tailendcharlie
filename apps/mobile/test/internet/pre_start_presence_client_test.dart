import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/domain/ride_role.dart';
import 'package:ride_relay/domain/ride_session.dart';
import 'package:ride_relay/domain/rider_location.dart';
import 'package:ride_relay/internet/internet_relay_client.dart';

void main() {
  test(
    'publishes a latest snapshot through the non-event presence endpoint',
    () async {
      final requests = <http.Request>[];
      final now = DateTime.utc(2026, 7, 23, 10);
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/v1/compatibility')) {
          return http.Response(
            jsonEncode({
              'serverProtocol': 1,
              'minimumClientProtocol': 1,
              'maximumClientProtocol': 1,
              'capabilities': RelayProtocolCapabilities.current.toList(),
              'requiredCapabilities': <String>[],
              'cacheSeconds': 300,
              'updateUrls': {'default': 'https://tailendcharlie.app'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'protocolVersion': 1,
            'ttlSeconds': 45,
            'positions': [
              {
                'riderId': 'local',
                'displayName': 'Oliver',
                'role': 'lead',
                'motorcycleStyle': 'adventure',
                'riderColor': 'blue',
                'sample': {
                  'position': {'latitude': 51.2, 'longitude': -2.4},
                  'recordedAt': now.toIso8601String(),
                  'accuracyMeters': 4,
                  'speedMetersPerSecond': null,
                  'headingDegrees': null,
                },
                'receivedAt': now.toIso8601String(),
                'expiresAt': now
                    .add(const Duration(seconds: 45))
                    .toIso8601String(),
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = HttpPreStartPresenceClient(
        configuration: InternetRelayConfiguration(
          baseUri: Uri.parse('https://relay.example/api'),
        ),
        client: client,
        clock: () => now,
      );
      addTearDown(api.close);
      final session = RideSession(
        rideId: 'ride',
        rideCode: '123456',
        inviteSecret: '0123456789abcdef0123456789abcdef',
        joinToken: 'test-join-token-0123456789',
        localRiderId: 'local',
        displayName: 'Oliver',
        role: RideRole.lead,
        joinedAt: now,
      );
      final position = RiderLocation(
        riderId: 'local',
        displayName: 'Oliver',
        role: RideRole.lead,
        sample: LocationSample(
          position: const GeoPoint(latitude: 51.2, longitude: -2.4),
          recordedAt: now,
          accuracyMeters: 4,
        ),
        receivedAt: now,
      );

      final result = await api.synchronizePreStartPresence(
        session: session,
        position: position,
        clear: false,
      );

      final presenceRequest = requests.last;
      final body = jsonDecode(presenceRequest.body) as Map<String, Object?>;
      expect(presenceRequest.url.path, '/api/v1/rides/ride/presence:sync');
      expect(body, isNot(contains('events')));
      expect(body['position'], isA<Map>());
      expect(result.locations.single.riderId, 'local');
      expect(result.ttl, const Duration(seconds: 45));
    },
  );

  test(
    'does not call an older relay without the presence capability',
    () async {
      var presenceCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/v1/compatibility')) {
          return http.Response(
            jsonEncode({
              'serverProtocol': 1,
              'minimumClientProtocol': 1,
              'maximumClientProtocol': 1,
              'capabilities': ['ride-start-v1'],
              'requiredCapabilities': <String>[],
              'cacheSeconds': 300,
              'updateUrls': {'default': 'https://tailendcharlie.app'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        presenceCalls += 1;
        return http.Response('{}', 200);
      });
      final api = HttpPreStartPresenceClient(
        configuration: InternetRelayConfiguration(
          baseUri: Uri.parse('https://relay.example/api'),
        ),
        client: client,
      );
      addTearDown(api.close);
      final session = RideSession(
        rideId: 'ride',
        rideCode: '123456',
        inviteSecret: '0123456789abcdef0123456789abcdef',
        joinToken: 'test-join-token-0123456789',
        localRiderId: 'local',
        displayName: 'Oliver',
        role: RideRole.lead,
        joinedAt: DateTime.utc(2026, 7, 23),
      );

      await expectLater(
        api.synchronizePreStartPresence(
          session: session,
          position: null,
          clear: false,
        ),
        throwsA(
          isA<InternetRelayException>().having(
            (error) => error.code,
            'code',
            'feature_unsupported',
          ),
        ),
      );
      expect(presenceCalls, 0);
    },
  );

  test(
    'encodes fuelRangeKm and readyToRoll only when non-null and parses peer telemetry',
    () async {
      final postedPositions = <Map<String, Object?>>[];
      final now = DateTime.utc(2026, 7, 23, 10);
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/v1/compatibility')) {
          return http.Response(
            jsonEncode({
              'serverProtocol': 1,
              'minimumClientProtocol': 1,
              'maximumClientProtocol': 1,
              'capabilities': RelayProtocolCapabilities.current.toList(),
              'requiredCapabilities': <String>[],
              'cacheSeconds': 300,
              'updateUrls': {'default': 'https://tailendcharlie.app'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        final decoded = jsonDecode(request.body) as Map<String, Object?>;
        postedPositions.add(
          Map<String, Object?>.from(decoded['position']! as Map),
        );
        return http.Response(
          jsonEncode({
            'protocolVersion': 1,
            'ttlSeconds': 45,
            'positions': [
              {
                'riderId': 'alex',
                'displayName': 'Alex',
                'role': 'rider',
                'motorcycleStyle': 'sport',
                'riderColor': 'red',
                'fuelRangeKm': 177.0,
                'readyToRoll': true,
                'sample': {
                  'position': {'latitude': 51.2, 'longitude': -2.4},
                  'recordedAt': now.toIso8601String(),
                  'accuracyMeters': 4,
                  'speedMetersPerSecond': 0,
                  'headingDegrees': null,
                },
                'receivedAt': now.toIso8601String(),
                'expiresAt': now
                    .add(const Duration(seconds: 45))
                    .toIso8601String(),
              },
              {
                'riderId': 'legacy',
                'displayName': 'Legacy',
                'role': 'rider',
                'motorcycleStyle': 'adventure',
                'riderColor': 'blue',
                'sample': {
                  'position': {'latitude': 51.21, 'longitude': -2.41},
                  'recordedAt': now.toIso8601String(),
                  'accuracyMeters': 5,
                  'speedMetersPerSecond': 0,
                  'headingDegrees': null,
                },
                'receivedAt': now.toIso8601String(),
                'expiresAt': now
                    .add(const Duration(seconds: 45))
                    .toIso8601String(),
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = HttpPreStartPresenceClient(
        configuration: InternetRelayConfiguration(
          baseUri: Uri.parse('https://relay.example/api'),
        ),
        client: client,
        clock: () => now,
      );
      addTearDown(api.close);
      final session = RideSession(
        rideId: 'ride',
        rideCode: '123456',
        inviteSecret: '0123456789abcdef0123456789abcdef',
        joinToken: 'test-join-token-0123456789',
        localRiderId: 'local',
        displayName: 'Oliver',
        role: RideRole.lead,
        joinedAt: now,
      );
      final position = RiderLocation(
        riderId: 'local',
        displayName: 'Oliver',
        role: RideRole.lead,
        sample: LocationSample(
          position: const GeoPoint(latitude: 51.2, longitude: -2.4),
          recordedAt: now,
          accuracyMeters: 4,
        ),
        receivedAt: now,
      );

      // 1. Null fields are omitted from the wire payload.
      await api.synchronizePreStartPresence(
        session: session,
        position: position,
        clear: false,
      );
      expect(postedPositions.last.containsKey('fuelRangeKm'), isFalse);
      expect(postedPositions.last.containsKey('readyToRoll'), isFalse);

      // 2. Non-null fields are encoded and peer telemetry is decoded.
      final result = await api.synchronizePreStartPresence(
        session: session,
        position: position,
        clear: false,
        fuelRangeKm: 280.0,
        readyToRoll: true,
      );
      expect(result.telemetryPublished, isTrue);
      expect(postedPositions.last['fuelRangeKm'], 280.0);
      expect(postedPositions.last['readyToRoll'], isTrue);

      final byId = {for (final p in result.positions) p.location.riderId: p};
      expect(byId['alex']?.fuelRangeKm, 177.0);
      expect(byId['alex']?.readyToRoll, isTrue);
      expect(byId['legacy']?.fuelRangeKm, isNull);
      expect(byId['legacy']?.readyToRoll, isNull);
    },
  );

  for (final rejectStatus in [422, 400]) {
    test(
      'falls back cleanly when an older relay rejects optional fields with HTTP $rejectStatus',
      () async {
        final postedPositions = <Map<String, Object?>>[];
        final now = DateTime.utc(2026, 7, 23, 10);
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/v1/compatibility')) {
            return http.Response(
              jsonEncode({
                'serverProtocol': 1,
                'minimumClientProtocol': 1,
                'maximumClientProtocol': 1,
                'capabilities': RelayProtocolCapabilities.current.toList(),
                'requiredCapabilities': <String>[],
                'cacheSeconds': 300,
                'updateUrls': {'default': 'https://tailendcharlie.app'},
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          final decoded = jsonDecode(request.body) as Map<String, Object?>;
          final pos = Map<String, Object?>.from(decoded['position']! as Map);
          postedPositions.add(pos);
          if (pos.containsKey('fuelRangeKm') ||
              pos.containsKey('readyToRoll')) {
            return http.Response(
              jsonEncode({'error': 'Malformed presence request'}),
              rejectStatus,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'protocolVersion': 1,
              'ttlSeconds': 45,
              'positions': [
                {
                  'riderId': 'local',
                  'displayName': 'Oliver',
                  'role': 'lead',
                  'motorcycleStyle': 'adventure',
                  'riderColor': 'blue',
                  'sample': {
                    'position': {'latitude': 51.2, 'longitude': -2.4},
                    'recordedAt': now.toIso8601String(),
                    'accuracyMeters': 4,
                    'speedMetersPerSecond': null,
                    'headingDegrees': null,
                  },
                  'receivedAt': now.toIso8601String(),
                  'expiresAt': now
                      .add(const Duration(seconds: 45))
                      .toIso8601String(),
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        final api = HttpPreStartPresenceClient(
          configuration: InternetRelayConfiguration(
            baseUri: Uri.parse('https://relay.example/api'),
          ),
          client: client,
          clock: () => now,
        );
        addTearDown(api.close);
        final session = RideSession(
          rideId: 'ride',
          rideCode: '123456',
          inviteSecret: '0123456789abcdef0123456789abcdef',
          joinToken: 'test-join-token-0123456789',
          localRiderId: 'local',
          displayName: 'Oliver',
          role: RideRole.lead,
          joinedAt: now,
        );
        final position = RiderLocation(
          riderId: 'local',
          displayName: 'Oliver',
          role: RideRole.lead,
          sample: LocationSample(
            position: const GeoPoint(latitude: 51.2, longitude: -2.4),
            recordedAt: now,
            accuracyMeters: 4,
          ),
          receivedAt: now,
        );

        final first = await api.synchronizePreStartPresence(
          session: session,
          position: position,
          clear: false,
          fuelRangeKm: 260,
          readyToRoll: true,
        );
        expect(first.telemetryPublished, isFalse);
        expect(first.locations, hasLength(1));
        expect(postedPositions, hasLength(2));
        expect(postedPositions[0].containsKey('fuelRangeKm'), isTrue);
        expect(postedPositions[1].containsKey('fuelRangeKm'), isFalse);
        expect(postedPositions[1].containsKey('readyToRoll'), isFalse);

        // Subsequent poll skips the rejected extensions immediately (1 request).
        await api.synchronizePreStartPresence(
          session: session,
          position: position,
          clear: false,
          fuelRangeKm: 260,
          readyToRoll: true,
        );
        expect(postedPositions, hasLength(3));
        expect(postedPositions[2].containsKey('fuelRangeKm'), isFalse);
        expect(postedPositions[2].containsKey('readyToRoll'), isFalse);
      },
    );
  }
}
