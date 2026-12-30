import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/intercom_audio_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ducks by default and leaves the headset workarounds off', () async {
    final preferences = await IntercomAudioPreferences.load();
    expect(preferences.duckBackgroundAudio, isTrue);
    expect(preferences.hfpPreambleEnabled, isFalse);
    expect(preferences.preambleMilliseconds, 450);
    expect(preferences.bluetoothScoFallback, isFalse);
    expect(preferences.leadInDuration, Duration.zero);
  });

  test('every choice survives a restart', () async {
    final preferences = await IntercomAudioPreferences.load();
    var notifications = 0;
    preferences.addListener(() => notifications++);
    await preferences.setDuckBackgroundAudio(false);
    await preferences.setHfpPreambleEnabled(true);
    await preferences.setPreambleMilliseconds(520);
    await preferences.setBluetoothScoFallback(true);
    await preferences.setBluetoothScoFallback(true);
    expect(notifications, 4);

    final restored = await IntercomAudioPreferences.load();
    expect(restored.duckBackgroundAudio, isFalse);
    expect(restored.hfpPreambleEnabled, isTrue);
    expect(restored.bluetoothScoFallback, isTrue);
    expect(restored.leadInDuration, const Duration(milliseconds: 520));
  });

  test('the lead-in stays between 350 and 600 ms, stored or set', () async {
    SharedPreferences.setMockInitialValues({
      IntercomAudioPreferences.preambleMillisecondsKey: 9000,
    });
    final preferences = await IntercomAudioPreferences.load();
    expect(preferences.preambleMilliseconds, 600);
    await preferences.setPreambleMilliseconds(10);
    expect(preferences.preambleMilliseconds, 350);
  });

  test('prepares one clean line and never adds to the words', () {
    final preferences = IntercomAudioPreferences.inMemory(
      hfpPreambleEnabled: true,
    );
    expect(
      preferences.prepareSpokenText('  Turn left\n in 200  metres. '),
      'Turn left in 200 metres.',
    );
    expect(preferences.prepareSpokenText(' \n '), isEmpty);
    expect(
      preferences.prepareSpokenText(IntercomAudioDiagnostics.testPromptText),
      'Tail End Charlie helmet audio check. Turn left in 200 metres.',
    );
  });
}
