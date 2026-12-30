import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Locale;

import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'intercom_audio_policy.dart';
import 'natural_voice_pack.dart';
import 'navigation_language.dart';
import 'spoken_audio_mode.dart';
import 'spoken_guidance.dart';
import 'spoken_guidance_audio_focus.dart';

/// Starts neural audio or reports why it could not start. Completion never
/// carries an error: once the deadline has chosen a fallback, a late worker
/// failure must not surface as an unhandled asynchronous error.
class NeuralSpeechAttempt {
  NeuralSpeechAttempt(this.started, this.completed);

  final Future<void> started;
  final Future<void> completed;
}

abstract interface class NeuralSpeechStarter {
  Future<void> prepare();

  NeuralSpeechAttempt beginSpeak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  });

  /// Abandons one deadline-losing utterance without unloading the model that a
  /// later prompt can still use.
  Future<void> cancelCurrentAttempt();

  Future<void> stop();
}

abstract interface class FreshNeuralSpeechStarter {
  NeuralSpeechAttempt beginSpeakFresh(
    CurrentSpokenPhrase currentPhrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  });
}

abstract interface class NeuralSpeechBackend {
  Future<void> prepare();

  Future<String> generate({
    required String phrase,
    required NaturalNavigationVoice voice,
    bool allowCachedAudio = true,
  });

  Future<void> abort();
}

/// Persistent, background-isolate Sherpa-ONNX backend. Loading a 134 MB model
/// or running inference on Flutter's UI isolate would make map interaction
/// stutter precisely when a rider needs it.
class SherpaOnnxNeuralSpeechBackend implements NeuralSpeechBackend {
  SherpaOnnxNeuralSpeechBackend({required this.modelDirectory});

  static const _cacheLimitBytes = 50 * 1024 * 1024;
  static const _cacheFileLimit = 80;

  final String modelDirectory;
  _SherpaVoiceWorker? _worker;
  Future<_SherpaVoiceWorker>? _preparing;
  Directory? _cacheDirectory;
  int _lifecycle = 0;

  @override
  Future<void> prepare() async {
    if (_worker != null) return;
    final lifecycle = _lifecycle;
    final preparing = _preparing ??= _SherpaVoiceWorker.spawn(modelDirectory);
    try {
      final worker = await preparing;
      if (lifecycle != _lifecycle) {
        await worker.dispose();
        throw const _NeuralSpeechSuperseded();
      }
      _worker = worker;
      _cacheDirectory ??= Directory(
        path.join(
          (await getTemporaryDirectory()).path,
          DownloadedNaturalVoicePackStore.cacheDirectoryName,
        ),
      );
      await _cacheDirectory!.create(recursive: true);
      unawaited(_trimCache(_cacheDirectory!).catchError((Object _) {}));
    } finally {
      if (identical(_preparing, preparing)) _preparing = null;
    }
  }

  @override
  Future<String> generate({
    required String phrase,
    required NaturalNavigationVoice voice,
    bool allowCachedAudio = true,
  }) async {
    await prepare();
    final cache = _cacheDirectory!;
    final key = sha256
        .convert(
          utf8.encode(
            '$phrase\u0000${voice.name}\u0000'
            '${DownloadedNaturalVoicePackStore.packId}\u00001.0',
          ),
        )
        .toString();
    final output = File(path.join(cache.path, '$key.wav'));
    if (allowCachedAudio && output.existsSync() && output.lengthSync() > 44) {
      await output.setLastModified(DateTime.now());
      return output.path;
    }
    if (output.existsSync()) await output.delete();
    await _worker!.generate(
      phrase: phrase,
      speakerId: voice.speakerId,
      outputPath: output.path,
    );
    if (!output.existsSync() || output.lengthSync() <= 44) {
      throw StateError('The neural voice produced no audio.');
    }
    unawaited(_trimCache(cache).catchError((Object _) {}));
    return output.path;
  }

  @override
  Future<void> abort() async {
    _lifecycle += 1;
    final worker = _worker;
    final preparing = _preparing;
    _worker = null;
    _preparing = null;
    await worker?.dispose();
    if (preparing != null) {
      // A model that is still loading cannot be synchronously killed because
      // its isolate handle has not reached this object yet. Dispose it the
      // instant spawning finishes so a deadline fallback cannot leak 134 MB.
      unawaited(
        preparing
            .then((lateWorker) => lateWorker.dispose())
            .catchError((Object _) {}),
      );
    }
  }

