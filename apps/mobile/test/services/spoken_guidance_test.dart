import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:ride_relay/controllers/spoken_guidance_controller.dart';
import 'package:ride_relay/services/intercom_audio_policy.dart';
import 'package:ride_relay/services/navigation_language.dart';
import 'package:ride_relay/services/spoken_audio_mode.dart';
import 'package:ride_relay/services/spoken_guidance.dart';
import 'package:ride_relay/services/spoken_guidance_audio_focus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The engine is behind an interface so these decisions - what to say, when, and
/// how often - can be tested without a platform channel. They are the part that
/// can be wrong in a way a rider on a bike would notice.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _RecordingEngine engine;
  late SpokenGuidanceSpeaker speaker;

  setUp(() {
    engine = _RecordingEngine();
    speaker = SpokenGuidanceSpeaker(engine);
  });

  Future<bool> speak({
    String key = 'turn-1',
    String phrase = 'Second exit',
    bool enabled = true,
    bool rideActive = true,
  }) => speaker.speakManoeuvre(
    key: key,
    phrase: phrase,
    enabled: enabled,
    rideActive: rideActive,
  );

  test(
    'refreshes distance after configuration and does not change road numbers',
    () async {
      final slow = _SlowConfigurationEngine();
      final currentSpeaker = SpokenGuidanceSpeaker(slow);
      var phrase = 'In 400 m, turn onto A205';
      final speaking = currentSpeaker.speakManoeuvre(
        key: 'turn',
        phrase: phrase,
        enabled: true,
        rideActive: true,
        currentPhrase: () => phrase,
      );
      phrase = 'In 205 m, turn onto A205';
      slow.configurationReady.complete();
      expect(await speaking, isTrue);
      expect(slow.spoken, ['In two hundred and five metres, turn onto A205']);
    },
  );

  test('stopping during configuration cancels pending navigation', () async {
    final slow = _SlowConfigurationEngine();
    final currentSpeaker = SpokenGuidanceSpeaker(slow);
    final keys = <String>{};
    final speaking = currentSpeaker.speakTrackedManoeuvre(
      deliveredKeys: keys,
      key: 'turn',
      phrase: 'Turn left',
      enabled: true,
      rideActive: true,
    );
    await currentSpeaker.stop();
    slow.configurationReady.complete();
    expect(await speaking, isFalse);
    expect(keys, isEmpty);
    expect(slow.spoken, isEmpty);
  });

  test('speaks a manoeuvre once', () async {
    expect(await speak(), isTrue);
    expect(engine.spoken, ['Second exit']);
  });

  test('does not repeat the same manoeuvre', () async {
    // Guidance is re-derived on every position fix, so without this a single turn
    // would be announced every few seconds all the way to the junction. Repetition
    // like that is worse than silence: a rider stops listening.
    await speak();
    expect(await speak(), isFalse);
    await speak();

    expect(engine.spoken, hasLength(1));
  });

  test('speaks the next manoeuvre after the first', () async {
    await speak(key: 'turn-1', phrase: 'Second exit');
    expect(await speak(key: 'turn-2', phrase: 'Turn left'), isTrue);

    expect(engine.spoken, ['Second exit', 'Turn left']);
  });

  test(
    'a temporarily denied prompt remains eligible for the next fix (#726)',
    () async {
      final denied = _DenyOnceEngine();
      final retryingSpeaker = SpokenGuidanceSpeaker(denied);
      final deliveredKeys = <String>{};

      expect(
        await retryingSpeaker.speakTrackedManoeuvre(
          deliveredKeys: deliveredKeys,
          key: 'turn-1|approach',
          phrase: 'In 500 yards, turn left',
          enabled: true,
          rideActive: true,
        ),
        isFalse,
      );
      expect(deliveredKeys, isEmpty);

      expect(
        await retryingSpeaker.speakTrackedManoeuvre(
          deliveredKeys: deliveredKeys,
          key: 'turn-1|approach',
          phrase: 'In 500 yards, turn left',
          enabled: true,
          rideActive: true,
        ),
        isTrue,
      );
      expect(deliveredKeys, {'turn-1|approach'});
      expect(denied.attempts, 2);
    },
  );

  test(
    'a later navigation stage is deferred while a prompt is active',
    () async {
      final blocking = _BlockingRecordingEngine();
      final guardedSpeaker = SpokenGuidanceSpeaker(blocking);

      final first = guardedSpeaker.speakManoeuvre(
        key: 'turn-1|approach',
        phrase: 'In 60 yd, turn right',
        enabled: true,
        rideActive: true,
      );
      await blocking.waitForCallCount(1);

      final second = guardedSpeaker.speakManoeuvre(
        key: 'turn-1|immediate',
        phrase: 'Turn right',
        enabled: true,
        rideActive: true,
      );
      await Future<void>.delayed(Duration.zero);
      final callsBeforeRelease = List<String>.of(blocking.spoken);
      blocking.completeAll();

      expect(await first, isTrue);
      expect(await second, isFalse);
      expect(callsBeforeRelease, ['In 60 yards, turn right']);
      expect(guardedSpeaker.isSpeaking, isFalse);

      final deferred = guardedSpeaker.speakManoeuvre(
        key: 'turn-1|immediate',
        phrase: 'Turn right',
        enabled: true,
        rideActive: true,
      );
      await blocking.waitForCallCount(2);
      blocking.completeNext();
      expect(
        await deferred,
        isTrue,
        reason: 'the deferred stage remains eligible after the speaker is idle',
      );
    },
  );

  test('a safety alert is serialized behind an active direction', () async {
    final blocking = _BlockingRecordingEngine();
    final guardedSpeaker = SpokenGuidanceSpeaker(blocking);

    final direction = guardedSpeaker.speakManoeuvre(
      key: 'turn-1|approach',
      phrase: 'In 60 yd, turn right',
      enabled: true,
      rideActive: true,
    );
    await blocking.waitForCallCount(1);
    final alert = guardedSpeaker.speakAlert(
      key: 'camera-1',
      phrase: 'Speed camera, in 150 yd',
      enabled: true,
      rideActive: true,
    );
    await Future<void>.delayed(Duration.zero);

    expect(blocking.spoken, ['In 60 yards, turn right']);
    blocking.completeNext();
    await direction;
    await blocking.waitForCallCount(2);
    expect(blocking.spoken, [
      'In 60 yards, turn right',
      'Speed camera, in one hundred and fifty yards',
    ]);
    blocking.completeNext();
    expect(await alert, isTrue);
    expect(blocking.audioClasses, [
      SpokenAudioClass.navigation,
      SpokenAudioClass.safety,
    ]);
  });

  test(
    'host ownership loss cancels queued speech until explicit resume',
    () async {
      final blocking = _BlockingRecordingEngine();
      final guardedSpeaker = SpokenGuidanceSpeaker(blocking);
      final direction = guardedSpeaker.speakManoeuvre(
        key: 'turn-1',
        phrase: 'Turn right',
        enabled: true,
        rideActive: true,
      );
      await blocking.waitForCallCount(1);
      final queuedAlert = guardedSpeaker.speakAlert(
        key: 'camera-1',
        phrase: 'Speed camera',
        enabled: true,
        rideActive: true,
      );

      await guardedSpeaker.suspendNavigation();

      expect(await direction, isTrue);
      expect(await queuedAlert, isFalse);
      expect(
        await guardedSpeaker.speakManoeuvre(
          key: 'turn-2',
          phrase: 'Turn left',
          enabled: true,
          rideActive: true,
        ),
        isFalse,
      );

      guardedSpeaker.resumeNavigation();
      final resumed = guardedSpeaker.speakManoeuvre(
        key: 'turn-2',
        phrase: 'Turn left',
        enabled: true,
        rideActive: true,
      );
      await blocking.waitForCallCount(2);
      blocking.completeNext();
      expect(await resumed, isTrue);
    },
  );

  test('says nothing at all while the option is off', () async {
    // And touches no engine: a rider who has not asked for audio must not have a
    // speech engine initialised behind their back.
    expect(await speak(enabled: false), isFalse);

    expect(engine.spoken, isEmpty);
    expect(
      engine.configured,
      isFalse,
      reason: 'the engine must not be configured for a rider who said no',
    );
  });

  test('says nothing outside a running ride', () async {
    // An instruction read aloud after the ride has ended, or while still parked
    // at the start point, is noise at best and misleading at worst.
    expect(await speak(rideActive: false), isFalse);
    expect(engine.spoken, isEmpty);
  });

  test('an empty instruction is not spoken', () async {
    expect(await speak(phrase: '   '), isFalse);
    expect(engine.spoken, isEmpty);
  });

  test('configures the engine once, not per phrase', () async {
    await speak(key: 'turn-1');
    await speak(key: 'turn-2');
    await speak(key: 'turn-3');

    expect(
      engine.configureCalls,
      1,
      reason: 'audio session setup is not per-phrase work',
    );
  });

  test(
    'natural voice warm-up is silent, explicit, and reused by first alert',
    () async {
      final warmable = _WarmableRecordingEngine();
      final warmSpeaker = SpokenGuidanceSpeaker(warmable);

      expect(await warmSpeaker.warmUp(enabled: false), isFalse);
      expect(warmable.configureCalls, 0);
      expect(warmable.warmCalls, 0);

      expect(await warmSpeaker.warmUp(enabled: true), isTrue);
      expect(warmable.configureCalls, 1);
      expect(warmable.warmCalls, 1);

      await warmSpeaker.speakAlert(
        key: 'camera-1',
        phrase: 'Speed camera, in 151 yd',
        enabled: true,
        rideActive: true,
      );
      expect(warmable.configureCalls, 1);
      expect(warmable.spoken, [
        'Speed camera, in one hundred and fifty one yards',
      ]);
    },
  );

  test('a reset lets an identical manoeuvre be spoken again', () async {
    // Without this a new ride whose first manoeuvre happened to carry the same
    // identity as the last ride's final one would be silent for it.
    await speak(key: 'turn-1');
    speaker.reset();

    expect(await speak(key: 'turn-1'), isTrue);
    expect(engine.spoken, hasLength(2));
  });

  test('installed voice discovery keeps usable English voices', () async {
    final voices = await loadSpokenGuidanceVoices(_VoiceListTts());

    expect(voices, const [
      SpokenGuidanceVoice(
        name: 'Daniel',
        locale: 'en-GB',
        identifier: 'daniel',
        quality: 'enhanced',
        gender: 'male',
      ),
    ]);
    expect(voices.single.label, 'Daniel · en-GB · Enhanced');
  });

  test('the active language and exact region rank ahead of English', () async {
    final voices = await loadSpokenGuidanceVoices(
      _VoiceListTts(),
      const Locale('fr', 'CA'),
    );
    expect(voices.map((voice) => voice.name), ['Chantal', 'Thomas', 'Daniel']);
    expect(voices.first.isRecommended, isTrue);
    final byRegion = await loadSpokenGuidanceVoices(
      _VoiceListTts(),
      const Locale('fr'),
    );
    expect(byRegion.map((voice) => voice.name), [
      'Thomas',
      'Chantal',
      'Daniel',
    ]);
  });

  test(
    'a native voice overrides Daniel until the language changes back',
    () async {
      final original = NavigationLanguage.currentLocale;
      addTearDown(() => NavigationLanguage.currentLocale = original);
      const daniel = SpokenGuidanceController.preferredDefaultVoice;
      final tts = _VoiceRecordingTts(
        installed: [
          daniel.platformArguments,
          {'name': 'Thomas', 'locale': 'fr-FR'},
          {'name': 'Kyoko', 'locale': 'ja-JP'},
        ],
      );
      final engine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        voiceProvider: () => daniel,
      );
      NavigationLanguage.currentLocale = const Locale('fr');
      await engine.configure();
      await engine.speak('Dans 180 m, tournez à droite.');
      await engine.speak('Continuez sur 2 km.');
      NavigationLanguage.currentLocale = const Locale('ja');
      await engine.speak('右に曲がってください。');
      NavigationLanguage.currentLocale = const Locale('en', 'GB');
      await engine.speak('Turn in 2 km.');
      expect(tts.voices.map((v) => v['name']), ['Thomas', 'Kyoko', 'Daniel']);
      expect(tts.catalogueReads, 2);
      expect(tts.spoken, [
        'Dans 180 m, tournez à droite.',
        'Continuez sur 2 km.',
        '右に曲がってください。',
        'Turn in 2 kilometres.',
      ]);
    },
  );

  test('a saved native voice wins over automatic regional selection', () async {
    const chosen = SpokenGuidanceVoice(name: 'Chantal', locale: 'fr-CA');
    final tts = _VoiceRecordingTts();
    final engine = FlutterTtsSpokenGuidanceEngine(
      tts: tts,
      preferredLocale: const Locale('fr'),
      voiceProvider: () => chosen,
    );
    await engine.speak('Dans 151 m, tournez à droite.');
    expect(tts.voices, [chosen.platformArguments]);
    expect(tts.catalogueReads, 0);
    expect(tts.spoken.single, 'Dans 151 m, tournez à droite.');
  });

  test(
    'a missing voice falls through the native tags before English',
    () async {
      final tts = _VoiceRecordingTts(
        voiceResult: 0,
        languages: {'ar', 'en-GB'},
      );
      var locale = const Locale('ar', 'AE');
      final engine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        languageLocaleProvider: () => locale,
        voiceProvider: () =>
            const SpokenGuidanceVoice(name: 'Removed', locale: 'ar-AE'),
      );
      await engine.speak('انعطف يمينًا.');
      expect(tts.requestedLanguages, ['ar-AE', 'ar']);
      locale = const Locale('de');
      await engine.speak('Rechts abbiegen.');
      expect(tts.requestedLanguages, ['ar-AE', 'ar', 'de-DE', 'de', 'en-GB']);
      expect(tts.spoken, ['انعطف يمينًا.', 'Rechts abbiegen.']);
    },
  );

  test(
    'the controller previews a native phrase and retains a saved voice',
    () async {
      final original = NavigationLanguage.currentLocale;
      addTearDown(() => NavigationLanguage.currentLocale = original);
      NavigationLanguage.currentLocale = const Locale('fr');
      final controller = SpokenGuidanceController.inMemory(
        engine: () => engine,
        voice: SpokenGuidanceController.preferredDefaultVoice,
      );
      addTearDown(controller.dispose);
      expect(controller.voice, isNull);
      const native = SpokenGuidanceVoice(name: 'Thomas', locale: 'fr-FR');
      await controller.setVoiceAndPreview(native);
      expect(engine.spoken, ['Tournez à droite.']);
      NavigationLanguage.currentLocale = const Locale('en');
      expect(controller.voice, isNull);
      NavigationLanguage.currentLocale = const Locale('fr');
      expect(controller.voice, native);
    },
  );

  test('Daniel and natural British voices sort ahead of novelty voices', () {
    final voices = [
      const SpokenGuidanceVoice(name: 'Bells', locale: 'en-US'),
      const SpokenGuidanceVoice(
        name: 'Samantha',
        locale: 'en-US',
        quality: 'premium',
      ),
      const SpokenGuidanceVoice(name: 'Martha', locale: 'en-GB'),
      const SpokenGuidanceVoice(
        name: 'Serena',
        locale: 'en-GB',
        quality: 'enhanced',
      ),
      const SpokenGuidanceVoice(name: 'Daniel', locale: 'en-GB'),
    ]..sort(compareSpokenGuidanceVoices);

    expect(voices.map((voice) => voice.name), [
      'Daniel',
      'Serena',
      'Martha',
      'Samantha',
      'Bells',
    ]);
    expect(voices.last.isRecommended, isFalse);
  });

  test('Android voice metadata identifies natural offline voices', () {
    final voice = SpokenGuidanceVoice.fromJson({
      'name': 'en-gb-x-gbb-local',
      'locale': 'en-GB',
      'quality': 'very high',
      'network_required': '0',
    });

    expect(voice, isNotNull);
    expect(voice!.requiresNetwork, isFalse);
    expect(voice.isRecommended, isTrue);
    expect(
      voice.label,
      'en-gb-x-gbb-local · en-GB · Very high quality · Offline',
    );
    expect(
      SpokenGuidanceVoice.fromJson(voice.toJson())!.requiresNetwork,
      isFalse,
    );
  });

  test(
    'the chosen voice is applied and system default can be restored',
    () async {
      const daniel = SpokenGuidanceVoice(
        name: 'Daniel',
        locale: 'en-GB',
        identifier: 'daniel',
      );
      SpokenGuidanceVoice? chosen = daniel;
      final tts = _VoiceRecordingTts();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        voiceProvider: () => chosen,
      );

      await voiceEngine.speak('Turn left');
      expect(tts.voices, [daniel.platformArguments]);

      chosen = null;
      await voiceEngine.speak('Turn right');
      expect(tts.clearVoiceCalls, 1);
      expect(tts.spoken, ['Turn left', 'Turn right']);
    },
  );

  test('a removed voice falls back instead of losing the prompt', () async {
    const removed = SpokenGuidanceVoice(name: 'Removed', locale: 'en-GB');
    final tts = _VoiceRecordingTts(voiceResult: 0);
    final voiceEngine = FlutterTtsSpokenGuidanceEngine(
      tts: tts,
      voiceProvider: () => removed,
    );

    await voiceEngine.speak('Second exit');

    expect(tts.clearVoiceCalls, 1);
    expect(tts.spoken, ['Second exit']);
  });

  test('expands display abbreviations before handing text to TTS', () async {
    final tts = _VoiceRecordingTts();
    final voiceEngine = FlutterTtsSpokenGuidanceEngine(tts: tts);

    await voiceEngine.speak(
      'In 1 yd, then 55 yd. Continue for 1.0 mi, then 2 mi. '
      'Clearance 1 ft, then 8 ft. In 1 m, then 400 m. '
      'Continue for 1.0 km, then 2 km at 30 mph or 50 km/h. '
      'Stay on the M4 past Lloyd Way.',
    );

    expect(tts.spoken, [
      'In 1 yard, then 55 yards. Continue for 1 mile, then 2 miles. '
          'Clearance 1 foot, then 8 feet. In 1 metre, then 400 metres. '
          'Continue for 1 kilometre, then 2 kilometres at '
          '30 miles per hour or 50 kilometres per hour. '
          'Stay on the M4 past Lloyd Way.',
    ]);
  });

  test('system TTS uses one short focus lease without plugin focus', () async {
    final tts = _VoiceRecordingTts();
    final focus = _RecordingAudioFocus();
    final lifecycle = <SpokenGuidanceLifecycleEvent>[];
    final voiceEngine = FlutterTtsSpokenGuidanceEngine(
      tts: tts,
      audioFocus: focus,
      onLifecycle: (_, event) => lifecycle.add(event),
    );

    await voiceEngine.speak(
      'Speed camera',
      audioClass: SpokenAudioClass.safety,
    );

    expect(focus.audioClasses, [SpokenAudioClass.safety]);
    expect(focus.abandonCalls, 1);
    expect(tts.focusValues, [isFalse]);
    expect(lifecycle, [
      SpokenGuidanceLifecycleEvent.focusAcquired,
      SpokenGuidanceLifecycleEvent.playbackCompleted,
    ]);
  });

  test(
    'system TTS stays silent when another audio owner denies focus',
    () async {
      final tts = _VoiceRecordingTts();
      final lifecycle = <SpokenGuidanceLifecycleEvent>[];
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        audioFocus: _RecordingAudioFocus(granted: false),
        onLifecycle: (_, event) => lifecycle.add(event),
      );

      await expectLater(
        voiceEngine.speak('Turn right'),
        throwsA(isA<SpokenGuidanceFocusDenied>()),
      );

      expect(tts.spoken, isEmpty);
      expect(lifecycle, [SpokenGuidanceLifecycleEvent.focusDenied]);
    },
  );

  test('a phrase the phone refuses is not reported as spoken', () async {
    final voiceEngine = FlutterTtsSpokenGuidanceEngine(
      tts: _VoiceRecordingTts(speakResult: 0),
      intercom: IntercomAudioPreferences.inMemory(),
    );

    await expectLater(
      voiceEngine.speak('Turn right'),
      throwsA(isA<SpokenGuidancePlaybackFailed>()),
    );
  });

  group('helmet audio choices', () {
    const mix = IosTextToSpeechAudioCategoryOptions.mixWithOthers;
    const duck = IosTextToSpeechAudioCategoryOptions.duckOthers;

    test(
      'other audio is lowered only while the rider wants it to be',
      () async {
        final intercom = IntercomAudioPreferences.inMemory();
        final tts = _VoiceRecordingTts();
        final voiceEngine = FlutterTtsSpokenGuidanceEngine(
          tts: tts,
          intercom: intercom,
        );

        await voiceEngine.configure();
        await voiceEngine.speak('Turn left');
        expect(tts.sessions.single.$1, IosTextToSpeechAudioCategory.playback);
        expect(tts.sessions.single.$2, [mix, duck]);

        await intercom.setDuckBackgroundAudio(false);
        await voiceEngine.speak('Turn right');
        expect(tts.sessions, hasLength(2));
        expect(tts.sessions.last.$2, [mix]);
      },
    );

    test('call audio is asked for, and given back after the prompt', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final tts = _VoiceRecordingTts();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        intercom: IntercomAudioPreferences.inMemory(
          duckBackgroundAudio: false,
          bluetoothScoFallback: true,
        ),
      );

      await voiceEngine.configure();
      expect(tts.sessionActive, [true, false]);
      await voiceEngine.speak('Turn left');

      final (category, options) = tts.sessions.single;
      expect(category, IosTextToSpeechAudioCategory.playAndRecord);
      expect(
        options,
        contains(IosTextToSpeechAudioCategoryOptions.allowBluetooth),
      );
      expect(options, isNot(contains(duck)));
      expect(tts.sessionActive.last, isFalse);
    });

    test('a switch saved in Settings reaches the next prompt', () async {
      SharedPreferences.setMockInitialValues({});
      final tone = _RecordingTone();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: _VoiceRecordingTts(),
        wakeTone: tone,
      );

      await voiceEngine.speak('Turn left');
      expect(tone.played, isEmpty);

      final settings = await IntercomAudioPreferences.load();
      await settings.setHfpPreambleEnabled(true);
      await voiceEngine.speak('Turn right');
      expect(tone.played, [const Duration(milliseconds: 450)]);
    });

    test('the wake tone finishes before the words start', () async {
      final tone = _RecordingTone(waits: true);
      final tts = _VoiceRecordingTts();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        wakeTone: tone,
        intercom: IntercomAudioPreferences.inMemory(hfpPreambleEnabled: true),
      );

      final speaking = voiceEngine.speak('Turn left');
      await pumpEventQueue();
      expect(tone.played, hasLength(1));
      expect(tts.spoken, isEmpty);

      tone.finish();
      await speaking;
      expect(tts.spoken, ['Turn left']);
    });

    test('speech stopped during the wake tone stays stopped', () async {
      final tone = _RecordingTone(waits: true);
      final tts = _VoiceRecordingTts();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        wakeTone: tone,
        intercom: IntercomAudioPreferences.inMemory(hfpPreambleEnabled: true),
      );

      final speaking = expectLater(
        voiceEngine.speak('Turn left'),
        throwsA(isA<SpokenGuidanceSuperseded>()),
      );
      await pumpEventQueue();
      await voiceEngine.stop();
      await speaking;
      expect(tts.spoken, isEmpty);
    });

    test('a wake tone that cannot play does not cost the prompt', () async {
      final tts = _VoiceRecordingTts();
      final voiceEngine = FlutterTtsSpokenGuidanceEngine(
        tts: tts,
        wakeTone: _RecordingTone(fails: true),
        intercom: IntercomAudioPreferences.inMemory(hfpPreambleEnabled: true),
      );

      await voiceEngine.speak('Turn left');
      expect(tts.spoken, ['Turn left']);
    });

    test('the wake tone is joined to the front of rendered speech', () {
      const leadIn = Duration(milliseconds: 450);
      final speech = headsetWakeToneWav(const Duration(seconds: 1));
      final joined = prependHeadsetWakeTone(speech, leadIn)!;
      const toneBytes = 24000 * 450 ~/ 1000 * 2;

      expect(joined, hasLength(speech.length + toneBytes));
      expect(joined.sublist(44 + toneBytes), speech.sublist(44));
      final header = ByteData.sublistView(joined);
      expect(header.getUint32(4, Endian.little), joined.length - 8);
      expect(header.getUint32(24, Endian.little), 24000);
      expect(header.getUint32(40, Endian.little), joined.length - 44);
      // Sound, not silence.
      expect(joined.sublist(44, 44 + toneBytes).any((b) => b != 0), isTrue);
      expect(prependHeadsetWakeTone(Uint8List(100), leadIn), isNull);
    });
  });
}

