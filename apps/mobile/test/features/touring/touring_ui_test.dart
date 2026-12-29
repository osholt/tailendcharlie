import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/ride_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/data/in_memory_event_store.dart';
import 'package:ride_relay/data/in_memory_session_store.dart';
import 'package:ride_relay/data/touring_trip_store.dart';
import 'package:ride_relay/domain/completed_ride.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart' as invite_geo;
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/ride_role.dart';
import 'package:ride_relay/domain/tour_journal.dart';
import 'package:ride_relay/domain/touring_trip.dart';
import 'package:ride_relay/features/home/ride_with_others_sheet.dart';
import 'package:ride_relay/features/map/ride_library_browser.dart';
import 'package:ride_relay/features/ride/ended_ride_screen.dart';
import 'package:ride_relay/features/touring/scheduled_ride_sheet.dart';
import 'package:ride_relay/features/touring/tour_journal_sheet.dart';
import 'package:ride_relay/features/touring/touring_trips_sheet.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/nearby_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps frames after letting chained real `dart:io` file operations finish
/// outside Flutter's FakeAsync zone.
Future<void> _settleWithIo(
  WidgetTester tester, {
  bool Function()? until,
}) async {
  for (var i = 0; i < 100; i += 1) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    if (until != null) {
      if (until()) break;
    } else if (find.byType(CircularProgressIndicator).evaluate().isEmpty &&
        i >= 15) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

TouringTrip _sampleWalesTrip({bool offlineReady = false}) => TouringTrip(
  id: 'trip-wales',
  name: 'Wales Weekend',
  notes: 'Pack waterproofs for Snowdonia.',
  createdAt: DateTime.utc(2026, 7, 1, 9),
  updatedAt: DateTime.utc(2026, 7, 2, 9),
  days: [
    TouringTripDay(
      dayNumber: 1,
      title: 'Bristol to Brecon Beacons',
      routeId: 'route-d1',
      startName: 'Bristol',
      endName: 'Brecon',
      distanceMeters: 160_934.4, // 100 mi
      overnightStopName: 'Castle of Brecon Hotel',
      overnightPoint: const GeoPoint(latitude: 51.9485, longitude: -3.3910),
      offlineMapReady: offlineReady,
    ),
    TouringTripDay(
      dayNumber: 2,
      title: 'Elan Valley & Mid Wales',
      routeId: 'route-d2',
      startName: 'Brecon',
      endName: 'Aberystwyth',
      distanceMeters: 241_401.6, // 150 mi
      overnightStopName: 'Marine Hotel Aberystwyth',
      overnightPoint: const GeoPoint(latitude: 52.4170, longitude: -4.0850),
      offlineMapReady: offlineReady,
    ),
    TouringTripDay(
      dayNumber: 3,
      title: 'Snowdonia Passes',
      routeId: 'route-d3',
      startName: 'Aberystwyth',
      endName: 'Betws-y-Coed',
      distanceMeters: 260_713.7, // 162 mi
      overnightStopName: 'Royal Oak Hotel',
      overnightPoint: const GeoPoint(latitude: 53.0930, longitude: -3.8020),
      offlineMapReady: offlineReady,
    ),
  ],
);

RideLibraryEntry _libraryEntry(String id, String title, double meters) =>
    RideLibraryEntry(
      id: id,
      title: title,
      locationLabel: 'Wales',
      distanceMeters: meters,
      paths: const [
        [
          GeoPoint(latitude: 51.4545, longitude: -2.5879),
          GeoPoint(latitude: 51.9480, longitude: -3.3900),
        ],
      ],
      open: () {},
    );

void main() {
  group('Multi-day Touring Trips UI', () {
    late Directory tempDir;
    late TouringTripStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('touring_ui_trips_');
      store = TouringTripStore(
        File('${tempDir.path}/trips.json'),
        clock: () => DateTime.utc(2026, 7, 10, 8),
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets(
      'RideLibraryBrowser opens Multi-day trips sheet and creates a trip from library & custom legs',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final entries = [
          _libraryEntry('route-d1', 'Brecon Approach', 140_000),
          _libraryEntry('route-d2', 'Elan Valley Run', 185_000),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: Scaffold(
              body: RideLibraryBrowser(
                entries: entries,
                distanceUnit: DistanceUnit.miles,
                basemap: const BasemapConfiguration(),
                touringTripStore: store,
                listBuilder: (ids, _) => ListView(
                  children: [
                    for (final entry in entries)
                      if (ids.contains(entry.id))
                        ListTile(title: Text(entry.title)),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('ride-library-trips-button')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('ride-library-trips-button')));
        await _settleWithIo(tester);

        expect(find.byKey(const Key('touring-trips-sheet')), findsOneWidget);
        expect(find.text('No multi-day trips yet'), findsOneWidget);

        await tester.tap(find.byKey(const Key('touring-trip-create-button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('touring-trip-name-field')),
          'Cymru Loop',
        );
        await tester.tap(
          find.byKey(const Key('touring-trip-pick-library-route-d1')),
        );
        await tester.pumpAndSettle();

        final customTitle = find.byKey(
          const Key('touring-trip-custom-day-title'),
        );
        await tester.ensureVisible(customTitle);
        await tester.enterText(customTitle, 'Snowdonia Finale');
        await tester.enterText(
          find.byKey(const Key('touring-trip-custom-day-overnight')),
          'Betws-y-Coed',
        );
        await tester.enterText(
          find.byKey(const Key('touring-trip-custom-day-distance')),
          '110',
        );
        await tester.tap(find.byKey(const Key('touring-trip-add-custom-day')));
        await tester.pumpAndSettle();

        final saveButton = find.byKey(const Key('touring-trip-save-button'));
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await _settleWithIo(tester);

        final sheet = find.byKey(const Key('touring-trips-sheet'));
        expect(
          find.descendant(of: sheet, matching: find.text('Cymru Loop')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: sheet, matching: find.text('Brecon Approach')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: sheet, matching: find.text('Snowdonia Finale')),
          findsOneWidget,
        );

        final saved = await tester.runAsync(() => store.list());
        expect(saved, hasLength(1));
        expect(saved!.single.name, 'Cymru Loop');
        expect(saved.single.days, hasLength(2));
        expect(saved.single.dayByNumber(1)?.routeId, 'route-d1');
        expect(saved.single.dayByNumber(2)?.overnightStopName, 'Betws-y-Coed');
      },
    );

    testWidgets(
      'expanded trip supports Load day + next-day prompt, batch offline download, share, and import',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.runAsync(() => store.upsert(_sampleWalesTrip()));
        final loadedDays = <int>[];
        final downloadedByDay = <int, int>{};
        String? sharedBundle;

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: Scaffold(
              body: TouringTripsSheet(
                store: store,
                distanceUnit: DistanceUnit.miles,
                libraryEntries: [
                  _libraryEntry('route-d1', 'Day 1', 160_934.4),
                  _libraryEntry('route-d2', 'Day 2', 241_401.6),
                ],
                onLoadDay: (_, day) => loadedDays.add(day.dayNumber),
                onDownloadDayOffline: (_, day, points) async {
                  downloadedByDay[day.dayNumber] = points.length;
                },
                onShareBundle: (json, _) async {
                  sharedBundle = json;
                },
              ),
            ),
          ),
        );
        await _settleWithIo(tester);

        // Single trip auto-expands, showing Day 1 / Day 2 / Day 3 cards.
        expect(find.text('Wales Weekend'), findsOneWidget);
        expect(find.textContaining('3 days · 412.0 mi'), findsOneWidget);
        expect(
          find.byKey(const Key('touring-trip-day-trip-wales-1')),
          findsOneWidget,
        );

        // Load Day 1 -> callback fires and prompts for Day 2.
        final loadDay1 = find.byKey(
          const Key('touring-trip-load-day-trip-wales-1'),
        );
        await tester.ensureVisible(loadDay1);
        await tester.tap(loadDay1);
        await tester.pumpAndSettle();

        expect(loadedDays, [1]);
        final loadNext = find.byKey(
          const Key('touring-trip-load-next-day-trip-wales'),
        );
        await tester.scrollUntilVisible(
          loadNext,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('touring-trip-next-day-prompt-trip-wales')),
          findsOneWidget,
        );
        expect(find.text('Load Day 2'), findsOneWidget);

        await tester.tap(loadNext);
        await tester.pumpAndSettle();
        expect(loadedDays, [1, 2]);

        // Download all offline maps using batchOfflineCorridorPoints().
        final downloadAll = find.byKey(
          const Key('touring-trip-download-all-trip-wales'),
        );
        await tester.ensureVisible(downloadAll);
        await tester.tap(downloadAll);
        await _settleWithIo(tester);

        expect(downloadedByDay.keys.toList(), [1, 2, 3]);
        expect(downloadedByDay[1], 3); // 2 route points + distinct overnight pin
        expect(downloadedByDay[2], 3);
        expect(downloadedByDay[3], 1); // overnight pin fallback
        expect(find.text('All 3 days offline ready'), findsOneWidget);
        final persisted = await tester.runAsync(() => store.get('trip-wales'));
        expect(persisted?.allDaysOfflineReady, isTrue);

        // Share whole trip encodes TouringTripBundle.
        final shareBtn = find.byKey(const Key('touring-trip-share-trip-wales'));
        await tester.ensureVisible(shareBtn);
        await tester.tap(shareBtn);
        await tester.pumpAndSettle();

        expect(sharedBundle, isNotNull);
        final decoded = TouringTripBundle.decode(sharedBundle!);
        expect(decoded.trip.name, 'Wales Weekend');
        expect(decoded.trip.dayByNumber(1)?.embeddedRoute?.id, 'route-d1');

        // Import another trip bundle via dialog.
        final importedBundle = TouringTripBundle.encode(
          _sampleWalesTrip().copyWith(
            id: 'trip-alps-imported',
            name: 'Alps Express',
          ),
        );
        await tester.tap(find.byKey(const Key('touring-trip-import-button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('touring-trip-import-field')),
          importedBundle,
        );
        await tester.tap(find.byKey(const Key('touring-trip-import-confirm')));
        await _settleWithIo(
          tester,
          until: () => find.text('Alps Express').evaluate().isNotEmpty,
        );

        expect(find.text('Alps Express'), findsOneWidget);
        expect(
          await tester.runAsync(() => store.get('trip-alps-imported')),
          isNotNull,
        );
      },
    );
  });

  group('Tour Journal & Shareable Recap UI', () {
    late Directory tempDir;
    late TourJournalStore journalStore;
    late RideController realRide;
    late RideController simRide;

    Future<RideController> endedController({required bool simulation}) async {
      var id = 0;
      final controller = RideController(
        InMemoryEventStore(),
        InMemorySessionStore(),
        const _FakeNearbyBridge(),
        clock: () => DateTime.utc(2026, 8, 1, 10),
        idFactory: () => 'id-${id++}',
        random: Random(11),
      );
      await controller.initialize();
      if (simulation) {
        await controller.createSimulationRide();
      } else {
        await controller.createRide('Oliver', rideName: 'Stelvio Run');
      }
      await controller.startRide();
      await controller.endRide();
      return controller;
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('touring_ui_journal_');
      journalStore = TourJournalStore(File('${tempDir.path}/journal.json'));
      // Created outside testWidgets' FakeAsync zone so the 24-hour ended-ride
      // expiry timer does not trigger pending-timer invariants.
      realRide = await endedController(simulation: false);
      simRide = await endedController(simulation: true);
    });

    tearDown(() async {
      realRide.dispose();
      simRide.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets(
      'EndedRideScreen shows Tour journal & recap button for real rides and hides it for simulations',
      (tester) async {

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: EndedRideScreen(
              controller: simRide,
              distanceUnits: DistanceUnitController.forLocale(
                const Locale('en', 'GB'),
              ),
              tourJournalStore: journalStore,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ended-ride-journal-button')), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: EndedRideScreen(
              controller: realRide,
              distanceUnits: DistanceUnitController.forLocale(
                const Locale('en', 'GB'),
              ),
              tourJournalStore: journalStore,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('ended-ride-journal-button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('ended-ride-journal-button')));
        await _settleWithIo(tester);
        expect(find.byKey(const Key('tour-journal-sheet')), findsOneWidget);
        expect(find.byKey(const Key('tour-recap-card')), findsOneWidget);
      },
    );

    testWidgets(
      'adds geotagged journal pin with tags & local photo and shares privacy-safe recap',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        String? sharedSummary;
        final ride = CompletedRide(
          rideId: 'ride-alps',
          rideCode: 'ALPS99',
          rideName: 'Alpine Passes',
          localDisplayName: 'Oliver',
          localRole: RideRole.lead,
          startedAt: DateTime.utc(2026, 8, 1, 8),
          endedAt: DateTime.utc(2026, 8, 1, 11, 30),
          archivedAt: DateTime.utc(2026, 8, 1, 11, 30),
          riderCount: 3,
          eventCount: 40,
          totalDistanceMeters: 160_934.4, // 100.0 mi
          markerSessions: const [],
          plannedRoute: null,
          traveledRoute: null,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: Scaffold(
              body: TourJournalSheet(
                title: 'Alpine Passes',
                rideId: ride.rideId,
                rides: [ride],
                distanceUnit: DistanceUnit.miles,
                store: journalStore,
                defaultPoint: const GeoPoint(
                  latitude: 46.5286,
                  longitude: 10.4530,
                ),
                clock: () => DateTime.utc(2026, 8, 1, 10, 15),
                onShareRecap: (summary) async => sharedSummary = summary,
              ),
            ),
          ),
        );
        await _settleWithIo(tester);

        final noteField = find.byKey(const Key('tour-journal-note-field'));
        await tester.ensureVisible(noteField);
        await tester.enterText(noteField, 'Espresso at Stelvio summit');

        final passTag = find.byKey(const Key('tour-journal-tag-pass'));
        await tester.ensureVisible(passTag);
        await tester.tap(passTag);
        await tester.tap(find.byKey(const Key('tour-journal-tag-café')));
        await tester.pumpAndSettle();

        final photoField = find.byKey(const Key('tour-journal-photo-field'));
        await tester.ensureVisible(photoField);
        await tester.enterText(
          photoField,
          '/var/mobile/private/secret_stelvio.jpg',
        );
        await tester.enterText(
          find.byKey(const Key('tour-journal-country-field')),
          'IT',
        );
        await tester.enterText(
          find.byKey(const Key('tour-journal-elevation-field')),
          '2757',
        );

        final saveBtn = find.byKey(const Key('tour-journal-save-pin-button'));
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await _settleWithIo(tester);

        expect(find.text('Espresso at Stelvio summit'), findsOneWidget);
        expect(find.text('#pass'), findsOneWidget);
        expect(find.text('#café'), findsOneWidget);
        expect(find.text('Local photo linked (device only)'), findsOneWidget);

        final shareBtn = find.byKey(
          const Key('tour-journal-share-recap-button'),
        );
        await tester.scrollUntilVisible(
          shareBtn,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(shareBtn);
        await tester.pumpAndSettle();

        expect(sharedSummary, isNotNull);
        expect(sharedSummary, contains('Alpine Passes'));
        expect(sharedSummary, contains('100.0 mi'));
        expect(sharedSummary, contains('Countries: IT'));
        expect(sharedSummary, contains('9045 ft'));
        expect(sharedSummary, contains('1 journal note'));
        expect(sharedSummary, isNot(contains('secret_stelvio.jpg')));
        expect(sharedSummary, isNot(contains('/var/mobile')));
      },
    );
  });

  group('Scheduled Pre-Ride Invite UI', () {
    testWidgets(
      'RideWithOthersSheet offers Schedule for later and opens ScheduledRideSheet',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final profile = await RiderProfileController.load();
        await profile.save(
          displayName: 'Oliver',
          motorcycleStyle: profile.motorcycleStyle,
          riderSymbol: profile.riderSymbol,
          riderColor: profile.riderColor,
        );
        final controller = RideController(
          InMemoryEventStore(),
          InMemorySessionStore(),
          const _FakeNearbyBridge(),
          random: Random(3),
        );
        await controller.initialize();
        addTearDown(() {
          controller.dispose();
          profile.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: Scaffold(
              body: RideWithOthersSheet(
                controller: controller,
                riderProfile: profile,
                distanceUnit: DistanceUnit.miles,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('ride-with-others-schedule')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('ride-with-others-schedule')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('scheduled-ride-sheet')), findsOneWidget);
        expect(
          find.byKey(const Key('scheduled-ride-share-text')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('scheduled-ride-export-ics')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'previews WhatsApp/SMS card with offline map reminder and exports RFC 5545 .ics',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        String? sharedText;
        String? exportedIcs;
        String? exportedFileName;

        await tester.pumpWidget(
          MaterialApp(
            theme: tecTheme(),
            home: Scaffold(
              body: ScheduledRideSheet(
                distanceUnit: DistanceUnit.miles,
                initialStartTime: DateTime.utc(2026, 12, 28, 9, 0),
                initialMeetingPoint: const invite_geo.GeoPoint(
                  latitude: 51.0282,
                  longitude: -1.1194,
                ),
                onShareText: (text) async => sharedText = text,
                onExportIcs: (ics, fileName) async {
                  exportedIcs = ics;
                  exportedFileName = fileName;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('scheduled-ride-title-field')),
          'Hampshire Breakfast Run',
        );
        await tester.enterText(
          find.byKey(const Key('scheduled-ride-meeting-point-field')),
          'Loomies Café',
        );
        await tester.enterText(
          find.byKey(const Key('scheduled-ride-route-name-field')),
          'Meon Valley Twists',
        );
        await tester.enterText(
          find.byKey(const Key('scheduled-ride-distance-field')),
          '95',
        );
        await tester.enterText(
          find.byKey(const Key('scheduled-ride-code-field')),
          '654321',
        );
        await tester.pumpAndSettle();

        final previewWidget = tester.widget<SelectableText>(
          find.byKey(const Key('scheduled-ride-preview-text')),
        );
        expect(previewWidget.data, contains('Hampshire Breakfast Run'));
        expect(previewWidget.data, contains('Meet: Loomies Café'));
        expect(previewWidget.data, contains('Meon Valley Twists · 95.0 mi'));
        expect(previewWidget.data, contains('Ride code 654321'));
        expect(
          previewWidget.data,
          contains('Download offline maps on Wi-Fi before you leave.'),
        );

        final shareBtn = find.byKey(const Key('scheduled-ride-share-text'));
        await tester.tap(shareBtn);
        await tester.pumpAndSettle();
        expect(sharedText, previewWidget.data);

        // Allow floating SnackBar to dismiss before tapping the bottom action.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        final exportBtn = find.byKey(const Key('scheduled-ride-export-ics'));
        await tester.tap(exportBtn);
        await tester.pumpAndSettle();

        expect(
          exportedFileName,
          'tail-end-charlie-hampshire-breakfast-run.ics',
        );
        // RFC 5545 folds lines at 75 octets using CRLF + single space.
        final unfoldedIcs = exportedIcs!.replaceAll('\r\n ', '');
        expect(unfoldedIcs, contains('BEGIN:VCALENDAR\r\n'));
        expect(unfoldedIcs, contains('SUMMARY:Hampshire Breakfast Run'));
        expect(unfoldedIcs, contains('LOCATION:Loomies Café'));
        expect(unfoldedIcs, contains('DTSTART:20261228T090000Z'));
        expect(unfoldedIcs, contains('GEO:51.0282;-1.1194'));
        expect(
          unfoldedIcs,
          contains('Download offline maps on Wi-Fi before leaving.'),
        );
        expect(unfoldedIcs, contains('END:VCALENDAR'));
      },
    );
  });
}

class _FakeNearbyBridge extends NearbyBridge {
  const _FakeNearbyBridge();

  @override
  Future<NearbyCapabilities> capabilities() async => const NearbyCapabilities(
    platform: 'test',
    nativeBridgeReady: true,
    nearbyApiLinked: false,
    status: 'phase0',
  );
}
