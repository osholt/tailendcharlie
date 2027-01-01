import 'dart:math' as math;
import 'dart:ui' show Locale;

import '../domain/imported_route.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_locale_service.dart';
import 'navigation_language.dart';
import 'road_routing.dart' show RoadRouteManeuver;
import 'roundabout_exit_bucket.dart';
import 'route_travel_alignment.dart';

/// Which way a manoeuvre goes, as a symbol family.
///
/// [reverse] covers U-turns: the wording never names a side, and the glyph's
/// handedness is a driving-side rendering choice rather than a direction claim.
enum ManeuverSide { left, right, ahead, reverse }

/// The direction a manoeuvre actually takes.
///
/// Both the instruction wording and the symbol are derived from this single
/// value so they cannot contradict each other.
enum ManeuverDirection {
  sharpLeft('sharp left', ManeuverSide.left),
  left('left', ManeuverSide.left),
  slightLeft('slight left', ManeuverSide.left),
  straight('straight on', ManeuverSide.ahead),
  slightRight('slight right', ManeuverSide.right),
  right('right', ManeuverSide.right),
  sharpRight('sharp right', ManeuverSide.right),
  uTurn('U-turn', ManeuverSide.reverse),

  /// The routing engine supplied no direction that can be stated honestly.
  ///
  /// Wording then describes the junction without claiming a direction, because
  /// a wrong direction is worse than an incomplete one.
  unstated('', ManeuverSide.ahead);

  const ManeuverDirection(this.label, this.side);

  final String label;
  final ManeuverSide side;

  bool get isStated => this != ManeuverDirection.unstated;
}

/// The shape of a manoeuvre, mapped from the routing engine's step type.
enum ManeuverKind {
  depart,
  arrive,
  roundabout,
  turn,
  endOfRoad,
  merge,
  fork,
  onRamp,
  offRamp,
  useLane,
  continueAhead,
}

/// One rider-facing instruction, which may cover several engine steps.
///
/// A roundabout is a single instruction even though the engine reports joining
/// and leaving the ring separately.
class ManeuverInstruction {
  const ManeuverInstruction({
    required this.maneuver,
    required this.kind,
    required this.direction,
    required this.text,
    String? standaloneText,
    this.exitNumber,
    this.roadName,
    this.roadRef,
    this.lanes = const [],
    this.leftHandTraffic,
    this.stepCount = 1,
    this.approachBearingDegrees,
    this.departureBearingDegrees,
    this.ringRoadsFromRouteLine = false,
    this._announced,
  }) : standaloneText = standaloneText ?? text;

  /// The engine step the rider acts on. Retained so route progress, positions
  /// and object identity stay tied to the original persisted manoeuvre.
  final RouteManeuver maneuver;
  final ManeuverKind kind;
  final ManeuverDirection direction;

  /// Wording shown beside the manoeuvre symbol, always naming a direction where
  /// one is known.
  ///
  /// A roundabout is not named here: the symbol beside it is a drawn roundabout,
  /// and repeating the word spends the glance a rider has on something they can
  /// already see.
  final String text;

  /// Wording for surfaces that show no symbol, where the junction is named
  /// because nothing else there says what it is.
  ///
  /// Used for the banner's accessibility label, which a rider who cannot see the
  /// symbol depends on, and for the CarPlay and Android Auto rows, which are
  /// plain text. Identical to [text] for every manoeuvre drawn from a glyph.
  final String standaloneText;

  /// Roundabout or rotary exit ordinal, only when the engine counted exits.
  final int? exitNumber;
  final String? roadName;
  final String? roadRef;
  final List<RouteLane> lanes;

  /// The heading on the road taken, where the direction was read from the
  /// junction's geometry rather than from a modifier.
  ///
  /// Only a roundabout sets it, and only a roundabout needs it: its direction
  /// comes from the approach bearing compared with *this*, across two merged
  /// steps, so the entry manoeuvre's own `bearingAfter` - the pair every other
  /// manoeuvre uses - is not the number the app reasoned from. Keeping it is
  /// what lets a captured turn detail explain the instruction a rider saw
  /// instead of showing a heading change that was never used (#360).
  final double? departureBearingDegrees;

  /// The heading on the road the rider arrives by, paired with
  /// [departureBearingDegrees]: the two numbers a roundabout's direction was
  /// read from, and the only two a captured turn detail may report for it.
  ///
  /// Since #614 both roads are read from the route's line where it can be
  /// read, but only the departure was kept, so a capture paired it with the
  /// engine's bearing at the ring - a pair the instruction never used. At the
  /// Aust roundabout that read 151 in, 121.6 out, "straight on", beside an
  /// instruction worked out from 160.6 in and 121.6 out (#856).
  final double? approachBearingDegrees;

  /// Whether [approachBearingDegrees] and [departureBearingDegrees] were read
  /// from the roads either side of the ring on the route's own line, rather
  /// than taken from the engine's bearings at the ring.
  final bool ringRoadsFromRouteLine;

  /// `true` where the engine reported left-hand traffic at this manoeuvre.
  ///
  /// Used only to draw a roundabout ring or U-turn the right way round; it
  /// never decides which way the instruction says to go.
  final bool? leftHandTraffic;

  /// Number of engine steps collapsed into this instruction.
  final int stepCount;

  GeoPoint get position => maneuver.position;

  bool get isRoundabout => kind == ManeuverKind.roundabout;

  /// Set where the instruction itself decided whether it is announced, rather
  /// than its kind: "Follow the road" is drawn as carrying on, and is still a
  /// prompt, because the engine marked a junction there (#851).
  final bool? _announced;

  /// Whether this instruction is worth announcing.
  ///
  /// Departures and road-name changes are route bookkeeping, not decisions.
  bool get isGuidance =>
      _announced ??
      (kind != ManeuverKind.depart &&
          (kind != ManeuverKind.continueAhead ||
              maneuver.type.trim().toLowerCase() == 'continue'));

  /// The road this instruction leads onto, by name and number, or empty where
  /// the engine named neither.
  ///
  /// Empty rather than a stand-in. It used to fall back to the engine's step
  /// type, so an unnamed service road was shown and logged as a road called
  /// "Turn", and a synthesised junction as one called "Fork" (#851).
  String get roadLabel {
    final name = roadName?.trim();
    final ref = roadRef?.trim();
    if (name != null && name.isNotEmpty && ref != null && ref.isNotEmpty) {
      return name.contains(ref) ? name : '$name · $ref';
    }
    if (name != null && name.isNotEmpty) return name;
    if (ref != null && ref.isNotEmpty) return ref;
    return '';
  }
}

/// One collapsed instruction placed along a persisted route.
class RouteInstructionStep {
  const RouteInstructionStep({
    required this.instruction,
    required this.distanceFromStartMeters,
    required this.distanceFromRouteMeters,
  });

  final ManeuverInstruction instruction;

  /// Distance along the route's primary path from its start.
  final double distanceFromStartMeters;

  /// How far the manoeuvre sits from that path. A large value means the
  /// manoeuvre belongs to a different path in the same file.
  final double distanceFromRouteMeters;

  RouteManeuver get maneuver => instruction.maneuver;
}

class NavigationGuidance {
  const NavigationGuidance({
    required this.maneuver,
    required this.distanceMeters,
    required this.instruction,
    this.followingManeuver,
    this.followingDistanceMeters,
    this.followingInstruction,
  });

  final RouteManeuver maneuver;
  final double distanceMeters;

  /// Collapsed instruction for [maneuver], including its wording and direction.
  final ManeuverInstruction instruction;
  final RouteManeuver? followingManeuver;

  /// Distance from the first manoeuvre to a closely following manoeuvre.
  final double? followingDistanceMeters;
  final ManeuverInstruction? followingInstruction;

  /// The last half metre rounds to zero on the metric trip panel. An
  /// intermediate stop can reach this point without ending the ride.
  bool get atArrival =>
      instruction.kind == ManeuverKind.arrive && distanceMeters < 0.5;

  String get roadLabel => instruction.roadLabel;
}

/// Why the live guidance surface is showing what it is showing.
///
/// Keeping this state separate from [NavigationGuidance] prevents a temporary
/// loss of position, an off-route fix, or the end of the manoeuvre list from
/// silently turning the banner into an empty part of the screen (#254).
enum NavigationGuidanceState {
  noRoute,
  waitingForLocation,
  noManeuvers,

