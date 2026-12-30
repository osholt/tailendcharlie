import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/tec_theme.dart';
import '../../services/discovery_layer_preferences.dart';
import '../../services/motorcycle_discovery.dart';
import 'sheet_close_button.dart';

/// The fuel layer's pin colour, shared by the toggle and both map renderers.
const fuelStationLayerColour = Color(0xFF7BD389);

/// The charger pins' colour.
const chargerLayerColour = Color(0xFF4DD0E1);

/// The rain radar's icon.
const rainRadarLayerColour = Color(0xFF5AA9FF);

/// Whether the rain radar is drawn. Off until the rider asks for it: it is the
/// one layer that tells an outside service which area is on the map.
abstract final class RainRadarLayerPreference {
  static const preferenceKey = 'map_layer_rain_radar_visible';

  /// Counts changes, so a map under the sheet that made one can read it again.
  /// It carries no value: what is on the phone is the only copy.
  static ValueListenable<int> get changes => _changes;
  static final _changes = ValueNotifier<int>(0);

  static Future<bool> load() async =>
      (await SharedPreferences.getInstance()).getBool(preferenceKey) ?? false;

  static Future<void> save(bool visible) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setBool(preferenceKey, visible)) {
      throw StateError('The rain radar choice was not saved.');
    }
    _changes.value += 1;
  }
}

/// The rain radar's own line, shared by the map's sheet and the standalone one.
class RainRadarLayerToggle extends StatefulWidget {
  const RainRadarLayerToggle({super.key, this.status});

  /// What the radar is doing, from a host with a map to draw it on.
  final ValueListenable<String?>? status;

  @override
  State<RainRadarLayerToggle> createState() => _RainRadarLayerToggleState();
}

class _RainRadarLayerToggleState extends State<RainRadarLayerToggle> {
  static const _description =
      'From RainViewer, which sees the area on your map. Needs signal. '
      'Stays on while you ride.';

  /// Null while loading, and when the choice cannot be read or saved.
  bool? _visible;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final visible = await RainRadarLayerPreference.load();
      if (mounted) setState(() => _visible = visible);
    } on Object {
      // Left disabled. A toggle that cannot persist must not pretend it can.
    }
  }

  Future<void> _set(bool visible) async {
    final previous = _visible;
    setState(() => _visible = visible);
    try {
      await RainRadarLayerPreference.save(visible);
    } on Object {
      if (mounted) setState(() => _visible = previous);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    Widget tile(String? status) => SwitchListTile(
      key: const Key('rain-radar-layer-toggle'),
      value: visible ?? false,
      secondary: const Icon(
        Icons.umbrella_rounded,
        color: rainRadarLayerColour,
      ),
      title: const Text('Rain radar'),
      subtitle: Text(
        visible == true && status != null ? status : _description,
        key: const Key('rain-radar-layer-status'),
      ),
      contentPadding: EdgeInsets.zero,
      onChanged: visible == null ? null : (enabled) => unawaited(_set(enabled)),
    );
    final status = widget.status;
    return status == null
        ? tile(null)
        : ValueListenableBuilder<String?>(
            valueListenable: status,
            builder: (context, value, _) => tile(value),
          );
  }
}

/// Says which layers could not be loaded, wherever the layers are listed.
class LayerLoadFailureNotice extends StatelessWidget {
  const LayerLoadFailureNotice({
    super.key = const Key('discovery-layer-load-failure'),
    required this.failures,
  });

  final List<String> failures;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(TecSize.margin),
    decoration: BoxDecoration(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.control),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: TecColors.caution),
        const SizedBox(width: TecSize.margin),
        Expanded(
          child: Text(
            failures.length == 1
                ? 'Could not load ${failures.single}. Everything else here '
                      'still works.'
                : 'Could not load ${failures.join(', ')}.',
          ),
        ),
      ],
    ),
  );
}

/// Which optional map layers are drawn.
///
/// Shared between the map's overflow menu and Settings, because the map's menu
/// is not reachable everywhere a rider wants this. During a ride `hideChrome`
/// removes the whole app bar, so there was no way to change a layer mid-ride at
/// all; Settings is reachable in free roam, before a ride and during one
/// (#593).
///
/// One widget rather than two matching lists, so the two entry points cannot
/// disagree about what a layer is called or which are on.
class DiscoveryLayerToggles extends StatefulWidget {
  const DiscoveryLayerToggles({
    super.key,
    required this.preferences,
    this.failures = const [],
    this.onChanged,
  });

  /// Null while still loading, or when loading failed — see [failures]. The
  /// toggles are disabled rather than silently doing nothing, which is what
  /// they used to do (#596).
  final DiscoveryLayerPreferences? preferences;

  /// What could not be loaded, named, so a control that cannot work says why.
  final List<String> failures;

  /// Called after a change is persisted, so a host holding a map can redraw.
  final VoidCallback? onChanged;

  @override
  State<DiscoveryLayerToggles> createState() => _DiscoveryLayerTogglesState();
}

