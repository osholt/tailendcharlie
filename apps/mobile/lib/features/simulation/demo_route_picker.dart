import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/distance_unit_controller.dart';
import '../../domain/distance_unit.dart';
import '../../services/demo_route_loader.dart';
import '../../services/measurement_formatter.dart';

final _kilometresPattern = RegExp(r'(\d+(?:\.\d+)?)\s*km\b', caseSensitive: false);

/// Formats any kilometre distances in a bundled demo route [summary] using the
/// rider's active [unit] (e.g. `24.5 km` -> `15.2 mi` when set to Miles).
String formatDemoRouteSummary(String summary, DistanceUnit unit) {
  if (unit == DistanceUnit.kilometres) return summary;
  final formatter = MeasurementFormatter(unit);
  return summary.replaceAllMapped(_kilometresPattern, (match) {
    final km = double.tryParse(match.group(1)!);
    if (km == null) return match.group(0)!;
    return formatter.distance(km * 1000);
  });
}

/// Asks which bundled demo route to use (#934).
///
/// Offered wherever a demo starts - the home menu, Ride Lab and the map's
/// "Load demo route" - so the choice reads the same in each. Returns null when
/// the sheet is dismissed, which callers treat as "do nothing", not as the
/// default.
Future<DemoRoute?> showDemoRoutePicker(
  BuildContext context, {
  required DemoRoute current,
  DistanceUnit? distanceUnit,
}) => showModalBottomSheet<DemoRoute>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _DemoRoutePickerSheet(
    current: current,
    distanceUnit: distanceUnit,
  ),
);

class _DemoRoutePickerSheet extends StatefulWidget {
  const _DemoRoutePickerSheet({
    required this.current,
    this.distanceUnit,
  });

  final DemoRoute current;
  final DistanceUnit? distanceUnit;

  @override
  State<_DemoRoutePickerSheet> createState() => _DemoRoutePickerSheetState();
}

class _DemoRoutePickerSheetState extends State<_DemoRoutePickerSheet> {
  DistanceUnit? _loadedUnit;

  @override
  void initState() {
    super.initState();
    if (widget.distanceUnit == null) {
      unawaited(_loadDistanceUnit());
    }
  }

  Future<void> _loadDistanceUnit() async {
    try {
      final locale = WidgetsBinding.instance.platformDispatcher.locale;
      final controller = await DistanceUnitController.load(locale: locale);
      final unit = controller.value;
      controller.dispose();
      if (mounted) setState(() => _loadedUnit = unit);
    } on Object {
      // Keep locale default if preferences are unavailable.
    }
  }

  DistanceUnit _effectiveUnit(BuildContext context) {
    if (widget.distanceUnit case final explicit?) return explicit;
    if (_loadedUnit case final loaded?) return loaded;
    final locale =
        Localizations.maybeLocaleOf(context) ??
        WidgetsBinding.instance.platformDispatcher.locale;
    return DistanceUnitController.defaultForLocale(locale);
  }

  @override
  Widget build(BuildContext context) {
    final unit = _effectiveUnit(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Choose a demo route',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final route in DemoRoutes.all)
            ListTile(
              key: Key('demo-route-${route.id}'),
              leading: Icon(
                route.id == widget.current.id
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(route.title),
              subtitle: Text(
                '${route.region}\n${formatDemoRouteSummary(route.summary, unit)}',
              ),
              isThreeLine: true,
              selected: route.id == widget.current.id,
              onTap: () => Navigator.of(context).pop(route),
            ),
        ],
      ),
    );
  }
}