  static Future<void> _trimCache(Directory directory) async {
    if (!directory.existsSync()) return;
    final files =
        directory
            .listSync()
            .whereType<File>()
            .where((file) => path.extension(file.path) == '.wav')
            .toList()
          ..sort(
            (first, second) =>
                first.lastModifiedSync().compareTo(second.lastModifiedSync()),
          );
    var bytes = files.fold<int>(0, (total, file) => total + file.lengthSync());
    while (files.isNotEmpty &&
        (files.length > _cacheFileLimit || bytes > _cacheLimitBytes)) {
      final oldest = files.removeAt(0);
      bytes -= oldest.lengthSync();
      await oldest.delete();
    }
  }
}

/// Plays complete neural utterances with navigation-grade audio focus.
class NeuralSpokenGuidanceEngine
    implements
        SpokenGuidanceEngine,
        NeuralSpeechStarter,
        FreshNeuralSpeechStarter {
  NeuralSpokenGuidanceEngine({
    required this.backend,
    required this.voiceProvider,
    // `player` is a public injection point; naming this `this._player` would
    // make the named parameter private outside this library.
    AudioPlayer? player,
    this._audioConfigurator,
    this.disposePlayerOnStop = false,
    this._audioFocus,
    this.onLifecycle,
    this.intercom,
    // ignore: prefer_initializing_formals
  }) : _player = player;

  final NeuralSpeechBackend backend;
  final NaturalNavigationVoice Function() voiceProvider;
  AudioPlayer? _player;
  final Future<void> Function()? _audioConfigurator;

  /// Null reads the saved choices for each prompt.
  final IntercomAudioPreferences? intercom;
  final bool disposePlayerOnStop;
  final SpokenGuidanceAudioFocus? _audioFocus;
  final SpokenGuidanceLifecycleObserver? onLifecycle;
  int _attemptGeneration = 0;
  String? _activePhrase;
  Completer<void>? _playbackCancelled;
  int _preparationGeneration = 0;
  Future<void>? _preparing;
  bool _prepared = false;

  static const _warmUpPhrase = 'Ready.';

  @override
  Future<void> prepare() async {
    if (_prepared) return;
    final generation = _preparationGeneration;
    final pending = _preparing ??= _prepareAndPrime();
    try {
      await pending;
      if (generation != _preparationGeneration) {
        throw const _NeuralSpeechSuperseded();
      }
      _prepared = true;
    } finally {
      if (identical(_preparing, pending)) _preparing = null;
    }
  }

  Future<void> _prepareAndPrime() async {
    await (_audioConfigurator ?? _configureAudio)();
    await backend.prepare();
    // Model loading alone does not exercise the inference path. Generate one
    // short, silent-to-the-user phrase during ride warm-up so the first real
    // instruction does not pay the runtime's one-off startup cost.
    await backend.generate(
      phrase: _warmUpPhrase,
      voice: voiceProvider(),
      // A cached WAV from an earlier ride proves only that inference was warm
      // then. This run must reach the freshly loaded model.
      allowCachedAudio: false,
    );
  }

  @override
  Future<void> configure() => prepare();

  @override
  NeuralSpeechAttempt beginSpeak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) {
    return beginSpeakFresh(() => phrase, audioClass: audioClass);
  }

  @override
  NeuralSpeechAttempt beginSpeakFresh(
    CurrentSpokenPhrase currentPhrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) {
    final started = Completer<void>();
    final completed = Completer<void>();
    final generation = ++_attemptGeneration;
    unawaited(() async {
      try {
        await prepare();
        final phrase = requireCurrentSpokenPhrase(currentPhrase);
        if (generation != _attemptGeneration) {
          throw const _NeuralSpeechSuperseded();
        }
        final choices = await currentIntercomAudioPreferences(intercom);
        var file = await backend.generate(
          phrase: choices.prepareSpokenText(phrase),
          voice: voiceProvider(),
        );
        if (choices.leadInDuration > Duration.zero) {
          file = await _withWakeTone(file, choices.leadInDuration);
        }
        if (generation != _attemptGeneration) {
          throw const _NeuralSpeechSuperseded();
        }
        // Never play a distance or junction that became stale during inference.
        // The caller decides what stale means (`currentGuidancePhrase`): it
        // returns the rendered phrase while it is still right, however long the
        // render took. A different phrase here supersedes this one, and the
        // fail-safe drops it; it does not hand it to the system voice (#616).
        if (requireCurrentSpokenPhrase(currentPhrase) != phrase) {
          throw const SpokenGuidanceSuperseded();
        }
        final player = _player ??= AudioPlayer();
        await player.setAudioContext(
          spokenAudioContext(
            intercom: choices,
            audioClass: audioClass,
            platformFocusManaged: _audioFocus?.managesPlatformFocus == true,
          ),
        );
        await player.setReleaseMode(ReleaseMode.stop);
        final finished = player.onPlayerComplete.first;
        final cancelled = Completer<void>();
        _playbackCancelled = cancelled;
        _activePhrase = phrase;
        final focus = _audioFocus;
        if (focus != null) {
          final acquired = await focus.acquire(
            audioClass: audioClass,
            onLost: () async {
              _notifyLifecycle(
                _activePhrase ?? phrase,
                SpokenGuidanceLifecycleEvent.playbackCancelled,
              );
              if (!cancelled.isCompleted) cancelled.complete();
              await player.stop();
            },
          );
          if (!acquired) {
            _notifyLifecycle(phrase, SpokenGuidanceLifecycleEvent.focusDenied);
            throw const _NeuralSpeechFocusDenied();
          }
          _notifyLifecycle(phrase, SpokenGuidanceLifecycleEvent.focusAcquired);
        }
        if (requireCurrentSpokenPhrase(currentPhrase) != phrase) {
          throw const SpokenGuidanceSuperseded();
        }
        await player.play(DeviceFileSource(file));
        if (!started.isCompleted) started.complete();
        await Future.any([finished, cancelled.future]);
        await releaseIosSpokenAudioSession(choices);
        if (!cancelled.isCompleted) {
          _notifyLifecycle(
            phrase,
            SpokenGuidanceLifecycleEvent.playbackCompleted,
          );
        }
      } on Object catch (error, stackTrace) {
        if (!started.isCompleted) started.completeError(error, stackTrace);
      } finally {
        _activePhrase = null;
        _playbackCancelled = null;
        await _audioFocus?.abandon();
        if (!completed.isCompleted) completed.complete();
      }
    }());
    return NeuralSpeechAttempt(started.future, completed.future);
  }

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async {
    final attempt = beginSpeak(phrase, audioClass: audioClass);
    await attempt.started;
    await attempt.completed;
  }

  @override
  Future<void> cancelCurrentAttempt() async {
    _attemptGeneration += 1;
    final cancelled = _playbackCancelled;
    if (cancelled != null && !cancelled.isCompleted) cancelled.complete();
    await _player?.stop();
    await _audioFocus?.abandon();
  }

  @override
  Future<void> stop() async {
    _attemptGeneration += 1;
    _preparationGeneration += 1;
    _prepared = false;
    _preparing = null;
    final cancelled = _playbackCancelled;
    if (cancelled != null && !cancelled.isCompleted) {
      final activePhrase = _activePhrase;
      if (activePhrase != null) {
        _notifyLifecycle(
          activePhrase,
          SpokenGuidanceLifecycleEvent.playbackCancelled,
        );
      }
      cancelled.complete();
    }
    final player = _player;
    if (player != null) {
      if (disposePlayerOnStop) {
        await player.dispose();
        _player = null;
      } else {
        await player.stop();
      }
    }
    await _audioFocus?.abandon();
    await backend.abort();
  }

  void _notifyLifecycle(String phrase, SpokenGuidanceLifecycleEvent event) {
    try {
      onLifecycle?.call(phrase, event);
    } on Object {
      // Diagnostics must never interfere with a spoken warning.
    }
  }

  /// The rendered speech with the wake tone in front of it, in one file.
  ///
  /// Playing the tone separately would leave a gap before the words, and would
  /// count against the deadline after which the phone's own voice takes over.
  static Future<String> _withWakeTone(String file, Duration leadIn) async {
    final output = File(
      '${path.withoutExtension(file)}-wake-${leadIn.inMilliseconds}.wav',
    );
    try {
      if (output.existsSync()) {
        await output.setLastModified(DateTime.now());
        return output.path;
      }
      final wav = prependHeadsetWakeTone(
        await File(file).readAsBytes(),
        leadIn,
      );
      if (wav == null) return file;
      final partial = File('${output.path}.part');
      await partial.writeAsBytes(wav, flush: true);
      await partial.rename(output.path);
      return output.path;
    } on Object {
      // The words matter more than the tone.
      return file;
    }
  }

  @visibleForTesting
  static AudioContext spokenAudioContext({
    required IntercomAudioPreferences intercom,
    required SpokenAudioClass audioClass,
    required bool platformFocusManaged,
  }) => AudioContext(
    android: AudioContextAndroid(
      contentType: AndroidContentType.speech,
      usageType: switch (audioClass) {
        SpokenAudioClass.navigation =>
          AndroidUsageType.assistanceNavigationGuidance,
        SpokenAudioClass.safety => AndroidUsageType.assistanceSonification,
      },
      audioFocus: platformFocusManaged || !intercom.duckBackgroundAudio
          ? AndroidAudioFocus.none
          : AndroidAudioFocus.gainTransientMayDuck,
    ),
    // The same session the phone voice uses: see
    // [FlutterTtsSpokenGuidanceEngine].
    iOS: AudioContextIOS(
      category: intercom.bluetoothScoFallback
          ? AVAudioSessionCategory.playAndRecord
          : AVAudioSessionCategory.playback,
      options: {
        AVAudioSessionOptions.mixWithOthers,
        if (intercom.duckBackgroundAudio) AVAudioSessionOptions.duckOthers,
        if (intercom.bluetoothScoFallback) ...{
          AVAudioSessionOptions.allowBluetooth,
          AVAudioSessionOptions.allowBluetoothA2DP,
          AVAudioSessionOptions.defaultToSpeaker,
        },
      },
    ),
  );

  Future<void> _configureAudio() async => AudioPlayer.global.setAudioContext(
    spokenAudioContext(
      intercom: await currentIntercomAudioPreferences(intercom),
      audioClass: SpokenAudioClass.navigation,
      platformFocusManaged: false,
    ),
  );
}

