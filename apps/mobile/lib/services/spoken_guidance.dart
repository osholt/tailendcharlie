import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'intercom_audio_policy.dart';
import 'navigation_language.dart';
import 'spoken_audio_mode.dart';
import 'spoken_guidance_audio_focus.dart';

/// One installed text-to-speech voice.
class SpokenGuidanceVoice {
  const SpokenGuidanceVoice({
    required this.name,
    required this.locale,
    this.identifier,
    this.quality,
    this.gender,
    this.requiresNetwork,
  });

  final String name;
  final String locale;

  /// Stable on Apple platforms. Android identifies a voice by name + locale.
  final String? identifier;

  /// Apple reports `premium`, `enhanced`, or `default`; Android reports a
  /// five-step quality scale. Keeping the platform value lets Settings put the
  /// voices most likely to sound natural ahead of novelty/compact voices.
  final String? quality;
  final String? gender;

  /// Android exposes whether synthesis needs a network connection. Null on
  /// Apple, where installed voices are supplied by the operating system.
  final bool? requiresNetwork;

  String get key =>
      identifier?.isNotEmpty == true ? identifier! : '$locale\u0000$name';

  String get label {
    final details = <String>[name, locale];
    if (qualityLabel case final quality?) details.add(quality);
    if (requiresNetwork == true) {
      details.add('Network');
    } else if (requiresNetwork == false) {
      details.add('Offline');
    }
    return details.join(' · ');
  }

  String? get qualityLabel => switch (quality?.toLowerCase()) {
    'premium' => 'Premium',
    'enhanced' => 'Enhanced',
    'very high' => 'Very high quality',
    'high' => 'High quality',
    _ => null,
  };

  String get _tag => locale.replaceAll('_', '-').toLowerCase();

  String get languageCode => _tag.split('-').first;

  bool get isBritishEnglish => _tag == 'en-gb';

  bool get isDaniel => isBritishEnglish && name.toLowerCase() == 'daniel';

  bool get isHighQuality => switch (quality?.toLowerCase()) {
    'premium' || 'enhanced' || 'very high' || 'high' => true,
    _ => false,
  };

  /// The short list keeps the ordinary picker useful on Apple devices whose
  /// installed catalogue includes dozens of English novelty voices. Keep the
  /// rider's language visible even when only a standard voice is installed.
  bool get isRecommended =>
      languageCode != 'en' || isDaniel || isBritishEnglish || isHighQuality;

  bool hasSameNameAndLocale(SpokenGuidanceVoice other) =>
      name.toLowerCase() == other.name.toLowerCase() &&
      locale.toLowerCase() == other.locale.toLowerCase();

