import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/speed_limit.dart';

void main() {
  const endpoint = 'https://speed-limit.example/trace_attributes';
  final recordedAt = DateTime.utc(2026, 7, 26, 10);

  SpeedLimitLocation location(
    double latitude, {
    double longitude = -0.12,
    double? headingDegrees = 0,
    double? accuracyMeters = 5,
  }) => SpeedLimitLocation(
    point: GeoPoint(latitude: latitude, longitude: longitude),
    recordedAt: recordedAt,
    accuracyMeters: accuracyMeters,
    headingDegrees: headingDegrees,
  );

  /// A `trace_attributes` response in the shape the live FOSSGIS instance
  /// returns, including `speed_type: classified` alongside a real posted limit.
  String traceBody({
    Object? speedLimitKph = 48,
    String countryCode = 'GB',
    double matchDistanceMeters = 0,
    List<String> names = const [],
    num heading = 0,
    int shapePoints = 2,
    String? roadClass,
    String? use,
    int? density,
  }) => jsonEncode({
    'units': 'kilometers',
    'admins': [
      {'country_code': countryCode},
    ],
    'edges': [
      {
        if (names.isNotEmpty) 'names': names,
        // Absent, exactly as the live service omits it for an untagged road.
        'speed_limit': ?speedLimitKph,
        'speed_type': 'classified',
        'road_class': ?roadClass,
        'use': ?use,
        'density': ?density,
        'begin_heading': heading,
        'end_heading': heading,
        'end_node': {'admin_index': 0},
      },
    ],
    'matched_points': List.generate(
      shapePoints,
      (_) => {
        'type': 'matched',
        'edge_index': 0,
        'distance_from_trace_point': matchDistanceMeters,
      },
    ),
    'alternate_paths': const [],
  });

  /// One `locate` candidate edge, in the shape the live instance returns.
  Map<String, Object?> candidate({
    required double distanceMeters,
    required String roadClass,
    String use = 'road',
    Object? speedLimitKph = 0,
    List<String> names = const [],
    double correlatedLatitude = 51.5,
    double correlatedLongitude = -0.12,
  }) => {
    'correlated_lat': correlatedLatitude,
    'correlated_lon': correlatedLongitude,
    'distance': distanceMeters,
    'heading': 90.0,
    'percent_along': 0.5,
    'side_of_street': 'neither',
    'edge_info': {'way_id': 1, 'names': names, 'speed_limit': ?speedLimitKph},
    'edge': {
      'speeds': {'default': 30, 'type': 'classified'},
      'classification': {
        'classification': roadClass,
        'use': use,
        'surface': 'paved_smooth',
        'link': false,
        'internal': false,
      },
    },
  };

  String locateBody(List<Map<String, Object?>> edges) => jsonEncode([
    {'input_lat': 51.5, 'input_lon': -0.12, 'edges': edges, 'nodes': const []},
  ]);

  /// Builds a provider whose mock service answers each endpoint separately and
  /// records what was asked of it.
  ({
    ValhallaSpeedLimitProvider provider,
    List<Map<String, Object?>> traceRequests,
    List<Map<String, Object?>> locateRequests,
  })
  build({
    String? locate,
    String trace = '',
    int traceStatus = 200,
    Set<String>? supportedCountryCodes,
    bool allowStatutoryDefaults = false,
  }) {
    final traceRequests = <Map<String, Object?>>[];
    final locateRequests = <Map<String, Object?>>[];
    final provider = ValhallaSpeedLimitProvider(
      configuration: ValhallaSpeedLimitConfiguration(
        lookupUri: Uri.parse(endpoint),
      ),
      supportedCountryCodes: supportedCountryCodes,
      allowStatutoryDefaults: allowStatutoryDefaults,
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(request.headers['x-client-id'], 'tailendcharlie.app');
        if (request.url.path.endsWith('locate')) {
          locateRequests.add(body);
          return http.Response(locate ?? '[]', 200);
        }
        traceRequests.add(body);
        return http.Response(trace, traceStatus);
      }),
      clock: () => recordedAt,
    );
    return (
      provider: provider,
      traceRequests: traceRequests,
      locateRequests: locateRequests,
    );
  }

  group('stationary resolution', () {
    test('never asks the service to match a single-point shape', () async {
      // The live instance rejects a one-point shape with `error_code` 123,
      // "Insufficient shape provided", which is why every ride-start lookup
      // showed nothing (#145). Every trace the app sends now carries two points,
      // and for a stationary fix both are that fix.
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 0,
            roadClass: 'residential',
            speedLimitKph: 48,
            correlatedLatitude: 51.5,
            correlatedLongitude: -0.12,
          ),
        ]),
        trace: traceBody(),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(harness.traceRequests, hasLength(1));
      final shape = harness.traceRequests.single['shape'] as List;
      expect(shape, hasLength(2));
      expect(shape.first, shape.last);
    });

    test('shows a limit the service reports with a classified base speed', () async {
      // Valhalla documents `speed_limit` as the posted limit and `speed_type` as
      // the provenance of the *base routing speed*. The live instance reports
      // `classified` on roads that carry an explicit OpenStreetMap `maxspeed`, so
      // gating the display on `speed_type` withheld every genuine limit (#145).
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 0,
            roadClass: 'trunk',
            speedLimitKph: 80,
            names: const ['A4174'],
          ),
        ]),
        trace: traceBody(speedLimitKph: 80),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 50);
      expect(result.limit?.roadName, 'A4174');
    });

    test('keeps an unrestricted road distinct from an untagged road', () async {
      // Captured from the live FOSSGIS trace_attributes service on OSM way
      // 271008234 (A 555): maxspeed=none is the string "unlimited". At the
      // bundled demo start, untagged way 844320294 omits speed_limit entirely.
      final unlimited = build(
        locate: locateBody([
          candidate(
            distanceMeters: 0,
            roadClass: 'trunk',
            speedLimitKph: 'unlimited',
            names: const ['Unrestricted road'],
          ),
        ]),
        trace: traceBody(speedLimitKph: 'unlimited'),
      );

      final unlimitedResult = await unlimited.provider.lookup(
        current: location(51.5),
      );

      expect(unlimitedResult.outcome, SpeedLimitLookupOutcome.known);
      expect(unlimitedResult.limit?.unlimited, isTrue);
      expect(unlimitedResult.limit?.milesPerHour, isNull);

      final untagged = build(
        locate: locateBody([
          candidate(distanceMeters: 0, roadClass: 'trunk', speedLimitKph: null),
        ]),
        trace: traceBody(speedLimitKph: null),
      );

      final untaggedResult = await untagged.provider.lookup(
        current: location(51.5),
      );

      expect(untaggedResult.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
      expect(untaggedResult.limit, isNull);
    });

    test(
      'resolves the road under a bike standing on the carriageway',
      () async {
        final harness = build(
          locate: locateBody([
            candidate(
              distanceMeters: 0,
              roadClass: 'primary',
              speedLimitKph: 48,
              names: const ['London Road', 'A420'],
            ),
          ]),
          trace: traceBody(),
        );

        final result = await harness.provider.lookup(current: location(51.5));

        expect(result.outcome, SpeedLimitLookupOutcome.known);
        expect(result.limit?.milesPerHour, 30);
        expect(result.limit?.roadName, 'London Road');
        expect(result.limit?.matchDistanceMeters, 0);
      },
    );

    test('tolerates a fix 10 m off the carriageway', () async {
      final harness = build(
        locate: locateBody([
          candidate(distanceMeters: 9.9, roadClass: 'trunk', speedLimitKph: 80),
        ]),
        trace: traceBody(speedLimitKph: 80),
      );

      final result = await harness.provider.lookup(
        current: location(51.5, accuracyMeters: 12),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 50);
      expect(result.limit?.matchDistanceMeters, closeTo(9.9, 0.01));
    });

    test('tolerates a fix 25 m off the carriageway', () async {
      // The stated tolerance, and the reason for it: a phone at a standstill
      // beside buildings is routinely displaced this far, and the rider is
      // plainly on the road they are parked beside.
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 24.8,
            roadClass: 'trunk',
            speedLimitKph: 80,
          ),
        ]),
        trace: traceBody(speedLimitKph: 80),
      );

      final result = await harness.provider.lookup(
        current: location(51.5, accuracyMeters: 20),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 50);
    });

    test('will not name a road 26 m from a stationary fix', () async {
      final harness = build(
        locate: locateBody([
          candidate(distanceMeters: 26, roadClass: 'trunk', speedLimitKph: 80),
        ]),
        trace: traceBody(speedLimitKph: 80),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.poorMatch);
      expect(result.limit, isNull);
      // Nothing is being displayed, so no request was spent confirming a country.
      expect(harness.traceRequests, isEmpty);
    });
  });

  group('choosing between nearby roads', () {
    test(
      'prefers the road beside a car park over the aisle beneath the bike',
      () async {
        // Captured from the live instance at a Bristol car park aisle: the aisle is
        // under the wheels, Brendon Road is 13.6 m away and posts 20 mph.
        final harness = build(
          locate: locateBody([
            candidate(
              distanceMeters: 0,
              roadClass: 'service_other',
              use: 'parking_aisle',
            ),
            candidate(
              distanceMeters: 1.4,
              roadClass: 'service_other',
              use: 'parking_aisle',
            ),
            candidate(
              distanceMeters: 13.6,
              roadClass: 'residential',
              speedLimitKph: 32,
              names: const ['Brendon Road'],
            ),
            candidate(
              distanceMeters: 22.8,
              roadClass: 'service_other',
              use: 'service_road',
            ),
          ]),
          trace: traceBody(speedLimitKph: 32),
        );

        final result = await harness.provider.lookup(current: location(51.5));

        expect(result.outcome, SpeedLimitLookupOutcome.known);
        expect(result.limit?.milesPerHour, 20);
        expect(result.limit?.roadName, 'Brendon Road');
      },
    );

    test('reports an ambiguous junction rather than choosing a limit', () async {
      // Captured at the point on the A4174 where 30 becomes 50: two trunk edges
      // are both under the bike and post different limits. A wrong limit is worse
      // than an absent one, so this stays unconfirmed and resolves on movement.
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 0,
            roadClass: 'trunk',
            speedLimitKph: 80,
            names: const ['A4174'],
          ),
          candidate(
            distanceMeters: 0,
            roadClass: 'trunk',
            speedLimitKph: 48,
            names: const ['A4174'],
          ),
        ]),
        trace: traceBody(speedLimitKph: 80),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.poorMatch);
      expect(result.limit, isNull);
      expect(harness.traceRequests, isEmpty);
    });

    test(
      'accepts a junction whose candidates all post the same limit',
      () async {
        // Captured at Deanery Road Roundabout: five trunk edges and one primary
        // edge within 25 m, all posting 30.
        final harness = build(
          locate: locateBody([
            for (final distance in const [0.0, 12.8, 16.9, 20.6, 23.3])
              candidate(
                distanceMeters: distance,
                roadClass: 'trunk',
                speedLimitKph: 48,
                names: const ['A4174'],
              ),
            candidate(
              distanceMeters: 23.3,
              roadClass: 'primary',
              speedLimitKph: 48,
              names: const ['Deanery Road', 'A420'],
            ),
          ]),
          trace: traceBody(),
        );

        final result = await harness.provider.lookup(current: location(51.5));

        expect(result.outcome, SpeedLimitLookupOutcome.known);
        expect(result.limit?.milesPerHour, 30);
        expect(result.limit?.roadName, 'A4174');
      },
    );

    test('prefers the higher road class when carriageways disagree', () async {
      // Judgement, not a fact: a rider setting off is on the main road rather than
      // the side street touching it.
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 4,
            roadClass: 'residential',
            speedLimitKph: 32,
            names: const ['Side Street'],
          ),
          candidate(
            distanceMeters: 18,
            roadClass: 'primary',
            speedLimitKph: 48,
            names: const ['Main Road'],
          ),
        ]),
        trace: traceBody(),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 30);
      expect(result.limit?.roadName, 'Main Road');
    });

    test(
      'an untagged car-park access has no mapped limit within tolerance',
      () async {
        // Captured at the former UK demo route's King's Oak Academy car park.
        // The aisle underneath is untagged and the
        // nearest road, Brook Road, is 42.7 m away and untagged too, so no
        // tolerance can honestly produce a number here.
        final harness = build(
          locate: locateBody([
            candidate(
              distanceMeters: 0,
              roadClass: 'service_other',
              use: 'service_road',
            ),
            candidate(
              distanceMeters: 42.7,
              roadClass: 'unclassified',
              names: const ['Brook Road'],
            ),
          ]),
          trace: traceBody(speedLimitKph: null),
        );

        final result = await harness.provider.lookup(
          current: location(51.462671, longitude: -2.484517),
        );

        expect(result.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
        expect(result.limit, isNull);
        expect(harness.traceRequests, isEmpty);
      },
    );

    test(
      'falls back to the aisle limit when only service ways are near',
      () async {
        final harness = build(
          locate: locateBody([
            candidate(
              distanceMeters: 2,
              roadClass: 'service_other',
              use: 'parking_aisle',
              speedLimitKph: 32,
              names: const ['Estate Road'],
            ),
          ]),
          trace: traceBody(speedLimitKph: 32),
        );

        final result = await harness.provider.lookup(current: location(51.5));

        expect(result.outcome, SpeedLimitLookupOutcome.known);
        expect(result.limit?.milesPerHour, 20);
      },
    );
  });

  group('honesty rules', () {
    test('refuses a limit in a country it does not recognise', () async {
      // The chosen road's own snapped position is what gets confirmed. Without
      // a country there is no unit, so there is no number to show.
      final harness = build(
        locate: locateBody([
          candidate(distanceMeters: 3, roadClass: 'primary', speedLimitKph: 80),
        ]),
        trace: traceBody(speedLimitKph: 80, countryCode: 'XX'),
      );

      final result = await harness.provider.lookup(
        current: location(53.34, longitude: -6.27),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.unsupportedRegion);
      expect(result.limit, isNull);
    });

    test(
      'an Irish road beside the border is never given an mph sign',
      () async {
        final harness = build(
          locate: locateBody([
            candidate(
              distanceMeters: 3,
              roadClass: 'primary',
              speedLimitKph: 80,
            ),
          ]),
          trace: traceBody(speedLimitKph: 80, countryCode: 'IE'),
        );

        final result = await harness.provider.lookup(
          current: location(53.34, longitude: -6.27),
        );

        expect(result.limit?.kilometresPerHour, 80);
        expect(result.limit?.milesPerHour, isNull);
      },
    );

    test('does not display a value that is not a UK sign limit', () async {
      // 100 km/h is 62 mph, which no UK sign carries, so it is not a posted UK
      // limit however confidently it was matched.
      final harness = build(
        locate: locateBody([
          candidate(
            distanceMeters: 2,
            roadClass: 'primary',
            speedLimitKph: 100,
          ),
        ]),
        trace: traceBody(),
      );

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
      expect(result.limit, isNull);
    });

    test(
      'reports poor GPS and impossible positions before any request',
      () async {
        final harness = build(trace: traceBody());

        final poorAccuracy = await harness.provider.lookup(
          current: location(51.5, accuracyMeters: 45),
        );
        final movingPoorAccuracy = await harness.provider.lookup(
          previous: location(51.5000),
          current: location(51.5004, accuracyMeters: 70),
        );
        final notOnEarth = await harness.provider.lookup(
          current: location(double.nan, longitude: 13.405),
        );

        expect(poorAccuracy.outcome, SpeedLimitLookupOutcome.poorAccuracy);
        expect(
          movingPoorAccuracy.outcome,
          SpeedLimitLookupOutcome.poorAccuracy,
        );
        expect(notOnEarth.outcome, SpeedLimitLookupOutcome.unsupportedRegion);
        expect(harness.traceRequests, isEmpty);
        expect(harness.locateRequests, isEmpty);
      },
    );

    test('accepts the accuracy a phone reports at a standstill', () async {
      // 40 m is the ceiling: common between buildings, and the snap distance
      // rather than the accuracy reading is what decides whether to display.
      final harness = build(
        locate: locateBody([
          candidate(distanceMeters: 8, roadClass: 'primary', speedLimitKph: 48),
        ]),
        trace: traceBody(),
      );

      final result = await harness.provider.lookup(
        current: location(51.5, accuracyMeters: 38),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 30);
    });

    test('reports the service being unreachable as unavailable', () async {
      final harness = build(locate: 'not json', trace: traceBody());

      final result = await harness.provider.lookup(current: location(51.5));

      expect(result.outcome, SpeedLimitLookupOutcome.unavailable);
    });
  });

  group('once the bike is moving', () {
    test('sends the travelled pair and reports the matched limit', () async {
      final harness = build(
        trace: traceBody(names: const ['A Road'], matchDistanceMeters: 3),
      );

      final result = await harness.provider.lookup(
        previous: location(51.5000),
        current: location(51.5004),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.milesPerHour, 30);
      expect(result.limit?.roadName, 'A Road');
      expect(harness.locateRequests, isEmpty);
      final shape = harness.traceRequests.single['shape'] as List;
      expect(shape, hasLength(2));
      expect(shape.first, isNot(shape.last));
      expect(harness.traceRequests.single['costing'], 'motorcycle');
    });

    test('parses the live unlimited trace sentinel', () async {
      final harness = build(
        trace: traceBody(
          speedLimitKph: 'unlimited',
          countryCode: 'IM',
          names: const ['Unrestricted road'],
          heading: 150,
        ),
      );

      final result = await harness.provider.lookup(
        previous: location(
          54.1853058,
          longitude: -4.4982317,
          headingDegrees: 150,
        ),
        current: location(
          54.1845085,
          longitude: -4.4974432,
          headingDegrees: 150,
        ),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.unlimited, isTrue);
      expect(result.limit?.milesPerHour, isNull);
    });

    test(
      'rejects a road facing the opposite way to the travel heading',
      () async {
        final harness = build(trace: traceBody(heading: 180));

        final result = await harness.provider.lookup(
          previous: location(51.5000),
          current: location(51.5004),
        );

        expect(result.outcome, SpeedLimitLookupOutcome.poorMatch);
        expect(result.limit, isNull);
      },
    );

    test(
      'rejects a matched road whose Valhalla admin is not a supported country',
      () async {
        for (final (code, allowed) in const [
          ('XX', null),
          ('', null),
          ('IE', {'GB', 'FR'}),
        ]) {
          final harness = build(
            trace: traceBody(countryCode: code),
            supportedCountryCodes: allowed,
          );

          final result = await harness.provider.lookup(
            previous: location(53.34, longitude: -6.27),
            current: location(53.3404, longitude: -6.27),
          );

          expect(
            result.outcome,
            SpeedLimitLookupOutcome.unsupportedRegion,
            reason: '"$code" allowing $allowed',
          );
        }
      },
    );

    test('accepts a snap 25 m out once a heading corroborates it', () async {
      // A moving rider used to be held to a tighter bound than a stationary one,
      // which was the wrong way round.
      final harness = build(trace: traceBody(matchDistanceMeters: 24));

      final result = await harness.provider.lookup(
        previous: location(51.5000),
        current: location(51.5004, accuracyMeters: 5),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
    });

    test('treats a jittering pair as a standstill', () async {
      // Under 4 m apart the two fixes are noise, not travel, so this resolves
      // through the stationary path and never claims a heading.
      final harness = build(
        locate: locateBody([
          candidate(distanceMeters: 1, roadClass: 'primary', speedLimitKph: 48),
        ]),
        trace: traceBody(),
      );

      final result = await harness.provider.lookup(
        previous: location(51.50000),
        current: location(51.50001),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(harness.locateRequests, hasLength(1));
    });
  });

  test('keeps French posted limits in kilometres per hour', () async {
    for (final kilometresPerHour in const [20, 30, 50, 80, 110, 130]) {
      final harness = build(
        trace: traceBody(speedLimitKph: kilometresPerHour, countryCode: 'FR'),
      );

      final result = await harness.provider.lookup(
        previous: location(48.8560, longitude: 2.3522),
        current: location(48.8564, longitude: 2.3522),
      );

      expect(result.outcome, SpeedLimitLookupOutcome.known);
      expect(result.limit?.kilometresPerHour, kilometresPerHour);
      expect(result.limit?.milesPerHour, isNull);
      expect(result.limit?.countryCode, 'FR');
      expect(result.limit?.speedUnitLabel, 'km/h');
    }
  });

  group('limits around the world', () {
    Future<SpeedLimitLookupResult> travelling(
      String countryCode,
      Object? speedLimitKph,
    ) =>
        build(
          trace: traceBody(
            speedLimitKph: speedLimitKph,
            countryCode: countryCode,
          ),
        ).provider.lookup(
          previous: location(40.0000, longitude: -3.7),
          current: location(40.0004, longitude: -3.7),
        );

    test('Spain shows every limit its signs carry, and no other', () async {
      for (final kph in const [
        20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, //
      ]) {
        final limit = (await travelling('ES', kph)).limit;
        expect(limit?.kilometresPerHour, kph);
        expect(limit?.countryCode, 'ES');
        expect(limit?.speedUnitLabel, 'km/h');
        expect(limit?.signStyle, SpeedSignStyle.viennaCircle);
        expect(limit?.isStatutoryDefault, isFalse);
      }
      for (final value in const [48, 130, 'unlimited']) {
        expect(
          (await travelling('ES', value)).outcome,
          SpeedLimitLookupOutcome.noTaggedLimit,
          reason: '$value',
        );
      }
    });

    test('Ceuta, the Canaries and Madrid are all answered', () async {
      for (final (latitude, longitude) in const [
        (40.4168, -3.7038),
        (28.1235, -15.4363),
        (35.8894, -5.3213),
        (39.5696, 2.6502),
      ]) {
        final result =
            await build(
              trace: traceBody(speedLimitKph: 50, countryCode: 'ES'),
            ).provider.lookup(
              previous: location(latitude, longitude: longitude),
              current: location(latitude + 0.0004, longitude: longitude),
            );
        expect(result.limit?.kilometresPerHour, 50);
      }
    });

    test('the United States gets mph on a rectangular sign', () async {
      for (final (kph, mph) in const [
        (24, 15), (40, 25), (56, 35), (89, 55), (105, 65), (137, 85), //
      ]) {
        final limit = (await travelling('US', kph)).limit;
        expect(limit?.milesPerHour, mph);
        expect(limit?.kilometresPerHour, isNull);
        expect(limit?.speedUnitLabel, 'mph');
        expect(limit?.signStyle, SpeedSignStyle.mutcdRectangle);
      }
      expect((await travelling('US', 100)).limit, isNull);
    });

    test('Canada gets km/h on a rectangular sign', () async {
      final limit = (await travelling('CA', 80)).limit;
      expect(limit?.kilometresPerHour, 80);
      expect(limit?.signStyle, SpeedSignStyle.mutcdRectangle);
    });

    test('Jersey keeps the UK mph signs', () async {
      expect((await travelling('JE', 64)).limit?.milesPerHour, 40);
      expect((await travelling('GG', 56)).limit, isNull);
    });

    test('Japan gets km/h on a Japanese circular sign and US territories get '
        'MUTCD rectangular signs', () async {
      final jp = (await travelling('JP', 60)).limit;
      expect(jp?.kilometresPerHour, 60);
      expect(jp?.signStyle, SpeedSignStyle.japanCircle);

      for (final code in const ['US', 'CA', 'PR', 'VI', 'GU', 'AS', 'MP']) {
        final rule = SpeedLimitJurisdictionRule.forCountry(code);
        expect(rule?.signStyle, SpeedSignStyle.mutcdRectangle, reason: code);
      }

      for (final code in const [
        'BG',
        'TR',
        'PL',
        'BE',
        'NL',
        'NO',
        'DK',
        'NZ',
        'ZA',
        'MA',
      ]) {
        final limit = (await travelling(code, 80)).limit;
        expect(limit?.kilometresPerHour, 80, reason: code);
        expect(limit?.signStyle, SpeedSignStyle.viennaCircle, reason: code);
      }
    });

    test('any other recognised country is answered in km/h', () async {
      for (final code in const ['PT', 'AD', 'GI', 'JP', 'NZ', 'MA', 'ZA']) {
        expect(
          (await travelling(code, 60)).limit?.kilometresPerHour,
          60,
          reason: code,
        );
      }
      expect((await travelling('PT', 4)).limit, isNull);
      expect((await travelling('PT', 151)).limit, isNull);
    });

    test('only a country with derestricted roads shows one', () async {
      final autobahn = (await travelling('DE', 'unlimited')).limit;
      expect(autobahn?.unlimited, isTrue);
      expect(autobahn?.speedUnitLabel, 'km/h');
      expect((await travelling('IM', 'unlimited')).limit?.unlimited, isTrue);
      for (final code in const ['FR', 'IT', 'US']) {
        expect(
          (await travelling(code, 'unlimited')).outcome,
          SpeedLimitLookupOutcome.noTaggedLimit,
          reason: code,
        );
      }
    });

    test('an unlimited reading with no country keeps its old unit', () {
      final reading = PostedSpeedLimit.unlimited(
        source: 'Test',
        checkedAt: recordedAt,
        matchDistanceMeters: 0,
      );
      expect(reading.usesKilometresPerHour, isFalse);
      expect(isMphCountry('gb'), isTrue);
      expect(isMphCountry('ES'), isFalse);
      expect(isMphCountry(null), isFalse);
    });
  });

  group('statutory defaults', () {
    int? limit(String country, String roadClass, {bool urban = false}) =>
        statutoryMotorcycleSpeedLimit(
          countryCode: country,
          roadClass: roadClass,
          isUrban: urban,
        )?.kilometresPerHour;

    test('are what each country sets for a motorcycle', () {
      for (final (country, roadClass, urban, expected)
          in const <(String, String, bool, int?)>[
            ('ES', 'motorway', false, 120),
            ('ES', 'trunk', false, 90),
            ('ES', 'tertiary', false, 90),
            ('ES', 'residential', true, null),
            ('ES', 'primary', true, null),
            ('PT', 'motorway', false, 120),
            ('PT', 'trunk', false, 100),
            ('PT', 'secondary', false, 90),
            ('PT', 'primary', true, 50),
            ('AD', 'primary', false, 90),
            ('AD', 'primary', true, null),
            ('FR', 'motorway', false, null),
            ('FR', 'secondary', false, null),
            ('FR', 'residential', true, null),
            ('DE', 'primary', false, 100),
            ('DE', 'motorway', false, null),
            ('DE', 'trunk', false, null),
            ('IT', 'motorway', false, 130),
            ('IT', 'trunk', false, 110),
            ('IT', 'secondary', false, 90),
            ('IT', 'residential', true, 50),
            ('AT', 'motorway', false, 130),
            ('AT', 'primary', false, 100),
            ('AT', 'residential', true, 50),
            ('CH', 'motorway', false, 120),
            ('CH', 'trunk', false, 100),
            ('CH', 'primary', false, 80),
            ('CH', 'residential', true, 50),
            ('IE', 'motorway', false, 120),
            ('IE', 'primary', false, 100),
            ('IE', 'secondary', false, 80),
            ('IE', 'unclassified', false, null),
            ('GB', 'motorway', false, null),
            // Bulgaria raised A/A2 motorcycle motorway limits to 140 km/h
            // (DV 64/2025); Turkey L3 motorcycle motorway cap stays 100 km/h.
            ('BG', 'motorway', false, 140),
            ('BG', 'primary', false, 90),
            ('BG', 'residential', true, 50),
            ('TR', 'motorway', false, 100),
            ('TR', 'primary', false, null),
            ('TR', 'residential', true, 50),
            // Central & Eastern Europe
            ('PL', 'motorway', false, 140),
            ('PL', 'primary', false, 90),
            ('PL', 'residential', true, 50),
            ('CZ', 'motorway', false, 130),
            ('CZ', 'secondary', false, 90),
            ('CZ', 'residential', true, 50),
            ('SK', 'motorway', false, 130),
            ('SK', 'secondary', false, 90),
            ('SK', 'residential', true, 50),
            ('HU', 'motorway', false, 130),
            ('HU', 'secondary', false, 90),
            ('HU', 'residential', true, 50),
            ('SI', 'motorway', false, 130),
            ('SI', 'secondary', false, 90),
            ('SI', 'residential', true, 50),
            ('HR', 'motorway', false, 130),
            ('HR', 'secondary', false, 90),
            ('HR', 'residential', true, 50),
            // Benelux & Nordics (with deliberate regional/time-of-day gaps)
            ('BE', 'motorway', false, 120),
            ('BE', 'primary', false, null),
            ('BE', 'residential', true, 50),
            ('NL', 'motorway', false, null),
            ('NL', 'primary', false, 80),
            ('NL', 'residential', true, 50),
            ('NO', 'motorway', false, null),
            ('NO', 'primary', false, 80),
            ('NO', 'residential', true, 50),
            ('DK', 'motorway', false, 130),
            ('DK', 'primary', false, 80),
            ('DK', 'residential', true, 50),
            // Oceania, Asia, Africa & North America
            ('NZ', 'motorway', false, null),
            ('NZ', 'primary', false, 100),
            ('NZ', 'residential', true, 50),
            ('JP', 'motorway', false, 100),
            ('JP', 'primary', false, 60),
            ('JP', 'residential', true, null),
            ('ZA', 'motorway', false, 120),
            ('ZA', 'primary', false, 100),
            ('ZA', 'residential', true, 60),
            ('MA', 'motorway', false, 120),
            ('MA', 'primary', false, 100),
            ('MA', 'residential', true, 60),
            ('US', 'motorway', false, null),
            ('US', 'primary', false, null),
            ('US', 'residential', true, null),
            ('CA', 'motorway', false, null),
            ('CA', 'primary', false, null),
            ('CA', 'residential', true, null),
            ('AU', 'motorway', false, null),
            ('AU', 'primary', false, null),
            ('AU', 'residential', true, null),
            // A road class alone does not make a street (#772).
            ('IT', 'residential', false, null),
          ]) {
        expect(
          limit(country, roadClass, urban: urban),
          expected,
          reason: '$country $roadClass urban=$urban',
        );
      }
    });

    Future<SpeedLimitLookupResult> untagged({
      String countryCode = 'ES',
      String roadClass = 'secondary',
      String use = 'road',
      int? density = 0,
      Object? speedLimitKph,
      num heading = 0,
      bool allow = true,
    }) =>
        build(
          allowStatutoryDefaults: allow,
          trace: traceBody(
            speedLimitKph: speedLimitKph,
            countryCode: countryCode,
            roadClass: roadClass,
            use: use,
            density: density,
            heading: heading,
          ),
        ).provider.lookup(
          previous: location(41.0000, longitude: -3.7),
          current: location(41.0004, longitude: -3.7),
        );

    test('are off unless asked for', () async {
      final result = await untagged(allow: false);
      expect(result.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
    });

    test('are flagged with the rule they come from', () async {
      final limit = (await untagged()).limit;
      expect(limit?.kilometresPerHour, 90);
      expect(limit?.isStatutoryDefault, isTrue);
      expect(
        limit?.statutoryBasis,
        'Spanish statutory default (carretera convencional)',
      );
    });

    test('never replace a mapped limit, even an unusable one', () async {
      final posted = (await untagged(speedLimitKph: 70)).limit;
      expect(posted?.kilometresPerHour, 70);
      expect(posted?.isStatutoryDefault, isFalse);
      expect(
        (await untagged(speedLimitKph: 130)).outcome,
        SpeedLimitLookupOutcome.noTaggedLimit,
      );
      expect(
        (await untagged(speedLimitKph: 'unlimited')).outcome,
        SpeedLimitLookupOutcome.noTaggedLimit,
      );
    });

    test('are withheld where the road may be in a town', () async {
      // Half of a sample of Spanish roads mapped at 50 had a density of 8 or
      // less, so a middling density is not evidence of open country.
      for (final density in const [2, 8, 12, null]) {
        expect(
          (await untagged(density: density)).outcome,
          SpeedLimitLookupOutcome.noTaggedLimit,
          reason: 'density $density',
        );
      }
      expect(
        (await untagged(
          countryCode: 'PT',
          density: 12,
        )).limit?.kilometresPerHour,
        50,
      );
      expect(
        (await untagged(
          roadClass: 'motorway',
          density: null,
        )).limit?.kilometresPerHour,
        120,
        reason: 'the same in and out of town',
      );
    });

    test('are withheld on a slip road and the wrong carriageway', () async {
      expect(
        (await untagged(roadClass: 'motorway', use: 'ramp')).outcome,
        SpeedLimitLookupOutcome.noTaggedLimit,
      );
      expect(
        (await untagged(heading: 180)).outcome,
        SpeedLimitLookupOutcome.poorMatch,
      );
    });

    test('reach a stationary rider and a prefetch', () async {
      final trace = traceBody(
        speedLimitKph: null,
        countryCode: 'ES',
        roadClass: 'secondary',
        use: 'road',
        density: 0,
      );
      final standing = build(
        allowStatutoryDefaults: true,
        locate: locateBody([
          candidate(distanceMeters: 3, roadClass: 'secondary'),
        ]),
        trace: trace,
      );
      final standingLimit = (await standing.provider.lookup(
        current: location(41),
      )).limit;
      expect(standingLimit?.kilometresPerHour, 90);
      expect(standingLimit?.isStatutoryDefault, isTrue);

      final body = jsonDecode(trace);
      body['edges'][0]['way_id'] = 7;
      final ahead = await build(
        allowStatutoryDefaults: true,
        trace: jsonEncode(body),
      ).provider.prefetch(locations: [location(41), location(41.0004)]);
      expect(ahead, hasLength(2));
      expect(ahead.first.result.limit?.isStatutoryDefault, isTrue);
    });

    test(
      'a stationary rider is not given a neighbouring road\'s limit',
      () async {
        final harness = build(
          allowStatutoryDefaults: true,
          locate: locateBody([
            candidate(distanceMeters: 3, roadClass: 'secondary'),
          ]),
          trace: traceBody(speedLimitKph: 50, countryCode: 'ES'),
        );
        final result = await harness.provider.lookup(current: location(41));
        expect(result.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
      },
    );
  });

  test('prefetch resolves several roads in one trace request', () async {
    final harness = build(
      trace: jsonEncode({
        'units': 'kilometers',
        'admins': [
          {'country_code': 'GB'},
        ],
        'edges': [
          {
            'way_id': 101,
            'names': ['First road'],
            'speed_limit': 48,
            'begin_heading': 0,
            'end_heading': 0,
            'end_node': {'admin_index': 0},
          },
          {
            'way_id': 202,
            'names': ['Unmapped road'],
            'begin_heading': 0,
            'end_heading': 0,
            'end_node': {'admin_index': 0},
          },
          {
            'way_id': 303,
            'names': ['Unrestricted road'],
            'speed_limit': 'unlimited',
            'begin_heading': 0,
            'end_heading': 0,
            'end_node': {'admin_index': 0},
          },
        ],
        'matched_points': [
          for (final edgeIndex in const [0, 1, 2])
            {
              'type': 'matched',
              'edge_index': edgeIndex,
              'distance_from_trace_point': 2,
            },
        ],
      }),
    );

    final results = await harness.provider.prefetch(
      locations: [location(51.5000), location(51.5007), location(51.5014)],
    );

    expect(harness.traceRequests, hasLength(1));
    expect(harness.traceRequests.single['shape'], hasLength(3));
    expect(results, hasLength(3));
    expect(results[0].result.limit?.milesPerHour, 30);
    expect(results[1].result.outcome, SpeedLimitLookupOutcome.noTaggedLimit);
    expect(results[2].result.limit?.unlimited, isTrue);
    expect(results.map((result) => result.roadId).toSet(), hasLength(3));
  });

  test('prefetch uses the local tangent of a curved French road', () async {
    // Northbound approach, followed by an eastbound bend on the same edge.
    final body = jsonDecode(
      traceBody(speedLimitKph: 30, countryCode: 'FR', heading: 90),
    );
    body['shape'] = _encodeShape(const [
      [48, 2],
      [48.001, 2],
      [48.001, 2.002],
    ]);
    body['edges'][0].addAll({
      'way_id': 101,
      'begin_shape_index': 0,
      'end_shape_index': 2,
      'begin_heading': 0,
    });
    final harness = build(trace: jsonEncode(body));
    final results = await harness.provider.prefetch(
      locations: [
        location(48.0005, longitude: 2, headingDegrees: 0),
        location(48.001, longitude: 2.001, headingDegrees: 90),
      ],
    );
    expect(results, hasLength(2));
    expect(results.map((r) => r.result.limit?.kilometresPerHour), [30, 30]);
    expect(results.map((r) => r.headingDegrees), [
      closeTo(0, 1),
      closeTo(90, 1),
    ]);
    final attributes =
        (harness.traceRequests.single['filters'] as Map)['attributes'] as List;
    expect(
      attributes,
      containsAll(['shape', 'edge.begin_shape_index', 'edge.end_shape_index']),
    );

    final opposite = await harness.provider.prefetch(
      locations: [
        location(48.0005, longitude: 2, headingDegrees: 180),
        location(48.001, longitude: 2.001, headingDegrees: 270),
      ],
    );
    expect(
      opposite,
      isEmpty,
      reason: 'the opposite carriageway must still be rejected',
    );
  });

  test('derives the candidate endpoint from the configured lookup URL', () {
    expect(
      const ValhallaSpeedLimitConfiguration(lookupUri: null).candidateUri,
      isNull,
    );
    expect(
      ValhallaSpeedLimitConfiguration(
        lookupUri: Uri.parse('https://routing.example.com/trace_attributes'),
      ).candidateUri,
      Uri.parse('https://routing.example.com/locate'),
    );
    expect(
      ValhallaSpeedLimitConfiguration(
        lookupUri: Uri.parse('https://host.example/valhalla/trace_attributes'),
      ).candidateUri,
      Uri.parse('https://host.example/valhalla/locate'),
    );
  });
}

String _encodeShape(List<List<double>> points) {
  final output = StringBuffer();
  var lastLat = 0, lastLon = 0;
  void write(int difference) {
    var value = difference < 0 ? ~(difference << 1) : difference << 1;
    while (value >= 0x20) {
      output.writeCharCode((0x20 | (value & 0x1f)) + 63);
      value >>= 5;
    }
    output.writeCharCode(value + 63);
  }

  for (final point in points) {
    final latitude = (point[0] * 1e6).round(),
        longitude = (point[1] * 1e6).round();
    write(latitude - lastLat);
    write(longitude - lastLon);
    lastLat = latitude;
    lastLon = longitude;
  }
  return output.toString();
}