/// Uses the OS speech path while the neural model is unavailable, fails, or
/// exceeds its live-riding latency budget. Even once warmed, renders are capped
/// at [warmedStartDeadline] (default 2.5 s) so a slow turn announcement falls
/// back cleanly to OS speech instead of arriving hundreds of metres late.
class FailSafeNeuralSpokenGuidanceEngine
    implements
        SpokenGuidanceEngine,
        WarmableSpokenGuidanceEngine,
        FreshSpokenGuidanceEngine {
  FailSafeNeuralSpokenGuidanceEngine({
    required this.neural,
    required this.fallback,
    this.startDeadline = const Duration(milliseconds: 800),
    this.warmedStartDeadline = const Duration(milliseconds: 2500),
    this.onOutput,
  });

  final NeuralSpeechStarter neural;
  final SpokenGuidanceEngine fallback;
  final Duration startDeadline;
  final Duration warmedStartDeadline;
  final SpokenGuidanceOutputObserver? onOutput;
  bool _warmed = false;
  Future<void>? _warming;

  @override
  Future<void> configure() async {
    await fallback.configure();
    // Warming is intentionally not awaited. The first urgent prompt still has
    // an immediately configured OS voice while the model loads in parallel.
    // It is nevertheless tracked, so that prompt receives the longer deadline
    // reserved for a model whose one-off startup work is already under way.
    unawaited(warmUp().catchError((Object _) {}));
  }

  @override
  Future<void> warmUp() async {
    final pending = _warming ??= neural.prepare();
    try {
      await pending;
      _warmed = true;
    } finally {
      if (identical(_warming, pending)) _warming = null;
    }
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
    var phrase = requireCurrentSpokenPhrase(currentPhrase);
    final starter = neural;
    final attempt = starter is FreshNeuralSpeechStarter
        ? (starter as FreshNeuralSpeechStarter).beginSpeakFresh(
            currentPhrase,
            audioClass: audioClass,
          )
        : starter.beginSpeak(phrase, audioClass: audioClass);
    try {
      // Keep a strict upper latency bound even when warmed (default 2.5 s) so
      // a slow Kokoro render during a live turn falls back cleanly to OS TTS
      // rather than arriving hundreds of metres late or being dropped.
      final deadline = _warmed || _warming != null
          ? warmedStartDeadline
          : startDeadline;
      await attempt.started.timeout(deadline);
    } on Object catch (error) {
      await neural.cancelCurrentAttempt();
      // A superseded prompt is not a failure of the natural voice and is not
      // spoken by another one (#616). Either the phrase it rendered is no longer
      // what the ride would say (a turn passed, a later stage is due, the
      // distance moved on) or something stopped speech while it rendered. The
      // caller has not consumed the stage, so the next fix announces what is
      // true now, in the natural voice, instead of this prompt arriving late in
      // the system one.
      if (error is SpokenGuidanceSuperseded ||
          error is _NeuralSpeechSuperseded) {
        throw const SpokenGuidanceSuperseded();
      }
      // This prompt must not be late, but one slow generation must not disable
      // the installed natural voice for the rest of the ride. The model remains
      // warm and the next independently serialized prompt gets a fresh chance.
      phrase = requireCurrentSpokenPhrase(currentPhrase);
      await deliverCurrentSpokenPhrase(
        fallback,
        currentPhrase,
        audioClass: audioClass,
      );
      _reportOutput(phrase, SpokenGuidanceOutput.systemFallback);
      return;
    }
    _reportOutput(phrase, SpokenGuidanceOutput.natural);
    await attempt.completed;
  }

  void _reportOutput(String phrase, SpokenGuidanceOutput output) {
    try {
      onOutput?.call(phrase, output);
    } on Object {
      // Diagnostics and telemetry must never interfere with a spoken warning.
    }
  }

  @override
  Future<void> stop() async {
    await neural.stop();
    await fallback.stop();
  }
}

