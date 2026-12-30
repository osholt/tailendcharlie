import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/bike_profile.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/route_attribute_provider.dart';
import 'package:ride_relay/services/route_verification.dart';

import 'route_verification_fixtures.dart';

/// What a planned route is made of, and what is said about it (#840, #858).
///
/// The traces are `trace_attributes` answers recorded on 4 October 2026; see
/// `route_verification_fixtures.dart`.
void main() {
  RouteTrace trace(String name) =>
      ValhallaRouteAttributeProvider.parseRouteTrace(
        routeVerificationFixture(name),
        submittedMeters: 1000,
        routeMeters: 1000,
      );

  List<RouteConcern> classify(String name, RoutePreferences preferences) {
    final recorded = trace(name);
    return classifyRouteEdges(recorded.edges, recorded.shape, preferences);
  }

  group('motorcycle profile checks', () {
    test('domestic trips get profile warnings only when provided', () {
      const verification = RouteVerification(
        preferences: RoutePreferences.defaults,
        checked: true,
        countryCodes: [' at '],
      );
      expect(verification.notices(DistanceUnit.miles), isEmpty);
      expect(
        verification.notices(
          DistanceUnit.miles,
          bikeProfile: const BikeProfile(stationaryNoiseDb: 96),
        ),
        [
          'Tirol 95 dB(A) noise ban (Apr–Oct): your bike is listed at 96 dB(A). Check restricted valleys.',
        ],
      );
    });

    test('crossings deduplicate shared warnings but keep each turn rule', () {
      const bike = BikeProfile(
        displacementClass: BikeDisplacementClass.moped50,
        emissionBadge: BikeEmissionBadge.preEuro3,
      );
      final notices = verifyRouteForBikeProfile(bike, [
        'FR',
        'BE',
        'ES',
        'IT',
        'jp',
        'JP',
        ' TW ',
        'PH',
        'KR',
      ]);
      expect(notices, hasLength(5));
      expect(
        notices.where((text) => text.contains('Low-emission')),
        hasLength(1),
      );
      expect(notices, contains(contains('Japan')));
      expect(notices, contains(contains('Taiwan')));
      expect(notices, contains(contains('400cc+')));
      expect(
        notices,
        contains('Check motorway access for your 50cc moped profile.'),
      );
      expect(verifyRouteForBikeProfile(bike, [' ']), isEmpty);
      expect(
        verifyRouteForBikeProfile(
          const BikeProfile(
            displacementClass: BikeDisplacementClass.large400Plus,
          ),
          ['FR', 'TW', 'PH', 'JP', 'AT'],
        ),
        isEmpty,
      );
    });

    test(
      'gravel tolerance keeps access checks and catches an unexpected crossing',
      () {
        const prefs = RoutePreferences(
          bikeClass: BikeDisplacementClass.mid250,
          roadSuitability: RoadSuitabilityPreference.gravelAdventureOk,
        );
        expect(classify('trace_track_approach.json', prefs), isEmpty);
        final concerns = classifyRouteEdges(
          const [
            RouteEdge(
              lengthMeters: 100,
              beginShapeIndex: 0,
              endShapeIndex: 1,
              use: 'track',
              unpaved: true,
              motorcycleAccess: false,
            ),
            RouteEdge(
              lengthMeters: 100,
              beginShapeIndex: 1,
              endShapeIndex: 2,
              roadClass: 'motorway',
              countryCode: 'TW',
            ),
          ],
          const [],
          prefs,
        );
        expect(
          concerns.map((item) => item.kind),
          unorderedEquals([
            RouteConcernKind.motorcycleRestricted,
            RouteConcernKind.motorway,
          ]),
        );
      },
    );

    test('narrow lanes accept confirmed paving but still flag dirt', () {
      const prefs = RoutePreferences(
        roadSuitability: RoadSuitabilityPreference.narrowLanesOk,
      );
      expect(
        classifyRouteEdges(
          const [
            RouteEdge(
              lengthMeters: 100,
              beginShapeIndex: 0,
              endShapeIndex: 1,
              use: 'track',
              surface: 'paved',
            ),
          ],
          const [],
          prefs,
        ),
        isEmpty,
      );
      expect(
        classify('trace_track_approach.json', prefs).single.kind,
        RouteConcernKind.unsurfaced,
      );
    });
  });

  group('what a recorded trace says', () {
    test('the approach to the wharf is a track for its last 576 m', () {
      final recorded = trace('trace_track_approach.json');

      expect(recorded.edges, hasLength(12));
      expect(recorded.coveredMeters, closeTo(1268, 1));
      final tracks = recorded.edges.where((edge) => edge.use == 'track');
      expect(tracks, hasLength(7));
      expect(tracks.every((edge) => edge.unpaved), isTrue);
      expect(tracks.map((edge) => edge.surface).toSet(), {'dirt'});
      expect(
        tracks.map((edge) => edge.wayId).toSet(),
        hasLength(3),
        reason: 'the track is three ways',
      );
      expect(
        tracks.fold<double>(0, (total, edge) => total + edge.lengthMeters),
        closeTo(576, 0.5),
      );
      // The wharf's own road is paved, and the road before the track is too.
      expect(recorded.edges.first.use, 'road');
      expect(recorded.edges.last.use, 'service_road');
      expect(recorded.edges.last.unpaved, isFalse);
    });

    test('lengths are read in the units the service answers in', () {
      final kilometres = routeVerificationFixture('trace_track_approach.json');
      final miles = {...kilometres, 'units': 'miles'};

      double total(Map<String, Object?> body) =>
          ValhallaRouteAttributeProvider.parseRouteTrace(
            body,
            submittedMeters: 1,
            routeMeters: 1,
          ).coveredMeters;

      expect(total(miles) / total(kilometres), closeTo(1.609344, 1e-6));
      expect(
        () => total({...kilometres, 'units': 'furlongs'}),
        throwsA(isA<RouteAttributeException>()),
      );
    });

    test('an answer that is not a trace is refused, not guessed at', () {
      for (final body in <Object?>[
        null,
        'oops',
        {'error': 'Path distance exceeds the max distance limit'},
        {'edges': 'not a list'},
        {
          ...routeVerificationFixture('trace_track_approach.json'),
          'shape': 'a',
        },
      ]) {
        expect(
          () => ValhallaRouteAttributeProvider.parseRouteTrace(
            body,
            submittedMeters: 1,
            routeMeters: 1,
          ),
          throwsA(isA<RouteAttributeException>()),
          reason: '$body',
        );
      }
    });
  });

  group('classifying a route against the preferences', () {
    test('a track is an unsurfaced concern under the default preference', () {
      final concerns = classify(
        'trace_track_approach.json',
        RoutePreferences.defaults,
      );

      expect(concerns, hasLength(1));
      final concern = concerns.single;
      expect(concern.kind, RouteConcernKind.unsurfaced);
      expect(concern.lengthMeters, closeTo(576, 0.5));
      expect(concern.stretches, 1);
      expect(concern.labels, ['track']);
      expect(concern.isHard, isTrue);
      // One point in the middle of each of its seven edges, to exclude them.
      expect(concern.locations, hasLength(7));
    });

    test('every location to exclude lies on the matched road', () {
      final recorded = trace('trace_track_approach.json');
      final concern = classifyRouteEdges(
        recorded.edges,
        recorded.shape,
        RoutePreferences.defaults,
      ).single;

      for (final location in concern.locations) {
        expect(
          _distanceToPolyline(location, recorded.shape),
          lessThan(0.5),
          reason: '$location is not on the road it is meant to exclude',
        );
      }
    });

    test('a route that avoids the track has nothing to report', () {
      expect(
        classify('trace_track_avoided.json', RoutePreferences.defaults),
        isEmpty,
      );
    });

    test('allowing unsurfaced byways makes a track acceptable', () {
      expect(
        classify(
          'trace_track_approach.json',
          const RoutePreferences(
            bywaySurface: BywaySurfacePreference.allowUnsurfaced,
          ),
        ),
        isEmpty,
      );
    });

    test('a car park aisle or a drive is not a byway', () {
      final recorded = trace('trace_track_approach.json');
      final accessOnly = [
        for (final edge in recorded.edges)
          edge.use == 'track'
              ? RouteEdge(
                  lengthMeters: edge.lengthMeters,
                  beginShapeIndex: edge.beginShapeIndex,
                  endShapeIndex: edge.endShapeIndex,
                  use: edge.use == 'track' ? 'parking_aisle' : edge.use,
                  unpaved: true,
                  surface: 'gravel',
                )
              : edge,
      ];

      expect(
        classifyRouteEdges(
          accessOnly,
          recorded.shape,
          RoutePreferences.defaults,
        ),
        isEmpty,
      );
    });

    test('a track is a track even when its surface is mapped paved', () {
      // `highway=track` with no access tag is not evidence of a public vehicular
      // right, whatever it is surfaced with.
      final concern = classifyRouteEdges(
        const [
          RouteEdge(
            lengthMeters: 300,
            beginShapeIndex: 0,
            endShapeIndex: 1,
            use: 'track',
            surface: 'paved_smooth',
          ),
        ],
        const [
          GeoPoint(latitude: 51, longitude: -2),
          GeoPoint(latitude: 51.002, longitude: -2),
        ],
        RoutePreferences.defaults,
      ).single;

      expect(concern.kind, RouteConcernKind.unsurfaced);
      expect(concern.labels, ['track']);
    });

    test('an unpaved road with no track tag is an unsurfaced road', () {
      final concern = classifyRouteEdges(
        const [
          RouteEdge(
            lengthMeters: 300,
            beginShapeIndex: 0,
            endShapeIndex: 1,
            use: 'road',
            unpaved: true,
            surface: 'gravel',
          ),
        ],
        const [
          GeoPoint(latitude: 51, longitude: -2),
          GeoPoint(latitude: 51.002, longitude: -2),
        ],
        RoutePreferences.defaults,
      ).single;

      expect(concern.kind, RouteConcernKind.unsurfaced);
      expect(concern.labels, ['road']);
    });

    test('a footpath or cycleway is never acceptable, whatever was asked', () {
      final recorded = trace('trace_track_approach.json');
      var swapped = 0;
      final edges = [
        for (final edge in recorded.edges)
          if (edge.use == 'track' && swapped++ < 2)
            RouteEdge(
              lengthMeters: edge.lengthMeters,
              beginShapeIndex: edge.beginShapeIndex,
              endShapeIndex: edge.endShapeIndex,
              use: swapped == 1 ? 'cycleway' : 'footway',
            )
          else
            edge,
      ];

      for (final preferences in const [
        RoutePreferences.defaults,
        RoutePreferences(bywaySurface: BywaySurfacePreference.allowUnsurfaced),
      ]) {
        final concerns = classifyRouteEdges(
          edges,
          recorded.shape,
          preferences,
        ).where((concern) => concern.kind == RouteConcernKind.nonRoad);
        expect(concerns, hasLength(1), reason: preferences.summary);
        expect(concerns.single.labels, ['cycle path', 'footpath']);
        expect(concerns.single.isHard, isTrue);
      }
    });

    test('a few metres of anything is not worth a notice', () {
      final recorded = trace('trace_track_approach.json');
      // The two shortest track edges are 6 m and 11 m: 17 m between them.
      final shortest =
          (recorded.edges.where((edge) => edge.use == 'track').toList()
                ..sort((a, b) => a.lengthMeters.compareTo(b.lengthMeters)))
              .take(2)
              .toSet();
      final edges = [
        for (final edge in recorded.edges)
          if (edge.use == 'track' && !shortest.contains(edge))
            RouteEdge(
              lengthMeters: edge.lengthMeters,
              beginShapeIndex: edge.beginShapeIndex,
              endShapeIndex: edge.endShapeIndex,
              use: 'road',
            )
          else
            edge,
      ];

      expect(
        classifyRouteEdges(edges, recorded.shape, RoutePreferences.defaults),
        isEmpty,
      );
    });

    test('a motorway is a hard concern only while Avoid motorways is on', () {
      final asked = classify(
        'trace_m5_stretch.json',
        const RoutePreferences(avoidMotorways: true),
      );
      expect(asked, hasLength(1));
      expect(asked.single.kind, RouteConcernKind.motorway);
      expect(asked.single.lengthMeters, closeTo(12625, 1));
      expect(asked.single.labels, ['M5']);
      expect(asked.single.stretches, 1);
      expect(asked.single.isHard, isTrue);
      expect(asked.single.locations, hasLength(11));

      expect(
        classify('trace_m5_stretch.json', RoutePreferences.defaults),
        isEmpty,
        reason: 'nobody asked to avoid it',
      );
    });

    test('a motorway-free route has no motorway to report', () {
      expect(
        classify(
          'trace_m5_avoided.json',
          const RoutePreferences(avoidMotorways: true),
        ),
        isEmpty,
      );
    });

    test('major roads are a soft concern, named and never excluded', () {
      final concerns = classify(
        'trace_m5_avoided.json',
        const RoutePreferences(avoidMajorRoads: true),
      );

      expect(concerns, hasLength(1));
      expect(concerns.single.kind, RouteConcernKind.majorRoad);
      expect(concerns.single.labels, ['A38']);
      expect(concerns.single.isHard, isFalse);
      expect(concerns.single.locations, isEmpty);
      expect(selectExclusionLocations(concerns, 32), isEmpty);
    });

    test(
      'a motorway counts as a major road when only major roads are avoided',
      () {
        final concerns = classify(
          'trace_m5_stretch.json',
          const RoutePreferences(avoidMajorRoads: true),
        );

        expect(concerns.single.kind, RouteConcernKind.majorRoad);
        expect(concerns.single.labels, contains('M5'));
        expect(
          concerns.single.lengthMeters,
          greaterThan(13000),
          reason: 'the 12.6 km of motorway is in it, not only the A-road',
        );
      },
    );

    test('major roads are reported only once they are a real part of the '
        'route', () {
      List<RouteConcern> primary(double metres) => classifyRouteEdges(
        [
          RouteEdge(
            lengthMeters: metres,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'road',
            roadClass: 'primary',
            names: const ['A38'],
          ),
        ],
        const [GeoPoint(latitude: 51, longitude: -2)],
        const RoutePreferences(avoidMajorRoads: true),
      );

      expect(primary(800), isEmpty, reason: 'a town crossed on an A-road');
      expect(primary(1200).single.labels, ['A38']);
    });

    test('both preferences give a hard concern and a soft one', () {
      final concerns = classify(
        'trace_m5_stretch.json',
        const RoutePreferences(avoidMotorways: true, avoidMajorRoads: true),
      );

      expect(concerns.map((concern) => concern.kind), [
        RouteConcernKind.motorway,
        RouteConcernKind.majorRoad,
      ]);
    });

    test('a road is named by its reference, not by a roundabout\'s name', () {
      final concern = classifyRouteEdges(
        const [
          RouteEdge(
            lengthMeters: 800,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'road',
            roadClass: 'motorway',
            names: ['E 30', 'M5', 'Severn Crossing'],
          ),
          RouteEdge(
            lengthMeters: 700,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'road',
            roadClass: 'motorway',
            names: ['Junction Roundabout'],
          ),
          RouteEdge(
            lengthMeters: 700,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'road',
            roadClass: 'motorway',
            names: ['M4', 'E 30'],
          ),
        ],
        const [GeoPoint(latitude: 51, longitude: -2)],
        const RoutePreferences(avoidMotorways: true),
      ).single;

      expect(concern.labels, ['M5', 'M4']);
      expect(concern.stretches, 1);
    });

    test('separate runs of the same offence are counted as places', () {
      final concern = classifyRouteEdges(
        const [
          RouteEdge(
            lengthMeters: 400,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'track',
            unpaved: true,
          ),
          RouteEdge(
            lengthMeters: 900,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'road',
          ),
          RouteEdge(
            lengthMeters: 250,
            beginShapeIndex: 0,
            endShapeIndex: 0,
            use: 'track',
            unpaved: true,
          ),
        ],
        const [GeoPoint(latitude: 51, longitude: -2)],
        RoutePreferences.defaults,
      ).single;

      expect(concern.lengthMeters, 650);
      expect(concern.stretches, 2);
    });
  });

  group('tolls, seasonal roads and motorcycle access', () {
    const shape = [
      GeoPoint(latitude: 42.5, longitude: 1),
      GeoPoint(latitude: 42.51, longitude: 1),
    ];
    const openRoad = RouteEdge(
      lengthMeters: 900,
      beginShapeIndex: 0,
      endShapeIndex: 1,
      use: 'road',
    );
    const tolledMotorway = RouteEdge(
      lengthMeters: 1100,
      beginShapeIndex: 0,
      endShapeIndex: 1,
      use: 'road',
      roadClass: 'motorway',
      names: ['AP-7'],
      toll: true,
    );
    const pass = RouteEdge(
      lengthMeters: 1100,
      beginShapeIndex: 0,
      endShapeIndex: 1,
      use: 'road',
      names: ['C-28'],
      seasonal: true,
    );
    const banned = RouteEdge(
      lengthMeters: 1100,
      beginShapeIndex: 0,
      endShapeIndex: 1,
      use: 'road',
      names: ['Calle Mayor'],
      motorcycleAccess: false,
    );

    RouteVerification verified(
      List<RouteEdge> edges, {
      RoutePreferences preferences = RoutePreferences.defaults,
      RouteReplanOutcome replan = RouteReplanOutcome.notAttempted,
    }) => RouteVerification(
      preferences: preferences,
      checked: true,
      concerns: classifyRouteEdges(edges, shape, preferences),
      replan: replan,
    );

    test('are asked for and read from the answer', () {
      expect(
        ValhallaRouteAttributeProvider.requestedAttributes,
        containsAll([
          'edge.toll',
          'edge.seasonal',
          'edge.roundabout',
          'edge.drive_on_right',
          'edge.country_crossing',
          'edge.traversability',
          'admin.country_code',
          'node.admin_index',
        ]),
      );
      RouteEdge read(Map<String, Object?> extra) =>
          ValhallaRouteAttributeProvider.parseRouteTrace(
            {
              ...routeVerificationFixture('trace_track_approach.json'),
              'edges': [
                {'length': 1, ...extra},
              ],
            },
            submittedMeters: 1000,
            routeMeters: 1000,
          ).edges.single;

      final full = read({
        'toll': true,
        'seasonal': true,
        'roundabout': true,
        'drive_on_right': false,
        'country_crossing': true,
        'traversability': 'forward',
      });
      expect(full.toll, isTrue);
      expect(full.seasonal, isTrue);
      expect(full.roundabout, isTrue);
      expect(full.driveOnRight, isFalse);
      expect(full.countryCrossing, isTrue);
      expect(full.traversability, 'forward');

      final bare = read(const {});
      expect(bare.toll, isFalse);
      expect(bare.seasonal, isFalse);
      expect(bare.roundabout, isFalse);
      expect(bare.driveOnRight, isNull);
      expect(bare.countryCrossing, isFalse);
      expect(bare.traversability, isNull);
      expect(bare.motorcycleAccess, isNull);
      expect(bare.countryCode, isNull);
    });

    test('parses admin country codes onto edges and trace', () {
      final parsed = ValhallaRouteAttributeProvider.parseRouteTrace(
        {
          ...routeVerificationFixture('trace_track_approach.json'),
          'admins': [
            {'country_code': 'de'},
            {'country_code': 'CH'},
          ],
          'edges': [
            {
              'length': 1,
              'end_node': {'admin_index': 0},
            },
            {
              'length': 1,
              'end_node': {'admin_index': 1},
            },
            {
              'length': 1,
              'end_node': {'admin_index': 0},
            },
            {
              'length': 1,
              'end_node': {'admin_index': 99},
            },
          ],
        },
        submittedMeters: 4000,
        routeMeters: 4000,
      );

      expect(parsed.edges.map((edge) => edge.countryCode), [
        'DE',
        'CH',
        'DE',
        null,
      ]);
      expect(parsed.countryCodes, ['DE', 'CH']);
    });

    test('South Korea expressways are a hard motorcycle restriction even when '
        'avoid motorways is off', () {
      const krMotorway = RouteEdge(
        lengthMeters: 2400,
        beginShapeIndex: 0,
        endShapeIndex: 1,
        use: 'road',
        roadClass: 'motorway',
        names: ['Gyeongbu Expressway'],
        countryCode: 'KR',
      );
      const krPrimary = RouteEdge(
        lengthMeters: 1200,
        beginShapeIndex: 0,
        endShapeIndex: 1,
        use: 'road',
        roadClass: 'primary',
        names: ['3'],
        countryCode: 'KR',
      );

      final restricted = verified(const [krMotorway]);
      expect(restricted.concerns, hasLength(1));
      expect(
        restricted.concerns.single.kind,
        RouteConcernKind.motorcycleRestricted,
      );
      expect(restricted.concerns.single.isHard, isTrue);
      expect(restricted.concerns.single.locations, hasLength(1));
      expect(selectExclusionLocations(restricted.concerns, 32), hasLength(1));
      expect(restricted.notices(DistanceUnit.kilometres), [
        'Uses 2.4 km of road (Gyeongbu Expressway) restricted to motorcycles '
            '— check roadside access signs.',
      ]);

      expect(verified(const [krPrimary]).isClean, isTrue);
    });

    test('cross-border routes emit advisories only when entering strict '
        'countries, leaving single-country routes clean', () {
      RouteVerification across(List<String> countries) => RouteVerification(
        preferences: RoutePreferences.defaults,
        checked: true,
        routeMeters: 10000,
        coveredMeters: 10000,
        countryCodes: countries,
      );

      for (final single in const [
        <String>[],
        ['GB'],
        ['FR'],
        ['DE'],
        ['CH'],
        ['ES'],
        ['AT'],
        ['KR'],
        ['DE', 'DE'],
      ]) {
        expect(
          across(single).notices(DistanceUnit.kilometres),
          isEmpty,
          reason: '$single',
        );
      }

      expect(
        across(const ['GB', 'IE']).notices(DistanceUnit.kilometres),
        isEmpty,
      );

      final gbToFrEs = across(const ['GB', 'FR', 'ES']);
      expect(gbToFrEs.notices(DistanceUnit.kilometres), [
        contains('France'),
        contains('Spain'),
      ]);
      expect(
        gbToFrEs.notices(DistanceUnit.kilometres)[0],
        contains('prohibited'),
      );
      expect(gbToFrEs.notices(DistanceUnit.kilometres)[1], contains('ZBE'));

      final deToChAt = across(const ['DE', 'CH', 'AT']);
      expect(deToChAt.notices(DistanceUnit.kilometres), [
        allOf(
          contains('Switzerland'),
          contains('prohibited'),
          contains('vignette'),
        ),
        allOf(contains('Austria'), contains('vignette'), contains('95 dB(A)')),
      ]);

      final frToDe = across(const ['FR', 'DE']);
      expect(frToDe.notices(DistanceUnit.kilometres), [
        allOf(contains('Germany'), contains('StVO')),
      ]);

      final asia = across(const ['GB', 'KR', 'JP', 'TW']);
      expect(asia.notices(DistanceUnit.kilometres), [
        allOf(contains('South Korea'), contains('expressways')),
        allOf(contains('Japan'), contains('125 cc')),
        allOf(contains('Taiwan'), contains('plate class')),
      ]);

      final merged = RouteVerification.merge([
        across(const ['GB', 'FR']),
        across(const ['FR', 'ES']),
      ])!;
      expect(merged.countryCodes, ['GB', 'FR', 'ES']);
      expect(merged.notices(DistanceUnit.kilometres), hasLength(2));
    });

    test('a road with none of them is still clean', () {
      expect(verified(const [openRoad]).isClean, isTrue);
    });

    test('a road closed to motorcycles is always re-planned', () {
      final found = verified(const [openRoad, banned]);
      final concern = found.concerns.single;

      expect(concern.kind, RouteConcernKind.motorcycleRestricted);
      expect(concern.isHard, isTrue);
      expect(concern.locations, hasLength(1));
      expect(selectExclusionLocations(found.concerns, 32), hasLength(1));
      expect(found.notices(DistanceUnit.kilometres), [
        'Uses 1.1 km of road (Calle Mayor) restricted to motorcycles — check '
            'roadside access signs.',
      ]);
      expect(
        verified(
          const [banned],
          replan: RouteReplanOutcome.failed,
        ).notices(DistanceUnit.kilometres).single,
        endsWith('No route that avoids it was found.'),
      );
    });

    test('a road closed to cars but open to motorcycles is not a concern', () {
      // OSM way 4574678: `motorcar=no`, `motorcycle=yes`. The live service
      // reports it as `none` to a motorcycle, because it reads car access.
      expect(
        verified(const [
          RouteEdge(
            lengthMeters: 1100,
            beginShapeIndex: 0,
            endShapeIndex: 1,
            use: 'road',
            traversability: 'none',
          ),
        ]).isClean,
        isTrue,
      );
    });

    test('a seasonal pass is a notice and never re-planned', () {
      final found = verified(const [pass, openRoad, pass]);

      expect(found.concerns.single.kind, RouteConcernKind.seasonalClosure);
      expect(found.concerns.single.stretches, 2);
      expect(found.hasHardConcerns, isFalse);
      expect(found.concerns.single.locations, isEmpty);
      expect(found.notices(DistanceUnit.kilometres), [
        'Uses 2.2 km of road (C-28) in 2 places that may close in winter or '
            'snow. Check it is open before riding.',
      ]);
    });

    test('a toll is a notice until the rider asks to avoid tolls', () {
      final told = verified(const [tolledMotorway]);
      expect(told.concerns.single.kind, RouteConcernKind.tollRoad);
      expect(told.hasHardConcerns, isFalse);
      expect(told.concerns.single.locations, isEmpty);
      expect(told.notices(DistanceUnit.kilometres), [
        'Uses 1.1 km of toll road (AP-7).',
      ]);

      final broken = verified(
        const [tolledMotorway],
        preferences: const RoutePreferences(avoidTolls: true),
        replan: RouteReplanOutcome.failed,
      );
      expect(broken.hasHardConcerns, isTrue);
      expect(broken.concerns.single.locations, hasLength(1));
      expect(broken.notices(DistanceUnit.kilometres), [
        'Uses 1.1 km of toll road (AP-7), although Avoid toll roads is on. No '
            'toll-free route was found.',
      ]);
      expect(RouteVerification.merge([broken, told])!.hasHardConcerns, isTrue);
    });

    test('a tolled motorway is both, when motorways are avoided', () {
      final found = verified(const [
        tolledMotorway,
      ], preferences: const RoutePreferences(avoidMotorways: true));

      expect(found.concerns.map((concern) => concern.kind), [
        RouteConcernKind.motorway,
        RouteConcernKind.tollRoad,
      ]);
      expect(found.hardConcernMeters, 1100, reason: 'counted once');
    });
  });

  group('choosing what a re-plan excludes', () {
    RouteConcern concern(RouteConcernKind kind, int count, [double lat = 51]) =>
        RouteConcern(
          kind: kind,
          lengthMeters: 100.0 * count,
          locations: [
            for (var index = 0; index < count; index += 1)
              GeoPoint(latitude: lat + index / 1000, longitude: -2),
          ],
        );

    test('a short list is taken whole, in route order', () {
      final selected = selectExclusionLocations([
        concern(RouteConcernKind.unsurfaced, 7),
      ], 32);

      expect(selected, hasLength(7));
      expect(selected.first.latitude, 51);
      expect(selected.last.latitude, closeTo(51.006, 1e-9));
    });

    test('a long list is thinned evenly and keeps both ends', () {
      final selected = selectExclusionLocations([
        concern(RouteConcernKind.unsurfaced, 50),
      ], 5);

      expect(selected, hasLength(5));
      expect(selected.first.latitude, 51);
      expect(selected.last.latitude, closeTo(51.049, 1e-9));
    });

    test('a small concern is not crowded out by a large one', () {
      final selected = selectExclusionLocations([
        concern(RouteConcernKind.nonRoad, 40, 52),
        concern(RouteConcernKind.unsurfaced, 3, 51),
      ], 10);

      expect(selected, hasLength(10));
      expect(
        selected.where((point) => point.latitude < 52),
        hasLength(3),
        reason: 'every edge of the short concern is excluded',
      );
    });

    test('a soft concern is never excluded', () {
      expect(
        selectExclusionLocations([concern(RouteConcernKind.majorRoad, 10)], 32),
        isEmpty,
      );
    });
  });

  group('what the rider is told', () {
    RouteVerification verification(
      List<RouteConcern> concerns, {
      RoutePreferences preferences = RoutePreferences.defaults,
      double routeMeters = 1268,
      double? coveredMeters,
      RouteReplanOutcome replan = RouteReplanOutcome.notAttempted,
    }) => RouteVerification(
      preferences: preferences,
      checked: true,
      concerns: concerns,
      routeMeters: routeMeters,
      coveredMeters: coveredMeters ?? routeMeters,
      replan: replan,
    );

    const track = RouteConcern(
      kind: RouteConcernKind.unsurfaced,
      lengthMeters: 576,
      labels: ['track'],
    );
    const motorway = RouteConcern(
      kind: RouteConcernKind.motorway,
      lengthMeters: 12625,
      labels: ['M5'],
    );

    test('a clean route says nothing', () {
      final clean = verification(const []);

      expect(clean.isClean, isTrue);
      expect(clean.notices(DistanceUnit.miles), isEmpty);
    });

    test('a track is named with its length in the rider\'s unit', () {
      final found = verification(const [track]);

      expect(found.notices(DistanceUnit.miles), [
        'Uses 0.4 mi of unsurfaced track, although Avoid unsurfaced byways is '
            'on.',
      ]);
      expect(found.notices(DistanceUnit.kilometres), [
        'Uses 580 m of unsurfaced track, although Avoid unsurfaced byways is '
            'on.',
      ]);
    });

    test('a re-plan that found nothing better is said out loud', () {
      final found = verification(const [
        track,
      ], replan: RouteReplanOutcome.failed);

      expect(
        found.notices(DistanceUnit.miles).single,
        endsWith('No road route that avoids it was found.'),
      );
    });

    test('an unavoidable motorway is named with its reference and length', () {
      final found = verification(
        const [motorway],
        preferences: const RoutePreferences(avoidMotorways: true),
        replan: RouteReplanOutcome.failed,
      );

      expect(found.notices(DistanceUnit.miles), [
        'Uses 7.8 mi of motorway (M5), although Avoid motorways is on. No '
            'motorway-free route was found.',
      ]);
    });

    test('major roads are reported without claiming a re-plan was tried', () {
      final found = verification(const [
        RouteConcern(
          kind: RouteConcernKind.majorRoad,
          lengthMeters: 8000,
          stretches: 3,
          labels: ['A38', 'A46'],
        ),
      ], replan: RouteReplanOutcome.failed);

      expect(found.notices(DistanceUnit.miles), [
        'Uses 5.0 mi of major roads (A38, A46) in 3 places, although Avoid '
            'major roads is on.',
      ]);
    });

    test('a long list of roads is cut short', () {
      final found = verification([
        RouteConcern(
          kind: RouteConcernKind.majorRoad,
          lengthMeters: 8000,
          labels: [for (var index = 1; index <= 9; index += 1) 'A$index'],
        ),
      ]);

      expect(
        found.notices(DistanceUnit.miles).single,
        contains('(A1, A2, A3, A4, A5, A6 and others)'),
      );
    });

    test('a footpath is called a footpath', () {
      final found = verification(const [
        RouteConcern(
          kind: RouteConcernKind.nonRoad,
          lengthMeters: 80,
          labels: ['footpath', 'cycle path'],
        ),
      ]);

      expect(found.notices(DistanceUnit.kilometres), [
        'Uses 80 m of footpath or cycle path, which is not a road.',
      ]);
    });

    test('a route that could not be checked says so, naming what it asked', () {
      const unchecked = RouteVerification.unchecked(RoutePreferences.defaults);

      expect(unchecked.isClean, isFalse);
      expect(unchecked.notices(DistanceUnit.miles), [
        'Could not check this route against your road preferences (avoid '
            'unsurfaced byways), so it may use roads you asked to avoid.',
      ]);
    });

    test('a route that could not be checked names every preference it asked', () {
      const unchecked = RouteVerification.unchecked(
        RoutePreferences(avoidMotorways: true, avoidMajorRoads: true),
      );

      expect(unchecked.notices(DistanceUnit.miles), [
        'Could not check this route against your road preferences (avoid '
            'unsurfaced byways, avoid motorways, avoid major roads), so it may '
            'use roads you asked to avoid.',
      ]);
    });

    test('a rider who allows byways is not told what was not asked', () {
      const unchecked = RouteVerification.unchecked(
        RoutePreferences(bywaySurface: BywaySurfacePreference.allowUnsurfaced),
      );

      expect(unchecked.notices(DistanceUnit.miles), [
        'Could not check this route against the road data, so it may include '
            'ways a motorcycle cannot ride.',
      ]);
    });

    test('a route only partly checked says how much was', () {
      final partial = verification(
        const [],
        routeMeters: 300000,
        coveredMeters: 190000,
      );

      expect(partial.isPartial, isTrue);
      expect(partial.isClean, isFalse);
      expect(partial.notices(DistanceUnit.miles), [
        'Only 118.1 mi of this 186.4 mi route could be checked against your '
            'road preferences.',
      ]);
    });

    test('the unmatched ends of a route are not worth mentioning', () {
      final nearly = verification(
        const [],
        routeMeters: 20000,
        coveredMeters: 19200,
      );

      expect(nearly.isPartial, isFalse);
      expect(nearly.notices(DistanceUnit.miles), isEmpty);
    });

    test('checked paths of one route are reported as one', () {
      final merged = RouteVerification.merge([
        verification(const [track], routeMeters: 1000),
        verification(const [track], routeMeters: 2000),
      ])!;

      expect(merged.concerns.single.lengthMeters, 1152);
      expect(merged.concerns.single.stretches, 2);
      expect(merged.routeMeters, 3000);
      expect(RouteVerification.merge(const []), isNull);
      expect(
        RouteVerification.merge([
          verification(const []),
          const RouteVerification.unchecked(RoutePreferences.defaults),
        ])!.checked,
        isFalse,
        reason: 'one unchecked path means the route is not known to be clean',
      );
    });
  });

  group('the shape that is sent to be checked', () {
    // A straight line due north from 51 N, 500 m between points.
    List<GeoPoint> northbound(double kilometres) => [
      for (var index = 0; index <= kilometres * 2; index += 1)
        GeoPoint(latitude: 51 + index * 0.5 / 111.195, longitude: -2),
    ];

    test('a short route is sent whole, with its ends exactly as planned', () {
      final route = osrmFixturePoints('osrm_track_approach.json');

      final prepared = prepareRouteTraceShape(
        route,
        maximumMeters: 190000,
        maximumPoints: 1500,
      );

      expect(prepared.sentMeters, closeTo(prepared.routeMeters, 0.001));
      expect(prepared.routeMeters, closeTo(1267, 5));
      expect(prepared.points.first, route.first);
      expect(prepared.points.last, route.last);
    });

    test('a route over the service limit is cut exactly at it', () {
      final prepared = prepareRouteTraceShape(
        northbound(300),
        maximumMeters: 190000,
        maximumPoints: 1500,
      );

      expect(prepared.routeMeters, closeTo(300000, 300));
      expect(prepared.sentMeters, closeTo(190000, 0.001));
      expect(
        prepared.points.last.latitude,
        closeTo(51 + 190 / 111.195, 1e-4),
        reason: 'the part sent is a true prefix of the route',
      );
    });

    test('a straight road is given points so a matcher cannot wander', () {
      final prepared = prepareRouteTraceShape(
        [
          const GeoPoint(latitude: 51, longitude: -2),
          const GeoPoint(latitude: 51.1, longitude: -2),
        ],
        maximumMeters: 190000,
        maximumPoints: 1500,
      );

      expect(prepared.points.length, greaterThan(40));
      for (var index = 1; index < prepared.points.length; index += 1) {
        expect(
          routeDistanceMeters(
            prepared.points[index - 1],
            prepared.points[index],
          ),
          lessThanOrEqualTo(250.5),
        );
      }
    });

    test('a bend survives simplification', () {
      final bend = [
        for (var index = 0; index <= 100; index += 1)
          GeoPoint(latitude: 51 + index * 0.00001, longitude: -2),
        for (var index = 1; index <= 100; index += 1)
          GeoPoint(latitude: 51.001, longitude: -2 + index * 0.00001),
      ];

      final prepared = prepareRouteTraceShape(
        bend,
        maximumMeters: 190000,
        maximumPoints: 1500,
      );

      expect(
        prepared.points.any(
          (point) =>
              (point.latitude - 51.001).abs() < 1e-9 &&
              (point.longitude + 2).abs() < 1e-9,
        ),
        isTrue,
        reason: 'the corner is kept',
      );
    });

    test('a route is never sent as more points than the limit', () {
      final wiggle = [
        for (var index = 0; index < 6000; index += 1)
          GeoPoint(
            latitude: 51 + index * 0.00002,
            longitude: -2 + math.sin(index / 7) * 0.0004,
          ),
      ];

      final prepared = prepareRouteTraceShape(
        wiggle,
        maximumMeters: 190000,
        maximumPoints: 400,
      );

      expect(prepared.points.length, lessThanOrEqualTo(400));
      expect(prepared.points.first, wiggle.first);
      expect(prepared.points.last, wiggle.last);
    });
  });

  group('asking Valhalla trace_attributes', () {
    final route = osrmFixturePoints('osrm_track_approach.json');

    ValhallaRouteAttributeProvider provider(
      http.Client client, {
      Uri? endpoint,
    }) => ValhallaRouteAttributeProvider(
      client: client,
      endpoint:
          endpoint ??
          Uri.parse('https://valhalla.example.test/trace_attributes'),
    );

    test('asks to match the line to the graph and for nothing else', () async {
      http.Request? sent;
      final recorded = await provider(
        MockClient((request) async {
          sent = request;
          return fixtureResponse('trace_track_approach.json');
        }),
      ).trace(route);

      expect(sent!.method, 'POST');
      expect(sent!.headers['user-agent'], contains('TailEndCharlie'));
      final body = jsonDecode(sent!.body) as Map<String, Object?>;
      expect(body['shape_match'], 'map_snap');
      expect(body['costing'], 'motorcycle');
      expect(body.containsKey('costing_options'), isFalse);
      expect((body['filters']! as Map)['attributes'], const [
        'edge.way_id',
        'edge.names',
        'edge.use',
        'edge.unpaved',
        'edge.surface',
        'edge.road_class',
        'edge.length',
        'edge.toll',
        'edge.seasonal',
        'edge.roundabout',
        'edge.drive_on_right',
        'edge.country_crossing',
        'edge.traversability',
        'edge.begin_shape_index',
        'edge.end_shape_index',
        'admin.country_code',
        'node.admin_index',
        'matched.type',
        'shape',
      ]);
      expect((body['shape']! as List).length, lessThanOrEqualTo(1500));
      expect(recorded.edges, hasLength(12));
      expect(recorded.routeMeters, closeTo(1267, 5));
    });

    test('a refusal, an outage and a bad answer are all reported', () async {
      for (final handler in <Future<http.Response> Function(http.Request)>[
        (_) async => http.Response('{"error":"too long"}', 400),
        (_) async => http.Response('busy', 503),
        (_) async => http.Response('not json', 200),
        (_) async => throw http.ClientException('offline'),
        (_) async => http.Response('{"edges":[]', 200),
      ]) {
        await expectLater(
          provider(MockClient(handler)).trace(route),
          throwsA(isA<RouteAttributeException>()),
        );
      }
    });

    test('is never asked of a service that is not HTTPS', () async {
      await expectLater(
        provider(
          MockClient((_) async => fixtureResponse('trace_track_approach.json')),
          endpoint: Uri.parse('http://valhalla.example.test/trace_attributes'),
        ).trace(route),
        throwsA(isA<RouteAttributeException>()),
      );
    });
  });

  group('where the check is made', () {
    test('beside the motorcycle router, derived from its URL', () {
      expect(
        RoutingConfiguration.fromEnvironment().routeAttributesUrl.toString(),
        'https://valhalla1.openstreetmap.de/trace_attributes',
      );
      RoutingConfiguration configuration(String route) => RoutingConfiguration(
        routingBaseUrl: Uri.parse('https://osrm.example.test'),
        geocodingBaseUrl: Uri.parse('https://geocoder.example.test'),
        motorcycleRoutingUrl: Uri.parse(route),
        trackMatchingUrl: Uri.parse(
          'https://valhalla.example.test/trace_route',
        ),
      );

      expect(
        configuration(
          'https://own.example.test/valhalla/route/',
        ).routeAttributesUrl.toString(),
        'https://own.example.test/valhalla/trace_attributes',
      );
    });
  });
}

/// Distance in metres from [point] to the nearest part of [line], on a local
/// flat projection - exact enough to tell on the line from beside it.
double _distanceToPolyline(GeoPoint point, List<GeoPoint> line) {
  const metresPerDegree = 111195.0;
  final scale = math.cos(point.latitude * math.pi / 180);
  double x(GeoPoint p) =>
      (p.longitude - point.longitude) * scale * metresPerDegree;
  double y(GeoPoint p) => (p.latitude - point.latitude) * metresPerDegree;
  var nearest = double.infinity;
  for (var index = 1; index < line.length; index += 1) {
    final ax = x(line[index - 1]);
    final ay = y(line[index - 1]);
    final bx = x(line[index]);
    final by = y(line[index]);
    final dx = bx - ax;
    final dy = by - ay;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : ((-ax * dx - ay * dy) / lengthSquared).clamp(0.0, 1.0);
    nearest = math.min(
      nearest,
      math.sqrt(math.pow(ax + dx * t, 2) + math.pow(ay + dy * t, 2)),
    );
  }
  return nearest;
}
