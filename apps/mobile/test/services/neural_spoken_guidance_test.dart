import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:ride_relay/services/intercom_audio_policy.dart';
import 'package:ride_relay/services/natural_voice_pack.dart';
import 'package:ride_relay/services/neural_spoken_guidance.dart';
import 'package:ride_relay/services/spoken_audio_mode.dart';
import 'package:ride_relay/services/spoken_guidance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('natural voice warm-up primes inference exactly once', () async {
    final backend = _RecordingBackend();
    final engine = NeuralSpokenGuidanceEngine(
      backend: backend,
      voiceProvider: () => NaturalNavigationVoice.george,
      audioConfigurator: () async {},
    );

    await Future.wait([engine.prepare(), engine.prepare()]);
    await engine.prepare();

    expect(backend.prepareCalls, 1);
    expect(backend.generatedPhrases, ['Ready.']);
    expect(backend.allowCachedAudio, [isFalse]);
  });

  group('helmet audio choices', () {
    AudioContext context(
      IntercomAudioPreferences intercom, {
      bool managed = false,
    }) => NeuralSpokenGuidanceEngine.spokenAudioContext(
      intercom: intercom,
      audioClass: SpokenAudioClass.navigation,
      platformFocusManaged: managed,
    );

    test('decide the audio session', () {
      final usual = context(IntercomAudioPreferences.inMemory());
      expect(usual.iOS.category, AVAudioSessionCategory.playback);
      expect(usual.iOS.options, {
        AVAudioSessionOptions.mixWithOthers,
        AVAudioSessionOptions.duckOthers,
      });
      expect(usual.android.audioFocus, AndroidAudioFocus.gainTransientMayDuck);

      final full = context(
        IntercomAudioPreferences.inMemory(duckBackgroundAudio: false),
      );
      expect(full.iOS.options, {AVAudioSessionOptions.mixWithOthers});
      expect(full.android.audioFocus, AndroidAudioFocus.none);

      final call = context(
        IntercomAudioPreferences.inMemory(bluetoothScoFallback: true),
      );
      expect(call.iOS.category, AVAudioSessionCategory.playAndRecord);
      expect(call.iOS.options, contains(AVAudioSessionOptions.allowBluetooth));
    });

    test('put the wake tone in the same file as the words', () async {
      final directory = await Directory.systemTemp.createTemp('wake-tone');
      addTearDown(() => directory.delete(recursive: true));
      final speech = headsetWakeToneWav(const Duration(seconds: 1));
      final rendered = File('${directory.path}/speech.wav');
      await rendered.writeAsBytes(speech);

      for (final enabled in [false, true]) {
        final player = _RecordingPlayer();
        final engine = NeuralSpokenGuidanceEngine(
          backend: _FileBackend(rendered.path),
          voiceProvider: () => NaturalNavigationVoice.george,
          audioConfigurator: () async {},
          player: player,
          intercom: IntercomAudioPreferences.inMemory(
            hfpPreambleEnabled: enabled,
          ),
        );
        await engine.speak('Turn left');

        final played = File((player.played.single as DeviceFileSource).path);
        expect(
          played.lengthSync(),
          speech.length + (enabled ? 24000 * 450 ~/ 1000 * 2 : 0),
        );
      }
    });
  });

  test('a rendered prompt that is no longer what the ride says is dropped, '
      'not given to the system voice (#616)', () async {
    final playbackCalls = <String>[];
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      final channel = MethodChannel(name);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            playbackCalls.add(call.method);
            throw PlatformException(code: 'unexpected-stale-playback');
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    }
    var phrase = 'In 400 metres, turn left';
    final backend = _RecordingBackend()
      ..onGenerate = (text) {
        if (text != 'Ready.') phrase = 'In 300 metres, turn left';
      };
    final natural = NeuralSpokenGuidanceEngine(
      backend: backend,
      voiceProvider: () => NaturalNavigationVoice.george,
      audioConfigurator: () async {},
    );
    final fallback = _RecordingEngine();
    final engine = FailSafeNeuralSpokenGuidanceEngine(
      neural: natural,
      fallback: fallback,
    );
    await engine.configure();
    await engine.warmUp();
    // What counts as stale is the caller's to say (`currentGuidancePhrase`);
    // a different phrase here is a prompt the ride has moved on from. The
    // caller has not consumed its stage, so the next fix announces it again.
    await expectLater(
      engine.speakFresh(() => phrase),
      throwsA(isA<SpokenGuidanceSuperseded>()),
    );
    expect(backend.generatedPhrases, contains('In 400 metres, turn left'));
    expect(
      fallback.spoken,
      isEmpty,
      reason: 'a superseded prompt is not a failure of the natural voice',
    );
    expect(
      playbackCalls,
      isEmpty,
      reason: 'reject stale inference before touching the player',
    );
  });

  test('a passed turn is silent when neural synthesis completes', () async {
    String? phrase = 'In 400 metres, turn left';
    final backend = _RecordingBackend()
      ..onGenerate = (text) {
        if (text != 'Ready.') phrase = null;
      };
    final natural = NeuralSpokenGuidanceEngine(
      backend: backend,
      voiceProvider: () => NaturalNavigationVoice.george,
      audioConfigurator: () async {},
    );
    final fallback = _RecordingEngine();
    final engine = FailSafeNeuralSpokenGuidanceEngine(
      neural: natural,
      fallback: fallback,
    );
    await engine.configure();
    await engine.warmUp();
    await expectLater(
      engine.speakFresh(() => phrase),
      throwsA(isA<SpokenGuidanceSuperseded>()),
    );
    expect(fallback.spoken, isEmpty);
  });

  test('a neural utterance that starts in time is used whole', () async {
    final neural = _FakeNeuralStarter();
    final fallback = _RecordingEngine();
    final outputs = <SpokenGuidanceOutput>[];
    final engine = FailSafeNeuralSpokenGuidanceEngine(
      neural: neural,
      fallback: fallback,
      startDeadline: const Duration(milliseconds: 20),
      onOutput: (_, output) => outputs.add(output),
    );

    await engine.configure();
    await engine.speak('Oliver is off course near Siston Common.');

    expect(neural.phrases, ['Oliver is off course near Siston Common.']);
    expect(fallback.spoken, isEmpty);
    expect(outputs, [SpokenGuidanceOutput.natural]);
  });

  test(
    'a late neural result is cancelled and OS speech gets the same text',
    () async {
      final neural = _FakeNeuralStarter(
        neverStarts: true,
        prepareDelay: const Duration(milliseconds: 40),
      );
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 5),
        onOutput: (_, output) => outputs.add(output),
      );

      await engine.configure();
      await engine.speak('In 400 yards, turn right onto Wickwar Road.');

      expect(neural.cancelCalls, 1);
      expect(neural.stopCalls, 0, reason: 'the warmed model stays available');
      expect(fallback.spoken, ['In 400 yards, turn right onto Wickwar Road.']);
      expect(outputs, [SpokenGuidanceOutput.systemFallback]);
    },
  );

  test(
    'one missed deadline retries the natural voice on the next prompt',
    () async {
      final neural = _FakeNeuralStarter(
        missedStarts: 1,
        prepareDelay: const Duration(milliseconds: 40),
      );
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 5),
        onOutput: (_, output) => outputs.add(output),
      );

      await engine.configure();
      await engine.speak('First prompt');
      await engine.speak('Second prompt');

      expect(neural.phrases, ['First prompt', 'Second prompt']);
      expect(neural.cancelCalls, 1);
      expect(fallback.spoken, ['First prompt']);
      expect(outputs, [
        SpokenGuidanceOutput.systemFallback,
        SpokenGuidanceOutput.natural,
      ]);
    },
  );

  test(
    'configure tracks background warm-up for the first instruction',
    () async {
      final neural = _FakeNeuralStarter(
        prepareDelay: const Duration(milliseconds: 40),
        startDelay: const Duration(milliseconds: 30),
      );
      final fallback = _RecordingEngine();
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 80),
      );

      await engine.configure();
      await engine.speak('First instruction');

      expect(fallback.spoken, isEmpty);
      expect(neural.phrases, ['First instruction']);
    },
  );

  test(
    'explicit warm-up completes model preparation before an alert',
    () async {
      final neural = _FakeNeuralStarter();
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: _RecordingEngine(),
      );

      await engine.configure();
      await engine.warmUp();
      await engine.speak('Speed camera, in 150 yards.');

      expect(neural.prepareCalls, 1);
      expect(neural.preparedBeforeFirstPhrase, isTrue);
    },
  );

  test(
    'a warmed on-device voice gets its generation window for a safety alert',
    () async {
      final neural = _FakeNeuralStarter(
        startDelay: const Duration(milliseconds: 30),
      );
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 60),
        onOutput: (_, output) => outputs.add(output),
      );

      await engine.configure();
      await engine.warmUp();
      await engine.speak('Speed camera, in 150 yards.');

      expect(fallback.spoken, isEmpty);
      expect(outputs, [SpokenGuidanceOutput.natural]);
    },
  );

  test(
    'a warmed voice that exceeds its latency budget falls back cleanly to OS '
    'speech and stays available for the next timely prompt',
    () async {
      final neural = _FakeNeuralStarter(
        startDelay: const Duration(milliseconds: 30),
      );
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 10),
        onOutput: (_, output) => outputs.add(output),
      );

      await engine.configure();
      await engine.warmUp();
      await engine.speak(
        'In 2 miles, at the roundabout, take the third exit onto Wickwar Road.',
      );

      expect(fallback.spoken, [
        'In 2 miles, at the roundabout, take the third exit onto Wickwar Road.',
      ]);
      expect(neural.cancelCalls, 1);
      expect(
        neural.stopCalls,
        0,
        reason: 'a single slow render must keep the warmed model loaded',
      );
      expect(outputs, [SpokenGuidanceOutput.systemFallback]);
    },
  );

  test(
    'the first alert keeps the natural voice while warm-up is in flight',
    () async {
      final neural = _FakeNeuralStarter(
        prepareDelay: const Duration(milliseconds: 40),
        startDelay: const Duration(milliseconds: 30),
      );
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      final engine = FailSafeNeuralSpokenGuidanceEngine(
        neural: neural,
        fallback: fallback,
        startDeadline: const Duration(milliseconds: 5),
        warmedStartDeadline: const Duration(milliseconds: 60),
        onOutput: (_, output) => outputs.add(output),
      );

      await engine.configure();
      final warming = engine.warmUp();
      await Future<void>.delayed(const Duration(milliseconds: 1));
      await engine.speak('Speed camera, in 150 yards.');
      await warming;

      expect(fallback.spoken, isEmpty);
      expect(outputs, [SpokenGuidanceOutput.natural]);
    },
  );

  test(
    'only English warms and uses Sherpa across live language changes',
    () async {
      var locale = const Locale('fr');
      final neural = _FakeNeuralStarter();
      final fallback = _RecordingEngine();
      final outputs = <SpokenGuidanceOutput>[];
      var creations = 0;
      final engine = AdaptiveNeuralSpokenGuidanceEngine(
        enabled: () => true,
        languageLocaleProvider: () => locale,
        neuralFactory: () {
          creations++;
          return neural;
        },
        fallback: fallback,
        onOutput: (_, output) => outputs.add(output),
      );
      await engine.configure();
      await engine.warmUp();
      await engine.speak('Tournez à droite.');
      expect(creations, 0);
      expect(neural.prepareCalls, 0);
      locale = const Locale('en', 'GB');
      await engine.speak('Turn right.');
      locale = const Locale('ja');
      await engine.speak('右に曲がってください。');
      expect(neural.stopCalls, 1);
      locale = const Locale('ar');
      await engine.speak('انتبه.', audioClass: SpokenAudioClass.safety);
      locale = const Locale('en', 'US');
      await engine.speak('Turn left.');
      expect(creations, 2);
      expect(neural.phrases, ['Turn right.', 'Turn left.']);
      expect(fallback.spoken, ['Tournez à droite.', '右に曲がってください。', 'انتبه.']);
      expect(fallback.classes, [
        SpokenAudioClass.navigation,
        SpokenAudioClass.navigation,
        SpokenAudioClass.safety,
      ]);
      expect(outputs, [
        SpokenGuidanceOutput.systemFallback,
        SpokenGuidanceOutput.natural,
        SpokenGuidanceOutput.systemFallback,
        SpokenGuidanceOutput.systemFallback,
        SpokenGuidanceOutput.natural,
      ]);
    },
  );

  test(
    'disabling natural speech during a ride immediately uses fallback',
    () async {
      var enabled = true;
      final neural = _FakeNeuralStarter();
      final fallback = _RecordingEngine();
      final engine = AdaptiveNeuralSpokenGuidanceEngine(
        enabled: () => enabled,
        neuralFactory: () => neural,
        fallback: fallback,
      );

      await engine.configure();
      await engine.speak('First prompt');
      enabled = false;
      await engine.speak('Second prompt');

      expect(neural.phrases, ['First prompt']);
      expect(fallback.spoken, ['Second prompt']);
    },
  );
}