/// Keeps the Settings switch live during a ride. The ride shell creates its
/// speaker once, so choosing, disabling, or deleting a pack later must be read
/// at the next utterance rather than requiring the whole ride UI to restart.
class AdaptiveNeuralSpokenGuidanceEngine
    implements
        SpokenGuidanceEngine,
        WarmableSpokenGuidanceEngine,
        FreshSpokenGuidanceEngine {
  AdaptiveNeuralSpokenGuidanceEngine({
    required this.enabled,
    required this.neuralFactory,
    required this.fallback,
    this.languageLocaleProvider,
    this.onOutput,
  });

  final bool Function() enabled;
  final Locale? Function()? languageLocaleProvider;

  // The installed Sherpa pack is English-only. Check again for each phrase
  // so switching languages never needs to recreate the ride's speaker.
  bool get _useNatural =>
      (languageLocaleProvider?.call() ?? NavigationLanguage.currentLocale)
              .languageCode ==
          'en' &&
      enabled();

  final NeuralSpeechStarter Function() neuralFactory;
  final SpokenGuidanceEngine fallback;
  final SpokenGuidanceOutputObserver? onOutput;
  FailSafeNeuralSpokenGuidanceEngine? _active;
  bool _fallbackConfigured = false;

  @override
  Future<void> configure() async {
    await fallback.configure();
    _fallbackConfigured = true;
    if (_useNatural) await _ensureNatural();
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
    if (!_useNatural) {
      final previous = _active;
      _active = null;
      await previous?.neural.stop();
      if (!_fallbackConfigured) await configure();
      final phrase = requireCurrentSpokenPhrase(currentPhrase);
      await deliverCurrentSpokenPhrase(
        fallback,
        currentPhrase,
        audioClass: audioClass,
      );
      _reportOutput(phrase, SpokenGuidanceOutput.systemFallback);
      return;
    }
    await _ensureNatural();
    await _active!.speakFresh(currentPhrase, audioClass: audioClass);
  }

  @override
  Future<void> warmUp() async {
    if (!_useNatural) return;
    await _ensureNatural();
    await _active!.warmUp();
  }

  Future<void> _ensureNatural() async {
    if (_active != null) return;
    final active = FailSafeNeuralSpokenGuidanceEngine(
      neural: neuralFactory(),
      fallback: fallback,
      onOutput: onOutput,
    );
    _active = active;
    await active.configure();
    _fallbackConfigured = true;
  }

  void _reportOutput(String phrase, SpokenGuidanceOutput output) {
    try {
      onOutput?.call(phrase, output);
    } on Object {
      // Diagnostics and telemetry must never interfere with a spoken warning.
    }
  }

  @override
  Future<void> stop() async {
    await _active?.neural.stop();
    _active = null;
    await fallback.stop();
  }
}