class _RecordingTone implements HeadsetWakeTone {
  _RecordingTone({this.waits = false, this.fails = false});

  final bool waits;
  final bool fails;
  final played = <Duration>[];
  final _finished = Completer<void>();

  void finish() => _finished.complete();

  @override
  Future<void> play(Duration duration) async {
    played.add(duration);
    if (fails) throw StateError('no player');
    if (waits) await _finished.future;
  }

  @override
  Future<void> stop() async {
    if (!_finished.isCompleted) _finished.complete();
  }
}

class _RecordingEngine implements SpokenGuidanceEngine {
  final spoken = <String>[];
  final audioClasses = <SpokenAudioClass>[];
  int configureCalls = 0;
  bool stopped = false;

  bool get configured => configureCalls > 0;

  @override
  Future<void> configure() async => configureCalls += 1;

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    spoken.add(phrase);
    audioClasses.add(audioClass);
  }

  @override
  Future<void> stop() async => stopped = true;
}

class _BlockingRecordingEngine extends _RecordingEngine {
  final _pending = <Completer<void>>[];
  Completer<void> _changed = Completer<void>();

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) {
    spoken.add(phrase);
    audioClasses.add(audioClass);
    final completion = Completer<void>();
    _pending.add(completion);
    _changed.complete();
    _changed = Completer<void>();
    return completion.future;
  }

  Future<void> waitForCallCount(int count) async {
    while (spoken.length < count) {
      final changed = _changed.future;
      if (spoken.length >= count) return;
      await changed;
    }
  }

  void completeNext() {
    if (_pending.isEmpty) return;
    _pending.removeAt(0).complete();
  }

  void completeAll() {
    while (_pending.isNotEmpty) {
      completeNext();
    }
  }

  @override
  Future<void> stop() async {
    stopped = true;
    completeAll();
  }
}

