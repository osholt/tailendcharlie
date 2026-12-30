import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/spoken_guidance_controller.dart';
import '../../domain/distance_unit.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/auto_ride_recorder_policy.dart';
import '../../services/handlebar_controller.dart';
import '../../services/intercom_audio_policy.dart';
import '../../services/spoken_guidance.dart';
import '../../services/spoken_guidance_audio_focus.dart';
import 'regional_offline_packs_sheet.dart';
import 'settings_group.dart';

/// Helmet, safety, recording and regional offline-map controls for Settings.
class RiderExperienceSettingsSection extends StatefulWidget {
  const RiderExperienceSettingsSection({
    super.key,
    this.spokenGuidance,
    this.handlebarPreferences,
    this.intercomPreferences,
    this.distanceUnit = DistanceUnit.kilometres,
  });

  final SpokenGuidanceController? spokenGuidance;
  final HandlebarControllerPreferences? handlebarPreferences;
  final IntercomAudioPreferences? intercomPreferences;

  /// The unit the automatic recording distance is offered in.
  final DistanceUnit distanceUnit;

  @override
  State<RiderExperienceSettingsSection> createState() =>
      _RiderExperienceSettingsSectionState();
}

class _RiderExperienceSettingsSectionState
    extends State<RiderExperienceSettingsSection> {
  HandlebarControllerPreferences? _handlebar;
  IntercomAudioPreferences? _intercom;
  AutoRideRecorderPreferences? _autoRecord;
  bool _autoRecordEnabled = false;
  bool _ownsHandlebar = false;
  bool _ownsIntercom = false;
  bool _testingAudio = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant RiderExperienceSettingsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.distanceUnit != widget.distanceUnit) {
      unawaited(_matchAutoRecordDistance());
    }
  }

  @override
  void dispose() {
    if (_ownsHandlebar) _handlebar?.dispose();
    if (_ownsIntercom) _intercom?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final handlebar =
          widget.handlebarPreferences ??
          await HandlebarControllerPreferences.load();
      final intercom =
          widget.intercomPreferences ?? await IntercomAudioPreferences.load();
      final autoRecord = await AutoRideRecorderPreferences.load();
      if (!mounted) {
        if (widget.handlebarPreferences == null) handlebar.dispose();
        if (widget.intercomPreferences == null) intercom.dispose();
        return;
      }
      setState(() {
        _handlebar = handlebar;
        _intercom = intercom;
        _autoRecord = autoRecord;
        _autoRecordEnabled = autoRecord.read().enabled;
        _ownsHandlebar = widget.handlebarPreferences == null;
        _ownsIntercom = widget.intercomPreferences == null;
      });
      await _matchAutoRecordDistance();
    } on Object {
      if (!mounted) return;
      setState(() {
        _handlebar ??= HandlebarControllerPreferences.inMemory();
        _intercom ??= IntercomAudioPreferences.inMemory();
        _ownsHandlebar = widget.handlebarPreferences == null;
        _ownsIntercom = widget.intercomPreferences == null;
      });
    }
  }

  double get _autoRecordMeters => switch (widget.distanceUnit) {
    DistanceUnit.miles => 1609.344,
    DistanceUnit.kilometres =>
      AutoRideRecorderSettings.defaultMinStartDistanceMeters,
  };

  String get _autoRecordDistance => switch (widget.distanceUnit) {
    DistanceUnit.miles => '1 mi',
    DistanceUnit.kilometres => '1 km',
  };

  /// Keeps the distance the recorder waits for the same as the one named here.
  Future<void> _matchAutoRecordDistance() async {
    final prefs = _autoRecord;
    if (prefs == null || !_autoRecordEnabled) return;
    if (prefs.read().minStartDistanceMeters == _autoRecordMeters) return;
    await prefs.setMinStartDistanceMeters(_autoRecordMeters);
  }

  Future<void> _setAutoRecord(bool enabled) async {
    setState(() => _autoRecordEnabled = enabled);
    await _matchAutoRecordDistance();
    await _autoRecord?.setEnabled(enabled);
  }

  /// Longer than the check takes to say, including a natural voice that has to
  /// load first.
  static const _audioTestLimit = Duration(seconds: 25);

  Future<void> _testHelmetAudio() async {
    if (_testingAudio) return;
    setState(() => _testingAudio = true);
    final messenger = ScaffoldMessenger.of(context);
    final checkText = context.l10n.playingHelmetAudioCheck;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(checkText)));
    String? failure;
    SpokenGuidanceEngine? engine;
    try {
      // The ride's own engine, so the check sounds like a real prompt.
      final checked = engine =
          widget.spokenGuidance?.createEngine() ??
          FlutterTtsSpokenGuidanceEngine(
            audioFocus: PlatformSpokenGuidanceAudioFocus(),
            intercom: _intercom,
          );
      await () async {
        await checked.configure();
        await checked.speak(IntercomAudioDiagnostics.testPromptText);
      }().timeout(_audioTestLimit);
    } on SpokenGuidancePlaybackFailed {
      failure =
          'Could not play audio on this phone. Check that a text-to-speech '
          'voice is installed.';
    } on SpokenGuidanceFocusDenied {
      failure =
          'Could not play audio on this phone while a call or another app is '
          'using it.';
    } on Object {
      failure = 'Could not play audio on this phone.';
    } finally {
      try {
        await engine?.stop();
      } on Object {
        // Nothing is left playing that the rider could act on.
      }
    }
    if (!mounted) return;
    setState(() => _testingAudio = false);
    if (failure == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure)));
  }

  String _handlebarLabel(
    BuildContext context,
    HandlebarControllerPreset preset,
  ) => switch (preset) {
    HandlebarControllerPreset.standardHid => 'Standard HID',
    HandlebarControllerPreset.wunderlinq => 'WunderLINQ',
    HandlebarControllerPreset.carpeIter => 'Carpe Iter',
    HandlebarControllerPreset.mediaRemote => 'Media remote',
    HandlebarControllerPreset.disabled => context.l10n.offLabel,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final handlebar = _handlebar;
    final intercom = _intercom;
    // Android lowers other audio itself, and its call channel needs native
    // support this build does not have. Neither is offered as a choice there.
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    if (handlebar == null || intercom == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 24),
        child: LinearProgressIndicator(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.settingsSectionHelmetHandlebar,
          children: [
            AnimatedBuilder(
              animation: handlebar,
              builder: (context, _) => KeyedSubtree(
                key: const Key('handlebar-controller-preset'),
                child: DropdownButtonFormField<HandlebarControllerPreset>(
                  key: ValueKey(handlebar.preset),
                  isExpanded: true,
                  initialValue: handlebar.preset,
                  decoration: InputDecoration(
                    labelText: l10n.handlebarControllerLabel,
                  ),
                  items: [
                    for (final preset in HandlebarControllerPreset.values)
                      DropdownMenuItem(
                        value: preset,
                        child: Text(_handlebarLabel(context, preset)),
                      ),
                  ],
                  onChanged: (preset) {
                    if (preset != null) unawaited(handlebar.setPreset(preset));
                  },
                ),
              ),
            ),
            const SettingsNote(
              'Bluetooth handlebar remotes send keys to the phone. Choose the '
              'layout that matches the controller on the bars.',
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: intercom,
              builder: (context, _) => Column(
                children: [
                  SwitchListTile(
                    key: const Key('intercom-duck-toggle'),
                    contentPadding: EdgeInsets.zero,
                    value: !isIos || intercom.duckBackgroundAudio,
                    onChanged: isIos ? intercom.setDuckBackgroundAudio : null,
                    title: Text(l10n.duckBackgroundMusic),
                    subtitle: Text(
                      isIos
                          ? 'Turns other audio down while a turn or alert is spoken.'
                          : 'Android always turns other audio down while a turn or alert is spoken.',
                    ),
                  ),
                  SwitchListTile(
                    key: const Key('intercom-hfp-preamble-toggle'),
                    contentPadding: EdgeInsets.zero,
                    value: intercom.hfpPreambleEnabled,
                    onChanged: intercom.setHfpPreambleEnabled,
                    title: Text(l10n.headsetWakeTone),
                    subtitle: const Text(
                      'Plays a short, quiet tone first, for headsets that miss '
                      'the start of a prompt.',
                    ),
                  ),
                  SwitchListTile(
                    key: const Key('intercom-sco-fallback-toggle'),
                    contentPadding: EdgeInsets.zero,
                    value: isIos && intercom.bluetoothScoFallback,
                    onChanged: isIos ? intercom.setBluetoothScoFallback : null,
                    title: Text(l10n.useCallAudioForPrompts),
                    subtitle: Text(
                      isIos
                          ? 'Plays prompts like a phone call, for headsets that play nothing else.'
                          : 'Not available on Android yet.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('test-helmet-audio-button'),
              onPressed: _testingAudio
                  ? null
                  : () => unawaited(_testHelmetAudio()),
              icon: const Icon(Icons.headset_mic_outlined),
              label: Text(l10n.testHelmetAudio),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsSectionSafetyRecording,
          children: [
            // Off and fixed: no motion sensor feeds the detector yet, and a
            // rider must not believe an alert is armed. The preference and the
            // engine stay for when one does.
            SwitchListTile(
              key: const Key('crash-detection-toggle'),
              contentPadding: EdgeInsets.zero,
              value: false,
              onChanged: null,
              title: Text(l10n.crashDetectionTitle),
              subtitle: const Text(
                'Coming soon · Needs motion sensor calibration before launch. '
                'Manual SOS is always one tap away.',
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('auto-record-rides-toggle'),
              contentPadding: EdgeInsets.zero,
              value: _autoRecordEnabled,
              onChanged: (value) => unawaited(_setAutoRecord(value)),
              title: Text(l10n.autoRecordRidesOver(_autoRecordDistance)),
              subtitle: Text(
                'Off until you opt in. Starts recording after about $_autoRecordDistance of riding, and stays on this phone.',
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsSectionOfflineMaps,
          children: [
            ListTile(
              key: const Key('open-regional-offline-packs'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.map_outlined),
              title: Text(l10n.regionalOfflinePacks),
              subtitle: Text(l10n.regionalOfflinePacksSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final appContext = Navigator.of(
                  context,
                  rootNavigator: true,
                ).context;
                unawaited(RegionalOfflinePacksSheet.show(appContext));
              },
            ),
            const SettingsNote(
              'Corridor downloads work today for any planned route. Full '
              'regional map & routing packs are coming soon.',
            ),
          ],
        ),
      ],
    );
  }
}
