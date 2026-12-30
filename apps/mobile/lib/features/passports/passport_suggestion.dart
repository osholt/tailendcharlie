import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_passport.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/measurement_formatter.dart';
import '../../services/road_routing.dart';
import '../../services/route_preferences_memory.dart';

/// Route a single destination after opt-in, never the whole journal. A new
/// location fix while parked must not generate another request.
class PassportSuggestion extends StatefulWidget {
  const PassportSuggestion({
    super.key,
    required this.targets,
    required this.origin,
    required this.routing,
    required this.unit,
    required this.onDismiss,
    required this.onPlan,
  });
  final List<PassportTarget> targets;
  final GeoPoint origin;
  final RoadRoutingService routing;
  final DistanceUnit unit;
  final VoidCallback onDismiss;
  final ValueChanged<BikerPlace> onPlan;

  @override
  State<PassportSuggestion> createState() => _PassportSuggestionState();
}

class _PassportSuggestionState extends State<PassportSuggestion> {
  int index = 0;
  late Future<RoadRouteResult?> estimate = _estimate();
  Future<RoadRouteResult?> _estimate() async {
    final target = widget.targets[index];
    try {
      final preferences = await const RoutePreferencesMemory().load();
      if (!mounted || target != widget.targets[index]) return null;
      final route = await widget.routing
          .routeThrough([
            widget.origin,
            target.place.point,
          ], preferences: preferences)
          .timeout(const Duration(seconds: 10));
      if (route.distanceMeters > 0 && route.duration > Duration.zero) {
        return route;
      }
    } catch (_) {
      // There is no defensible road ETA from a straight line.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.targets[index];
    final shortScreen = MediaQuery.sizeOf(context).height < 440;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
    final controls = [
      if (widget.targets.length > 1)
        IconButton(
          tooltip: 'Another stop',
          icon: const Icon(Icons.skip_next),
          onPressed: () => setState(() {
            index = (index + 1) % widget.targets.length;
            estimate = _estimate();
          }),
        ),
      IconButton(
        tooltip: 'Dismiss suggestion',
        icon: const Icon(Icons.close),
        onPressed: widget.onDismiss,
      ),
    ];
    return Material(
      color: TecColors.surface1,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      elevation: 5,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              hint: 'Plan a ride to this stop',
              child: ListTile(
                key: const Key('passport-suggestion'),
                contentPadding: const EdgeInsets.only(left: 16, right: 4),
                title: Text(
                  target.place.name,
                  maxLines: shortScreen ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: FutureBuilder<RoadRouteResult?>(
                  future: estimate,
                  builder: (context, snapshot) {
                    final route = snapshot.data;
                    final minutes = route == null
                        ? 0
                        : (route.duration.inSeconds / 60).ceil();
                    final time = minutes < 60
                        ? '$minutes min'
                        : minutes % 60 == 0
                        ? '${minutes ~/ 60} h'
                        : '${minutes ~/ 60} h ${minutes % 60} min';
                    final label =
                        snapshot.connectionState != ConnectionState.done
                        ? 'Checking ride time…'
                        : route == null
                        ? 'Road estimate unavailable'
                        : '${MeasurementFormatter(widget.unit).distance(route.distanceMeters)} · $time one way';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label),
                        if (!shortScreen && !largeText)
                          Text(
                            target.passport.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    );
                  },
                ),
                onTap: () => widget.onPlan(target.place),
              ),
            ),
          ),
          if (largeText && !shortScreen)
            Column(mainAxisSize: MainAxisSize.min, children: controls)
          else
            ...controls,
        ],
      ),
    );
  }
}
