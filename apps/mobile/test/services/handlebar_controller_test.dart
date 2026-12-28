import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/handlebar_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('HandlebarKeyMapper', () {
    HandlebarAction? resolve(
      LogicalKeyboardKey key,
      HandlebarControllerPreset preset,
    ) => HandlebarKeyMapper.resolve(key, preset);

    test('the arrows pan on a standard controller and zoom a WunderLINQ', () {
      expect(
        resolve(
          LogicalKeyboardKey.arrowUp,
          HandlebarControllerPreset.standardHid,
        ),
        HandlebarAction.panNorth,
      );
      expect(
        resolve(
          LogicalKeyboardKey.arrowUp,
          HandlebarControllerPreset.wunderlinq,
        ),
        HandlebarAction.zoomIn,
      );
    });

    test('escape means something different on each controller', () {
      const escape = LogicalKeyboardKey.escape;
      expect(
        resolve(escape, HandlebarControllerPreset.standardHid),
        HandlebarAction.acknowledgeAlert,
      );
      expect(
        resolve(escape, HandlebarControllerPreset.carpeIter),
        HandlebarAction.zoomOut,
      );
      expect(resolve(escape, HandlebarControllerPreset.wunderlinq), isNull);
    });

    test('a standard controller can reach every action', () {
      final reached = {
        for (final key in LogicalKeyboardKey.knownLogicalKeys)
          ?resolve(key, HandlebarControllerPreset.standardHid),
      };
      expect(reached, HandlebarAction.values.toSet());
    });

    test('no preset takes the volume keys, and disabled takes nothing', () {
      for (final preset in HandlebarControllerPreset.values) {
        expect(resolve(LogicalKeyboardKey.audioVolumeUp, preset), isNull);
        expect(resolve(LogicalKeyboardKey.audioVolumeDown, preset), isNull);
      }
      for (final key in LogicalKeyboardKey.knownLogicalKeys) {
        expect(resolve(key, HandlebarControllerPreset.disabled), isNull);
      }
    });
  });

  group('HandlebarControllerPreferences', () {
    test('starts on the standard preset and remembers a change', () async {
      final preferences = await HandlebarControllerPreferences.load();
      expect(preferences.preset, HandlebarControllerPreset.standardHid);
      expect(preferences.enabled, isTrue);

      var notifications = 0;
      preferences.addListener(() => notifications++);
      await preferences.setPreset(HandlebarControllerPreset.disabled);
      await preferences.setPreset(HandlebarControllerPreset.disabled);
      expect(notifications, 1);

      final restored = await HandlebarControllerPreferences.load();
      expect(restored.preset, HandlebarControllerPreset.disabled);
      expect(restored.enabled, isFalse);
    });

    test('a preset this build does not know falls back', () async {
      SharedPreferences.setMockInitialValues({
        HandlebarControllerPreferences.preferenceKey: 'from_the_future',
      });
      final preferences = await HandlebarControllerPreferences.load();
      expect(preferences.preset, HandlebarControllerPreset.standardHid);
    });
  });

  group('HandlebarInputScope', () {
    late List<HandlebarAction> actions;
    late HandlebarControllerPreferences preferences;

    setUp(() {
      actions = [];
      preferences = HandlebarControllerPreferences.inMemory();
    });

    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HandlebarInputScope(
            preferences: preferences,
            onAction: actions.add,
            child: child,
          ),
        ),
      ),
    );

    testWidgets('dispatches a press once and reads the preset live', (
      tester,
    ) async {
      await pump(tester, const SizedBox());
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(actions, [HandlebarAction.panNorth]);

      await preferences.setPreset(HandlebarControllerPreset.wunderlinq);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(actions, [HandlebarAction.panNorth, HandlebarAction.zoomIn]);

      await preferences.setPreset(HandlebarControllerPreset.disabled);
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyH), isFalse);
      expect(actions, hasLength(2));
    });

    testWidgets('holding repeats zoom but not a hazard report', (tester) async {
      await pump(tester, const SizedBox());
      for (final key in [LogicalKeyboardKey.f6, LogicalKeyboardKey.keyH]) {
        await tester.sendKeyDownEvent(key);
        await tester.sendKeyRepeatEvent(key);
        await tester.sendKeyUpEvent(key);
      }
      expect(actions, [
        HandlebarAction.zoomIn,
        HandlebarAction.zoomIn,
        HandlebarAction.reportHazard,
      ]);
    });

    testWidgets('leaves keyboard shortcuts alone', (tester) async {
      await pump(tester, const SizedBox());
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(actions, isEmpty);
    });

    testWidgets('ignores typing, then works again when the field closes', (
      tester,
    ) async {
      await pump(tester, const TextField());
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(actions, isEmpty);

      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      expect(actions, [HandlebarAction.reportHazard]);
    });

    testWidgets('enter still presses a button that has the focus', (
      tester,
    ) async {
      var pressed = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await pump(
        tester,
        TextButton(
          focusNode: focus,
          onPressed: () => pressed++,
          child: const Text('Go'),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(pressed, 1);
      expect(actions, isEmpty);
    });

    testWidgets('a dialog keeps the keys to itself until it closes', (
      tester,
    ) async {
      await pump(tester, const SizedBox(key: Key('map')));
      showDialog<void>(
        context: tester.element(find.byKey(const Key('map'))),
        builder: (_) => const AlertDialog(title: Text('Dialog')),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      expect(actions, isEmpty);

      Navigator.of(tester.element(find.text('Dialog'))).pop();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      expect(actions, [HandlebarAction.reportHazard]);
    });
  });
}