  /// The route was meant to be routed and is not.
  ///
  /// Distinct from [noManeuvers] because the two need different things from a
  /// rider: an imported track without prompts is working as intended and can be
  /// followed, while this one lost its directions to a failure and can be made
  /// to work again (#303).
  routingUnfinished,
  offRoute,
  active,
  complete,
}

class NavigationGuidanceAssessment {
  const NavigationGuidanceAssessment({
    required this.state,
    required this.message,
    this.guidance,
  });

  const NavigationGuidanceAssessment.noRoute()
    : state = NavigationGuidanceState.noRoute,
      message = 'No route is loaded.',
      guidance = null;

  final NavigationGuidanceState state;
  final String message;
  final NavigationGuidance? guidance;

  bool get isVisible => state != NavigationGuidanceState.noRoute;
}

/// Collapsed instruction sequences, held weakly against the route they describe
/// and tagged with the active navigation locale so language switches refresh
/// wording immediately.
final _instructionCache =
    Expando<({String localeTag, List<RouteInstructionStep> steps})>(
      'route instructions',
    );

/// Selects the next useful route-engine instruction from persisted route data.
///
/// Progress is supplied by the map's monotonic route tracker so self-crossing
/// routes do not jump backwards. A fresh geometric projection is still used to
/// suppress guidance when the rider is clearly away from the route.
class NavigationGuidancePlanner {
  const NavigationGuidancePlanner({
    this.maximumDistanceFromRouteMeters = 150,
    this.passedToleranceMeters = 25,
    this.closeManeuverSpacingMeters = 300,
  });

  final double maximumDistanceFromRouteMeters;
  final double passedToleranceMeters;
  final double closeManeuverSpacingMeters;

  /// Every announceable instruction for [route], in order, measured along the
  /// route's primary path.
  ///
  /// This works entirely from persisted route data so the rider can review the
  /// whole route offline, and it is the same sequence [plan] announces from.
  List<RouteInstructionStep> instructions(ImportedRoute? route) {
    if (route == null || route.maneuvers.isEmpty || route.paths.isEmpty) {
      return const [];
    }
    // A route is immutable and this is on the live guidance path, called for
    // every position fix, so the collapsed sequence is kept per route instance.
    final localeTag = NavigationLanguage.currentLocale.toLanguageTag();
    final cached = _instructionCache[route];
    if (cached != null && cached.localeTag == localeTag) return cached.steps;
    final path = _primaryPath(route.paths);
    if (path.length < 2) return const [];
    final steps = <RouteInstructionStep>[];
    final instructions = collapseManeuvers(route.maneuvers, path: path);
    for (final instruction in instructions) {
      if (!instruction.isGuidance) continue;
      // On a loop the finish also projects onto the first segment. Anchor
      // only the final arrival before sorting, leaving the rider's progress
      // and all intermediate stops on their usual forward projections.
      final atFinish =
          instruction.kind == ManeuverKind.arrive &&
          identical(instruction, instructions.last) &&
          _distance(path.first, path.last) <= 250 &&
          _distance(instruction.position, path.last) <=
              stopArrivalToleranceMeters;
      final projection = atFinish
          ? _Projection(
              distanceMeters: _distance(instruction.position, path.last),
              progressMeters: _pathLength(path),
            )
          : _project(instruction.position, path);
      steps.add(
        RouteInstructionStep(
          instruction: instruction,
          distanceFromStartMeters: projection.progressMeters,
          distanceFromRouteMeters: projection.distanceMeters,
        ),
      );
    }
    steps.sort(
      (first, second) => first.distanceFromStartMeters.compareTo(
        second.distanceFromStartMeters,
      ),
    );
    final sequence = List<RouteInstructionStep>.unmodifiable(
      _arrivalsAtStopsOnly(steps, route),
    );
    _instructionCache[route] = (localeTag: localeTag, steps: sequence);
    return sequence;
  }

  /// Distance ridden along [route]'s primary path at [position].
  ///
  /// Only for review surfaces. Live guidance uses the map's monotonic tracker so
  /// a self-crossing route cannot jump backwards.
  double? progressMetersAt(ImportedRoute? route, GeoPoint? position) {
    if (route == null || position == null || route.paths.isEmpty) return null;
    final path = _primaryPath(route.paths);
    if (path.length < 2) return null;
    final projection = _project(position, path);
    if (projection.distanceMeters > maximumDistanceFromRouteMeters) return null;
    return projection.progressMeters;
  }

  /// Shown when the route has turnable geometry but no turn instructions.
  ///
  /// The old wording for this was "Turn guidance is unavailable for this route",
  /// which a rider read as the route having failed - it was reported that way from
  /// a ride where the line on the map was perfectly good (#303). The route is
  /// followable; only the prompts are missing, and saying so is the difference
  /// between a rider carrying on and a rider stopping to work out what broke.
  ///
  /// The choice to road-match an imported track is made before route review,
  /// where the original can be preserved and compared safely (#325). This
  /// riding-state message stays concise and truthful for someone who chose to
  /// follow the original line.
  static const noTurnInstructionsMessage =
      'No turn prompts for this route — follow the line on the map.';

  /// Shown when there is no line to follow at all, which is a different problem:
  /// the rider has nothing, rather than something without prompts. These two
  /// shared one message until #303, which made a followable route and a broken
  /// one indistinguishable.
  static const noRouteLineMessage =
      'This route has no path to follow. Choose or import it again.';

  /// Shown when routing was meant to happen for this route and did not.
  ///
  /// `RouteGeometryEnricher` converts a `RoutePathKind.route` path into a
  /// `track` when the routing engine answers, and leaves it a `route` when the
  /// request fails. A surviving `route` path with no manoeuvres is therefore a
  /// routing failure that outlived the import it happened during: the enricher
  /// returns a warning, but nothing carried it onto the route, so by riding
  /// time the rider saw the same words as an imported track (#303).
  ///
  /// They are not the same. One is working as intended and can be followed; the
  /// other can be made to work again, and only this wording tells a rider which
  /// they have.
  static const routingUnfinishedMessage =
      'Directions could not be built for this route — the line is the raw '
      'import. Re-import it to try again.';

  NavigationGuidance? plan({
    required ImportedRoute? route,
    required GeoPoint? position,
    required double progressMeters,
    double? minimumManeuverProgressMeters,
    double? headingDegrees,
    double? speedMetersPerSecond,
  }) => assess(
    route: route,
    position: position,
    progressMeters: progressMeters,
    minimumManeuverProgressMeters: minimumManeuverProgressMeters,
    headingDegrees: headingDegrees,
    speedMetersPerSecond: speedMetersPerSecond,
  ).guidance;

