import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/features/map/rain_lock_overlay.dart';
import 'package:ride_relay/services/rain_lock_controller.dart';

void main() {
  group('RainLockController', () {
    test('locks, unlocks and toggles, telling listeners only of changes', () {
      final controller = RainLockController();
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);
      expect(controller.locked, isFalse);
      controller
        ..lock()
        ..lock();
      expect(controller.locked, isTrue);
      controller.unlock();
      expect(controller.locked, isFalse);
      controller.toggle();
      expect(controller.locked, isTrue);
      expect(notifications, 3);
    });

    test('the end of a ride unlocks only when asked to', () {
      final unlocks = RainLockController()..lock();
      final stays = RainLockController(unlockWhenRideEnds: false)..lock();
      addTearDown(unlocks.dispose);
      addTearDown(stays.dispose);
      unlocks.handleRideEnded();
      stays.handleRideEnded();
      expect(unlocks.locked, isFalse);
      expect(stays.locked, isTrue);
    });
  });

  group('RainLockOverlay', () {
    late RainLockController controller;
    late int mapTaps;
    late int mapPans;
    late int sosTaps;

    setUp(() {
      controller = RainLockController();
      mapTaps = mapPans = sosTaps = 0;
    });
    tearDown(() => controller.dispose());

    const pill = Key('rain-lock-pill');

    Widget map() => GestureDetector(
      key: const Key('map'),
      behavior: HitTestBehavior.opaque,
      onTap: () => mapTaps++,
      onPanStart: (_) => mapPans++,
    );

    Widget sos({Key? key}) => FilledButton(
      key: key,
      onPressed: () => sosTaps++,
      child: const Text('SOS'),
    );

    Future<void> pump(WidgetTester tester, Widget overlay) =>
        tester.pumpWidget(MaterialApp(theme: tecTheme(), home: overlay));

    double progress(WidgetTester tester) => tester
        .widget<FractionallySizedBox>(
          find.byKey(const Key('rain-lock-progress')),
        )
        .widthFactor!;

    testWidgets('only takes touches from the map while locked', (tester) async {
      await pump(tester, RainLockOverlay(controller: controller, child: map()));
      expect(find.byKey(pill), findsNothing);
      await tester.tapAt(const Offset(40, 40));
      expect(mapTaps, 1);

      controller.lock();
      await tester.pump();
      expect(find.text('Rain lock · Hold 1.5 s to unlock'), findsOneWidget);
      expect(tester.getSize(find.byKey(pill)).height, TecSize.control);
      await tester.tapAt(const Offset(40, 40));
      await tester.dragFrom(const Offset(40, 40), const Offset(120, 90));
      expect(mapTaps, 1);
      expect(mapPans, 0);
      expect(controller.locked, isTrue);
    });

    testWidgets('a 1.5 second hold unlocks and gives the map back', (
      tester,
    ) async {
      controller.lock();
      await pump(tester, RainLockOverlay(controller: controller, child: map()));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(pill)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(progress(tester), closeTo(0.5, 0.01));
      await tester.pump(const Duration(milliseconds: 700));
      expect(controller.locked, isTrue);
      await tester.pump(const Duration(milliseconds: 60));
      expect(controller.locked, isFalse);
      await tester.pump();
      expect(find.byKey(pill), findsNothing);
      await gesture.moveBy(const Offset(10, 0));
      await gesture.up();
      await tester.tapAt(const Offset(40, 40));
      expect(mapTaps, 1);
    });

    testWidgets('letting go or sliding off starts the hold again', (
      tester,
    ) async {
      controller.lock();
      await pump(tester, RainLockOverlay(controller: controller));
      final centre = tester.getCenter(find.byKey(pill));

      var gesture = await tester.startGesture(centre);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await gesture.up();
      await tester.pump();
      expect(progress(tester), 0);

      gesture = await tester.startGesture(centre);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      expect(controller.locked, isTrue);
      await gesture.moveTo(const Offset(5, 5));
      await tester.pump(const Duration(seconds: 3));
      expect(progress(tester), 0);
      expect(controller.locked, isTrue);
      await gesture.up();
    });

    testWidgets('the hold is as long when animations are reduced', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      controller.lock();
      await pump(tester, RainLockOverlay(controller: controller));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(pill)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      expect(controller.locked, isTrue);
      await gesture.up();
    });

    testWidgets('an SOS button in the slot is one tap, locked or not', (
      tester,
    ) async {
      await pump(
        tester,
        RainLockOverlay(controller: controller, sosButton: sos(), child: map()),
      );
      final before = tester.getRect(find.text('SOS'));
      controller.lock();
      await tester.pump();
      expect(tester.getRect(find.text('SOS')), before);
      await tester.tap(find.text('SOS'));
      expect(sosTaps, 1);
      expect(mapTaps, 0);
    });

    testWidgets('SOS underneath is one tap by key, even under the pill', (
      tester,
    ) async {
      final sosKey = GlobalKey();
      controller.lock();
      Widget screen(Alignment alignment) => Stack(
        fit: StackFit.expand,
        children: [
          map(),
          Align(
            alignment: alignment,
            child: sos(key: sosKey),
          ),
          RainLockOverlay(controller: controller, sosKey: sosKey),
        ],
      );
      await pump(tester, screen(Alignment.center));
      await tester.tapAt(tester.getCenter(find.byKey(sosKey)));
      expect(sosTaps, 1);

      // It moves, as it does when the phone is turned, and is still found.
      await pump(tester, screen(Alignment.bottomLeft));
      await tester.tapAt(tester.getCenter(find.byKey(sosKey)));
      expect(sosTaps, 2);
      await tester.tapAt(const Offset(40, 40));
      expect(mapTaps, 0);
    });

    testWidgets('the exclusion rectangle lets through that area and no more', (
      tester,
    ) async {
      controller.lock();
      await pump(
        tester,
        RainLockOverlay(
          controller: controller,
          sosExclusionRect: const Rect.fromLTWH(0, 0, 100, 100),
          child: map(),
        ),
      );
      await tester.tapAt(const Offset(50, 50));
      expect(mapTaps, 1);
      await tester.tapAt(const Offset(150, 50));
      expect(mapTaps, 1);
    });

    testWidgets('fits a narrow screen with large type', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      controller.lock();
      await pump(tester, RainLockOverlay(controller: controller));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byKey(pill)).width, lessThanOrEqualTo(296));
    });
  });
}
