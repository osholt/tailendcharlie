import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/controllers/spoken_guidance_controller.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/features/settings/regional_offline_packs_sheet.dart';
import 'package:ride_relay/features/settings/rider_experience_settings_section.dart';
import 'package:ride_relay/features/settings/rider_profile_sheet.dart';
import 'package:ride_relay/features/settings/unit_settings_sheet.dart';
import 'package:ride_relay/services/auto_ride_recorder_policy.dart';
import 'package:ride_relay/services/group_tank_range.dart';
import 'package:ride_relay/services/handlebar_controller.dart';
import 'package:ride_relay/services/intercom_audio_policy.dart';
import 'package:ride_relay/services/spoken_audio_mode.dart';
import 'package:ride_relay/services/spoken_guidance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('rider profile stores and clears an optional tank range', (
    tester,
  ) async {
    final profile = await RiderProfileController.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en', 'GB'),
        home: Scaffold(
          body: RiderProfileSheet(
            riderProfile: profile,
            currentRideActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('rider-profile-tank-range-section')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Optional. Your typical range is shared with your group during live location sharing. Your reserve stays on this phone.',
      ),
      findsOneWidget,
    );

    final chip = find.byKey(const Key('rider-profile-tank-range-chip-160'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();

    final saved = await BikeFuelRangeProfile.load();
    expect(saved, isNotNull);
    expect(saved!.typicalRangeKm, closeTo(160 * 1.609344, 0.01));

    final clear = find.byKey(const Key('rider-profile-tank-range-clear'));
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(await BikeFuelRangeProfile.load(), isNull);
  });

  testWidgets('regional offline packs list touring regions and save one', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => RegionalOfflinePacksSheet.show(context),
              child: const Text('Open packs'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open packs'));
    await tester.pumpAndSettle();

    expect(find.text('Regional offline packs'), findsOneWidget);
    expect(find.text('UK & Ireland'), findsOneWidget);
    expect(find.text('Scottish Highlands & NC500'), findsOneWidget);
    expect(find.textContaining('Alps'), findsOneWidget);
    expect(find.textContaining('Pyrenees'), findsOneWidget);
    expect(find.text('Black Forest & Dolomites'), findsOneWidget);
    expect(find.text('Colorado Rockies'), findsOneWidget);
    expect(find.text('Pacific Coast & Sierra'), findsOneWidget);
    expect(find.textContaining('GB · IE'), findsOneWidget);
    expect(
      find.textContaining('Corridor downloads work today'),
      findsOneWidget,
    );
    expect(find.textContaining('Valhalla'), findsNothing);
    expect(find.textContaining(' MB'), findsNothing);
    expect(find.textContaining(' GB'), findsNWidgets(7));
    expect(find.byType(FilledButton), findsNothing);

    final queue = find.byKey(const Key('regional-pack-action-uk-ireland'));
    await tester.ensureVisible(queue);
    await tester.tap(queue);
    await tester.pumpAndSettle();

    expect(await RegionalOfflinePackSelection.load(), {'uk-ireland'});
    expect(find.text('Saved for launch'), findsOneWidget);

    await tester.tap(queue);
    await tester.pumpAndSettle();
    expect(await RegionalOfflinePackSelection.load(), isEmpty);
  });

  test('pack sizes are always in gigabytes', () {
    expect(formatStorageMb(13959), '13.6 GB');
    expect(formatStorageMb(1024), '1.0 GB');
    expect(formatStorageMb(700), '0.7 GB');
    expect(formatStorageMb(20), 'under 0.1 GB');
  });

  testWidgets('a reserve as big as the tank is refused and not saved', (
    tester,
  ) async {
    final profile = await RiderProfileController.load();
    await profile.save(
      displayName: 'Oliver',
      motorcycleStyle: profile.motorcycleStyle,
      riderColor: profile.riderColor,
    );
    final units = DistanceUnitController.forLocale(const Locale('en', 'GB'));
    addTearDown(units.dispose);
    addTearDown(profile.dispose);
    await const BikeFuelRangeProfile(
      typicalRangeKm: 160 * 1.609344,
      reserveWarningKm: 24 * 1.609344,
    ).save();
    await (await DistanceUnitController.load(
      locale: const Locale('en', 'GB'),
    )).setUnit(DistanceUnit.miles);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiderProfileSheet(
            riderProfile: profile,
            currentRideActive: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final reserve = find.byKey(const Key('rider-profile-tank-reserve-field'));
    final save = find.byKey(const Key('save-rider-profile'));
    await tester.ensureVisible(reserve);
    await tester.enterText(reserve, '500');
    await tester.pumpAndSettle();
    const error = 'Reserve must be less than your 160 mi range.';
    expect(find.text(error), findsOneWidget);

    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byType(RiderProfileSheet), findsOneWidget);
    expect(
      (await BikeFuelRangeProfile.load())!.reserveWarningKm,
      closeTo(24 * 1.609344, 0.01),
    );
    // The title stays put however far the form is scrolled.
    expect(find.text('Your rider profile').hitTestable(), findsOneWidget);

    await tester.enterText(reserve, '30');
    await tester.pumpAndSettle();
    expect(find.text(error), findsNothing);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      (await BikeFuelRangeProfile.load())!.reserveWarningKm,
      closeTo(30 * 1.609344, 0.01),
    );
  });

  testWidgets('automatic recording is offered, and starts, in the unit shown', (
    tester,
  ) async {
    Future<void> show(DistanceUnit unit) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RiderExperienceSettingsSection(distanceUnit: unit),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<double> startsAfter() async =>
        (await AutoRideRecorderPreferences.load())
            .read()
            .minStartDistanceMeters;

    await show(DistanceUnit.miles);
    expect(find.text('Auto-record rides over 1 mi'), findsOneWidget);
    final toggle = find.byKey(const Key('auto-record-rides-toggle'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(await startsAfter(), closeTo(1609.344, 0.001));

    await show(DistanceUnit.kilometres);
    expect(find.text('Auto-record rides over 1 km'), findsOneWidget);
    expect(await startsAfter(), 1000);
  });

  testWidgets('Android does not offer audio choices it cannot honour', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: RiderExperienceSettingsSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Helmet & handlebar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('intercom-duck-toggle')), findsNothing);
    expect(find.byKey(const Key('intercom-sco-fallback-toggle')), findsNothing);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const Key('intercom-hfp-preamble-toggle')),
          )
          .onChanged,
      isNotNull,
    );
  });

  testWidgets(
    'settings wires rider experience controls and keeps defaults off',
    (tester) async {
      const speech = MethodChannel('flutter_tts');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        speech,
        (call) async => throw PlatformException(code: 'no-speech-engine'),
      );
      addTearDown(() => messenger.setMockMethodCallHandler(speech, null));
      final mapStyle = await MapStyleModeController.load();
      final riderProfile = await RiderProfileController.load();
      final speedLimit = SpeedLimitDisplayController.inMemory();
      addTearDown(mapStyle.dispose);
      addTearDown(riderProfile.dispose);
      addTearDown(speedLimit.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UnitSettingsSheet(
              controller: DistanceUnitController.forLocale(
                const Locale('en', 'GB'),
              ),
              mapStyleMode: mapStyle,
              riderProfile: riderProfile,
              speedLimitDisplay: speedLimit,
              embedded: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final headset = find.text('Helmet & handlebar');
      expect(headset, findsOneWidget);
      expect(
        find.byKey(const Key('handlebar-controller-preset')),
        findsNothing,
      );
      await tester.ensureVisible(headset);
      await tester.tap(headset);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('handlebar-controller-preset')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('intercom-duck-toggle')), findsOneWidget);
      expect(
        find.byKey(const Key('intercom-hfp-preamble-toggle')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('test-helmet-audio-button')), findsOneWidget);
      expect(find.byKey(const Key('crash-detection-toggle')), findsNothing);
      expect(find.byKey(const Key('auto-record-rides-toggle')), findsOneWidget);
      expect(
        find.byKey(const Key('open-regional-offline-packs')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Automatic crash detection is unavailable. Use SOS to send an alert manually.',
        ),
        findsOneWidget,
      );
      expect(find.text('Map layers'), findsOneWidget);
      expect(
        tester
            .widgetList<SegmentedButton<Object?>>(
              find.byWidgetPredicate((widget) => widget is SegmentedButton),
            )
            .every((button) => !button.showSelectedIcon),
        isTrue,
      );

      final autoRecord = tester.widget<SwitchListTile>(
        find.byKey(const Key('auto-record-rides-toggle')),
      );
      expect(autoRecord.value, isFalse);

      await tester.ensureVisible(
        find.byKey(const Key('auto-record-rides-toggle')),
      );
      await tester.tap(find.byKey(const Key('auto-record-rides-toggle')));
      await tester.pumpAndSettle();
      expect((await AutoRideRecorderPreferences.load()).read().enabled, isTrue);

      await tester.ensureVisible(
        find.byKey(const Key('handlebar-controller-preset')),
      );
      await tester.tap(find.byKey(const Key('handlebar-controller-preset')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WunderLINQ').last);
      await tester.pumpAndSettle();
      expect(
        (await HandlebarControllerPreferences.load()).preset,
        HandlebarControllerPreset.wunderlinq,
      );

      await tester.ensureVisible(find.byKey(const Key('intercom-duck-toggle')));
      await tester.tap(find.byKey(const Key('intercom-duck-toggle')));
      await tester.pumpAndSettle();
      expect(
        (await IntercomAudioPreferences.load()).duckBackgroundAudio,
        isFalse,
      );

      await tester.ensureVisible(
        find.byKey(const Key('test-helmet-audio-button')),
      );
      await tester.tap(find.byKey(const Key('test-helmet-audio-button')));
      await tester.pumpAndSettle();
      // The phone's speech engine fails, and the app says so.
      expect(find.text('Could not play audio on this phone.'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('open-regional-offline-packs')),
      );
      await tester.tap(find.byKey(const Key('open-regional-offline-packs')));
      await tester.pumpAndSettle();
      expect(find.text('UK & Ireland'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'test helmet audio speaks through spoken guidance when supplied',
    (tester) async {
      final engine = _RecordingEngine()..finished = Completer<void>();
      final spoken = SpokenGuidanceController.inMemory(engine: () => engine);
      final mapStyle = await MapStyleModeController.load();
      final riderProfile = await RiderProfileController.load();
      final speedLimit = SpeedLimitDisplayController.inMemory();
      addTearDown(spoken.dispose);
      addTearDown(mapStyle.dispose);
      addTearDown(riderProfile.dispose);
      addTearDown(speedLimit.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UnitSettingsSheet(
              controller: DistanceUnitController.forLocale(
                const Locale('en', 'GB'),
              ),
              mapStyleMode: mapStyle,
              riderProfile: riderProfile,
              speedLimitDisplay: speedLimit,
              spokenGuidance: spoken,
              embedded: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final headset = find.text('Helmet & handlebar');
      await tester.ensureVisible(headset);
      await tester.tap(headset);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('test-helmet-audio-button')),
      );
      await tester.tap(find.byKey(const Key('test-helmet-audio-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Said while the check is still playing, not once it is over.
      expect(engine.spoken, [IntercomAudioDiagnostics.testPromptText]);
      expect(find.text('Playing helmet audio check…'), findsOneWidget);

      engine.finished!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not play audio'), findsNothing);
    },
  );
}

class _RecordingEngine implements SpokenGuidanceEngine {
  final spoken = <String>[];
  Completer<void>? finished;

  @override
  Future<void> configure() async {}

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    spoken.add(phrase);
    await finished?.future;
  }

  @override
  Future<void> stop() async {}
}