  NavigationGuidanceAssessment assess({
    required ImportedRoute? route,
    required GeoPoint? position,
    required double progressMeters,

    /// A handoff boundary after an advisory route rejoins this route.
    ///
    /// Manoeuvres at or behind it belonged to the junction the advisory route
    /// just completed and must not become the first instruction afterwards.
    double? minimumManeuverProgressMeters,

    /// The rider's course and speed at [position], when the fix carries them.
    ///
    /// Near the line is not enough to be on the route: a rider heading across
    /// it is on another road, and the next manoeuvre's left, right or straight
    /// on describes an approach they are not on (#941). See
    /// `route_travel_alignment.dart`; without a usable heading the decision is
    /// distance alone, as it always was.
    double? headingDegrees,
    double? speedMetersPerSecond,
  }) {
    if (route == null) {
      return const NavigationGuidanceAssessment.noRoute();
    }
    if (position == null) {
      return const NavigationGuidanceAssessment(
        state: NavigationGuidanceState.waitingForLocation,
        message: 'Waiting for GPS — directions will resume automatically.',
      );
    }
    if (route.paths.isEmpty) {
      return const NavigationGuidanceAssessment(
        state: NavigationGuidanceState.noManeuvers,
        message: noRouteLineMessage,
      );
    }
    if (route.maneuvers.isEmpty) {
      // A path still marked `route` was never turned into road geometry, which
      // only happens when the routing request for it failed.
      final unrouted = route.paths.any(
        (path) => path.kind == RoutePathKind.route && path.points.length >= 2,
      );
      return NavigationGuidanceAssessment(
        state: unrouted
            ? NavigationGuidanceState.routingUnfinished
            : NavigationGuidanceState.noManeuvers,
        message: unrouted
            ? routingUnfinishedMessage
            : noTurnInstructionsMessage,
      );
    }
    final path = _primaryPath(route.paths);
    if (path.length < 2) {
      return const NavigationGuidanceAssessment(
        state: NavigationGuidanceState.noManeuvers,
        message: noRouteLineMessage,
      );
    }
    final riderProjection = _project(position, path);
    if (riderProjection.distanceMeters > maximumDistanceFromRouteMeters ||
        // Only worth the second pass outside the corridor where heading is
        // never judged.
        (riderProjection.distanceMeters > routeTravelCorridorMeters &&
            routeTravel(
                  position: position,
                  path: path,
                  headingDegrees: headingDegrees,
                  speedMetersPerSecond: speedMetersPerSecond,
                ) ==
                RouteTravel.across)) {
      return const NavigationGuidanceAssessment(
        state: NavigationGuidanceState.offRoute,
        message: 'Off route — finding directions back.',
      );
    }

    final candidates =
        <({ManeuverInstruction instruction, double remaining})>[];
    for (final step in instructions(route)) {
      if (step.distanceFromRouteMeters > maximumDistanceFromRouteMeters) {
        continue;
      }
      if (minimumManeuverProgressMeters != null &&
          step.distanceFromStartMeters <= minimumManeuverProgressMeters) {
        continue;
      }
      final remaining = step.distanceFromStartMeters - progressMeters;
      if (remaining < -passedToleranceMeters) continue;
      candidates.add((instruction: step.instruction, remaining: remaining));
    }
    if (candidates.isEmpty) {
      return const NavigationGuidanceAssessment(
        state: NavigationGuidanceState.complete,
        message: 'No more turns — continue to the destination.',
      );
    }
    candidates.sort(
      (first, second) => first.remaining.compareTo(second.remaining),
    );
    final next = candidates.first;
    final following = candidates.length < 2 ? null : candidates[1];
    final followingSpacing = following == null
        ? null
        : following.remaining - next.remaining;
    final showFollowing =
        following != null &&
        followingSpacing! >= 0 &&
        followingSpacing <= closeManeuverSpacingMeters;
    return NavigationGuidanceAssessment(
      state: NavigationGuidanceState.active,
      message: 'Turn guidance is active.',
      guidance: NavigationGuidance(
        maneuver: next.instruction.maneuver,
        instruction: next.instruction,
        distanceMeters: math.max(0, next.remaining),
        followingManeuver: showFollowing
            ? following.instruction.maneuver
            : null,
        followingInstruction: showFollowing ? following.instruction : null,
        followingDistanceMeters: showFollowing
            ? math.max(0, followingSpacing)
            : null,
      ),
    );
  }
}

/// How far from a stop an engine's arrival may be and still be the arrival at
/// that stop: the engine arrives on the road nearest it, and a café or car
/// park can sit back from that road.
const stopArrivalToleranceMeters = 200.0;

/// [steps] with only the arrivals a rider makes (#839).
///
/// An engine reports an arrival wherever a leg of the request ends. A route
/// whose shaping points were sent as stops - every reshaped route and imported
/// GPX route planned before #839, and any engine that cannot be asked to pass
/// through a control - therefore carries an arrival at each of them, and was
/// told "Arrive at the destination" in the middle of a road. The route's last
/// arrival is the destination. An earlier one is kept only at one of the
/// route's stops, worded with that stop's name, and is dropped otherwise, the
/// way the circular planner drops the leg ends between its sections.
List<RouteInstructionStep> _arrivalsAtStopsOnly(
  List<RouteInstructionStep> steps,
  ImportedRoute route,
) {
  final finalArrival = steps.lastIndexWhere(
    (step) => step.instruction.kind == ManeuverKind.arrive,
  );
  if (finalArrival < 0) return steps;
  final stops = route.waypoints.skip(1).toList(growable: false);
  return [
    for (final (index, step) in steps.indexed)
      if (step.instruction.kind != ManeuverKind.arrive || index == finalArrival)
        step
      else if (_stopAt(step.instruction.position, stops) case final stop?)
        RouteInstructionStep(
          instruction: _arrivalAtStop(step.instruction, stop),
          distanceFromStartMeters: step.distanceFromStartMeters,
          distanceFromRouteMeters: step.distanceFromRouteMeters,
        ),
  ];
}

RouteWaypoint? _stopAt(GeoPoint position, List<RouteWaypoint> stops) {
  RouteWaypoint? nearest;
  var nearestMeters = stopArrivalToleranceMeters;
  for (final stop in stops) {
    final meters = _distance(position, stop.point);
    if (meters <= nearestMeters) {
      nearest = stop;
      nearestMeters = meters;
    }
  }
  return nearest;
}

/// The arrival at an intermediate stop, named for it: "Arrive at the
/// destination" there told a rider the ride was over.
ManeuverInstruction _arrivalAtStop(
  ManeuverInstruction arrival,
  RouteWaypoint stop,
) {
  final name = stop.name?.trim();
  final text = name == null || name.isEmpty
      ? 'Arrive at your stop'
      : 'Arrive at $name';
  return ManeuverInstruction(
    maneuver: arrival.maneuver,
    kind: arrival.kind,
    direction: arrival.direction,
    text: text,
    roadName: arrival.roadName,
    roadRef: arrival.roadRef,
    lanes: arrival.lanes,
    leftHandTraffic: arrival.leftHandTraffic,
    stepCount: arrival.stepCount,
  );
}

/// Distance beyond which a following step's heading is no longer taken as the
/// heading of the road leaving a roundabout.
const _exitBearingReachMeters = 250.0;

/// Two ring entries this close together are one gyratory, not two junctions.
const _gyratoryMergeMeters = 25.0;

/// How far from its entry a ring exit may be and still belong to that ring.
///
/// Generous, because a large gyratory or a rotary can carry a rider a long way
/// between joining and leaving - but not unbounded, which is what let an exit
/// belonging to a later roundabout be absorbed into an earlier one.
const _ringExitMeters = 400.0;

/// How far clear of a ring to start measuring the road, and how far along it to
/// finish.
///
/// The engine's own `bearing_before` and `bearing_after` on a roundabout step
/// are measured on the ring, not on the roads either side of it, which is what
/// made a straight-through crossing read as a right turn (#614). These sample
/// the route's own line instead: 45 m is outside all but the largest gyratory,
/// and 145 m is far enough to have the road's heading while staying on the same
/// road.
const _ringRoadBearingInnerMeters = 45.0;
const _ringRoadBearingOuterMeters = 145.0;

/// How many of the route's own vertices must fall in the sampled window before
/// its line is treated as describing the junction.
///
/// Four is enough to rule out a coarse track — a route persisted as two distant
/// points has none — while any real road geometry through a roundabout has far
/// more.
const _ringRoadBearingMinimumVertices = 4;

/// Collapses routing-engine steps into rider-facing instructions.
///
/// A roundabout or rotary is reported as joining the ring and then leaving it.
/// Announcing both produces two instructions for one junction, each with a
/// direction that describes part of the ring rather than the exit taken, so the
/// sequence is merged into a single instruction here.
/// [path] is the route's own line. Roundabouts are read from it where it is
/// supplied, because the engine's per-step bearings on a ring are measured on
/// the ring (#614). Callers without a line still get the engine's bearings.
List<ManeuverInstruction> collapseManeuvers(
  List<RouteManeuver> maneuvers, {
  List<GeoPoint> path = const [],
}) {
  final instructions = <ManeuverInstruction>[];
  var index = 0;
  while (index < maneuvers.length) {
    final entry = maneuvers[index];
    if (_kindFor(entry.type) != ManeuverKind.roundabout) {
      instructions.add(
        _simpleInstruction(
          entry,
          previous: index > 0 ? maneuvers[index - 1] : null,
        ),
      );
      index += 1;
      continue;
    }
    var last = index;
    // Always compared against the group's entry, so the thresholds mean what
    // they say rather than measuring hop to hop (#163).
    while (last + 1 < maneuvers.length &&
        _absorbsIntoRing(entry, maneuvers[last + 1])) {
      last += 1;
    }
    final follower = last + 1 < maneuvers.length ? maneuvers[last + 1] : null;
    instructions.add(
      _roundaboutInstruction(
        group: maneuvers.sublist(index, last + 1),
        previous: index > 0 ? maneuvers[index - 1] : null,
        follower: follower,
        path: path,
      ),
    );
    index = last + 1;
  }
  return List.unmodifiable(instructions);
}

