import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/spoken_guidance_controller.dart';
import '../../services/auto_ride_recorder_policy.dart';
import '../../services/crash_detection_service.dart';
import '../../services/handlebar_controller.dart';
import '../../services/intercom_audio_policy.dart';
import 'regional_offline_packs_sheet.dart';
import 'settings_group.dart';

/// Helmet, safety, recording and regional offline-map controls for Settings.
class RiderExperienceSettingsSection extends StatefulWidget {
  const RiderExperienceSettingsSection({
    super.key,
    this.spokenGuidance,
    this.handlebarPreferences,
    this.intercomPreferences,
    this.crashDetectionPreferences,
  });

  final SpokenGuidanceController? spokenGuidance;
  final HandlebarControllerPreferences? handlebarPreferences;
  final IntercomAudioPreferences? intercomPreferences;
  final CrashDetectionPreferences? crashDetectionPreferences;

  @override
  State<RiderExperienceSettingsSection> createState() =>
      _RiderExperienceSettingsSectionState();
}

class _RiderExperienceSettingsSectionState
    extends State<RiderExperienceSettingsSection> {
  HandlebarControllerPreferences? _handlebar;
  IntercomAudioPreferences? _intercom;
  CrashDetectionPreferences? _crash;
  AutoRideRecorderPreferences? _autoRecord;
  bool _autoRecordEnabled = false;
  bool _ownsHandlebar = false;
  bool _ownsIntercom = false;
  bool _ownsCrash = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    if (_ownsHandlebar) _handlebar?.dispose();
    if (_ownsIntercom) _intercom?.dispose();
    if (_ownsCrash) _crash?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final handlebar =
          widget.handlebarPreferences ??
          await HandlebarControllerPreferences.load();
      final intercom =
          widget.intercomPreferences ?? await IntercomAudioPreferences.load();
      final crash =
          widget.crashDetectionPreferences ??
          await CrashDetectionPreferences.load();
      final autoRecord = await AutoRideRecorderPreferences.load();
      if (!mounted) {
        if (widget.handlebarPreferences == null) handlebar.dispose();
        if (widget.intercomPreferences == null) intercom.dispose();
        if (widget.crashDetectionPreferences == null) crash.dispose();
        return;
      }
      setState(() {
        _handlebar = handlebar;
        _intercom = intercom;
        _crash = crash;
        _autoRecord = autoRecord;
        _autoRecordEnabled = autoRecord.read().enabled;
        _ownsHandlebar = widget.handlebarPreferences == null;
        _ownsIntercom = widget.intercomPreferences == null;
        _ownsCrash = widget.crashDetectionPreferences == null;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _handlebar ??= HandlebarControllerPreferences.inMemory();
        _intercom ??= IntercomAudioPreferences.inMemory();
        _crash ??= CrashDetectionPreferences.inMemory();
        _ownsHandlebar = widget.handlebarPreferences == null;
        _ownsIntercom = widget.intercomPreferences == null;
        _ownsCrash = widget.crashDetectionPreferences == null;
      });
    }
  }

  Future<void> _setAutoRecord(bool enabled) async {
    setState(() => _autoRecordEnabled = enabled);
    final prefs = _autoRecord;
    if (prefs != null) await prefs.setEnabled(enabled);
  }

  Future<void> _testHelmetAudio() async {
    final spoken = widget.spokenGuidance;
    var spoke = false;
    if (spoken != null) {
      try {
        final engine = spoken.createEngine();
        await engine.configure();
        await engine.speak(IntercomAudioDiagnostics.testPromptText);
        spoke = true;
      } on Object {
        spoke = false;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          spoke
              ? 'Playing the helmet audio check.'
              : 'Helmet audio check ready. Connect a headset to hear: '
                    '${IntercomAudioDiagnostics.testPromptText}',
        ),
      ),
    );
  }

  String _handlebarLabel(HandlebarControllerPreset preset) => switch (preset) {
    HandlebarControllerPreset.standardHid => 'Standard HID',
    HandlebarControllerPreset.wunderlinq => 'WunderLINQ',
    HandlebarControllerPreset.carpeIter => 'Carpe Iter',
    HandlebarControllerPreset.mediaRemote => 'Media remote',
    HandlebarControllerPreset.disabled => 'Off',
  };

  @override
  Widget build(BuildContext context) {
    final handlebar = _handlebar;
    final intercom = _intercom;
    final crash = _crash;
    if (handlebar == null || intercom == null || crash == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 24),
        child: LinearProgressIndicator(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: 'Helmet & handlebar',
          children: [
            AnimatedBuilder(
              animation: handlebar,
              builder: (context, _) => KeyedSubtree(
                key: const Key('handlebar-controller-preset'),
                child: DropdownButtonFormField<HandlebarControllerPreset>(
                  key: ValueKey(handlebar.preset),
                  isExpanded: true,
                  initialValue: handlebar.preset,
                  decoration: const InputDecoration(
                    labelText: 'Handlebar controller',
                  ),
                  items: [
                    for (final preset in HandlebarControllerPreset.values)
                      DropdownMenuItem(
                        value: preset,
                        child: Text(_handlebarLabel(preset)),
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
                    value: intercom.duckBackgroundAudio,
                    onChanged: intercom.setDuckBackgroundAudio,
                    title: const Text('Duck background music during prompts'),
                    subtitle: const Text(
                      'Lowers music or intercom audio while a turn or alert is spoken.',
                    ),
                  ),
                  SwitchListTile(
                    key: const Key('intercom-hfp-preamble-toggle'),
                    contentPadding: EdgeInsets.zero,
                    value: intercom.hfpPreambleEnabled,
                    onChanged: intercom.setHfpPreambleEnabled,
                    title: const Text(
                      'Headset wake preamble (Sena / Cardo HFP)',
                    ),
                    subtitle: const Text(
                      'Plays a short lead-in so older headsets open the hands-free '
                      'channel before the first word.',
                    ),
                  ),
                  SwitchListTile(
                    key: const Key('intercom-sco-fallback-toggle'),
                    contentPadding: EdgeInsets.zero,
                    value: intercom.bluetoothScoFallback,
                    onChanged: intercom.setBluetoothScoFallback,
                    title: const Text('Bluetooth SCO fallback'),
                    subtitle: const Text(
                      'Sends prompts over the call channel for headsets that play nothing else.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('test-helmet-audio-button'),
                onPressed: () => unawaited(_testHelmetAudio()),
                icon: const Icon(Icons.headset_mic_outlined),
                label: const Text('Test helmet audio'),
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Safety & automatic recording',
          children: [
            AnimatedBuilder(
              animation: crash,
              builder: (context, _) => SwitchListTile(
                key: const Key('crash-detection-toggle'),
                contentPadding: EdgeInsets.zero,
                value: crash.enabled,
                onChanged: crash.setEnabled,
                title: const Text('Crash & tip-over detection'),
                subtitle: const Text(
                  'Alerts your group Leader & TEC via SOS after a 30-second countdown. Does not call 999/112/911 automatically.',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('auto-record-rides-toggle'),
              contentPadding: EdgeInsets.zero,
              value: _autoRecordEnabled,
              onChanged: (value) => unawaited(_setAutoRecord(value)),
              title: const Text('Auto-record rides over 1 km'),
              subtitle: const Text(
                'Off until you opt in. Starts recording after about 1 km of riding, and stays on this phone.',
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: 'Offline touring maps',
          children: [
            ListTile(
              key: const Key('open-regional-offline-packs'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.map_outlined),
              title: const Text('Regional offline packs'),
              subtitle: const Text(
                'Queue curated touring regions. Corridor downloads are live now.',
              ),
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
              'Offline corridor downloads are live now. Regional routing tile '
              'downloads follow the self-hosted Valhalla cut-over.',
            ),
          ],
        ),
      ],
    );
  }
}