  Map<String, String> get platformArguments => {
    'name': name,
    'locale': locale,
    if (identifier?.isNotEmpty == true) 'identifier': identifier!,
  };

  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'name': name,
      'locale': locale,
      if (identifier?.isNotEmpty == true) 'identifier': identifier,
      if (quality?.isNotEmpty == true) 'quality': quality,
      if (gender?.isNotEmpty == true) 'gender': gender,
    };
    final network = requiresNetwork;
    if (network != null) json['requiresNetwork'] = network;
    return json;
  }

  static SpokenGuidanceVoice? fromJson(Map<String, Object?> json) {
    final name = json['name'];
    final locale = json['locale'];
    if (name is! String || name.trim().isEmpty) return null;
    if (locale is! String || locale.trim().isEmpty) return null;
    return SpokenGuidanceVoice(
      name: name.trim(),
      locale: locale.trim(),
      identifier: switch (json['identifier']) {
        final String value when value.trim().isNotEmpty => value.trim(),
        _ => null,
      },
      quality: switch (json['quality']) {
        final String value when value.trim().isNotEmpty => value.trim(),
        _ => null,
      },
      gender: switch (json['gender']) {
        final String value when value.trim().isNotEmpty => value.trim(),
        _ => null,
      },
      requiresNetwork: switch (json['requiresNetwork'] ??
          json['network_required']) {
        final bool value => value,
        final String value when value == '1' || value.toLowerCase() == 'true' =>
          true,
        final String value
            when value == '0' || value.toLowerCase() == 'false' =>
          false,
        _ => null,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SpokenGuidanceVoice && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Reads usable voices from the platform without making settings depend on the
/// plugin's dynamic response shape.
Future<List<SpokenGuidanceVoice>> loadSpokenGuidanceVoices([
  FlutterTts? tts,
  Locale? preferredLocale,
]) async {
  final locale = preferredLocale ?? NavigationLanguage.currentLocale;
  try {
    final raw = await (tts ?? FlutterTts()).getVoices;
    if (raw is! List) return const [];
    final voices = <SpokenGuidanceVoice>{};
    for (final entry in raw.whereType<Map>()) {
      final voice = SpokenGuidanceVoice.fromJson(
        Map<String, Object?>.from(entry),
      );
      if (voice != null &&
          (voice.languageCode == locale.languageCode ||
              voice.languageCode == 'en')) {
        voices.add(voice);
      }
    }
    return voices.toList(growable: false)..sort(
      (a, b) => compareSpokenGuidanceVoices(a, b, preferredLocale: locale),
    );
  } on Object {
    // Voice choice is optional. A platform/plugin failure leaves the system
    // default available rather than breaking Settings or speech.
    return const [];
  }
}

int compareSpokenGuidanceVoices(
  SpokenGuidanceVoice first,
  SpokenGuidanceVoice second, {
  Locale? preferredLocale,
}) {
  final candidates = ttsLocaleCandidatesFor(
    preferredLocale ?? NavigationLanguage.currentLocale,
  );
  int languageRank(SpokenGuidanceVoice voice) {
    final index = candidates.indexWhere((candidate) {
      final tag = candidate.toLowerCase();
      return voice._tag == tag || voice._tag.startsWith('$tag-');
    });
    return index < 0 ? candidates.length : index;
  }

  final language = languageRank(first).compareTo(languageRank(second));
  if (language != 0) return language;
  final preference = _voicePreferenceRank(
    first,
  ).compareTo(_voicePreferenceRank(second));
  if (preference != 0) return preference;
  final quality = _voiceQualityRank(
    first.quality,
  ).compareTo(_voiceQualityRank(second.quality));
  if (quality != 0) return quality;
  final locale = first.locale.compareTo(second.locale);
  return locale != 0 ? locale : first.name.compareTo(second.name);
}

int _voicePreferenceRank(SpokenGuidanceVoice voice) {
  if (voice.isDaniel) return 0;
  if (voice.isBritishEnglish && voice.isHighQuality) return 1;
  if (voice.isBritishEnglish) return 2;
  if (voice.isHighQuality) return 3;
  return 4;
}

int _voiceQualityRank(String? quality) => switch (quality?.toLowerCase()) {
  'premium' => 0,
  'enhanced' => 1,
  'very high' => 2,
  'high' => 3,
  'normal' || 'default' => 4,
  'low' => 5,
  'very low' => 6,
  _ => 7,
};

/// Speaks turn instructions so a rider does not have to look down.
///
/// A tester asked for it directly: "does the directions also have audio prompts
/// or just visual?" (#286). On a bike this is not a convenience over the visual
/// guidance - guidance you have to *read* competes with the road, so audio is the
/// difference between guidance usable at speed and guidance usable only when
/// stopped.
///
/// The engine sits behind [SpokenGuidanceEngine] so the decisions in
/// [SpokenGuidanceSpeaker] - what to say, when, and how often - are testable
/// without a platform channel. Those decisions are the part that can be wrong in
/// a way a rider would notice.
abstract interface class SpokenGuidanceEngine {
  Future<void> configure();
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  });
  Future<void> stop();
}

/// A navigation phrase may change while configuration or synthesis is pending.
/// Null cancels a turn which has been passed or whose ride has ended.
typedef CurrentSpokenPhrase = String? Function();

abstract interface class FreshSpokenGuidanceEngine {
  Future<void> speakFresh(
    CurrentSpokenPhrase currentPhrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  });
}

class SpokenGuidanceSuperseded implements Exception {
  const SpokenGuidanceSuperseded();
}

String requireCurrentSpokenPhrase(
  CurrentSpokenPhrase currentPhrase, {
  Locale? locale,
}) {
  final phrase = currentPhrase();
  if (phrase == null || phrase.trim().isEmpty) {
    throw const SpokenGuidanceSuperseded();
  }
  return _expandSpokenAbbreviations(phrase, locale: locale);
}

Future<void> deliverCurrentSpokenPhrase(
  SpokenGuidanceEngine engine,
  CurrentSpokenPhrase currentPhrase, {
  SpokenAudioClass audioClass = SpokenAudioClass.navigation,
}) => engine is FreshSpokenGuidanceEngine
    ? (engine as FreshSpokenGuidanceEngine).speakFresh(
        currentPhrase,
        audioClass: audioClass,
      )
    : engine.speak(
        requireCurrentSpokenPhrase(currentPhrase),
        audioClass: audioClass,
      );

/// Which renderer actually delivered a prompt. This is deliberately about the
/// output path, not the rider's preference: a natural voice can still be
/// unavailable during startup or fail, in which case the system voice preserves
/// that one prompt.
enum SpokenGuidanceOutput { natural, systemFallback }