class _DenyOnceEngine extends _RecordingEngine {
  int attempts = 0;

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    attempts += 1;
    if (attempts == 1) throw const SpokenGuidanceFocusDenied();
    await super.speak(phrase, audioClass: audioClass);
  }
}

class _WarmableRecordingEngine extends _RecordingEngine
    implements WarmableSpokenGuidanceEngine {
  int warmCalls = 0;

  @override
  Future<void> warmUp() async => warmCalls += 1;
}

class _VoiceListTts extends FlutterTts {
  @override
  Future<dynamic> get getVoices async => [
    {
      'name': 'Daniel',
      'locale': 'en-GB',
      'identifier': 'daniel',
      'quality': 'enhanced',
      'gender': 'male',
    },
    {'name': 'Thomas', 'locale': 'fr-FR', 'identifier': 'thomas'},
    {'name': 'Chantal', 'locale': 'fr_CA'},
    {'name': 'Kyoko', 'locale': 'ja-JP'},
    {'name': 'Unrelated', 'locale': 'eng'},
    {'name': '', 'locale': 'en-US'},
  ];
}

class _VoiceRecordingTts extends FlutterTts {
  _VoiceRecordingTts({
    this.voiceResult = 1,
    this.speakResult = 1,
    this.installed = const [],
    this.languages = const {'en-GB'},
  });

