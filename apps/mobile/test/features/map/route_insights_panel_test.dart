import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/domain/bike_profile.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart' as geo;
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/features/map/route_insights_panel.dart';
import 'package:ride_relay/features/map/route_review_screen.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/group_tank_range.dart';
import 'package:ride_relay/services/road_jurisdiction.dart';
import 'package:ride_relay/services/route_verification.dart';
import 'package:ride_relay/services/route_weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _path = [
  GeoPoint(latitude: 45.0641, longitude: 6.4078, elevationMeters: 2642),
  GeoPoint(latitude: 45.0644, longitude: 6.4078, elevationMeters: 2610),
  GeoPoint(latitude: 45.0641, longitude: 6.4079, elevationMeters: 2630),
];
final _route = ImportedRoute(
  id: 'alps',
  name: 'Galibier',
  importedAt: DateTime.utc(2026),
  sourceFileName: 'alps.gpx',
  paths: const [RoutePath(kind: RoutePathKind.track, points: _path)],
  waypoints: [
    RouteWaypoint(point: _path.first, name: 'Start'),
    RouteWaypoint(point: _path[1], name: 'Lunch', symbol: 'Restaurant'),
    RouteWaypoint(point: _path.last, name: 'Port'),
  ],
  shapingPoints: [RouteShapingPoint(id: 'shape', point: _path[1], legIndex: 0)],
);

class _Weather extends RouteWeatherService {
  int calls = 0;
  Duration? duration;
  @override
  Future<RouteWeatherSummary?> fetchForRoute(
    List<geo.GeoPoint> points, {
    required DateTime departureUtc,
    required Duration totalDuration,
  }) async {
    calls++;
    duration = totalDuration;
    return RouteWeatherSummary([
      RouteWeatherSample(
        point: points.last,
        etaUtc: departureUtc.add(totalDuration),
        tempC: 3,
        precipProbabilityPct: 80,
        precipMm: 2,
        windKmh: 40,
        gustKmh: 60,
        weatherCode: 61,
      ),
    ]);
  }
}