class _SherpaVoiceWorker {
  _SherpaVoiceWorker(this._isolate, this._commands);

  final Isolate _isolate;
  final SendPort _commands;
  int _nextRequest = 0;
  bool _disposed = false;
  final Set<ReceivePort> _responses = {};

  static Future<_SherpaVoiceWorker> spawn(String modelDirectory) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_voiceWorkerEntry, (
      ready.sendPort,
      modelDirectory,
    ));
    final first = await ready.first;
    ready.close();
    if (first is _VoiceWorkerFailure) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError(first.message);
    }
    if (first is! SendPort) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError('The neural voice worker did not start.');
    }
    return _SherpaVoiceWorker(isolate, first);
  }

  Future<void> generate({
    required String phrase,
    required int speakerId,
    required String outputPath,
  }) async {
    if (_disposed) throw StateError('The neural voice worker was stopped.');
    final id = _nextRequest++;
    final response = ReceivePort();
    _responses.add(response);
    _commands.send(
      _VoiceGenerate(id, phrase, speakerId, outputPath, response.sendPort),
    );
    late final Object? message;
    try {
      message = await response.first;
    } finally {
      _responses.remove(response);
      response.close();
    }
    if (message is _VoiceWorkerFailure) throw StateError(message.message);
    if (message is! _VoiceGenerateDone) {
      throw StateError('The neural voice worker returned an invalid response.');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _isolate.kill(priority: Isolate.immediate);
    for (final response in _responses.toList(growable: false)) {
      response.close();
    }
    _responses.clear();
  }
}

