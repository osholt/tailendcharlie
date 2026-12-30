import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/group_readiness_tracker.dart';

void main() {
  final start = DateTime.utc(2026, 12, 28, 10);

  test('a brief stop is still riding, not parked', () {
    final tracker = GroupReadinessTracker();
    tracker.updateRider(
      riderId: 'sam',
      riderName: 'Sam',
      isStationary: true,
      now: start,
    );
    expect(
      tracker.readinessOf('sam', now: start.add(const Duration(minutes: 2))),
      RiderReadiness.riding,
    );
  });

  test('stationary for three minutes becomes parked', () {
    final tracker = GroupReadinessTracker();
    tracker.updateRider(
      riderId: 'sam',
      riderName: 'Sam',
      isStationary: true,
      now: start,
    );
    expect(
      tracker.readinessOf('sam', now: start.add(const Duration(minutes: 3))),
      RiderReadiness.parked,
    );
  });

  test('moving clears ready and parked', () {
    final tracker = GroupReadinessTracker();
    tracker.updateRider(
      riderId: 'sam',
      riderName: 'Sam',
      isStationary: true,
      now: start,
      markedReady: true,
    );
    tracker.updateRider(
      riderId: 'sam',
      riderName: 'Sam',
      isStationary: false,
      now: start.add(const Duration(minutes: 4)),
    );
    expect(
      tracker.readinessOf('sam', now: start.add(const Duration(minutes: 4))),
      RiderReadiness.riding,
    );
  });

  test('banner waits on riders who are not ready', () {
    final tracker = GroupReadinessTracker();
    for (var i = 1; i <= 7; i += 1) {
      tracker.updateRider(
        riderId: 'r$i',
        riderName: 'Rider $i',
        isStationary: true,
        now: start,
        markedReady: true,
      );
    }
    tracker.updateRider(
      riderId: 'sam',
      riderName: 'Sam',
      isStationary: true,
      now: start,
    );

    final summary = tracker.summary(now: start.add(const Duration(minutes: 3)));
    expect(summary.readyCount, 7);
    expect(summary.totalCount, 8);
    expect(summary.waitingOnNames, ['Sam']);
    expect(summary.allReady, isFalse);
    expect(summary.bannerText, '7 / 8 ready · waiting on Sam');
  });

  test('everyone ready uses the roll banner', () {
    final tracker = GroupReadinessTracker();
    tracker.updateRider(
      riderId: 'a',
      riderName: 'Alex',
      isStationary: true,
      now: start,
    );
    tracker.markReady('a', now: start.add(const Duration(minutes: 3)));
    tracker.updateRider(
      riderId: 's',
      riderName: 'Sam',
      isStationary: true,
      now: start,
      markedReady: true,
    );

    final summary = tracker.summary(now: start.add(const Duration(minutes: 3)));
    expect(summary.allReady, isTrue);
    expect(summary.bannerText, 'Everyone ready to roll');
  });

  test('two waiting names are joined in rider copy', () {
    final tracker = GroupReadinessTracker();
    tracker.updateRider(
      riderId: 'a',
      riderName: 'Alex',
      isStationary: true,
      now: start,
      markedReady: true,
    );
    tracker.updateRider(
      riderId: 's',
      riderName: 'Sam',
      isStationary: true,
      now: start,
    );
    tracker.updateRider(
      riderId: 'j',
      riderName: 'Jo',
      isStationary: true,
      now: start,
    );

    final summary = tracker.summary(now: start.add(const Duration(minutes: 3)));
    expect(summary.bannerText, '1 / 3 ready · waiting on Jo and Sam');
  });
}