class _FakeNeuralStarter implements NeuralSpeechStarter {
  _FakeNeuralStarter({
    this.neverStarts = false,
    this.missedStarts = 0,
    this.startDelay,
    this.prepareDelay,
  }) : _remainingMissedStarts = missedStarts;

  final bool neverStarts;
  final int missedStarts;
  final Duration? startDelay;
  final Duration? prepareDelay;
  int _remainingMissedStarts;
  final phrases = <String>[];
  int prepareCalls = 0;
  int cancelCalls = 0;
  int stopCalls = 0;
  bool prepared = false;
  bool? preparedBeforeFirstPhrase;

  @override
  Future<void> prepare() async {
    prepareCalls += 1;
    if (prepareDelay case final delay?) await Future<void>.delayed(delay);
    prepared = true;
  }

  @override
  NeuralSpeechAttempt beginSpeak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) {
    preparedBeforeFirstPhrase ??= prepared;
    phrases.add(phrase);
    final missesStart = neverStarts || _remainingMissedStarts > 0;
    if (_remainingMissedStarts > 0) _remainingMissedStarts -= 1;
    return NeuralSpeechAttempt(
      missesStart
          ? Completer<void>().future
          : startDelay == null
          ? Future<void>.value()
          : Future<void>.delayed(startDelay!),
      Future<void>.value(),
    );
  }

  @override
  Future<void> cancelCurrentAttempt() async => cancelCalls += 1;

  @override
  Future<void> stop() async => stopCalls += 1;
}

