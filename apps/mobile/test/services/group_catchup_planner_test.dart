import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/group_catchup_planner.dart';

void main() {
  const rider = GeoPoint(latitude: 45.90, longitude: 6.12);
  const leader = GeoPoint(latitude: 45.95, longitude: 6.18);
  const cafe = PlannedCatchupStop(
    name: 'Café de la Gare',
    point: GeoPoint(latitude: 45.93, longitude: 6.15),
    distanceAlongRouteMeters: 18000,
  );
  const rejoin = GeoPoint(latitude: 45.91, longitude: 6.13);

  test('a rider with the group stays on the planned route', () {
    final proposal = GroupCatchupPlanner.propose(
      riderPosition: rider,
      leaderPosition: leader,
      leaderFixAge: const Duration(seconds: 10),
      remainingStops: const [cafe],
      riderProgressMeters: 10000,
      leaderProgressMeters: 10800,
      rejoinPoint: rejoin,
    );
    expect(proposal.option, GroupCatchupOption.rejoinPlannedRoute);
    expect(
      proposal.explanation,
      'You are with the group on the planned route.',
    );
  });

  test('more than 2 km behind prefers the next café when one remains', () {
    final proposal = GroupCatchupPlanner.propose(
      riderPosition: rider,
      leaderPosition: leader,
      leaderFixAge: const Duration(seconds: 8),
      remainingStops: const [cafe],
      riderProgressMeters: 10000,
      leaderProgressMeters: 13000,
      distanceUnit: DistanceUnit.kilometres,
    );
    expect(proposal.option, GroupCatchupOption.meetAtNextStop);
    expect(proposal.targetName, 'Café de la Gare');
    expect(proposal.straightLineMeters, greaterThan(0));
    expect(proposal.explanation, contains('Meet the group at Café de la Gare'));
    expect(proposal.explanation, contains('straight line'));
    expect(proposal.alternatives, contains(GroupCatchupOption.catchLeaderLive));
  });

  test('off-route with no remaining stop chases a fresh leader', () {
    final proposal = GroupCatchupPlanner.propose(
      riderPosition: rider,
      leaderPosition: leader,
      leaderFixAge: const Duration(seconds: 12),
      remainingStops: const [],
      riderProgressMeters: 10000,
      leaderProgressMeters: 14000,
      distanceFromRouteMeters: 800,
    );
    expect(proposal.option, GroupCatchupOption.catchLeaderLive);
    expect(proposal.target, leader);
    expect(proposal.explanation, contains('Ride toward the leader'));
  });

  test('a stale leader fix is not used as a live intercept', () {
    final proposal = GroupCatchupPlanner.propose(
      riderPosition: rider,
      leaderPosition: leader,
      leaderFixAge: const Duration(minutes: 5),
      remainingStops: const [],
      riderProgressMeters: 10000,
      leaderProgressMeters: 14000,
      rejoinPoint: rejoin,
    );
    expect(proposal.option, GroupCatchupOption.rejoinPlannedRoute);
    expect(proposal.target, rejoin);
    expect(proposal.explanation, contains('too old to chase'));
  });

  test('off-route with a café still meets at the next stop', () {
    final proposal = GroupCatchupPlanner.propose(
      riderPosition: rider,
      leaderPosition: leader,
      remainingStops: const [cafe],
      riderProgressMeters: 10000,
      leaderProgressMeters: 11000,
      distanceFromRouteMeters: 1200,
    );
    expect(proposal.option, GroupCatchupOption.meetAtNextStop);
  });
}
