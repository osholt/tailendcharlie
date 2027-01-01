import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/data/passport_store.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/ride_passport.dart';
import 'package:ride_relay/features/passports/passport_catalogue.dart';
import 'package:ride_relay/features/passports/passport_screen.dart';
import 'package:ride_relay/features/passports/passport_suggestion.dart';
import 'package:ride_relay/features/passports/visit_editor.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const origin = GeoPoint(latitude: 51, longitude: -2);
const places = [
  BikerPlace(
    id: 'a',
    name: 'Long name café at the old station',
    address: 'High Street',
    point: GeoPoint(latitude: 51.2, longitude: -2),
    source: 'Test',
  ),
  BikerPlace(
    id: 'b',
    name: 'Riverside',
    address: 'Mill Lane',
    point: GeoPoint(latitude: 51.3, longitude: -2),
    source: 'Test',
  ),
];

class _Store extends Fake implements PassportStore {
  @override
  final visits = <String, List<String>>{
    'a': ['2026-07-18'],
  };
  @override
  final joined = <String>{};
  @override
  final excluded = <String>{};
  @override
  bool suggest = false;
  final custom = <String, RidePassport>{};
  @override
  List<RidePassport> customPassports(Map<String, BikerPlace> places) =>
      custom.values.toList();
  @override
  Future<void> savePassport(RidePassport passport, {required bool join}) async {
    if (passport.custom) custom[passport.id] = passport;
    await setJoined(passport, join: join);
  }

  @override
  Future<void> setJoined(RidePassport passport, {required bool join}) async {
    if (join) {
      joined.add(passport.id);
    } else {
      joined.remove(passport.id);
    }
  }

  @override
  Future<void> setSuggestions(bool value) async => suggest = value;
}

class _Router implements RoadRoutingService {
  final requests = <List<GeoPoint>>[];
  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    requests.add(waypoints);
    return RoadRouteResult(
      points: waypoints,
      distanceMeters: 42000,
      duration: const Duration(minutes: 75),
    );
  }
}

Future<void> showSmall(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(320, 568),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: tecTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
        child: child!,
      ),
      home: child,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'on a small phone, join a passport before opting into suggestions',
    (tester) async {
      final store = _Store();
      final catalogue = PassportCatalogue(
        store: store,
        everyday: const BikerPlaceCatalogue(places: places),
        archive: BikerPlaceCatalogue.empty,
        discovery: const MotorcycleDiscoveryCatalogue([]),
        personal: const [],
      );
      await showSmall(
        tester,
        PassportScreen(
          catalogue: catalogue,
          origin: origin,
          unit: DistanceUnit.kilometres,
        ),
      );
      final suggestions = find.byKey(const Key('passport-suggestions'));
      expect(suggestions, findsNothing);
      expect(find.byTooltip('New passport'), findsOneWidget);
      expect(find.byKey(const Key('passport-saved')), findsNothing);
      final card = find.byKey(const Key('passport-cafes'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(find.text('1/2 · 50%'), findsOneWidget);
      await tester.tap(card);
      await tester.pumpAndSettle();
      final join = find.text('Join passport');
      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(store.joined, {'cafes'});
      expect(store.suggest, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Café stops'), findsOneWidget);
      await tester.ensureVisible(suggestions);
      await tester.pumpAndSettle();
      await tester.tap(suggestions);
      await tester.pumpAndSettle();
      expect(store.suggest, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('create and leave a named passport at double text size', (
    tester,
  ) async {
    final store = _Store();
    final catalogue = PassportCatalogue(
      store: store,
      everyday: const BikerPlaceCatalogue(places: places),
      archive: BikerPlaceCatalogue.empty,
      discovery: const MotorcycleDiscoveryCatalogue([]),
      personal: const [],
    );
    await showSmall(
      tester,
      PassportScreen(catalogue: catalogue, unit: DistanceUnit.kilometres),
    );
    await tester.tap(find.byTooltip('New passport'));
    await tester.pumpAndSettle();
    const title = 'Sunday rides around the north coast and old harbours';
    await tester.enterText(find.byType(TextField).first, title);
    await tester.pumpAndSettle();
    final choice = find.text(places.first.name);
    await tester.scrollUntilVisible(
      choice,
      180,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save passport (1)'));
    await tester.pumpAndSettle();
    final own = store.custom.values.single;
    expect(own.name, title);
    expect(own.stops, [places.first]);
    expect(store.joined, {own.id});
    await tester.pageBack();
    await tester.pumpAndSettle();
    final card = find.byKey(Key('passport-${own.id}'));
    final before = tester.getSemantics(card).label;
    expect(before, contains(title));
    expect(before, contains('Joined'));
    await tester.tap(card);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave passport'));
    await tester.pumpAndSettle();
    expect(store.joined, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final after = tester.getSemantics(card).label;
    expect(after, contains(title));
    expect(after, contains('Not joined'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long journal keeps its close button in reach', (tester) async {
    final store = _Store();
    store.visits['a'] = [for (var i = 20; i >= 10; i--) '2026-06-$i'];
    await showSmall(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => visitHistory(context, store, places.first),
            child: const Text('Visits'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Visits'));
    await tester.pumpAndSettle();
    final close = find.byKey(const Key('sheet-close-button'));
    final location = tester.getCenter(close);
    await tester.drag(find.byType(ListView), const Offset(0, -820));
    await tester.pumpAndSettle();
    expect(tester.getCenter(close), location);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('at double text size the road time and controls fit $size', (
      tester,
    ) async {
      final router = _Router();
      final passport = RidePassport(
        id: 'p',
        name: 'Summer café challenge on the south coast',
        stops: places,
      );
      var dismissed = false;
      BikerPlace? plan;
      await showSmall(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: PassportSuggestion(
              targets: [for (final p in places) PassportTarget(passport, p)],
              origin: origin,
              routing: router,
              unit: DistanceUnit.kilometres,
              onDismiss: () => dismissed = true,
              onPlan: (stop) => plan = stop,
            ),
          ),
        ),
        size: size,
      );
      final time = find.textContaining('1 h 15 min one way');
      expect(tester.widget<Text>(time).maxLines, isNull);
      expect(tester.getBottomLeft(time).dy, lessThan(size.height - 80));
      expect(router.requests, [
        [origin, places.first.point],
      ]);
      await tester.tap(find.byTooltip('Another stop'));
      await tester.pumpAndSettle();
      expect(router.requests.last, [origin, places.last.point]);
      await tester.tap(find.byKey(const Key('passport-suggestion')));
      expect(plan, places.last);
      await tester.tap(find.byTooltip('Dismiss suggestion'));
      expect(dismissed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