/// Whether [candidate] describes the same ring as the group that starts at
/// [entry].
///
/// Measured from the group's **entry**, not from whatever manoeuvre happens to
/// precede the candidate. The threshold is documented as separating one gyratory
/// from two junctions, which is a statement about ring positions - but comparing
/// an exit against the next entry measures the gap between leaving one ring and
/// joining the next, which is much shorter than the distance between the rings.
/// The double roundabout on New Cheltenham Road is a pair of mini-roundabouts
/// **42 m apart** (OpenStreetMap nodes 51.46705,-2.50050 and 51.46721,-2.50106),
/// comfortably outside the 25 m threshold as centres and easily inside it as
/// exit-to-entry. Merging them announces one junction where a rider meets two
/// (#163).
///
/// An exit is likewise only absorbed while it plausibly belongs to this ring. It
/// used to be absorbed unconditionally, so an exit from a later, distant
/// roundabout could be pulled into an earlier group.
bool _absorbsIntoRing(RouteManeuver entry, RouteManeuver candidate) {
  if (_isRingExit(candidate.type)) {
    return _distance(entry.position, candidate.position) <= _ringExitMeters;
  }
  if (!_isRingEntry(candidate.type)) return false;
  return _distance(entry.position, candidate.position) <= _gyratoryMergeMeters;
}

ManeuverInstruction _roundaboutInstruction({
  required List<RouteManeuver> group,
  RouteManeuver? previous,
  required RouteManeuver? follower,
  List<GeoPoint> path = const [],
}) {
  final entry = group.first;
  final last = group.last;
  final exit = _isRingExit(last.type) ? last : null;
  // Read once and shared, so the direction and the number a captured turn
  // detail reports cannot come from different places (#360).
  final roads = path.length < 2
      ? null
      : _ringRoadBearings(
          joinPosition: entry.position,
          leavePosition: (exit ?? follower ?? last).position,
          previousPosition: previous?.position,
          followingPosition: exit == null ? null : follower?.position,
          path: path,
        );
  // Both roads come from the same place: the route's line where it could be
  // read, otherwise the engine's own bearings. Pairing a line-read departure
  // with the engine's approach is how the Aust capture reported a heading
  // change the instruction never used (#856).
  final approach = roads?.approach ?? entry.bearingBeforeDegrees;
  final departure =
      roads?.departure ??
      _ringDepartureBearing(entry: entry, exit: exit, follower: follower);
  final direction = _ringExitDirection(
    entry: entry,
    approach: approach,
    departure: departure,
  );
  // Exit counts belong to one ring. Where adjacent rings were merged, neither
  // count describes the collapsed instruction, so no number is claimed.
  final exitNumbers = group
      .where((maneuver) => _isRingEntry(maneuver.type))
      .map((maneuver) => maneuver.exitNumber)
      .whereType<int>()
      .where((value) => value > 0)
      .toList(growable: false);
  final exitNumber = exitNumbers.length == 1 ? exitNumbers.single : null;
  final localized = _localizedManeuverTexts(
    maneuver: entry,
    kind: ManeuverKind.roundabout,
    direction: direction,
    exitNumber: exitNumber,
    locale: NavigationLanguage.currentLocale,
  );
  return ManeuverInstruction(
    maneuver: entry,
    kind: ManeuverKind.roundabout,
    direction: direction,
    text:
        localized?.text ??
        _instructionText(
          kind: ManeuverKind.roundabout,
          direction: direction,
          exitNumber: exitNumber,
        ),
    standaloneText:
        localized?.standaloneText ??
        _instructionText(
          kind: ManeuverKind.roundabout,
          direction: direction,
          exitNumber: exitNumber,
          namesJunction: true,
        ),
    exitNumber: exitNumber,
    // The road the rider ends up on is named by the step that leaves the ring.
    roadName: last.name ?? entry.name,
    roadRef: last.ref ?? entry.ref,
    lanes: entry.lanes,
    leftHandTraffic: _leftHandTraffic(
      entry.drivingSide,
      confirmed: entry.trafficSideConfirmed,
    ),
    stepCount: group.length,
    approachBearingDegrees: approach,
    departureBearingDegrees: departure,
    ringRoadsFromRouteLine: roads != null,
  );
}

/// The heading on the road taken as the rider leaves the ring.
///
/// Split out of [_ringExitDirection] so the number and the direction read from
/// it cannot come from different places, and so a captured turn detail can show
/// the pair the direction was actually derived from.
double? _ringDepartureBearing({
  required RouteManeuver entry,
  required RouteManeuver? exit,
  required RouteManeuver? follower,
}) {
  final departure = exit?.bearingAfterDegrees;
  if (departure != null) return departure;
  if (exit == null &&
      follower != null &&
      _distance(entry.position, follower.position) <= _exitBearingReachMeters) {
    return follower.bearingBeforeDegrees;
  }
  return null;
}

/// Direction the rider leaves a roundabout, from the manoeuvre's own geometry.
///
/// The engine's entry modifier describes joining the ring and its exit modifier
/// describes leaving it relative to travel around the ring, so neither states
/// the direction through the junction: OSRM gives a `roundabout` or `rotary`
/// step the direction of the turn onto the ring, and works out the whole turn
/// only for a `roundabout turn`. The heading on the road arrived by compared
/// with the heading on the road taken does state it.
///
/// [approach] and [departure] are that pair, read once by the caller from the
/// route's line where it could be read and from the engine's bearings
/// otherwise. Ride 723888 crossed a Bristol rotary whose engine bearings were
/// 222 degrees in and 302 out - an 80 degree right - while the rider's own
/// track approached on 273 and left on 297. The roads say straight on, twice,
/// and so did the engine's modifier; only the ring-measured pair said right
/// (#614).
ManeuverDirection _ringExitDirection({
  required RouteManeuver entry,
  required double? approach,
  required double? departure,
}) {
  // A small roundabout the engine reports as a plain turn does carry the turn
  // direction in its own modifier.
  if (entry.type.trim().toLowerCase() == 'roundabout turn') {
    final modifier = _directionFromModifier(entry.modifier);
    if (modifier.isStated) return modifier;
  }
  if (approach == null || departure == null) return ManeuverDirection.unstated;
  return _directionFromTurnDegrees(
    _signedBearingDelta(approach, departure),
    straightBandDegrees: _roundaboutStraightBandDegrees,
  );
}

ManeuverInstruction _simpleInstruction(
  RouteManeuver maneuver, {
  RouteManeuver? previous,
}) {
  final engineKind = _kindFor(maneuver.type);
  final reported = _maneuverDirection(maneuver);
  final leftHandTraffic = _leftHandTraffic(
    maneuver.drivingSide,
    confirmed: maneuver.trafficSideConfirmed,
  );
  if (_followsTheRoad(engineKind, maneuver, previous, reported)) {
    // The UK way to say it: the road carries on, so the rider follows it, and
    // it is drawn straight on because a major road is straight on (#851).
    return ManeuverInstruction(
      maneuver: maneuver,
      kind: ManeuverKind.continueAhead,
      direction: ManeuverDirection.straight,
      text: followTheRoadText,
      announced: true,
      roadName: maneuver.name,
      roadRef: maneuver.ref,
      lanes: maneuver.lanes,
      leftHandTraffic: leftHandTraffic,
    );
  }
  final keep = _keepDirection(engineKind, maneuver, reported);
  // A diverge the engine called a turn is a fork in the road, and is drawn and
  // worded as one: "Keep left", not "Turn left" for a branch eight degrees off
  // the road (#853).
  final kind = keep != null && engineKind == ManeuverKind.turn
      ? ManeuverKind.fork
      : engineKind;
  final direction =
      keep ??
      switch (kind) {
        // Neither end of the route is a turn, and the engine's modifier there
        // describes which side the destination is on rather than a direction to
        // ride, so no direction is claimed.
        ManeuverKind.arrive ||
        ManeuverKind.depart => ManeuverDirection.straight,
        // Staying on the same road through a name change or a notification is
        // riding straight on even when the engine reports no direction change.
        ManeuverKind.continueAhead when !reported.isStated =>
          ManeuverDirection.straight,
        _ => reported,
      };
  final localized = _localizedManeuverTexts(
    maneuver: maneuver,
    kind: kind,
    direction: direction,
    locale: NavigationLanguage.currentLocale,
  );
  return ManeuverInstruction(
    maneuver: maneuver,
    kind: kind,
    direction: direction,
    text: localized?.text ?? _instructionText(kind: kind, direction: direction),
    standaloneText: localized?.standaloneText,
    roadName: maneuver.name,
    roadRef: maneuver.ref,
    lanes: maneuver.lanes,
    leftHandTraffic: leftHandTraffic,
  );
}

/// What a rider is told where the road they are on simply carries on (#851).
const followTheRoadText = 'Follow the road';

