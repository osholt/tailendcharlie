import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/features/map/ride_dock.dart';

/// The turn card, the alerts and the dock share one column with the group
/// overview beside it, and the overview is the only one that can wait.
void main() {
  Future<void> pump(WidgetTester tester, {required double alerts}) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 351,
              height: 600,
              child: RideHudLayout(
                top: const SizedBox(key: Key('top'), height: 180),
                alerts: alerts == 0
                    ? null
                    : SizedBox(key: const Key('alerts'), height: alerts),
                trailingAside: const SizedBox(
                  key: Key('overview'),
                  width: 116,
                  height: 128,
                ),
                dock: const SizedBox(key: Key('dock'), height: 144),
              ),
            ),
          ),
        ),
      );

  Rect rect(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key(key), skipOffstage: false));

  testWidgets('the group overview stands on the dock when there is room', (
    tester,
  ) async {
    await pump(tester, alerts: 0);
    final overview = rect(tester, 'overview');
    expect(overview.bottom, rect(tester, 'dock').top - 8);
    expect(overview.right, 351);
  });

  testWidgets('it stands on the alerts when they leave it room', (
    tester,
  ) async {
    await pump(tester, alerts: 72);
    final overview = rect(tester, 'overview');
    expect(overview.bottom, lessThanOrEqualTo(rect(tester, 'alerts').top));
    expect(overview.top, greaterThan(rect(tester, 'top').bottom));
  });

  testWidgets('it leaves the screen rather than cover the turn', (
    tester,
  ) async {
    await pump(tester, alerts: 200);
    expect(rect(tester, 'overview').bottom, lessThanOrEqualTo(0));
    // The turn, the alerts and the dock are all still there, in that order.
    expect(
      rect(tester, 'top').bottom,
      lessThanOrEqualTo(rect(tester, 'alerts').top),
    );
    expect(
      rect(tester, 'alerts').bottom,
      lessThanOrEqualTo(rect(tester, 'dock').top),
    );

    await pump(tester, alerts: 0);
    expect(rect(tester, 'overview').top, greaterThan(0));
  });
}
