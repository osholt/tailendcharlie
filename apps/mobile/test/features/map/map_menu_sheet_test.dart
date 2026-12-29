import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/features/map/map_menu_sheet.dart';

void main() {
  testWidgets('unified menu groups entries into cards with glove-sized rows', (
    tester,
  ) async {
    var tapped = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: tecTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showMapMenuSheet(
                context,
                sections: [
                  (
                    'Plan & places',
                    [
                      MapMenuEntry(
                        key: const Key('menu-plan'),
                        icon: Icons.loop_rounded,
                        label: 'Create a circular ride',
                        onSelected: () => tapped = 'circular',
                      ),
                      MapMenuEntry(
                        key: const Key('menu-places'),
                        icon: Icons.bookmarks_outlined,
                        label: 'My places',
                        onSelected: () => tapped = 'places',
                      ),
                    ],
                  ),
                  (
                    'App',
                    [
                      MapMenuEntry(
                        key: const Key('menu-settings'),
                        icon: Icons.settings_outlined,
                        label: 'Settings',
                        selected: true,
                        onSelected: () => tapped = 'settings',
                      ),
                    ],
                  ),
                ],
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('map-menu-sheet')), findsOneWidget);
    expect(find.text('Plan & places'), findsOneWidget);
    expect(find.text('App'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('menu-plan'))).height,
      greaterThanOrEqualTo(TecSize.control),
    );
    expect(
      tester.getSize(find.byKey(const Key('menu-settings'))).height,
      greaterThanOrEqualTo(TecSize.control),
    );

    // Where the rider is now, in the text colour. The brand orange is for what
    // can be pressed.
    final icons = tester.widgetList<Icon>(
      find.descendant(
        of: find.byKey(const Key('menu-settings')),
        matching: find.byType(Icon),
      ),
    );
    expect(icons.map((icon) => icon.color).toSet(), {TecColors.text});

    await tester.tap(find.byKey(const Key('menu-places')));
    await tester.pumpAndSettle();

    expect(tapped, 'places');
    expect(find.byKey(const Key('map-menu-sheet')), findsNothing);
  });

  testWidgets(
    'live keepOpen entries update in place without closing the menu',
    (tester) async {
      final mode = ValueNotifier<String>('Muted');
      addTearDown(mode.dispose);
      var left = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: tecTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showMapMenuSheet(
                  context,
                  listenable: mode,
                  sectionsBuilder: () => [
                    (
                      'Live controls',
                      [
                        MapMenuEntry(
                          key: const Key('ride-menu-voice'),
                          icon: Icons.volume_off_rounded,
                          label: mode.value,
                          subtitle: 'Tap to cycle voice mode',
                          keepOpen: true,
                          onSelected: () => mode.value = 'Voice on',
                        ),
                      ],
                    ),
                    (
                      null,
                      [
                        MapMenuEntry(
                          key: const Key('ride-menu-leave'),
                          icon: Icons.logout_rounded,
                          iconColor: TecColors.dangerText,
                          labelColor: TecColors.dangerText,
                          label: 'Leave ride',
                          onSelected: () => left = true,
                        ),
                      ],
                    ),
                  ],
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Muted'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ride-menu-voice')));
      await tester.pumpAndSettle();

      // Still open and updated live in place.
      expect(find.byKey(const Key('map-menu-sheet')), findsOneWidget);
      expect(find.text('Voice on'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ride-menu-leave')));
      await tester.pumpAndSettle();

      expect(left, isTrue);
      expect(find.byKey(const Key('map-menu-sheet')), findsNothing);
    },
  );
}