/// How much nearer straight ahead than every other legal road the branch taken
/// must be before it is the plain continuation of the road (#851).
///
/// Two branches a few degrees apart are a choice however the road is numbered:
/// at the M32 split the route's branch is one degree off straight and the other
/// three, and "Follow the road" there would not say which lanes to be in.
const obviousContinuationMarginDegrees = 10.0;

/// Whether the road the rider is on carries on through [maneuver] (#851).
///
/// A road is known by its number where both sides have one, because a UK road
/// keeps its number while its name changes from one street to the next; the
/// A4017 is Bromley Heath Road and then Cleeve Hill. Without a number on both
/// sides the name decides. With neither, nothing says it is the same road, and
/// this is false.
bool staysOnRoad(RouteManeuver? previous, RouteManeuver maneuver) {
  if (previous == null) return false;
  final refsBefore = _roadRefs(previous.ref);
  final refsAfter = _roadRefs(maneuver.ref);
  if (refsBefore.isNotEmpty && refsAfter.isNotEmpty) {
    return refsBefore.any(refsAfter.contains);
  }
  final nameBefore = _roadName(previous.name);
  return nameBefore != null && nameBefore == _roadName(maneuver.name);
}

/// The road numbers a step carries. OSRM joins concurrent numbers with `;`
/// ("M4;E30") and writes them with or without a space ("B 4235").
Set<String> _roadRefs(String? ref) => {
  for (final part in (ref ?? '').split(';'))
    if (part.replaceAll(RegExp(r'\s+'), '').toUpperCase() case final value
        when value.isNotEmpty)
      value,
};

