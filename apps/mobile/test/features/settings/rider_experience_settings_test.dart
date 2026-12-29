import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/controllers/spoken_guidance_controller.dart';
import 'package:ride_relay/features/settings/regional_offline_packs_sheet.dart';
import 'package:ride_relay/features/settings/rider_profile_sheet.dart';
import 'package:ride_relay/features/settings/unit_settings_sheet.dart';
import 'package:ride_relay/services/auto_ride_recorder_policy.dart';
import 'package:ride_relay/services/crash_detection_service.dart';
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
        'Optional. Stored on this phone; shared only as a range number inside a group ride so the group plans fuel stops for the shortest tank.',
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

  testWidgets('regional offline packs list touring regions and queue a pack', (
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
      find.textContaining('Offline corridor downloads are live now'),
      findsWidgets,
    );
    expect(find.textContaining('Valhalla cut-over'), findsWidgets);

    final queue = find.byKey(const Key('regional-pack-action-uk-ireland'));
    await tester.ensureVisible(queue);
    await tester.tap(queue);
    await tester.pumpAndSettle();

    expect(await RegionalOfflinePackSelection.load(), {'uk-ireland'});
    expect(find.text('Queued · tap to remove'), findsOneWidget);
  });

  testWidgets('settings wires rider experience controls and keeps defaults off', (
    tester,
  ) async {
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

    expect(find.text('Helmet & handlebar'), findsOneWidget);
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
    expect(find.byKey(const Key('crash-detection-toggle')), findsOneWidget);
    expect(find.byKey(const Key('auto-record-rides-toggle')), findsOneWidget);
    expect(
      find.byKey(const Key('open-regional-offline-packs')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Alerts your group Leader & TEC via SOS after a 30-second countdown. Does not call 999/112/911 automatically.',
      ),
      findsOneWidget,
    );

    final crash = tester.widget<SwitchListTile>(
      find.byKey(const Key('crash-detection-toggle')),
    );
    final autoRecord = tester.widget<SwitchListTile>(
      find.byKey(const Key('auto-record-rides-toggle')),
    );
    expect(crash.value, isFalse);
    expect(autoRecord.value, isFalse);

    await tester.ensureVisible(find.byKey(const Key('crash-detection-toggle')));
    await tester.tap(find.byKey(const Key('crash-detection-toggle')));
    await tester.pumpAndSettle();
    expect((await CrashDetectionPreferences.load()).enabled, isTrue);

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
    expect(find.textContaining('Helmet audio check ready'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('open-regional-offline-packs')),
    );
    await tester.tap(find.byKey(const Key('open-regional-offline-packs')));
    await tester.pumpAndSettle();
    expect(find.text('UK & Ireland'), findsOneWidget);
  });

  testWidgets(
    'test helmet audio speaks through spoken guidance when supplied',
    (tester) async {
      final engine = _RecordingEngine();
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

      await tester.ensureVisible(
        find.byKey(const Key('test-helmet-audio-button')),
      );
      await tester.tap(find.byKey(const Key('test-helmet-audio-button')));
      await tester.pumpAndSettle();

      expect(engine.spoken, [IntercomAudioDiagnostics.testPromptText]);
      expect(find.text('Playing the helmet audio check.'), findsOneWidget);
    },
  );
}

class _RecordingEngine implements SpokenGuidanceEngine {
  final spoken = <String>[];

  @override
  Future<void> configure() async {}

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async => spoken.add(phrase);

  @override
  Future<void> stop() async {}
}
