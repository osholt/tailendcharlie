import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/riding_display_size.dart';
import '../../services/measurement_formatter.dart';
import '../../services/route_journey_progress.dart';

/// The trip line of the riding dock: when you arrive, and what is left (#413).
///
/// The arrival time leads because it is the answer to the question a rider asks
/// a moving map after "which way". The figures sit in a [Wrap] rather than a row
/// of fixed siblings: at the larger riding sizes they no longer fit side by side
/// on a narrow phone, and the contract in [RidingDisplaySize] is that enlarging
/// never hides a figure, so they wrap instead of being ellipsised.
///
/// It has no box of its own. The dock is the box.
class RouteProgressPanel extends StatelessWidget {
  const RouteProgressPanel({
    super.key,
    required this.progress,
    required this.distanceUnit,
    this.displaySize = RidingDisplaySize.small,
  });

  final RouteJourneyProgress progress;
  final DistanceUnit distanceUnit;
  final RidingDisplaySize displaySize;

  @override
  Widget build(BuildContext context) {
    final formatter = MeasurementFormatter(distanceUnit);
    final scale = displaySize.scale;
    final remaining = progress.remainingTime;
    final timeRemaining = progress.awaitingRejoin
        ? 'On route'
        : remaining == null
        ? null
        : _durationLabel(remaining);
    final arrival = _timeLabel(context, progress.arrivalTime);
    final distance = formatter.distance(progress.remainingDistanceMeters);
    final nextName = progress.nextWaypointName;
    final nextDistance = progress.nextWaypointDistanceMeters;
    final nextArrival = _timeLabel(context, progress.nextWaypointArrivalTime);
    // With nothing but the destination ahead the next stop *is* the figures in
    // the first row, so repeating them would spend a row of the dock on nothing.
    final nextIsDestination =
        nextDistance != null &&
        (nextDistance - progress.remainingDistanceMeters).abs() <
            _destinationToleranceMeters;
    final semantics = [
      if (progress.awaitingRejoin)
        '$distance remaining on the planned route; rejoin distance and ETA '
            'pending'
      else if (timeRemaining == null)
        '$distance remaining'
      else
        '$timeRemaining and $distance remaining',
      if (progress.travelledDistanceMeters > 0)
        '${formatter.distance(progress.travelledDistanceMeters)} ridden',
      if (arrival != null) 'route ETA $arrival',
      if (nextName != null && nextDistance != null)
        'next stop $nextName, ${formatter.distance(nextDistance)}'
            '${nextArrival == null ? '' : ', ETA $nextArrival'}',
    ].join('. ');

    final figure = TextStyle(
      color: TecColors.text,
      fontSize: 16 * scale,
      height: 1.2,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final lead = figure.copyWith(
      fontSize: 24 * scale,
      height: 1.1,
      fontWeight: FontWeight.w800,
    );
    // Something always leads. Before the bike has moved there is no speed to
    // work an arrival time out from, and what is left is the distance.
    final distanceLeads = arrival == null && !progress.awaitingRejoin;
    return Semantics(
      key: const Key('route-progress-panel'),
      label: semantics,
      container: true,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (progress.awaitingRejoin)
                Text(
                  'ETA after rejoining',
                  key: const Key('eta-arrival'),
                  style: figure,
                )
              else if (arrival != null)
                Text(arrival, key: const Key('eta-arrival'), style: lead),
              if (timeRemaining != null)
                Text(
                  timeRemaining,
                  key: const Key('eta-remaining-time'),
                  style: figure,
                ),
              Text(
                distance,
                key: const Key('eta-remaining-distance'),
                style: distanceLeads
                    ? lead
                    : figure.copyWith(color: TecColors.textMuted),
              ),
            ],
          ),
          if (nextName != null && nextDistance != null && !nextIsDestination)
            Row(
              children: [
                Flexible(
                  child: Text(
                    nextName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TecColors.text,
                      fontSize: 14 * scale,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    nextArrival == null
                        ? formatter.distance(nextDistance)
                        : '${formatter.distance(nextDistance)} · $nextArrival',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: TecColors.textMuted,
                      fontSize: 14 * scale,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// How close the next stop has to be to the remaining distance for it to count
/// as the destination itself. Twenty-five metres is the order of GPS error on a
/// stationary phone, so a stop that close to the end is not a separate place.
const double _destinationToleranceMeters = 25;

String _durationLabel(Duration duration) {
  final minutes = (duration.inSeconds / 60).ceil();
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes.remainder(60);
  return remainder == 0 ? '$hours h' : '$hours h $remainder min';
}

String? _timeLabel(BuildContext context, DateTime? time) => time == null
    ? null
    : MaterialLocalizations.of(
        context,
      ).formatTimeOfDay(TimeOfDay.fromDateTime(time));