Widget _panel({
  required DateTime Function() now,
  required _Weather weather,
  ImportedRoute? route,
  BikeProfile? bikeProfile,
  List<String> countries = const ['GB', 'FR'],
  DistanceUnit distanceUnit = DistanceUnit.kilometres,
  bool use24Hour = false,
}) => MaterialApp(
  theme: tecTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24Hour),
    child: child!,
  ),
  home: Scaffold(
    body: ListView(
      children: [
        RouteInsightsPanel(
          route: route ?? _route,
          duration: const Duration(hours: 1),
          now: now,
          weatherService: weather,
          countryCodes: countries,
          bikeProfile: bikeProfile,
          distanceUnit: distanceUnit,
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('unsaved range uses the selected unit and stays on this ride', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final weather = _Weather();
    await tester.pumpWidget(
      _panel(
        now: () => DateTime.utc(2026, 1, 15),
        weather: weather,
        distanceUnit: DistanceUnit.miles,
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('planned-fuel-stops'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Full range (mi)'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('planned-fuel-range')), '100');
    await tester.tap(find.text('Plan stops'));
    await tester.pumpAndSettle();
    expect(find.textContaining('85.0 mi safe range'), findsOneWidget);
    expect(find.text('Within safe range on one tank.'), findsOneWidget);
    expect(find.text('Find an optional stop'), findsOneWidget);
    expect(find.text('Add fuel stops to route'), findsNothing);
    expect(await BikeFuelRangeProfile.load(), isNull);
    expect(weather.calls, 0);
  });

  testWidgets('profile card follows the route countries and clears on change', (
    tester,
  ) async {
    await tester.runAsync(bundledRoadJurisdictions);
    Future<void> show(List<String> countries) async {
      await tester.pumpWidget(
        _panel(
          now: () => DateTime.utc(2026, 7, 1),
          weather: _Weather(),
          countries: countries,
          bikeProfile: const BikeProfile(
            emissionBadge: BikeEmissionBadge.euro3,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final card = find.byKey(const Key('route-bike-advisories'));
    await show(['FR', 'ES']);
    expect(card, findsOneWidget);
    expect(find.textContaining('Low-emission zones'), findsOneWidget);
    expect(
      (tester.widget<Container>(card).decoration! as BoxDecoration).color,
      TecColors.surface3,
    );
    await show(['GB']);
    expect(card, findsNothing);
    await show([]);
    // Let the cached asset future deliver to the FutureBuilder across zones.
    await tester.runAsync(bundledRoadJurisdictions);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Low-emission zones'),
      findsOneWidget,
      reason: 'an unverified GPX uses the bundled country polygons',
    );
  });

  testWidgets(
    'offline winter review shows bends, GPX ascent, closure and sunset before weather opt-in',
    (tester) async {
      final weather = _Weather();
      await tester.pumpWidget(
        _panel(now: () => DateTime.utc(2026, 1, 15, 20), weather: weather),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('route-insights-panel')), findsOneWidget);
      expect(find.textContaining('After dark'), findsOneWidget);
      expect(find.text('1 hairpin'), findsOneWidget);
      final high = tester.widget<Text>(
        find.byKey(const Key('route-elevation-summary')),
      );
      expect(high.data, 'High point 2642 m · 20 m ascent');
      expect(high.style?.color, TecColors.caution);
      expect(find.textContaining('Col du Galibier'), findsOneWidget);
      expect(find.textContaining('Likely seasonal closure'), findsOneWidget);
      expect(
        find.byKey(const Key('border-crossing-brief-toggle')),
        findsOneWidget,
      );
      expect(weather.calls, 0);
      final button = find.byKey(const Key('route-weather-check-button'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(weather.calls, 1);
      expect(weather.duration, const Duration(hours: 1, minutes: 45));
      expect(
        find.text('Rain likely (80%) · 3°C · Gusts 60 km/h'),
        findsOneWidget,
      );
      expect(find.text('High winds · Cold conditions'), findsOneWidget);

      final plain = ImportedRoute(
        id: 'plain',
        name: 'Plain',
        importedAt: DateTime.utc(2026),
        sourceFileName: 'plain.gpx',
        paths: const [
          RoutePath(
            kind: RoutePathKind.track,
            points: [
              GeoPoint(latitude: 51, longitude: -2),
              GeoPoint(latitude: 52, longitude: -2),
            ],
          ),
        ],
        waypoints: const [],
      );
      await tester.pumpWidget(
        _panel(
          now: () => DateTime.utc(2026, 6, 15),
          weather: weather,
          route: plain,
        ),
      );
      await tester.pumpAndSettle();
      expect(weather.calls, 1);
      expect(find.textContaining('Rain likely'), findsNothing);
      expect(find.byKey(const Key('route-curvature-summary')), findsNothing);
      expect(find.byKey(const Key('route-elevation-summary')), findsNothing);
      expect(find.byKey(const Key('route-pass-advisories')), findsNothing);
      expect(find.text('Set ferry / check-in deadline'), findsNothing);
      expect(find.text('Add arrival deadline'), findsNothing);
    },
  );

  testWidgets(
    'deadline includes café dwell, ignores shaping points and updates live',
    (tester) async {
      var now = DateTime(2026, 7, 1, 10);
      final weather = _Weather();
      await tester.pumpWidget(_panel(now: () => now, weather: weather));
      expect(find.textContaining('1 mandatory stop · 45 min'), findsOneWidget);
      expect(find.textContaining('1 shaping point auto-skips'), findsOneWidget);
      await tester.tap(find.text('Add arrival deadline'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TimePickerDialog>(find.byType(TimePickerDialog))
            .initialTime,
        const TimeOfDay(hour: 12, minute: 15),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('+30 min before your deadline'), findsOneWidget);
      now = now.add(const Duration(minutes: 38));
      await tester.pump(const Duration(minutes: 38));
      expect(find.text('8 min late for your deadline'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear deadline'));
      await tester.pumpAndSettle();
      expect(find.textContaining('late for'), findsNothing);
      expect(weather.calls, 0);
    },
  );

  testWidgets('heights are in feet with miles, and the clock is the phone\'s', (
    tester,
  ) async {
    final weather = _Weather();
    Future<String> sunset({required bool use24Hour}) async {
      await tester.pumpWidget(
        _panel(
          now: () => DateTime.utc(2026, 1, 15, 20),
          weather: weather,
          distanceUnit: DistanceUnit.miles,
          use24Hour: use24Hour,
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .widget<Text>(find.textContaining('After dark').first)
          .data!
          .toLowerCase();
    }

    expect(await sunset(use24Hour: false), matches(r'\d (am|pm)'));
    expect(await sunset(use24Hour: true), isNot(matches(r'\d (am|pm)')));
    expect(find.text('High point 8668 ft · 66 ft ascent'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('route-weather-check-button'))).width,
      greaterThan(600),
      reason: 'the full width of the panel',
    );
  });

  testWidgets('only a route with a boat to catch talks about a ferry', (
    tester,
  ) async {
    for (final (last, isFerry) in [
      (RouteWaypoint(point: _path.last, name: 'Dover', symbol: 'Ferry'), true),
      (RouteWaypoint(point: _path.last, name: 'Dover Ferry Terminal'), true),
      (RouteWaypoint(point: _path.last, name: 'Ferry Inn'), false),
    ]) {
      await tester.pumpWidget(
        _panel(
          now: () => DateTime(2026, 7, 1, 10),
          weather: _Weather(),
          route: ImportedRoute(
            id: '${last.name}',
            name: 'Crossing',
            importedAt: DateTime.utc(2026),
            sourceFileName: 'crossing.gpx',
            paths: _route.paths,
            waypoints: [
              RouteWaypoint(point: _path.first, name: 'Start'),
              last,
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          isFerry ? 'Set ferry / check-in deadline' : 'Add arrival deadline',
        ),
        findsOneWidget,
        reason: last.name,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets(
    'review keeps its pinned summary and passes verified countries into scrollable insights',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: tecTheme(),
          home: RouteReviewScreen(
            route: _route,
            bikeProfile: const BikeProfile(
              emissionBadge: BikeEmissionBadge.euro3,
            ),
            duration: const Duration(hours: 1),
            distanceUnit: DistanceUnit.kilometres,
            basemapConfiguration: const BasemapConfiguration(),
            verification: const RouteVerification(
              preferences: RoutePreferences(),
              checked: true,
              countryCodes: ['FR', 'IT'],
            ),
          ),
        ),
      );
      final panel = find.byKey(const Key('route-insights-panel'));
      await tester.scrollUntilVisible(
        panel,
        120,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('route-bike-advisories')), findsOneWidget);
      expect(tester.widget<RouteInsightsPanel>(panel).countryCodes, [
        'FR',
        'IT',
      ]);
      expect(
        find.byKey(const Key('route-review-summary-strip')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('border-crossing-brief-toggle')),
        findsOneWidget,
      );
    },
  );
}