typedef SpokenGuidanceOutputObserver =
    void Function(String phrase, SpokenGuidanceOutput output);

enum SpokenGuidanceLifecycleEvent {
  focusAcquired,
  focusDenied,
  playbackCompleted,
  playbackCancelled,
}

typedef SpokenGuidanceLifecycleObserver =
    void Function(String phrase, SpokenGuidanceLifecycleEvent event);

class SpokenGuidanceFocusDenied implements Exception {
  const SpokenGuidanceFocusDenied();
}

/// The phone's speech engine refused or failed the phrase, so nothing was heard.
///
/// A kind of [SpokenGuidanceFocusDenied] because a ride treats both the same
/// way: the prompt was not delivered, and is offered again while it is true.
class SpokenGuidancePlaybackFailed extends SpokenGuidanceFocusDenied {
  const SpokenGuidancePlaybackFailed();
}

/// The helmet audio choices to use for the next prompt.
///
/// Read again for every prompt when none are [supplied]. Settings holds its own
/// copy and writes through to storage, so a switch changed during a ride applies
/// to the next thing said. Unreadable storage gives the defaults: a preference
/// must never cost a rider the prompt.
Future<IntercomAudioPreferences> currentIntercomAudioPreferences(
  IntercomAudioPreferences? supplied,
) async {
  if (supplied != null) return supplied;
  try {
    return await IntercomAudioPreferences.load();
  } on Object {
    return IntercomAudioPreferences.inMemory();
  }
}

bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Hands the iOS audio session back once a prompt is over.
///
/// Other audio stays lowered, and a headset stays on the call channel, for as
/// long as this app's session is active rather than for as long as it speaks.
Future<void> releaseIosSpokenAudioSession(
  IntercomAudioPreferences intercom, [
  FlutterTts? tts,
]) async {
  if (!_isIos) return;
  if (!intercom.duckBackgroundAudio && !intercom.bluetoothScoFallback) return;
  try {
    await (tts ?? FlutterTts()).setSharedInstance(false);
  } on Object {
    // The prompt has already been heard.
  }
}

/// The sound that opens a sleeping headset's channel before the first word.
abstract interface class HeadsetWakeTone {
  /// Completes when the tone has finished, or was stopped.
  Future<void> play(Duration duration);

  Future<void> stop();
}

/// Plays the tone on the same output as the prompt.
///
/// It is real audio because waiting is not enough: a headset wakes on sound.
/// Android's own "silent utterance" is only a timer and iOS has no equivalent.
class AudioPlayerHeadsetWakeTone implements HeadsetWakeTone {
  AudioPlayer? _player;
  Completer<void>? _stopped;

  @override
  Future<void> play(Duration duration) async {
    if (duration <= Duration.zero) return;
    final stopped = _stopped = Completer<void>();
    try {
      final file = File(
        path.join(
          (await getTemporaryDirectory()).path,
          'headset-wake-${duration.inMilliseconds}.wav',
        ),
      );
      if (!file.existsSync()) {
        await file.writeAsBytes(headsetWakeToneWav(duration), flush: true);
      }
      final player = _player ??= AudioPlayer();
      if (!_isIos) {
        // Focus belongs to the prompt. On iOS the speech engine has already set
        // the shared session, and setting it again would drop its mode.
        await player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              contentType: AndroidContentType.speech,
              usageType: AndroidUsageType.assistanceNavigationGuidance,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
      }
      await player.setReleaseMode(ReleaseMode.stop);
      final finished = player.onPlayerComplete.first..ignore();
      if (stopped.isCompleted) return;
      await player.play(DeviceFileSource(file.path));
      await Future.any(
        [finished, stopped.future],
      ).timeout(duration + const Duration(milliseconds: 750), onTimeout: () {});
    } finally {
      if (identical(_stopped, stopped)) _stopped = null;
    }
  }

  @override
  Future<void> stop() async {
    final stopped = _stopped;
    if (stopped == null || stopped.isCompleted) return;
    stopped.complete();
    await _player?.stop();
  }
}

const _wakeToneHertz = 440;

/// Quiet beside speech, but not silence, which some headsets do not wake for.
const _wakeToneAmplitude = 0.05;

Int16List _wakeToneSamples(int sampleRate, int channels, Duration duration) {
  final frames = sampleRate * duration.inMilliseconds ~/ 1000;
  final fade = math.max(1, sampleRate ~/ 50);
  final samples = Int16List(frames * channels);
  for (var frame = 0; frame < frames; frame += 1) {
    // Eased in and out, so it does not click.
    final envelope = math.min(1.0, math.min(frame, frames - 1 - frame) / fade);
    final value =
        (math.sin(2 * math.pi * _wakeToneHertz * frame / sampleRate) *
                envelope *
                _wakeToneAmplitude *
                32767)
            .round();
    for (var channel = 0; channel < channels; channel += 1) {
      samples[frame * channels + channel] = value;
    }
  }
  return samples;
}

