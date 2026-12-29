import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart' as geo;
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/features/map/route_insights_panel.dart';
import 'package:ride_relay/features/map/route_review_screen.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/route_verification.dart';
import 'package:ride_relay/services/route_weather_service.dart';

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
}) => MaterialApp(
  theme: tecTheme(),
  home: Scaffold(
    body: ListView(
      children: [
        RouteInsightsPanel(
          route: route ?? _route,
          duration: const Duration(hours: 1),
          now: now,
          weatherService: weather,
          countryCodes: const ['GB', 'FR'],
        ),
      ],
    ),
  ),
);

void main() {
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
      await tester.tap(find.text('Set ferry / check-in deadline'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TimePickerDialog>(find.byType(TimePickerDialog))
            .initialTime,
        const TimeOfDay(hour: 12, minute: 15),
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('+30 min before check-in'), findsOneWidget);
      now = now.add(const Duration(minutes: 38));
      await tester.pump(const Duration(minutes: 38));
      expect(find.text('8 min late for check-in'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear deadline'));
      await tester.pumpAndSettle();
      expect(find.textContaining('late for check-in'), findsNothing);
      expect(weather.calls, 0);
    },
  );

  testWidgets(
    'review keeps its pinned summary and passes verified countries into scrollable insights',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: tecTheme(),
          home: RouteReviewScreen(
            route: _route,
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