  final List<Map<String, String>> installed;
  final Set<String> languages;
  final requestedLanguages = <String>[];
  int catalogueReads = 0;

  @override
  Future<dynamic> get getVoices async {
    catalogueReads++;
    return installed;
  }

  @override
  Future<dynamic> setLanguage(String language) async {
    requestedLanguages.add(language);
    return languages.contains(language) ? 1 : 0;
  }

  final int voiceResult;
  final int speakResult;
  final sessionActive = <bool>[];
  final sessions =
      <
        (
          IosTextToSpeechAudioCategory,
          List<IosTextToSpeechAudioCategoryOptions>,
        )
      >[];
  final voices = <Map<String, String>>[];
  final spoken = <String>[];
  int clearVoiceCalls = 0;
  final focusValues = <bool>[];

  @override
  Future<dynamic> setVoice(Map<String, String> voice) async {
    voices.add(voice);
    return voiceResult;
  }

  @override
  Future<dynamic> clearVoice() async => clearVoiceCalls += 1;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    spoken.add(text);
    focusValues.add(focus);
    return speakResult;
  }

  @override
  Future<dynamic> stop() async => 1;

  @override
  Future<dynamic> setSharedInstance(bool sharedSession) async =>
      sessionActive.add(sharedSession);

  @override
  Future<dynamic> setIosAudioCategory(
    IosTextToSpeechAudioCategory category,
    List<IosTextToSpeechAudioCategoryOptions> options, [
    IosTextToSpeechAudioMode mode = IosTextToSpeechAudioMode.defaultMode,
  ]) async => sessions.add((category, options));

  @override
  Future<dynamic> setAudioAttributesForNavigation() async {}

  @override
  Future<dynamic> setSpeechRate(double rate) async {}

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async {}
}

class _RecordingAudioFocus implements SpokenGuidanceAudioFocus {
  _RecordingAudioFocus({this.granted = true});

  final bool granted;
  final audioClasses = <SpokenAudioClass>[];
  int abandonCalls = 0;

  @override
  bool get managesPlatformFocus => true;

  @override
  Future<bool> acquire({
    required SpokenAudioClass audioClass,
    required SpokenGuidanceFocusLost onLost,
  }) async {
    audioClasses.add(audioClass);
    return granted;
  }

  @override
  Future<void> abandon() async => abandonCalls += 1;
}

class _SlowConfigurationEngine extends _RecordingEngine {
  final configurationReady = Completer<void>();
  @override
  Future<void> configure() => configurationReady.future;
}
