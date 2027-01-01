import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/tec_theme.dart';
import '../../services/discovery_layer_preferences.dart';
import '../../services/motorcycle_discovery.dart';
import 'scrollable_map_sheet.dart';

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
class DiscoveryLayerToggles extends StatelessWidget {
  const DiscoveryLayerToggles({
    super.key,
    required this.preferences,
    this.failures = const [],
    this.onChanged,
    this.rainStatus,
    this.additionalLayers = const [],
    this.showAdditional = false,
  });

  /// Null while still loading, or when loading failed — see [failures]. The
  /// toggles are disabled rather than silently doing nothing, which is what
  /// they used to do (#596).
  final DiscoveryLayerPreferences? preferences;

  /// What could not be loaded, named, so a control that cannot work says why.
  final List<String> failures;

  /// Called after a change is persisted, so a host holding a map can redraw.
  final VoidCallback? onChanged;

  final ValueListenable<String?>? rainStatus;
  final List<Widget> additionalLayers;
  final bool showAdditional;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: DiscoveryLayerPreferences.changes,
    builder: (context, _, _) {
      final model = preferences;
      final categories = model?.categories;
      Widget layer(
        String key,
        String name,
        Icon icon,
        bool? value,
        Future<void> Function(bool)? save, {
        String? note,
      }) => SwitchListTile(
        key: Key(key),
        title: Text(name),
        subtitle: note == null ? null : Text(note),
        secondary: icon,
        contentPadding: EdgeInsets.zero,
        value: value ?? false,
        onChanged: save == null
            ? null
            : (next) async {
                try {
                  await save(next);
                  if (context.mounted) onChanged?.call();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not save this map layer.'),
                      ),
                    );
                  }
                }
              },
      );

      final archive = layer(
        'archive-2026-layer',
        'Bike + Brew 2026',
        const Icon(Icons.history),
        model?.showArchive,
        model?.setArchive,
        note: 'Archive only. Some venues have closed.',
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: TecSize.gap),
              child: LayerLoadFailureNotice(failures: failures),
            ),
          layer(
            'biker-cafes-layer-toggle',
            'Cafés and meeting points',
            const Icon(Icons.local_cafe, color: Color(0xFFFFC857)),
            model?.bikerCafesVisible,
            model?.setBikerCafesVisible,
          ),
          layer(
            'fuel-stations-layer-toggle',
            'Fuel stations and chargers',
            const Icon(Icons.local_gas_station, color: fuelStationLayerColour),
            model?.fuelStationsVisible,
            model?.setFuelStationsVisible,
            note: 'For the fuel set in Settings',
          ),
          RainRadarLayerToggle(status: rainStatus),
          for (final category in MotorcycleDiscoveryCategory.values)
            layer(
              'discovery-layer-${category.apiValue}',
              category.label,
              Icon(
                category == MotorcycleDiscoveryCategory.mountainPass
                    ? Icons.terrain
                    : Icons.route,
                color: discoveryColour(category),
              ),
              categories?.contains(category),
              model == null ? null : (v) => model.setCategory(category, v),
            ),
          if (additionalLayers.isEmpty)
            archive
          else
            ExpansionTile(
              key: const Key('more-map-layers'),
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.layers_outlined),
              title: const Text('More layers'),
              subtitle: const Text('Ride heatmaps and Bike + Brew 2026'),
              initiallyExpanded: showAdditional || model?.showArchive == true,
              children: [...additionalLayers, archive],
            ),
        ],
      );
    },
  );
}

Color discoveryColour(MotorcycleDiscoveryCategory category) =>
    switch (category) {
      MotorcycleDiscoveryCategory.twistyHighlight => const Color(0xFFF97316),
      MotorcycleDiscoveryCategory.mountainPass => const Color(0xFF0F9D8A),
      MotorcycleDiscoveryCategory.goodBikingRoad => const Color(0xFF2583E9),
    };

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
  Widget build(BuildContext context) => ScrollableMapSheet(
    title: 'Map layers',
    children: [
      const Text('Cafés and road highlights hide during navigation.'),
      const SizedBox(height: 8),
      if (_loading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        )
      else
        DiscoveryLayerToggles(preferences: _preferences, failures: _failures),
    ],
  );
}