Uint8List _pcm16Wav(int sampleRate, int channels, List<Uint8List> audio) {
  final dataLength = audio.fold<int>(0, (total, part) => total + part.length);
  final header = ByteData(44);
  void tag(int offset, String value) {
    for (var i = 0; i < 4; i += 1) {
      header.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  header.setUint32(4, 36 + dataLength, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, channels, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * channels * 2, Endian.little);
  header.setUint16(32, channels * 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  header.setUint32(40, dataLength, Endian.little);
  final wav = BytesBuilder(copy: false)..add(header.buffer.asUint8List());
  audio.forEach(wav.add);
  return wav.toBytes();
}

@visibleForTesting
Uint8List headsetWakeToneWav(Duration duration, {int sampleRate = 24000}) =>
    _pcm16Wav(sampleRate, 1, [
      _wakeToneSamples(sampleRate, 1, duration).buffer.asUint8List(),
    ]);

/// [wav] with the wake tone in front, so both are one uninterrupted sound.
/// Null when it is not the 16-bit PCM a natural voice writes.
Uint8List? prependHeadsetWakeTone(Uint8List wav, Duration duration) {
  if (wav.length < 12) return null;
  final data = ByteData.sublistView(wav);
  String tag(int offset) =>
      String.fromCharCodes(Uint8List.sublistView(wav, offset, offset + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WAVE') return null;
  int? sampleRate;
  int? channels;
  var offset = 12;
  while (offset + 8 <= wav.length) {
    final size = data.getUint32(offset + 4, Endian.little);
    final body = offset + 8;
    switch (tag(offset)) {
      case 'fmt ':
        if (size < 16 || body + 16 > wav.length) return null;
        if (data.getUint16(body, Endian.little) != 1) return null;
        if (data.getUint16(body + 14, Endian.little) != 16) return null;
        channels = data.getUint16(body + 2, Endian.little);
        sampleRate = data.getUint32(body + 4, Endian.little);
      case 'data':
        if (sampleRate == null || channels == null || channels == 0) {
          return null;
        }
        return _pcm16Wav(sampleRate, channels, [
          _wakeToneSamples(sampleRate, channels, duration).buffer.asUint8List(),
          Uint8List.sublistView(wav, body, math.min(body + size, wav.length)),
        ]);
    }
    offset = body + size + (size.isOdd ? 1 : 0);
  }
  return null;
}

/// Optional work that can be brought forward from the first urgent prompt.
abstract interface class WarmableSpokenGuidanceEngine {
  Future<void> warmUp();
}

/// The real engine.
///
/// Two platform settings matter more than the voice does:
///
/// - **iOS must duck rather than take over.** Most riders have an intercom
///   carrying music or another navigation app. `.mixWithOthers` plus
///   `duckOthers` lowers the other source for the phrase instead of stopping it.
///   A rider can turn the lowering off, which leaves only `.mixWithOthers`.
///   Getting this wrong makes the feature actively unwelcome, because a prompt
///   that kills the music is worse than no prompt.
/// - **Android must not request audio focus permanently**, for the same reason.
///
/// **Screen state does not own navigation (#726).** iOS declares both the `location` and
/// `audio` background modes: Core Location keeps the instruction current and the
/// playback-category audio session can deliver its short prompt while the phone
/// is locked or another app is in front. Android's active-ride location service
/// holds the wake lock needed to keep the same Dart path processing fixes.
class FlutterTtsSpokenGuidanceEngine
    implements SpokenGuidanceEngine, FreshSpokenGuidanceEngine {
  FlutterTtsSpokenGuidanceEngine({
    FlutterTts? tts,
    this.voiceProvider,
    this.preferredLocale,
    this.languageLocaleProvider,
    this._audioFocus,
    this.onLifecycle,
    this.intercom,
    HeadsetWakeTone? wakeTone,
  }) : _tts = tts ?? FlutterTts(),
       _wakeTone = wakeTone ?? AudioPlayerHeadsetWakeTone();

  final FlutterTts _tts;
  final HeadsetWakeTone _wakeTone;

  /// Null reads the saved choices for each prompt.
  final IntercomAudioPreferences? intercom;
  final SpokenGuidanceAudioFocus? _audioFocus;
  final SpokenGuidanceVoice? Function()? voiceProvider;
  final Locale? preferredLocale;
  final Locale? Function()? languageLocaleProvider;
  Locale get _locale =>
      languageLocaleProvider?.call() ??
      preferredLocale ??
      NavigationLanguage.currentLocale;
  final SpokenGuidanceLifecycleObserver? onLifecycle;
  ({Locale locale, SpokenGuidanceVoice? voice})? _appliedSelection;
  String? _activePhrase;
  ({bool duck, bool callChannel})? _appliedSession;

  /// Moves on whenever speech is stopped, so a prompt still waiting for the wake
  /// tone knows not to speak over whatever stopped it.
  int _stopCount = 0;

  @override
  Future<void> configure() async {
    final choices = await currentIntercomAudioPreferences(intercom);
    await _tts.setSharedInstance(true);
    await _applyAudioSession(choices);
    await releaseIosSpokenAudioSession(choices, _tts);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // FlutterTTS otherwise uses media attributes. The focus itself is owned
      // by the app bridge below so a denied call/Assistant request cannot be
      // ignored by the plugin and spoken over.
      await _tts.setAudioAttributesForNavigation();
    }
    // Slightly slower than default: a phrase heard once at 50 mph through a
    // helmet has to land first time.
    await _tts.setSpeechRate(0.48);
    await _tts.awaitSpeakCompletion(true);
    await _applyVoice(_locale);
  }

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    await speakFresh(() => phrase, audioClass: audioClass);
  }

  @override
  Future<void> speakFresh(
    CurrentSpokenPhrase currentPhrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    final locale = _locale;
    var phrase = requireCurrentSpokenPhrase(currentPhrase, locale: locale);
    final stopCount = _stopCount;
    // Settings can change during a ride. Read the selection at the next phrase
    // rather than requiring the ride shell to rebuild its speaker.
    await _applyVoice(locale);
    final choices = await currentIntercomAudioPreferences(intercom);
    if (_appliedSession != null) await _applyAudioSession(choices);
    // The map needs compact labels such as "55 yd", but those same labels are
    // not safe speech input: at least one installed voice read `yd` as "id"
    // (#503). Expand only complete unit tokens here, at the final boundary, so
    // road names such as Lloyd and route names such as M4 remain untouched.
    final focus = _audioFocus;
    final managesFocus = focus?.managesPlatformFocus == true;
    if (focus != null) {
      final acquired = await focus.acquire(
        audioClass: audioClass,
        onLost: () async {
          _stopCount += 1;
          _notifyLifecycle(
            _activePhrase ?? phrase,
            SpokenGuidanceLifecycleEvent.playbackCancelled,
          );
          await _wakeTone.stop();
          await _tts.stop();
        },
      );
      if (!acquired) {
        _notifyLifecycle(phrase, SpokenGuidanceLifecycleEvent.focusDenied);
        throw const SpokenGuidanceFocusDenied();
      }
      _notifyLifecycle(phrase, SpokenGuidanceLifecycleEvent.focusAcquired);
    }
    try {
      if (choices.leadInDuration > Duration.zero) {
        await _playWakeTone(choices.leadInDuration);
        if (stopCount != _stopCount) throw const SpokenGuidanceSuperseded();
      }
      phrase = requireCurrentSpokenPhrase(currentPhrase, locale: locale);
      _activePhrase = phrase;
      final result = await _tts.speak(
        choices.prepareSpokenText(phrase),
        // Direct/test engines still use the plugin's short-lived focus. The
        // production Android engine uses the app bridge, which can reject and
        // interrupt playback correctly.
        focus:
            choices.duckBackgroundAudio &&
            !managesFocus &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android,
      );
      if (result == 0) {
        _notifyLifecycle(
          phrase,
          SpokenGuidanceLifecycleEvent.playbackCancelled,
        );
        throw const SpokenGuidancePlaybackFailed();
      }
      _notifyLifecycle(phrase, SpokenGuidanceLifecycleEvent.playbackCompleted);
    } finally {
      _activePhrase = null;
      await focus?.abandon();
      await releaseIosSpokenAudioSession(choices, _tts);
    }
  }

  /// Best effort: a tone that cannot play must not cost the rider the words.
  Future<void> _playWakeTone(Duration duration) async {
    try {
      await _wakeTone.play(duration);
    } on Object {
      return;
    }
  }

  Future<void> _applyAudioSession(IntercomAudioPreferences choices) async {
    final session = (
      duck: choices.duckBackgroundAudio,
      callChannel: choices.bluetoothScoFallback,
    );
    if (session == _appliedSession) return;
    final mixing = [
      IosTextToSpeechAudioCategoryOptions.mixWithOthers,
      if (session.duck) IosTextToSpeechAudioCategoryOptions.duckOthers,
    ];
    if (session.callChannel) {
      // iOS only offers the hands-free channel to a play-and-record session.
      // Nothing is recorded. A2DP and the speaker keep a prompt audible when
      // the headset has no hands-free channel or is not there at all.
      await _tts
          .setIosAudioCategory(IosTextToSpeechAudioCategory.playAndRecord, [
            ...mixing,
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          ]);
    } else {
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        mixing,
        IosTextToSpeechAudioMode.voicePrompt,
      );
    }
    _appliedSession = session;
  }

  @override
  Future<void> stop() async {
    _stopCount += 1;
    final activePhrase = _activePhrase;
    if (activePhrase != null) {
      _notifyLifecycle(
        activePhrase,
        SpokenGuidanceLifecycleEvent.playbackCancelled,
      );
    }
    await _wakeTone.stop();
    await _tts.stop();
    await _audioFocus?.abandon();
  }

  void _notifyLifecycle(String phrase, SpokenGuidanceLifecycleEvent event) {
    try {
      onLifecycle?.call(phrase, event);
    } on Object {
      // Diagnostics must never interfere with a spoken warning.
    }
  }

  Future<void> _applyVoice(Locale locale) async {
    final chosen = voiceProvider?.call();
    final selection = (locale: locale, voice: chosen);
    if (selection == _appliedSelection) return;
    await _selectVoice(locale, chosen);
    _appliedSelection = selection;
  }

  Future<void> _selectVoice(Locale locale, SpokenGuidanceVoice? chosen) async {
    final language = locale.languageCode;
    if (chosen != null &&
        chosen.languageCode == language &&
        await _tryVoice(chosen)) {
      return;
    }

    // Never apply an English preference (including the default Daniel) over
    // an installed native voice. Enumerate only when the selection changes.
    SpokenGuidanceVoice? englishFallback;
    if (language != 'en') {
      final voices = await loadSpokenGuidanceVoices(_tts, locale);
      final native = voices
          .where((v) => v.languageCode == language && v != chosen)
          .firstOrNull;
      if (native != null && await _tryVoice(native)) return;
      englishFallback = chosen != null && chosen.languageCode == 'en'
          ? chosen
          : voices.where((v) => v.languageCode == 'en').firstOrNull;
    }

    // Some engines support a language but cannot enumerate its voices. On
    // iOS clearing a voice alone leaves the previous language selected.
    if (_appliedSelection != null || chosen != null) {
      try {
        await _tts.clearVoice();
      } on Object {
        // Some providers expose language selection only.
      }
    }
    for (final tag in ttsLocaleCandidatesFor(locale)) {
      if (tag == 'en-GB' &&
          englishFallback != null &&
          await _tryVoice(englishFallback)) {
        return;
      }
      try {
        final result = await _tts.setLanguage(tag);
        if (result == 1 || result == true) return;
      } on Object {
        // An unavailable language must not cost the rider the prompt.
      }
    }
  }

  Future<bool> _tryVoice(SpokenGuidanceVoice voice) async {
    try {
      final result = await _tts.setVoice(voice.platformArguments);
      return result != false && (result is! num || result == 1);
    } on Object {
      // The installed voice may have been removed since Settings saved it.
      return false;
    }
  }
}

const _spokenUnits = <({String abbreviation, String singular, String plural})>[
  (
    abbreviation: 'km/h',
    singular: 'kilometres per hour',
    plural: 'kilometres per hour',
  ),
  (abbreviation: 'mph', singular: 'miles per hour', plural: 'miles per hour'),
  (abbreviation: 'yd', singular: 'yard', plural: 'yards'),
  (abbreviation: 'mi', singular: 'mile', plural: 'miles'),
  (abbreviation: 'ft', singular: 'foot', plural: 'feet'),
  (abbreviation: 'km', singular: 'kilometre', plural: 'kilometres'),
  (abbreviation: 'm', singular: 'metre', plural: 'metres'),
];

String _expandSpokenAbbreviations(String phrase, {Locale? locale}) {
  if ((locale ?? NavigationLanguage.currentLocale).languageCode != 'en') {
    return phrase;
  }
  var expanded = phrase;
  for (final unit in _spokenUnits) {
    final abbreviation = RegExp.escape(unit.abbreviation);
    expanded = expanded.replaceAllMapped(
      RegExp('\\b(1(?:\\.0+)?)\\s+$abbreviation\\b', caseSensitive: false),
      (match) => '1 ${unit.singular}',
    );
    expanded = expanded.replaceAll(
      RegExp('\\b$abbreviation\\b', caseSensitive: false),
      unit.plural,
    );
  }
  // Expand only measurement numbers, never route references (A205), house
  // numbers or road names. Explicit British wording also works with neural TTS.
  return expanded.replaceAllMapped(
    RegExp(r'\b([1-9][0-9]{2})\s+(metres?|yards?|feet|kilometres?|miles?)\b'),
    (match) {
      final value = int.parse(match.group(1)!);
      final remainder = value % 100;
      if (remainder == 0) return match.group(0)!;
      return '${_smallNumber(value ~/ 100)} hundred and ${_smallNumber(remainder)} ${match.group(2)}';
    },
  );
}

String _smallNumber(int value) {
  const small = [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'eleven',
    'twelve',
    'thirteen',
    'fourteen',
    'fifteen',
    'sixteen',
    'seventeen',
    'eighteen',
    'nineteen',
  ];
  const tens = [
    '',
    '',
    'twenty',
    'thirty',
    'forty',
    'fifty',
    'sixty',
    'seventy',
    'eighty',
    'ninety',
  ];
  if (value < 20) return small[value];
  return '${tens[value ~/ 10]}${value % 10 == 0 ? '' : ' ${small[value % 10]}'}';
}

/// Decides what is worth saying, and refuses to say it twice.
///
/// Deliberately holds no opinion about how instructions are computed - #15, #103,
/// #127 and #163 own that. This speaks what the screen is already showing, and
/// nothing the screen is not: a rider who hears one thing and sees another will
/// trust neither.
class SpokenGuidanceSpeaker {
  SpokenGuidanceSpeaker(this._engine);

  final SpokenGuidanceEngine _engine;

  String? _lastSpokenKey;
  final _spokenAlertKeys = <String>{};
  bool _configured = false;
  Future<void>? _configuration;
  bool _speaking = false;
  Completer<void>? _speechIdle;
  int _queueGeneration = 0;
  bool _navigationAllowed = true;

  /// Whether one complete utterance currently owns the shared speech engine.
  ///
  /// Neural generation and both platform TTS implementations are single-output
  /// resources. Letting a later guidance stage enter while the previous stage
  /// is still generating supersedes the first neural attempt and used to latch
  /// the whole ride onto the system fallback (#616).
  bool get isSpeaking => _speaking;

  /// The instruction most recently spoken, for tests and for the caller to check
  /// it is not about to repeat itself.
  String? get lastSpokenKey => _lastSpokenKey;

  /// Speaks [phrase] for the manoeuvre identified by [key], at most once.
  ///
  /// [key] is the manoeuvre's identity rather than its wording, so re-rendering
  /// the same turn - which happens on every position fix - does not speak it
  /// again. Repeating a prompt every few seconds would be worse than silence.
  ///
  /// Returns whether anything was spoken, so a caller can tell "already said" from
  /// "not appropriate".
  Future<bool> speakManoeuvre({
    required String key,
    required String phrase,
    required bool enabled,
    required bool rideActive,
    CurrentSpokenPhrase? currentPhrase,
  }) async {
    // Off means silent, with no engine work at all: a rider who has not asked for
    // audio must not have a speech engine initialised behind their back.
    if (!enabled) return false;
    // Nothing is spoken outside a running ride. An instruction read aloud after
    // the ride has ended, or while still parked at the start, is noise at best
    // and misleading at worst.
    if (!rideActive) return false;
    if (!_navigationAllowed) return false;
    if (phrase.trim().isEmpty) return false;
    if (key == _lastSpokenKey) return false;
    if (!_claimSpeechSlot()) return false;

    final generation = _queueGeneration;
    String? resolve() => generation == _queueGeneration && _navigationAllowed
        ? (currentPhrase == null ? phrase : currentPhrase())
        : null;
    try {
      await _ensureConfigured();
      _lastSpokenKey = key;
      await deliverCurrentSpokenPhrase(
        _engine,
        resolve,
        audioClass: SpokenAudioClass.navigation,
      );

      return true;
    } on SpokenGuidanceSuperseded {
      if (_lastSpokenKey == key) _lastSpokenKey = null;
      return false;
    } on SpokenGuidanceFocusDenied {
      if (_lastSpokenKey == key) _lastSpokenKey = null;
      return false;
    } finally {
      _releaseSpeechSlot();
    }
  }

  /// Delivers a scheduled stage without losing it to a temporary refusal (#726).
  ///
  /// The caller's set is provisional while the engine obtains audio focus. A
  /// lock transition, phone call, Assistant or another navigation app can deny
  /// that short-lived lease. Removing the key on any non-delivery lets the next
  /// location fix retry the same useful stage instead of treating silence as if
  /// the rider heard it.
  Future<bool> speakTrackedManoeuvre({
    required Set<String> deliveredKeys,
    required String key,
    required String phrase,
    required bool enabled,
    required bool rideActive,
    CurrentSpokenPhrase? currentPhrase,
  }) async {
    if (!deliveredKeys.add(key)) return false;
    var delivered = false;
    try {
      delivered = await speakManoeuvre(
        key: key,
        phrase: phrase,
        enabled: enabled,
        rideActive: rideActive,
        currentPhrase: currentPhrase,
      );
      return delivered;
    } finally {
      if (!delivered) deliveredKeys.remove(key);
    }
  }

  /// Speaks a warning about the road, which is a different class of thing from a
  /// turn (#430).
  ///
  /// Kept apart from [speakManoeuvre] on purpose. A turn is guidance and a camera
  /// is safety, and #415's alerts-only mode exists precisely so a rider can
  /// silence one without silencing the other. Sharing one method would have made
  /// that distinction a boolean somebody forgets to pass.
  ///
  /// [key] is the hazard's identity, so a warning armed a mile out and held all
  /// the way in is said once rather than on every fix.
  Future<bool> speakAlert({
    required String key,
    required String phrase,
    required bool enabled,
    required bool rideActive,
  }) async {
    if (!enabled) return false;
    if (!rideActive) return false;
    if (phrase.trim().isEmpty) return false;
    if (_spokenAlertKeys.contains(key)) return false;

    // Alerts keep their own memory rather than sharing `_lastSpokenKey`: a turn
    // spoken between two sightings of the same camera would otherwise let the
    // camera be announced twice.
    _spokenAlertKeys.add(key);
    final generation = _queueGeneration;
    if (!await _waitForSpeechSlot(generation)) {
      _spokenAlertKeys.remove(key);
      return false;
    }
    try {
      if (generation != _queueGeneration) {
        _spokenAlertKeys.remove(key);
        return false;
      }
      await _ensureConfigured();
      await _engine.speak(
        _expandSpokenAbbreviations(phrase),
        audioClass: SpokenAudioClass.safety,
      );
      return true;
    } on SpokenGuidanceFocusDenied {
      _spokenAlertKeys.remove(key);
      return false;
    } on SpokenGuidanceSuperseded {
      // Speech was stopped while the natural voice rendered this (#616). It was
      // not said, so it is not remembered as said: a warning that is still
      // true is announced again at the next evaluation.
      _spokenAlertKeys.remove(key);
      return false;
    } finally {
      _releaseSpeechSlot();
    }
  }

  /// Forgets what was last spoken, so the next ride starts clean.
  ///
  /// Without this a new ride whose first manoeuvre happened to carry the same
  /// identity as the last ride's final one would be silent for it.
  void reset() {
    _lastSpokenKey = null;
    _spokenAlertKeys.clear();
    _navigationAllowed = true;
  }

  /// Stops the current utterance and invalidates every queued prompt when the
  /// projected host gives navigation ownership to another app. Safety alerts
  /// remain a separate class and may be selected again later; directions stay
  /// suppressed until a new route explicitly resumes this app's ownership.
  Future<void> suspendNavigation() async {
    _navigationAllowed = false;
    _queueGeneration += 1;
    await _engine.stop();
  }

  void resumeNavigation() {
    _navigationAllowed = true;
  }

  /// Loads an optional natural voice before the first safety-critical phrase.
  ///
  /// [enabled] belongs here rather than at the call site alone so tests protect
  /// the privacy rule: silent guidance does not even configure an audio engine.
  Future<bool> warmUp({required bool enabled}) async {
    if (!enabled) return false;
    await _ensureConfigured();
    if (_engine case final WarmableSpokenGuidanceEngine warmable) {
      await warmable.warmUp();
    }
    return true;
  }

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    final pending = _configuration ??= _engine.configure();
    try {
      await pending;
      _configured = true;
    } finally {
      if (identical(_configuration, pending)) _configuration = null;
    }
  }

  bool _claimSpeechSlot() {
    if (_speaking) return false;
    _speaking = true;
    _speechIdle = Completer<void>();
    return true;
  }

  Future<bool> _waitForSpeechSlot(int generation) async {
    while (!_claimSpeechSlot()) {
      if (generation != _queueGeneration) return false;
      final idle = _speechIdle;
      if (idle != null) await idle.future;
    }
    if (generation == _queueGeneration) return true;
    _releaseSpeechSlot();
    return false;
  }

  void _releaseSpeechSlot() {
    if (!_speaking) return;
    _speaking = false;
    final idle = _speechIdle;
    _speechIdle = null;
    if (idle != null && !idle.isCompleted) idle.complete();
  }

  Future<void> stop() async {
    _queueGeneration += 1;
    await _engine.stop();
  }
}