void _voiceWorkerEntry((SendPort, String) arguments) {
  final (ready, modelDirectory) = arguments;
  sherpa.OfflineTts? tts;
  try {
    sherpa.initBindings();
    final config = sherpa.OfflineTtsConfig(
      model: sherpa.OfflineTtsModelConfig(
        kokoro: sherpa.OfflineTtsKokoroModelConfig(
          model: path.join(modelDirectory, 'model.int8.onnx'),
          voices: path.join(modelDirectory, 'voices.bin'),
          tokens: path.join(modelDirectory, 'tokens.txt'),
          dataDir: path.join(modelDirectory, 'espeak-ng-data'),
        ),
        numThreads: 2,
        debug: false,
        provider: 'cpu',
      ),
      maxNumSenetences: 1,
    );
    tts = sherpa.OfflineTts(config);
  } on Object catch (error) {
    ready.send(_VoiceWorkerFailure('$error'));
    return;
  }
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  commands.listen((message) {
    if (message is! _VoiceGenerate) return;
    try {
      final audio = tts!.generateWithConfig(
        text: message.phrase,
        config: sherpa.OfflineTtsGenerationConfig(
          sid: message.speakerId,
          speed: 1,
          silenceScale: 0.2,
        ),
      );
      final written = sherpa.writeWave(
        filename: message.outputPath,
        samples: audio.samples,
        sampleRate: audio.sampleRate,
      );
      if (!written) throw StateError('Could not write generated speech.');
      message.reply.send(_VoiceGenerateDone(message.id));
    } on Object catch (error) {
      message.reply.send(_VoiceWorkerFailure('$error'));
    }
  });
}

class _VoiceGenerate {
  const _VoiceGenerate(
    this.id,
    this.phrase,
    this.speakerId,
    this.outputPath,
    this.reply,
  );

  final int id;
  final String phrase;
  final int speakerId;
  final String outputPath;
  final SendPort reply;
}

class _VoiceGenerateDone {
  const _VoiceGenerateDone(this.id);
  final int id;
}

class _VoiceWorkerFailure {
  const _VoiceWorkerFailure(this.message);
  final String message;
}

class _NeuralSpeechSuperseded implements Exception {
  const _NeuralSpeechSuperseded();
}

class _NeuralSpeechFocusDenied implements Exception {
  const _NeuralSpeechFocusDenied();
}
