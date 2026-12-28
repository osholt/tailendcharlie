import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/features/ride/crash_countdown_dialog.dart';

void main() {
  late int cancels;
  late int escalations;
  late CrashCountdownOutcome? outcome;
  late bool closed;

  setUp(() {
    cancels = escalations = 0;
    outcome = null;
    closed = false;
  });

  Future<void> open(
    WidgetTester tester, {
    List<String> recipients = const [],
    bool sharesIceDetails = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: tecTheme(),
        home: const Scaffold(body: Text('Map')),
      ),
    );
    CrashCountdownDialog.show(
      tester.element(find.text('Map')),
      recipients: recipients,
      sharesIceDetails: sharesIceDetails,
      onCancel: () => cancels++,
      onEscalate: () => escalations++,
    ).then((value) {
      outcome = value;
      closed = true;
    });
    // Not pumpAndSettle, which would run the countdown.
    await tester.pump();
  }

  final cancel = find.byKey(const Key('crash-cancel'));
  final sendNow = find.byKey(const Key('crash-send-now'));

  testWidgets('counts down from 30 with a glove-sized cancel', (tester) async {
    await open(tester);
    expect(find.text('30'), findsOneWidget);
    expect(find.text("I'm OK — cancel"), findsOneWidget);
    expect(tester.getSize(cancel).height, TecSize.riding);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('29'), findsOneWidget);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });

  testWidgets('cancelling closes it and never escalates', (tester) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 29));
    await tester.tap(cancel);
    await tester.pump(const Duration(minutes: 1));
    expect((cancels, escalations), (1, 0));
    expect(outcome, CrashCountdownOutcome.cancelled);
    expect(find.byType(CrashCountdownDialog), findsNothing);
  });

  testWidgets('escalates by itself at zero, once', (tester) async {
    await open(tester);
    for (var second = 0; second < 29; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('1'), findsOneWidget);
    expect(escalations, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(escalations, 1);
    await tester.pump(const Duration(minutes: 1));
    expect((cancels, escalations), (0, 1));
    expect(outcome, CrashCountdownOutcome.escalated);
  });

  testWidgets('"Send SOS now" escalates at once, and only once', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(sendNow);
    await tester.pump(const Duration(minutes: 1));
    expect((cancels, escalations), (0, 1));
    expect(outcome, CrashCountdownOutcome.escalated);
  });

  testWidgets('back and a tap outside do not dismiss it', (tester) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(2, 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CrashCountdownDialog), findsOneWidget);
    expect(closed, isFalse);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });

  testWidgets('running out under another dialog closes only itself', (
    tester,
  ) async {
    await open(tester);
    showDialog<void>(
      context: tester.element(find.text('Map')),
      builder: (_) => const AlertDialog(title: Text('Something else')),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(escalations, 1);
    expect(find.byType(CrashCountdownDialog), findsNothing);
    expect(find.text('Something else'), findsOneWidget);
  });

  testWidgets('says who is told, and whether ICE details go with it', (
    tester,
  ) async {
    await open(
      tester,
      recipients: ['Sam (Leader)', 'Alex (TEC)'],
      sharesIceDetails: true,
    );
    expect(
      find.textContaining('details goes to Sam (Leader) and Alex (TEC).'),
      findsOneWidget,
    );
    expect(
      find.textContaining('does not call the emergency services'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    await open(tester);
    expect(find.textContaining('goes to the ride group.'), findsOneWidget);
    expect(find.textContaining('are not included'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });

  testWidgets('both buttons stay on a small sideways phone with large type', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(568, 320)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, recipients: ['Sam (Leader)', 'Alex (TEC)']);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(cancel.hitTestable(), findsOneWidget);
    expect(sendNow.hitTestable(), findsOneWidget);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });
}