class ArchiveLayerToggle extends StatelessWidget {
  const ArchiveLayerToggle({
    super.key,
    required this.preferences,
    this.onChanged,
  });
  final DiscoveryLayerPreferences? preferences;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final model = preferences;
    return ValueListenableBuilder<int>(
      valueListenable: DiscoveryLayerPreferences.archiveChanges,
      builder: (context, _, _) => SwitchListTile(
        key: const Key('archive-2026-layer'),
        value: model?.showArchive ?? false,
        secondary: const Icon(Icons.history),
        title: const Text('Bike + Brew 2026'),
        subtitle: const Text('Archive only. Some venues have closed.'),
        contentPadding: EdgeInsets.zero,
        onChanged: model == null
            ? null
            : (visible) async {
                try {
                  await model.setArchive(visible);
                  if (context.mounted) onChanged?.call();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not save the archive setting.'),
                      ),
                    );
                  }
                }
              },
      ),
    );
  }
}

class _DiscoveryLayerTogglesState extends State<DiscoveryLayerToggles> {
  static Color _colour(MotorcycleDiscoveryCategory category) =>
      switch (category) {
        MotorcycleDiscoveryCategory.twistyHighlight => const Color(0xFFF97316),
        MotorcycleDiscoveryCategory.mountainPass => const Color(0xFF0F9D8A),
        MotorcycleDiscoveryCategory.goodBikingRoad => const Color(0xFF2583E9),
      };

  @override
  Widget build(BuildContext context) {
    final preferences = widget.preferences;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.failures.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: TecSize.gap),
            child: LayerLoadFailureNotice(failures: widget.failures),
          ),
        SwitchListTile(
          key: const Key('biker-cafes-layer-toggle'),
          value: preferences?.bikerCafesVisible ?? false,
          secondary: const Icon(Icons.local_cafe, color: Color(0xFFFFC857)),
          title: const Text('Cafés and meeting points'),
          contentPadding: EdgeInsets.zero,
          onChanged: preferences == null
              ? null
              : (enabled) async {
                  await preferences.setBikerCafesVisible(enabled);
                  if (!mounted) return;
                  setState(() {});
                  widget.onChanged?.call();
                },
        ),
        ArchiveLayerToggle(
          preferences: preferences,
          onChanged: widget.onChanged,
        ),
        SwitchListTile(
          key: const Key('fuel-stations-layer-toggle'),
          value: preferences?.fuelStationsVisible ?? false,
          secondary: const Icon(
            Icons.local_gas_station,
            color: fuelStationLayerColour,
          ),
          title: const Text('Fuel stations and chargers'),
          subtitle: const Text('For the fuel set in Settings'),
          contentPadding: EdgeInsets.zero,
          onChanged: preferences == null
              ? null
              : (enabled) async {
                  await preferences.setFuelStationsVisible(enabled);
                  if (!mounted) return;
                  setState(() {});
                  widget.onChanged?.call();
                },
        ),
        const RainRadarLayerToggle(),
        for (final category in MotorcycleDiscoveryCategory.values)
          SwitchListTile(
            key: Key('discovery-layer-${category.apiValue}'),
            value: preferences?.categories.contains(category) ?? false,
            secondary: Icon(
              category == MotorcycleDiscoveryCategory.mountainPass
                  ? Icons.terrain
                  : Icons.route,
              color: _colour(category),
            ),
            title: Text(category.label),
            contentPadding: EdgeInsets.zero,
            onChanged: preferences == null
                ? null
                : (enabled) async {
                    await preferences.setCategory(category, enabled);
                    if (!mounted) return;
                    setState(() {});
                    widget.onChanged?.call();
                  },
          ),
      ],
    );
  }
}

/// The layer controls on their own, for a host with no map of its own to
/// redraw — Settings.
class DiscoveryLayersScreen extends StatefulWidget {
  const DiscoveryLayersScreen({super.key, this.load});

  /// Supplied by tests. Production reads the persisted choices.
  final Future<DiscoveryLayerPreferences> Function()? load;

  static Future<void> show(
    BuildContext context, {
    Future<DiscoveryLayerPreferences> Function()? load,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DiscoveryLayersScreen(load: load),
  );

  @override
  State<DiscoveryLayersScreen> createState() => _DiscoveryLayersScreenState();
}

class _DiscoveryLayersScreenState extends State<DiscoveryLayersScreen> {
  DiscoveryLayerPreferences? _preferences;
  List<String> _failures = const [];
  var _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final preferences =
          await (widget.load ?? DiscoveryLayerPreferences.load)();
      if (!mounted) return;
      setState(() {
        _preferences = preferences;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _failures = const ['the saved layer choices'];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Map layers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SheetCloseButton(),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose which optional layers appear on the map. Choices are '
            'remembered on this phone and apply wherever the map is shown. '
            'Café and road layers are hidden while you are navigating.',
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                child: DiscoveryLayerToggles(
                  preferences: _preferences,
                  failures: _failures,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
