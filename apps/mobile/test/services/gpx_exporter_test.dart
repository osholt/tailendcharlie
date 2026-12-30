import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/gpx_exporter.dart';
import 'package:ride_relay/services/gpx_parser.dart';
import 'package:xml/xml.dart';

void main() {
  for (final profile in GpxExportProfile.values) {
    test('optional fuel pins never become route stops in ${profile.name}', () {
      const backup = RouteWaypoint(
        point: GeoPoint(latitude: 52.01, longitude: -1.02),
        name: 'Backup & café',
      );
      const other = RouteWaypoint(
        point: GeoPoint(latitude: 52.03, longitude: -1.01),
        name: 'Second backup',
      );
      const primary = RouteWaypoint(
        point: GeoPoint(latitude: 52.02, longitude: -1),
        name: 'Primary',
        symbol: 'Gas Station',
      );
      final route = ImportedRoute(
        id: 'fuel',
        name: 'Fuel test',
        importedAt: DateTime.utc(2026),
        sourceFileName: 'fuel.gpx',
        paths: const [
          RoutePath(
            kind: RoutePathKind.track,
            points: [
              GeoPoint(latitude: 52, longitude: -1),
              GeoPoint(latitude: 52.02, longitude: -1),
              GeoPoint(latitude: 52.04, longitude: -1),
            ],
          ),
        ],
        waypoints: [
          const RouteWaypoint(
            point: GeoPoint(latitude: 52, longitude: -1),
            name: 'Start',
          ),
          withFuelBackup(primary, backup),
          const RouteWaypoint(
            point: GeoPoint(latitude: 52.04, longitude: -1),
            name: 'End',
          ),
        ],
      );
      const exporter = GpxExporter();
      final xml = exporter.export(
        route,
        profile: profile,
        contingencyFuelWaypoints: [other, other],
      );
      final doc = XmlDocument.parse(xml);
      final pins = doc.findAllElements('wpt').toList();
      expect(pins, hasLength(5));
      for (final pin in pins.skip(3)) {
        expect(pin.findElements('sym').single.innerText, 'Gas Station');
        expect(
          pin.findElements('desc').single.innerText,
          startsWith('Contingency backup fuel stop — '),
        );
      }
      expect(
        doc.findAllElements('rtept').map((p) => p.getAttribute('lon')),
        isNot(contains('-1.02')),
      );
      for (final pt in doc.findAllElements('rtept')) {
        expect(double.parse(pt.getAttribute('lon')!), -1);
      }
      final parsed = const GpxParser().parse(
        Uint8List.fromList(utf8.encode(xml)),
        routeId: 'fuel',
        sourceFileName: 'fuel.gpx',
        importedAt: DateTime.utc(2026),
      );
      expect(parsed.waypoints.map((w) => w.name), ['Start', 'Primary', 'End']);
      expect(
        fuelBackupFor(parsed.waypoints[1])?.name,
        'Backup & café',
        reason: jsonEncode(parsed.waypoints[1].toJson()),
      );
      final again = XmlDocument.parse(exporter.exportClubGpx(parsed));
      expect(again.findAllElements('wpt'), hasLength(4));
    });
  }

  test('exports valid GPX 1.1 tracks, routes, and waypoints', () {
    final route = ImportedRoute(
      id: 'route-1',
      name: 'Peaks & Dales',
      description: 'Saturday <test>',
      importedAt: DateTime.utc(2026, 7, 16, 8),
      sourceFileName: 'source.gpx',
      paths: [
        RoutePath(
          kind: RoutePathKind.track,
          name: 'Track A',
          points: [
            GeoPoint(
              latitude: 53.1,
              longitude: -1.2,
              elevationMeters: 240,
              recordedAt: DateTime.utc(2026, 7, 16, 8, 1),
            ),
            const GeoPoint(latitude: 53.2, longitude: -1.3),
          ],
        ),
        const RoutePath(
          kind: RoutePathKind.route,
          name: 'Diversion',
          points: [GeoPoint(latitude: 53.3, longitude: -1.4)],
        ),
      ],
      waypoints: const [
        RouteWaypoint(
          point: GeoPoint(latitude: 53.4, longitude: -1.5),
          name: 'Fuel & food',
        ),
      ],
      markerReview: const MarkerPlanReview(
        rejected: [
          MarkerReviewPoint(
            id: 'maneuver-2',
            position: GeoPoint(latitude: 53.15, longitude: -1.25),
            label: 'Turn left marker',
          ),
        ],
        added: [
          MarkerReviewPoint(
            id: 'geometry-4',
            position: GeoPoint(latitude: 53.16, longitude: -1.26),
            label: 'Missed junction',
          ),
        ],
      ),
    );
    const exporter = GpxExporter();

    final exported = exporter.export(route);
    final parsed = const GpxParser().parse(
      Uint8List.fromList(utf8.encode(exported)),
      routeId: 'round-trip',
      sourceFileName: exporter.fileName(route),
      importedAt: DateTime.utc(2026, 7, 17),
    );

    expect(exported, contains('xmlns="http://www.topografix.com/GPX/1/1"'));
    expect(parsed.paths, hasLength(2));
    expect(parsed.pathPointCount, 3);
    expect(parsed.waypoints.single.name, 'Fuel & food');
    expect(parsed.markerReview.rejected.single.id, 'maneuver-2');
    expect(parsed.markerReview.added.single.label, 'Missed junction');
    expect(exporter.fileName(route), 'peaks-dales.gpx');
  });

  group('exportClubGpx (mixed-device Garmin/TomTom/BMW CRN/phone)', () {
    const exporter = GpxExporter();

    test(
      'combines wpt stops, bounded rte (<= 30 pts), and full high-res trk and round-trips via GpxParser',
      () {
        final trackPoints = List<GeoPoint>.generate(
          250,
          (i) => GeoPoint(
            latitude: 51.0 + i * 0.005,
            longitude: -2.5 + (i % 7) * 0.0002,
            elevationMeters: 100.0 + i * 0.5,
          ),
          growable: false,
        );
        final route = ImportedRoute(
          id: 'club-1',
          name: 'Ardennes & Eifel Run',
          importedAt: DateTime.utc(2026, 8, 10, 7, 30),
          sourceFileName: 'ardennes.gpx',
          paths: [RoutePath(kind: RoutePathKind.track, points: trackPoints)],
          waypoints: [
            RouteWaypoint(point: trackPoints.first, name: 'Start: Spa'),
            RouteWaypoint(
              point: trackPoints[80],
              name: 'Coffee & Cake <La Roche>',
              description: 'Biker café "Les Motards"',
            ),
            RouteWaypoint(
              point: trackPoints[170],
              name: 'Fuel & Lunch (Vianden)',
            ),
            RouteWaypoint(point: trackPoints.last, name: 'Finish: Cochem'),
          ],
        );

        final xml = exporter.exportClubGpx(route);
        final doc = XmlDocument.parse(xml);
        final root = doc.rootElement;

        expect(root.name.local, 'gpx');
        expect(root.getAttribute('version'), '1.1');
        expect(root.getAttribute('xmlns'), 'http://www.topografix.com/GPX/1/1');

        final metadataDesc = root
            .findElements('metadata')
            .single
            .findElements('desc')
            .single
            .innerText;
        expect(metadataDesc, contains(clubGpxExportDescription));

        // Every explicit stop is preserved in <wpt>.
        final wpts = root.findElements('wpt').toList();
        expect(wpts, hasLength(4));
        expect(
          wpts[1].findElements('name').single.innerText,
          'Coffee & Cake <La Roche>',
        );
        expect(
          wpts[1].findElements('desc').single.innerText,
          'Biker café "Les Motards"',
        );

        // Single <rte> bounded to <= 30 points, preserving start, stops & finish.
        final rtes = root.findElements('rte').toList();
        expect(rtes, hasLength(1));
        final rtepts = rtes.single.findElements('rtept').toList();
        expect(rtepts.length, lessThanOrEqualTo(30));
        expect(rtepts.length, 30);
        final rteNames = rtepts
            .expand((el) => el.findElements('name'))
            .map((el) => el.innerText)
            .toList();
        expect(
          rteNames,
          containsAllInOrder([
            'Start: Spa',
            'Coffee & Cake <La Roche>',
            'Fuel & Lunch (Vianden)',
            'Finish: Cochem',
          ]),
        );

        // Full high-resolution <trk> breadcrumb track is untouched.
        final trks = root.findElements('trk').toList();
        expect(trks, hasLength(1));
        final trkpts = trks.single
            .findElements('trkseg')
            .expand((seg) => seg.findElements('trkpt'))
            .toList();
        expect(trkpts, hasLength(250));

        // Round-trips cleanly through GpxParser (drops duplicate sparse <rte>).
        final parsed = const GpxParser().parse(
          Uint8List.fromList(utf8.encode(xml)),
          routeId: 'club-round-trip',
          sourceFileName: exporter.clubFileName(route),
          importedAt: DateTime.utc(2026, 8, 11),
        );
        expect(parsed.name, 'Ardennes & Eifel Run');
        expect(parsed.waypoints, hasLength(4));
        expect(parsed.waypoints[1].name, 'Coffee & Cake <La Roche>');
        expect(parsed.paths, hasLength(1));
        expect(parsed.paths.single.kind, RoutePathKind.track);
        expect(parsed.pathPointCount, 250);
        expect(exporter.clubFileName(route), 'ardennes-eifel-run-club.gpx');
      },
    );

    test(
      'handles 5,000-point tracks with 0 waypoints and keeps rte <= 30 pts',
      () {
        final trackPoints = List<GeoPoint>.generate(
          5000,
          (i) => GeoPoint(latitude: 50.0 + i * 0.0004, longitude: -1.5),
          growable: false,
        );
        final route = ImportedRoute(
          id: 'club-5k',
          name: 'Grand Tour 5000',
          importedAt: DateTime.utc(2026, 8, 12),
          sourceFileName: 'grand.gpx',
          paths: [RoutePath(kind: RoutePathKind.track, points: trackPoints)],
          waypoints: const [],
        );

        final xml = exporter.export(
          route,
          profile: GpxExportProfile.clubCompatible,
        );
        final doc = XmlDocument.parse(xml);
        final root = doc.rootElement;

        expect(root.findElements('wpt'), isEmpty);
        final rtepts = root
            .findElements('rte')
            .single
            .findElements('rtept')
            .toList();
        expect(rtepts, hasLength(30));
        expect(
          double.parse(rtepts.first.getAttribute('lat')!),
          closeTo(trackPoints.first.latitude, 1e-6),
        );
        expect(
          double.parse(rtepts.last.getAttribute('lat')!),
          closeTo(trackPoints.last.latitude, 1e-6),
        );
        final trkpts = root
            .findElements('trk')
            .single
            .findElements('trkseg')
            .expand((seg) => seg.findElements('trkpt'))
            .toList();
        expect(trkpts, hasLength(5000));
      },
    );

    test(
      'caps rtept to maxRoutePoints even when explicit stops exceed the limit',
      () {
        final trackPoints = List<GeoPoint>.generate(
          200,
          (i) => GeoPoint(latitude: 52.0 + i * 0.002, longitude: -3.0),
          growable: false,
        );
        final stops = List<RouteWaypoint>.generate(
          45,
          (i) => RouteWaypoint(
            point: trackPoints[(i * 4).clamp(0, 199)],
            name: 'Stop #$i & <check>',
          ),
          growable: false,
        );
        final route = ImportedRoute(
          id: 'club-many-stops',
          name: 'Many Stops',
          importedAt: DateTime.utc(2026, 8, 12),
          sourceFileName: 'stops.gpx',
          paths: [RoutePath(kind: RoutePathKind.track, points: trackPoints)],
          waypoints: stops,
        );

        final xml = exporter.exportClubGpx(route, maxRoutePoints: 25);
        final doc = XmlDocument.parse(xml);
        final root = doc.rootElement;

        expect(root.findElements('wpt'), hasLength(45));
        final rtepts = root
            .findElements('rte')
            .single
            .findElements('rtept')
            .toList();
        expect(rtepts.length, lessThanOrEqualTo(25));
      },
    );

    test('escapes special XML characters in names and descriptions', () {
      final route = ImportedRoute(
        id: 'club-xml',
        name: 'A & B < "Quotes" & \'Apostrophes\' >',
        description: 'Note: 1 < 2 & 3 > 2',
        importedAt: DateTime.utc(2026, 8, 12),
        sourceFileName: 'xml.gpx',
        paths: const [
          RoutePath(
            kind: RoutePathKind.route,
            points: [
              GeoPoint(latitude: 51.0, longitude: -2.0),
              GeoPoint(latitude: 51.1, longitude: -2.1),
              GeoPoint(latitude: 51.2, longitude: -2.2),
            ],
          ),
        ],
        waypoints: const [
          RouteWaypoint(
            point: GeoPoint(latitude: 51.1, longitude: -2.1),
            name: 'Tom & Jerry\'s <Café> "Stop"',
          ),
        ],
      );

      final xml = exporter.exportClubGpx(route);
      final parsed = const GpxParser().parse(
        Uint8List.fromList(utf8.encode(xml)),
        routeId: 'xml-round-trip',
        sourceFileName: 'xml-club.gpx',
        importedAt: DateTime.utc(2026, 8, 13),
      );
      expect(parsed.name, 'A & B < "Quotes" & \'Apostrophes\' >');
      expect(parsed.waypoints.single.name, 'Tom & Jerry\'s <Café> "Stop"');
    });
  });
}