String? _roadName(String? name) {
  final normalized = name?.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

/// Whether [maneuver] is the road the rider is on carrying on, which a UK rider
/// is told as "Follow the road" rather than as a turn or a fork (#851).
///
/// "Turn left at the fork" confuses where the major road itself carries on to
/// the left. Two things have to be true before the turn is dropped from the
/// wording:
///
/// - the road carries on: [staysOnRoad], by number or by name;
/// - nothing else there could be taken for it: no other legal road at the
///   junction is within [obviousContinuationMarginDegrees] of being as straight
///   as the branch taken. Where the junction was not kept (an older saved
///   route, a Valhalla route) only a manoeuvre that is already straight on
///   qualifies, because nothing else can be checked.
///
/// A sharp bend or a U-turn keeps its own wording: following the road round a
/// hairpin is not something to say with a straight-on arrow. Roundabouts, the
/// end of a road, slip roads, merges and lanes never come here; they keep
/// their explicit left, right and straight on.
bool _followsTheRoad(
  ManeuverKind kind,
  RouteManeuver maneuver,
  RouteManeuver? previous,
  ManeuverDirection reported,
) {
  switch (kind) {
    case ManeuverKind.turn:
    case ManeuverKind.fork:
      break;
    case ManeuverKind.continueAhead:
      // A name change or a notification is bookkeeping, never a prompt; only
      // the engine's explicit `continue` is spoken.
      if (maneuver.type.trim().toLowerCase() != 'continue') return false;
    case ManeuverKind.depart:
    case ManeuverKind.arrive:
    case ManeuverKind.roundabout:
    case ManeuverKind.endOfRoad:
    case ManeuverKind.merge:
    case ManeuverKind.onRamp:
    case ManeuverKind.offRamp:
    case ManeuverKind.useLane:
      return false;
  }
  if (!staysOnRoad(previous, maneuver)) return false;
  final junction = maneuver.junction;
  if (junction == null) return reported == ManeuverDirection.straight;
  final approach = junction.approachHeadingDegrees;
  final turn = junction.takenTurnDegrees;
  if (approach == null || turn == null || turn.abs() > 120) return false;
  return junction.alternativeBearingsDegrees.every(
    (other) =>
        _signedBearingDelta(approach, other).abs() >=
        turn.abs() + obviousContinuationMarginDegrees,
  );
}

/// Direction of an ordinary manoeuvre.
///
/// The engine's modifier is the documented direction change, so it is preferred;
/// the manoeuvre's own bearings cover steps that carry no modifier.
ManeuverDirection _maneuverDirection(RouteManeuver maneuver) {
  final modifier = _directionFromModifier(maneuver.modifier);
  final before = maneuver.bearingBeforeDegrees;
  final after = maneuver.bearingAfterDegrees;
  final geometry = before == null || after == null
      ? ManeuverDirection.unstated
      : _directionFromTurnDegrees(_signedBearingDelta(before, after));
  if (!modifier.isStated) return geometry;
  if (!geometry.isStated) return modifier;
  // The modifier usually deserves the deference: it encodes which branch of a
  // junction the route takes, which the two bearings alone cannot express, and
  // across a sweep of 359 real steps the two agreed or sat one bucket apart 93%
  // of the time. Disagreeing by one bucket is a judgement call inside tolerance
  // - a 45 degree turn called `left` where this code would say `slight left` -
  // and the engine keeps it.
  //
  // A wider gap is not a judgement call. The same sweep found the engine
  // calling a 21 degree deviation `sharp right`, a 93 degree turn a `uturn`,
  // and an 82 degree left `straight`. A rider rides the bearings, so past one
  // bucket they win. #302 was reported as an ordinary 90 degree right announced
  // as a sharp right, which is this shape exactly.
  //
  // Except where the bearings cannot see the choice: at a diverge the branch
  // taken can sit a few degrees off the approach, so the bearings read
  // straight on whatever the modifier says. [_keepDirection] settles that case
  // from the junction's other roads before this answer is used (#853).
  return _bucketDistance(modifier, geometry) > 1 ? geometry : modifier;
}

/// How close beside the branch taken another legal road may leave for the two
/// to be a fork in the road rather than a side turning (#853). See
/// [RouteJunction.divergeBranchDegrees], which the route parser shares.
const divergeBranchDegrees = RouteJunction.divergeBranchDegrees;

/// How far apart two branches must leave before the side one lies on can be
/// read from their bearings at the junction.
///
/// Roads a few degrees apart are parallel where they are measured, and which
/// is on the left is settled further along. The M32 split north of Bristol
/// leaves at 27 and 31 degrees and the engine calls the branch at 27 its
/// `slight right`; a side read from those two numbers would be the wrong one.
const divergeSideReadableDegrees = 5.0;

/// Offsets from the branch taken of every other legal road leaving within
/// [divergeBranchDegrees] of it, positive where the road lies to its right;
/// or null where the junction is not a diverge at all.
///
/// A diverge is a junction where the branch taken is roughly ahead, within
/// [divergeBranchDegrees] of the approach, and another road the route could
/// legally take leaves within [divergeBranchDegrees] of it. A turn into one of
/// two side roads is still a turn.
List<double>? _divergeOffsets(RouteJunction? junction) {
  if (junction == null) return null;
  // A turn into one of two side roads is still a turn.
  final turn = junction.takenTurnDegrees;
  if (turn != null && turn.abs() > divergeBranchDegrees) return null;
  final offsets = junction.branchOffsetsBesideTakenDegrees.toList(
    growable: false,
  );
  return offsets.isEmpty ? null : offsets;
}

/// The side to keep where the route takes one branch of a diverge, read from
/// the junction alone, or null where it cannot be read.
///
/// The side comes from where the other road lies, which is the one thing the
/// two bearings of the manoeuvre cannot say: a road beside the route on its
/// right means keeping left. Roads beside it on both sides make the route the
/// middle of three, and a road closer than [divergeSideReadableDegrees] could
/// be on either side, so in both cases nothing is claimed.
ManeuverSide? divergeKeepSide(RouteJunction? junction) {
  final offsets = _divergeOffsets(junction);
  if (offsets == null ||
      offsets.any((offset) => offset.abs() < divergeSideReadableDegrees)) {
    return null;
  }
  final roadOnRight = offsets.any((offset) => offset > 0);
  final roadOnLeft = offsets.any((offset) => offset < 0);
  if (roadOnRight == roadOnLeft) return null;
  return roadOnRight ? ManeuverSide.left : ManeuverSide.right;
}

/// The direction to give an ordinary manoeuvre that is one branch of a
/// diverge, or null where the rules for an ordinary turn stand.
///
/// #853: leaving Usk, the route joins the A472 dual carriageway and leaves it
/// at once by the B4235 slip on the left. OSRM said `turn left`, bearings 92
/// then 88. Four degrees reads as straight on, two buckets from the modifier,
/// so the #302 rule gave the bearings the casting vote and the rider heard
/// "Continue straight on" with the A472 carrying straight on beside the slip.
///
/// The junction says what the bearings could not: another legal road leaves
/// beside the slip, so this is a fork in the road and the side must be stated.
/// Where the engine named a side, that is the side, because it chose the
/// branch from the whole of both roads. Where it named none, the side is read
/// from where the other road lies ([divergeKeepSide]), or not claimed.
ManeuverDirection? _keepDirection(
  ManeuverKind kind,
  RouteManeuver maneuver,
  ManeuverDirection reported,
) {
  switch (kind) {
    case ManeuverKind.turn:
    case ManeuverKind.fork:
    case ManeuverKind.onRamp:
    case ManeuverKind.offRamp:
      break;
    case ManeuverKind.depart:
    case ManeuverKind.arrive:
    case ManeuverKind.roundabout:
    case ManeuverKind.endOfRoad:
    case ManeuverKind.merge:
    case ManeuverKind.useLane:
    case ManeuverKind.continueAhead:
      return null;
  }
  if (reported == ManeuverDirection.uTurn) return null;
  if (_divergeOffsets(maneuver.junction) == null) return null;
  final stated = _directionFromModifier(maneuver.modifier).side;
  final side = switch (stated) {
    ManeuverSide.left || ManeuverSide.right => stated,
    ManeuverSide.ahead ||
    ManeuverSide.reverse => divergeKeepSide(maneuver.junction),
  };
  return switch (side) {
    ManeuverSide.left => ManeuverDirection.slightLeft,
    ManeuverSide.right => ManeuverDirection.slightRight,
    _ => null,
  };
}

/// How far apart two directions sit on the straight-ahead-to-hard-over scale.
///
/// A U-turn has no side in this app, so it is compared by how hard over it is
/// rather than by which way: it sits one step beyond a sharp turn on either
/// side. Comparing it on the signed scale would make a U-turn and a sharp
/// *left* look seven buckets apart while a U-turn and a sharp *right* looked
/// like neighbours, which is the same physical disagreement mirrored.
int _bucketDistance(ManeuverDirection first, ManeuverDirection second) {
  final a = _bucketOrdinal(first);
  final b = _bucketOrdinal(second);
  if (first == ManeuverDirection.uTurn || second == ManeuverDirection.uTurn) {
    final other = first == ManeuverDirection.uTurn ? b : a;
    return (_bucketOrdinal(ManeuverDirection.uTurn) - other.abs()).abs();
  }
  return (a - b).abs();
}

int _bucketOrdinal(ManeuverDirection direction) => switch (direction) {
  ManeuverDirection.sharpLeft => -3,
  ManeuverDirection.left => -2,
  ManeuverDirection.slightLeft => -1,
  ManeuverDirection.straight || ManeuverDirection.unstated => 0,
  ManeuverDirection.slightRight => 1,
  ManeuverDirection.right => 2,
  ManeuverDirection.sharpRight => 3,
  ManeuverDirection.uTurn => 4,
};

ManeuverKind _kindFor(String type) => switch (type.trim().toLowerCase()) {
  'depart' => ManeuverKind.depart,
  'arrive' => ManeuverKind.arrive,
  'roundabout' ||
  'rotary' ||
  'roundabout turn' ||
  'exit roundabout' ||
  'exit rotary' => ManeuverKind.roundabout,
  'end of road' => ManeuverKind.endOfRoad,
  'merge' => ManeuverKind.merge,
  'fork' => ManeuverKind.fork,
  'on ramp' || 'ramp' => ManeuverKind.onRamp,
  'off ramp' => ManeuverKind.offRamp,
  'use lane' => ManeuverKind.useLane,
  'new name' || 'continue' || 'notification' => ManeuverKind.continueAhead,
  // Anything the engine adds later is still a decision with a direction.
  _ => ManeuverKind.turn,
};

bool _isRingEntry(String type) {
  final normalized = type.trim().toLowerCase();
  return normalized == 'roundabout' || normalized == 'rotary';
}

bool _isRingExit(String type) {
  final normalized = type.trim().toLowerCase();
  return normalized == 'exit roundabout' || normalized == 'exit rotary';
}

/// Whether the ring should be drawn for left-hand traffic.
///
/// Two screenshots from the 10 August ride settle why. A "3rd exit, right" was
/// drawn as a short quarter-turn arc. Keeping left, that exit is three quarters
/// of the way round and draws 270 degrees; a quarter is what keeping *right*
/// draws. So the engine reported `right` for a UK roundabout and the symbol
/// mirrored itself to match, while the exit number and the direction word stayed
/// correct — which is exactly why it read as a drawing fault rather than a data
/// one (#427).
///
/// A raw `right` is still ignored for old routes and raw engine responses, which
/// preserves the field-proven UK safety fallback. Newly planned routes carry
/// [RouteManeuver.trafficSideConfirmed] after their manoeuvre position has been
/// resolved through the bundled country layer, so a French `right` is safe to
/// honour and draws anticlockwise circulation.
bool? _leftHandTraffic(String? drivingSide, {required bool confirmed}) {
  if (!confirmed) {
    return drivingSide?.trim().toLowerCase() == 'left' ? true : null;
  }
  return switch (drivingSide?.trim().toLowerCase()) {
    'left' => true,
    'right' => false,
    _ => null,
  };
}

/// The direction a routing engine's `modifier` states, or
/// [ManeuverDirection.unstated] where it says nothing this app understands.
///
/// Public so a manoeuvre can be shown the engine's own words beside what the
/// app made of them (#302): a modifier that arrives as `unstated` here is the
/// difference between the app repeating the engine and the app working the
/// direction out from geometry, and that is the first thing worth knowing
/// about a turn that came out wrong.
ManeuverDirection directionFromModifier(String? modifier) =>
    _directionFromModifier(modifier);

ManeuverDirection _directionFromModifier(String? modifier) {
  // A hyphen is a separator, not a character to delete. This used to
  // `replaceAll('-', '')`, which is right for `u-turn` and wrong for every
  // other modifier: `sharp-right` became `sharpright`, matched nothing, and
  // returned `unstated`, so an engine that hyphenates silently lost its stated
  // direction and fell through to geometry. Splitting on either separator
  // handles both, and `uturn` collapses because it is one word either way.
  final normalized = modifier
      ?.trim()
      .toLowerCase()
      .split(RegExp(r'[\s-]+'))
      .where((word) => word.isNotEmpty)
      .join(' ');
  return switch (normalized) {
    'sharp left' => ManeuverDirection.sharpLeft,
    'left' => ManeuverDirection.left,
    'slight left' => ManeuverDirection.slightLeft,
    'straight' => ManeuverDirection.straight,
    'slight right' => ManeuverDirection.slightRight,
    'right' => ManeuverDirection.right,
    'sharp right' => ManeuverDirection.sharpRight,
    'uturn' || 'u turn' => ManeuverDirection.uTurn,
    _ => ManeuverDirection.unstated,
  };
}

/// The straight band for an ordinary junction, where the roads meet directly.
const _straightBandDegrees = 20.0;

/// The straight band for an ordinary junction. Public so the boundaries can be
/// asserted where they are declared rather than restated as literals (#302).
const maneuverStraightBandDegrees = _straightBandDegrees;

/// The straight band for a roundabout exit; see [_roundaboutStraightBandDegrees].
const maneuverRoundaboutStraightBandDegrees = _roundaboutStraightBandDegrees;

/// How far the rider's heading turns through [maneuver], positive clockwise,
/// or null where the engine reported no bearings for it.
///
/// This is the number #302 asks to be captured before any threshold is moved:
/// it is what [directionFromHeadingChange] buckets, so a turn that came out
/// with the wrong severity is either this number being wrong or the buckets
/// being wrong, and the two have different fixes.
double? maneuverHeadingChangeDegrees(RouteManeuver maneuver) {
  final before = maneuver.bearingBeforeDegrees;
  final after = maneuver.bearingAfterDegrees;
  if (before == null || after == null) return null;
  return _signedBearingDelta(before, after);
}

/// The signed heading change between two bearings, for callers that hold the
/// pair themselves - a roundabout reads its direction across two merged steps
/// rather than from one manoeuvre's own bearings.
double maneuverHeadingChangeBetween(double before, double after) =>
    _signedBearingDelta(before, after);

/// Buckets a signed heading change into a direction. See
/// [_directionFromTurnDegrees].
ManeuverDirection directionFromHeadingChange(
  double degrees, {
  double straightBandDegrees = _straightBandDegrees,
}) => _directionFromTurnDegrees(
  degrees,
  straightBandDegrees: straightBandDegrees,
);

/// The straight band for a roundabout exit.
///
/// Wider, because a roundabout's arms are offset by the ring rather than meeting
/// at a point: riding straight across a four-arm roundabout routinely shows an
/// entry-to-exit heading change of 25 to 35 degrees purely from that offset. At
/// the ordinary 20 degree band, crossing the A46 from the A420 was announced and
/// drawn as a slight right, which is a junction the rider has been told to do
/// something at that they do not in fact have to do.
///
/// It stops short of 45, which is where a genuine slight right begins to be a
/// real change of direction rather than the ring's geometry.
const _roundaboutStraightBandDegrees = 38.0;

/// Buckets a heading change into a direction a rider can act on.
///
/// The straight band is deliberately wide so a gentle curve on the road taken
/// is not announced as a turn.
ManeuverDirection _directionFromTurnDegrees(
  double degrees, {
  double straightBandDegrees = _straightBandDegrees,
}) {
  final magnitude = degrees.abs();
  if (magnitude <= straightBandDegrees) return ManeuverDirection.straight;
  if (magnitude > 160) return ManeuverDirection.uTurn;
  final right = degrees > 0;
  if (magnitude <= 60) {
    return right ? ManeuverDirection.slightRight : ManeuverDirection.slightLeft;
  }
  if (magnitude <= 120) {
    return right ? ManeuverDirection.right : ManeuverDirection.left;
  }
  return right ? ManeuverDirection.sharpRight : ManeuverDirection.sharpLeft;
}

/// Signed heading change in degrees; positive is clockwise (to the right).
double _signedBearingDelta(double before, double after) =>
    ((after - before + 540) % 360) - 180;

/// Resolves non-English turn text, preferring Valhalla's native translated
/// maneuver wording when present for the active language and falling back to
/// bundled [AppLocalizations] turn phrases for offline/imported routes.
///
/// Returns null for English so existing UK phrasing stays untouched.
({String text, String standaloneText})? _localizedManeuverTexts({
  required RouteManeuver maneuver,
  required ManeuverKind kind,
  required ManeuverDirection direction,
  int? exitNumber,
  required Locale locale,
}) {
  if (locale.languageCode.toLowerCase() == 'en') return null;

  if (maneuver case final RoadRouteManeuver roadManeuver) {
    final provider = roadManeuver.localizedInstruction;
    if (provider != null) {
      final providerLang = provider.language
          .trim()
          .replaceAll('_', '-')
          .split('-')
          .first
          .toLowerCase();
      final text = provider.text.trim();
      if (providerLang == locale.languageCode.toLowerCase() &&
          text.isNotEmpty) {
        final verbal = provider.verbal?.trim();
        return (
          text: text,
          standaloneText: verbal != null && verbal.isNotEmpty ? verbal : text,
        );
      }
    }
  }

  final canonical = AppLocaleService.parseTag(locale.toLanguageTag());
  AppLocalizations l10n;
  try {
    l10n = lookupAppLocalizations(canonical ?? locale);
  } on Object {
    l10n = lookupAppLocalizations(const Locale('en'));
  }

  final phrase = switch (kind) {
    ManeuverKind.arrive => l10n.navArriveDestination,
    ManeuverKind.roundabout when exitNumber != null && exitNumber > 0 =>
      l10n.navRoundaboutExit('$exitNumber'),
    ManeuverKind.roundabout when direction == ManeuverDirection.uTurn =>
      l10n.navMakeUTurn,
    ManeuverKind.fork when direction.side == ManeuverSide.left =>
      l10n.navKeepLeft,
    ManeuverKind.fork when direction.side == ManeuverSide.right =>
      l10n.navKeepRight,
    _ => switch (direction) {
      ManeuverDirection.uTurn => l10n.navMakeUTurn,
      ManeuverDirection.sharpLeft => l10n.navSharpLeft,
      ManeuverDirection.left => l10n.navTurnLeft,
      ManeuverDirection.slightLeft => l10n.navSlightLeft,
      ManeuverDirection.straight => l10n.navContinueStraight,
      ManeuverDirection.slightRight => l10n.navSlightRight,
      ManeuverDirection.right => l10n.navTurnRight,
      ManeuverDirection.sharpRight => l10n.navSharpRight,
      ManeuverDirection.unstated => l10n.navContinueStraight,
    },
  };
  return (text: phrase, standaloneText: phrase);
}

String _instructionText({
  required ManeuverKind kind,
  required ManeuverDirection direction,
  int? exitNumber,
  bool namesJunction = false,
}) {
  final label = direction.label;
  switch (kind) {
    case ManeuverKind.depart:
      return 'Start off';
    case ManeuverKind.arrive:
      return 'Arrive at the destination';
    case ManeuverKind.roundabout:
      final ordinal = exitNumber == null || exitNumber <= 0
          ? null
          : _ordinal(exitNumber);
      // Four words, not eight (#427). A UK direction sign names each exit by
      // where it points and does not distinguish slight, normal and sharp
      // turns on the same side. The geometry classifier has already allowed
      // for the ring's offset; flattening `slight left` into straight here hid
      // genuine left exits on the supplied French ride (#743).
      final bucket = roundaboutExitBucket(direction);
      final roundaboutLabel = bucket?.label ?? label;
      // Beside the banner and the all-turns list is a drawn roundabout, so the
      // wording there leaves the junction to the symbol and states only what a
      // rider still needs: which exit, and which way it goes. Where no symbol
      // is shown - a screen reader, CarPlay, Android Auto - it is named.
      if (ordinal != null && bucket != null) {
        return namesJunction
            ? 'Roundabout, $ordinal exit, $roundaboutLabel'
            : '$ordinal exit, $roundaboutLabel';
      }
      if (ordinal != null) {
        return namesJunction
            ? 'Roundabout, take the $ordinal exit'
            : 'Take the $ordinal exit';
      }
      if (direction == ManeuverDirection.uTurn) {
        return namesJunction ? 'Roundabout, U-turn' : 'Make a U-turn';
      }
      if (direction.isStated) {
        return namesJunction
            ? 'Roundabout, take the exit $roundaboutLabel'
            : 'Take the exit $roundaboutLabel';
      }
      // Neither an exit number nor a direction was reported, so nothing is
      // claimed about either. The symbol says which junction it is.
      return namesJunction
          ? 'Roundabout ahead, follow the route'
          : 'Follow the route';
    case ManeuverKind.turn:
    case ManeuverKind.endOfRoad:
    case ManeuverKind.merge:
    case ManeuverKind.fork:
    case ManeuverKind.onRamp:
    case ManeuverKind.offRamp:
    case ManeuverKind.useLane:
    case ManeuverKind.continueAhead:
      break;
  }
  // Turning back is the same instruction whatever the junction looks like, and
  // the wording never claims a side: which way round it is ridden depends on the
  // driving side, not on the route.
  if (direction == ManeuverDirection.uTurn) return 'Make a U-turn';
  switch (kind) {
    case ManeuverKind.endOfRoad:
      return switch (direction) {
        ManeuverDirection.unstated => 'End of the road, follow the route',
        ManeuverDirection.straight =>
          'At the end of the road, continue straight on',
        _ => 'At the end of the road, turn $label',
      };
    case ManeuverKind.merge:
      return direction.isStated ? 'Merge $label' : 'Merge with traffic';
    case ManeuverKind.fork:
      // A fork is worded the way a UK sign and a UK rider put it: keep to a
      // side. How far the branch bends is the symbol's job; "keep sharp left"
      // is not something a rider says (#853).
      if (!direction.isStated) return 'Fork ahead, follow the route';
      return switch (direction.side) {
        ManeuverSide.left => 'Keep left',
        ManeuverSide.right => 'Keep right',
        ManeuverSide.ahead ||
        ManeuverSide.reverse => 'At the fork, continue straight on',
      };
    case ManeuverKind.onRamp:
      return direction.isStated
          ? 'Take the slip road $label'
          : 'Take the slip road';
    case ManeuverKind.offRamp:
      return direction.isStated
          ? 'Take the exit slip road $label'
          : 'Take the exit slip road';
    case ManeuverKind.useLane:
      return switch (direction) {
        ManeuverDirection.unstated => 'Stay in your lane',
        ManeuverDirection.straight => 'Continue straight on',
        _ => 'Use the $label lane',
      };
    case ManeuverKind.continueAhead:
      return direction == ManeuverDirection.straight
          ? 'Continue straight on'
          : 'Continue $label';
    case ManeuverKind.turn:
    case ManeuverKind.depart:
    case ManeuverKind.arrive:
    case ManeuverKind.roundabout:
      return switch (direction) {
        ManeuverDirection.unstated => 'Junction ahead, follow the route',
        ManeuverDirection.straight => 'Continue straight on',
        _ => 'Turn $label',
      };
  }
}

String _ordinal(int value) {
  final tens = value % 100;
  if (tens >= 11 && tens <= 13) return '${value}th';
  return switch (value % 10) {
    1 => '${value}st',
    2 => '${value}nd',
    3 => '${value}rd',
    _ => '${value}th',
  };
}

/// The point [metres] along [path] from its start, or null if the path is
/// shorter than that.
///
/// Null rather than clamped on purpose: a junction too near either end of the
/// route has no road to measure, and a clamped answer would be the endpoint's
/// bearing dressed up as the road's.
GeoPoint? _pointAlong(List<GeoPoint> path, double metres) {
  if (metres < 0 || path.length < 2) return null;
  var travelled = 0.0;
  for (var index = 0; index < path.length - 1; index += 1) {
    final start = path[index];
    final end = path[index + 1];
    final length = _distance(start, end);
    if (length <= 0) continue;
    if (travelled + length >= metres) {
      final fraction = (metres - travelled) / length;
      return GeoPoint(
        latitude: start.latitude + (end.latitude - start.latitude) * fraction,
        longitude:
            start.longitude + (end.longitude - start.longitude) * fraction,
      );
    }
    travelled += length;
  }
  return null;
}

double _bearingDegrees(GeoPoint from, GeoPoint to) {
  final lat1 = from.latitude * math.pi / 180;
  final lat2 = to.latitude * math.pi / 180;
  final deltaLon = (to.longitude - from.longitude) * math.pi / 180;
  final y = math.sin(deltaLon) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(deltaLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// The headings of the two roads a ring joins, measured on the route's own line.
///
/// [joinPosition] is where the rider meets the ring and [leavePosition] where
/// they leave it, so a gyratory of any size is measured from its own ends rather
/// than from one point plus a guess at its radius.
///
/// Returns null unless both roads are there to measure. The caller then falls
/// back to the engine's bearings, which is what the app did everywhere before.
({double approach, double departure})? _ringRoadBearings({
  required GeoPoint joinPosition,
  required GeoPoint leavePosition,
  GeoPoint? previousPosition,
  GeoPoint? followingPosition,
  required List<GeoPoint> path,
}) {
  final join = _project(joinPosition, path).progressMeters;
  final leave = _project(leavePosition, path).progressMeters;
  // A ring whose exit projects before its entry is not a ring this can read.
  if (leave < join) return null;
  // And neither is a line that does not describe the junction. A route stored
  // as two distant points interpolates straight through everything between
  // them, so sampling it returns the heading of the interpolation and calls
  // every roundabout on it straight on — a direction claimed from nothing.
  // Real road geometry has vertices through a junction; require some.
  var vertices = 0;
  var travelled = 0.0;
  for (var index = 0; index < path.length - 1; index += 1) {
    travelled += _distance(path[index], path[index + 1]);
    if (travelled > join - _ringRoadBearingOuterMeters &&
        travelled < leave + _ringRoadBearingOuterMeters) {
      vertices += 1;
    }
  }
  if (vertices < _ringRoadBearingMinimumVertices) return null;
  // Never measure through the next/previous decision. A left exit followed
  // by a nearby right turn can otherwise cancel out and be called straight on.
  // Short arms use a shorter window while keeping a useful baseline; geometry
  // too short to support one falls back to the provider's own bearings.
  final before = previousPosition == null
      ? 0.0
      : _project(previousPosition, path).progressMeters + 5;
  final after = followingPosition == null
      ? _pathLength(path)
      : _project(followingPosition, path).progressMeters - 5;
  final approachOuter = math.min(_ringRoadBearingOuterMeters, join - before);
  final departureOuter = math.min(_ringRoadBearingOuterMeters, after - leave);
  final approachInner = math.min(
    _ringRoadBearingInnerMeters,
    approachOuter * 0.4,
  );
  final departureInner = math.min(
    _ringRoadBearingInnerMeters,
    departureOuter * 0.4,
  );
  if (approachOuter - approachInner < 20 ||
      departureOuter - departureInner < 20) {
    return null;
  }
  final approachFrom = _pointAlong(path, join - approachOuter);
  final approachTo = _pointAlong(path, join - approachInner);
  final departFrom = _pointAlong(path, leave + departureInner);
  final departTo = _pointAlong(path, leave + departureOuter);
  if (approachFrom == null ||
      approachTo == null ||
      departFrom == null ||
      departTo == null) {
    return null;
  }
  return (
    approach: _bearingDegrees(approachFrom, approachTo),
    departure: _bearingDegrees(departFrom, departTo),
  );
}

List<GeoPoint> _primaryPath(List<RoutePath> paths) {
  var selected = paths.first.points;
  var selectedLength = _pathLength(selected);
  for (final path in paths.skip(1)) {
    final length = _pathLength(path.points);
    if (length > selectedLength) {
      selected = path.points;
      selectedLength = length;
    }
  }
  return selected;
}

double _pathLength(List<GeoPoint> points) {
  var total = 0.0;
  for (var index = 0; index < points.length - 1; index += 1) {
    total += _distance(points[index], points[index + 1]);
  }
  return total;
}

_Projection _project(GeoPoint point, List<GeoPoint> path) {
  var nearestDistance = double.infinity;
  var nearestProgress = 0.0;
  var travelled = 0.0;
  for (var index = 0; index < path.length - 1; index += 1) {
    final start = path[index];
    final end = path[index + 1];
    final segment = _projectToSegment(point, start, end);
    final length = _distance(start, end);
    if (segment.distanceMeters < nearestDistance) {
      nearestDistance = segment.distanceMeters;
      nearestProgress = travelled + length * segment.fraction;
    }
    travelled += length;
  }
  return _Projection(
    distanceMeters: nearestDistance,
    progressMeters: nearestProgress,
  );
}

_SegmentProjection _projectToSegment(
  GeoPoint point,
  GeoPoint start,
  GeoPoint end,
) {
  final referenceLatitude = _radians(point.latitude);
  final startX =
      _radians(_longitudeDelta(start.longitude - point.longitude)) *
      math.cos(referenceLatitude) *
      _earthRadiusMeters;
  final startY = _radians(start.latitude - point.latitude) * _earthRadiusMeters;
  final endX =
      _radians(_longitudeDelta(end.longitude - point.longitude)) *
      math.cos(referenceLatitude) *
      _earthRadiusMeters;
  final endY = _radians(end.latitude - point.latitude) * _earthRadiusMeters;
  final deltaX = endX - startX;
  final deltaY = endY - startY;
  final lengthSquared = deltaX * deltaX + deltaY * deltaY;
  if (lengthSquared == 0) {
    return _SegmentProjection(
      distanceMeters: math.sqrt(startX * startX + startY * startY),
      fraction: 0,
    );
  }
  final fraction = (-(startX * deltaX + startY * deltaY) / lengthSquared).clamp(
    0.0,
    1.0,
  );
  final nearestX = startX + fraction * deltaX;
  final nearestY = startY + fraction * deltaY;
  return _SegmentProjection(
    distanceMeters: math.sqrt(nearestX * nearestX + nearestY * nearestY),
    fraction: fraction,
  );
}

double _distance(GeoPoint first, GeoPoint second) {
  final latitude1 = _radians(first.latitude);
  final latitude2 = _radians(second.latitude);
  final latitudeDelta = latitude2 - latitude1;
  final longitudeDelta = _radians(
    _longitudeDelta(second.longitude - first.longitude),
  );
  final a =
      math.pow(math.sin(latitudeDelta / 2), 2) +
      math.cos(latitude1) *
          math.cos(latitude2) *
          math.pow(math.sin(longitudeDelta / 2), 2);
  return _earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _radians(double degrees) => degrees * math.pi / 180;

double _longitudeDelta(double delta) => ((delta + 540) % 360) - 180;

const _earthRadiusMeters = 6371008.8;

class _Projection {
  const _Projection({
    required this.distanceMeters,
    required this.progressMeters,
  });

  final double distanceMeters;
  final double progressMeters;
}

class _SegmentProjection {
  const _SegmentProjection({
    required this.distanceMeters,
    required this.fraction,
  });

  final double distanceMeters;
  final double fraction;
}