class _RecordingEngine implements SpokenGuidanceEngine {
  final spoken = <String>[];
  final classes = <SpokenAudioClass>[];

  @override
  Future<void> configure() async {}

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    spoken.add(phrase);
    classes.add(audioClass);
  }

  @override
  Future<void> stop() async {}
}

class _RecordingBackend implements NeuralSpeechBackend {
  void Function(String)? onGenerate;
  int prepareCalls = 0;
  final generatedPhrases = <String>[];
  final allowCachedAudio = <bool>[];

  @override
  Future<void> prepare() async => prepareCalls += 1;

  @override
  Future<String> generate({
    required String phrase,
    required NaturalNavigationVoice voice,
    bool allowCachedAudio = true,
  }) async {
    generatedPhrases.add(phrase);
    onGenerate?.call(phrase);
    this.allowCachedAudio.add(allowCachedAudio);
    return '/tmp/natural-voice-prime.wav';
  }

  @override
  Future<void> abort() async {}
}

class _FileBackend implements NeuralSpeechBackend {
  _FileBackend(this.file);

  final String file;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> generate({
    required String phrase,
    required NaturalNavigationVoice voice,
    bool allowCachedAudio = true,
  }) async => file;

  @override
  Future<void> abort() async {}
}

/// Finishes each file as soon as it is played.
class _RecordingPlayer extends Fake implements AudioPlayer {
  final _completions = StreamController<void>.broadcast();
  final played = <Source>[];

  @override
  Stream<void> get onPlayerComplete => _completions.stream;

  @override
  Future<void> setAudioContext(AudioContext ctx) async {}

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    played.add(source);
    _completions.add(null);
  }
}
