import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How spoken guidance should treat a helmet intercom.
class IntercomAudioPreferences extends ChangeNotifier {
  IntercomAudioPreferences._(
    this._preferences, {
    required this._duckBackgroundAudio,
    required this._hfpPreambleEnabled,
    required this._preambleMilliseconds,
    required this._bluetoothScoFallback,
  });

  factory IntercomAudioPreferences.inMemory({
    bool duckBackgroundAudio = defaultDuckBackgroundAudio,
    bool hfpPreambleEnabled = defaultHfpPreambleEnabled,
    int preambleMilliseconds = defaultPreambleMilliseconds,
    bool bluetoothScoFallback = defaultBluetoothScoFallback,
  }) => IntercomAudioPreferences._(
    null,
    duckBackgroundAudio: duckBackgroundAudio,
    hfpPreambleEnabled: hfpPreambleEnabled,
    preambleMilliseconds: _clampPreamble(preambleMilliseconds),
    bluetoothScoFallback: bluetoothScoFallback,
  );

  static const duckBackgroundAudioKey = 'intercom_duck_background_audio_v1';
  static const hfpPreambleEnabledKey = 'intercom_hfp_preamble_enabled_v1';
  static const preambleMillisecondsKey = 'intercom_preamble_milliseconds_v1';
  static const bluetoothScoFallbackKey = 'intercom_bluetooth_sco_fallback_v1';

  static const defaultDuckBackgroundAudio = true;
  static const defaultHfpPreambleEnabled = false;
  static const defaultPreambleMilliseconds = 450;
  static const defaultBluetoothScoFallback = false;

  static const minimumPreambleMilliseconds = 350;
  static const maximumPreambleMilliseconds = 600;

  final SharedPreferences? _preferences;
  bool _duckBackgroundAudio;
  bool _hfpPreambleEnabled;
  int _preambleMilliseconds;
  bool _bluetoothScoFallback;

  /// Lower the music for a prompt rather than leave it at full volume.
  bool get duckBackgroundAudio => _duckBackgroundAudio;

  /// Wake the headset before speaking. Older Sena and Cardo units open their
  /// hands-free channel on the first sound and lose the first syllable.
  bool get hfpPreambleEnabled => _hfpPreambleEnabled;

  int get preambleMilliseconds => _preambleMilliseconds;

  /// Send prompts over the call channel, for headsets that play nothing else.
  bool get bluetoothScoFallback => _bluetoothScoFallback;

  /// How much silence or tone to play before the words; zero when off.
  ///
  /// It has to be *played*, on the same output as the prompt. Waiting this long
  /// without sending any audio leaves the headset asleep.
  Duration get leadInDuration => _hfpPreambleEnabled
      ? Duration(milliseconds: _preambleMilliseconds)
      : Duration.zero;

  /// The words to hand to the voice: one line, with no stray space.
  ///
  /// The lead-in is never faked here with leading punctuation. Some voices read
  /// it out and the rest drop it.
  String prepareSpokenText(String text) =>
      text.trim().replaceAll(RegExp(r'\s+'), ' ');

  static Future<IntercomAudioPreferences> load() async {
    final preferences = await SharedPreferences.getInstance();
    return IntercomAudioPreferences._(
      preferences,
      duckBackgroundAudio:
          preferences.getBool(duckBackgroundAudioKey) ??
          defaultDuckBackgroundAudio,
      hfpPreambleEnabled:
          preferences.getBool(hfpPreambleEnabledKey) ??
          defaultHfpPreambleEnabled,
      preambleMilliseconds: _clampPreamble(
        preferences.getInt(preambleMillisecondsKey) ??
            defaultPreambleMilliseconds,
      ),
      bluetoothScoFallback:
          preferences.getBool(bluetoothScoFallbackKey) ??
          defaultBluetoothScoFallback,
    );
  }

  Future<void> setDuckBackgroundAudio(bool value) async {
    if (_duckBackgroundAudio == value) return;
    _duckBackgroundAudio = value;
    notifyListeners();
    await _preferences?.setBool(duckBackgroundAudioKey, value);
  }

  Future<void> setHfpPreambleEnabled(bool value) async {
    if (_hfpPreambleEnabled == value) return;
    _hfpPreambleEnabled = value;
    notifyListeners();
    await _preferences?.setBool(hfpPreambleEnabledKey, value);
  }

  /// Kept between [minimumPreambleMilliseconds] and
  /// [maximumPreambleMilliseconds].
  Future<void> setPreambleMilliseconds(int value) async {
    final clamped = _clampPreamble(value);
    if (_preambleMilliseconds == clamped) return;
    _preambleMilliseconds = clamped;
    notifyListeners();
    await _preferences?.setInt(preambleMillisecondsKey, clamped);
  }

  Future<void> setBluetoothScoFallback(bool value) async {
    if (_bluetoothScoFallback == value) return;
    _bluetoothScoFallback = value;
    notifyListeners();
    await _preferences?.setBool(bluetoothScoFallbackKey, value);
  }

  static int _clampPreamble(int value) =>
      value.clamp(minimumPreambleMilliseconds, maximumPreambleMilliseconds);
}

/// The helmet audio check in Settings.
abstract final class IntercomAudioDiagnostics {
  /// Opens with the app's name so a clipped first syllable is obvious, and ends
  /// with a real instruction so the volume can be judged.
  static const testPromptText =
      'Tail End Charlie helmet audio check. Turn left in 200 metres.';
}
