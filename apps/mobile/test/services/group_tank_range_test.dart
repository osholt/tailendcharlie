import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/services/group_tank_range.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BikeFuelRangeProfile', () {
    test('load returns null when the rider has not set a range', () async {
      expect(await BikeFuelRangeProfile.load(), isNull);
    });

    test('save then load round-trips the profile', () async {
      const profile = BikeFuelRangeProfile(
        typicalRangeKm: 185,
        reserveWarningKm: 30,
      );
      await profile.save();
      expect(await BikeFuelRangeProfile.load(), profile);
    });

    test('clear restores the unset state', () async {
      await const BikeFuelRangeProfile(
        typicalRangeKm: 200,
        reserveWarningKm: 25,
      ).save();
      await BikeFuelRangeProfile.clear();
      expect(await BikeFuelRangeProfile.load(), isNull);
    });
  });

  group('GroupTankRangeSummary.compute', () {
    test('uses the shortest shared range as the limiting bike', () {
      final summary = GroupTankRangeSummary.compute(const [
        RiderFuelRange(riderName: 'Alex', typicalRangeKm: 185),
        RiderFuelRange(riderName: 'Sam', typicalRangeKm: 240),
        RiderFuelRange(
          riderName: 'Jo',
          typicalRangeKm: 120,
          sharesRange: false,
        ),
      ], routeDistanceKm: 400);

      expect(summary, isNotNull);
      expect(summary!.limitingRiderName, 'Alex');
      expect(summary.limitingRangeKm, 185);
      expect(summary.sharingRiderCount, 2);
      expect(summary.safeStopSpacingKm, closeTo(138.75, 0.001));
    });

    test('never plans fuel tighter than 80 km', () {
      final summary = GroupTankRangeSummary.compute(const [
        RiderFuelRange(riderName: 'Alex', typicalRangeKm: 90),
      ], routeDistanceKm: 250);
      expect(summary!.safeStopSpacingKm, 80);
      expect(summary.suggestedStopKm, [80, 160, 240]);
    });

    test('places stop marks along the route without the destination', () {
      final summary = GroupTankRangeSummary.compute(const [
        RiderFuelRange(riderName: 'Alex', typicalRangeKm: 200),
      ], routeDistanceKm: 400);
      expect(summary!.safeStopSpacingKm, 150);
      expect(summary.suggestedStopKm, [150, 300]);
    });

    test('returns no marks when the route is inside one tank window', () {
      final summary = GroupTankRangeSummary.compute(const [
        RiderFuelRange(riderName: 'Alex', typicalRangeKm: 200),
      ], routeDistanceKm: 90);
      expect(summary!.suggestedStopKm, isEmpty);
    });

    test('returns null when nobody shared a range', () {
      expect(
        GroupTankRangeSummary.compute(const [
          RiderFuelRange(
            riderName: 'Alex',
            typicalRangeKm: 185,
            sharesRange: false,
          ),
        ], routeDistanceKm: 200),
        isNull,
      );
    });

    test('formats glanceable rider copy in miles and kilometres', () {
      final summary = GroupTankRangeSummary.compute(const [
        RiderFuelRange(riderName: 'Alex', typicalRangeKm: 185.07456),
      ], routeDistanceKm: 300)!;
      expect(
        summary.formatCopy(DistanceUnit.miles),
        'Shortest range: 115 mi (Alex) · Plan fuel every ~86 mi',
      );
      expect(
        summary.formatCopy(DistanceUnit.kilometres),
        'Shortest range: 185 km (Alex) · Plan fuel every ~139 km',
      );
    });
  });

  group('LowFuelAlertPayload', () {
    test('formats a short remaining-range notice', () {
      const payload = LowFuelAlertPayload(
        riderName: 'Alex',
        estimatedRemainingKm: 28.968192,
      );
      expect(
        payload.formatNotice(DistanceUnit.miles),
        'Alex is low on fuel · about 18 mi left',
      );
      expect(
        payload.formatNotice(DistanceUnit.kilometres),
        'Alex is low on fuel · about 29 km left',
      );
    });
  });
}
