import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/route_preferences.dart';

/// The route options on the plan surface (#847).
///
/// The same preferences as the web planner, so a route planned here and one
/// planned on the website mean the same thing (#182). They used to be a form a
/// rider filled in before seeing any route; on the plan surface each change
/// re-plans the route in front of them.
class RoutePreferencesPanel extends StatelessWidget {
  const RoutePreferencesPanel({
    super.key,
    required this.preferences,
    required this.onChanged,
    this.enabled = true,
    this.showStyleField = true,
  });

  final RoutePreferences preferences;
  final ValueChanged<RoutePreferences> onChanged;
  final bool enabled;

  /// When false, hides the routing-style dropdown because the caller already
  /// surfaces Direct / Flowing / Twisty as primary route cards.
  final bool showStyleField;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (showStyleField) ...[
        DropdownButtonFormField<RouteStyle>(
          key: const Key('route-style-field'),
          initialValue: preferences.style,
          decoration: const InputDecoration(labelText: 'Routing style'),
          items: RouteStyle.values
              .map(
                (style) =>
                    DropdownMenuItem(value: style, child: Text(style.label)),
              )
              .toList(growable: false),
          onChanged: enabled
              ? (value) {
                  if (value != null && value != preferences.style) {
                    onChanged(preferences.copyWith(style: value));
                  }
                }
              : null,
        ),
        const SizedBox(height: 10),
      ],
      Material(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.control),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              key: const Key('avoid-motorways-switch'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: const Text('Avoid motorways'),
              value: preferences.avoidMotorways,
              onChanged: enabled
                  ? (value) =>
                        onChanged(preferences.copyWith(avoidMotorways: value))
                  : null,
            ),
            const Divider(height: 1, thickness: 1, color: TecColors.hairline),
            SwitchListTile(
              key: const Key('avoid-major-roads-switch'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: const Text('Avoid major roads'),
              subtitle: const Text('The quieter-road option.'),
              value: preferences.avoidMajorRoads,
              onChanged: enabled
                  ? (value) =>
                        onChanged(preferences.copyWith(avoidMajorRoads: value))
                  : null,
            ),
            const Divider(height: 1, thickness: 1, color: TecColors.hairline),
            SwitchListTile(
              key: const Key('avoid-tolls-switch'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: const Text('Avoid toll roads'),
              value: preferences.avoidTolls,
              onChanged: enabled
                  ? (value) =>
                        onChanged(preferences.copyWith(avoidTolls: value))
                  : null,
            ),
            const Divider(height: 1, thickness: 1, color: TecColors.hairline),
            SwitchListTile(
              key: const Key('avoid-ferries-switch'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: const Text('Avoid ferries'),
              value: preferences.avoidFerries,
              onChanged: enabled
                  ? (value) =>
                        onChanged(preferences.copyWith(avoidFerries: value))
                  : null,
            ),
            const Divider(height: 1, thickness: 1, color: TecColors.hairline),
            SwitchListTile(
              key: const Key('avoid-unsurfaced-byways-switch'),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              title: const Text('Avoid unsurfaced byways'),
              subtitle: const Text(
                'On by default. Turn off to allow ways OpenStreetMap tags as '
                'unsurfaced or as a track.',
              ),
              value: preferences.bywaySurface.avoidsUnsurfaced,
              onChanged: enabled
                  ? (value) => onChanged(
                      preferences.copyWith(
                        bywaySurface: value
                            ? BywaySurfacePreference.avoidUnsurfaced
                            : BywaySurfacePreference.allowUnsurfaced,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    ],
  );
}
