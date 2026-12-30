import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/scheduled_ride_invite.dart';

void main() {
  const validJoinUrl =
      'https://tailendcharlie.app/join.html#123456%23ABCDEF1234567890';
  final localStart = DateTime(2026, 12, 28, 9, 0);
  final invite = ScheduledRideInvite(
    title: 'Alps loop; bring layers, rain',
    startTimeUtc: localStart.toUtc(),
    meetingPointName: 'Café de la Gare, Annecy',
    meetingPoint: const GeoPoint(latitude: 45.8992, longitude: 6.1294),
    rideCode: '123456',
    routeName: 'Col de la Colombière',
    distanceMeters: 185074.56,
    joinUrl: validJoinUrl,
    prepNote: 'Full tanks before departure',
  );

  test(
    'ICS uses UTC stamps, escaped text, GEO, prep note, valid URL and offline-map reminder',
    () {
      final ics = invite.toIcsCalendar(
        stampUtc: DateTime.utc(2026, 12, 27, 18, 30),
      );
      final unfolded = ics.replaceAll('\r\n ', '');

      expect(ics, contains('BEGIN:VCALENDAR\r\n'));
      expect(unfolded, contains('VERSION:2.0'));
      expect(unfolded, contains('DTSTAMP:20261227T183000Z'));
      expect(unfolded, contains(r'SUMMARY:Alps loop\; bring layers\, rain'));
      expect(unfolded, contains(r'LOCATION:Café de la Gare\, Annecy'));
      expect(unfolded, contains('GEO:45.8992;6.1294'));
      expect(unfolded, contains('Note: Full tanks before departure'));
      expect(unfolded, contains('URL:$validJoinUrl'));
      expect(
        unfolded,
        contains('Download offline maps on Wi-Fi before leaving.'),
      );
      expect(unfolded, contains('UID:ride-123456@tailendcharlie.app'));
      expect(unfolded, contains('END:VCALENDAR'));
      expect(ics.endsWith('\r\n'), isTrue);
    },
  );

  test('share message is a crisp WhatsApp-ready ride card in local time', () {
    final message = invite.toShareMessage(DistanceUnit.kilometres);
    expect(
      message,
      'Alps loop; bring layers, rain\n'
      'Mon 28 Dec · 09:00\n'
      'Meet: Café de la Gare, Annecy\n'
      'Col de la Colombière · 185.1 km\n'
      'Note: Full tanks before departure\n'
      'Ride code: 123456\n'
      '$validJoinUrl\n'
      'Download offline maps on Wi-Fi before you leave.',
    );
  });

  test('share message respects miles', () {
    final message = invite.toShareMessage(DistanceUnit.miles);
    expect(message, contains('115.0 mi'));
  });

  test(
    'omits GEO when meetingPoint is null and omits broken tokenless URLs',
    () {
      final codeOnly = ScheduledRideInvite(
        title: 'Sunday Blast',
        startTimeUtc: DateTime.utc(2026, 12, 28, 9),
        meetingPointName: 'Box Hill',
        rideCode: '654321',
        joinUrl: 'https://tailendcharlie.app/join.html#654321',
      );

      final ics = codeOnly.toIcsCalendar().replaceAll('\r\n ', '');
      expect(ics, isNot(contains('GEO:')));
      expect(ics, isNot(contains('URL:')));
      expect(ics, isNot(contains('join.html#654321')));
      expect(ics, contains('Ride code: 654321'));

      final message = codeOnly.toShareMessage(DistanceUnit.miles);
      expect(message, contains('Ride code: 654321'));
      expect(message, isNot(contains('join.html')));
      expect(message, isNot(contains('0 mi')));
      expect(message, isNot(contains('0.0 mi')));
    },
  );

  test('generates unique UIDs and clean join note when ride code is blank', () {
    final first = ScheduledRideInvite(
      title: 'Cotswolds Morning',
      startTimeUtc: DateTime.utc(2026, 12, 28, 9),
      meetingPointName: 'Burford',
    );
    final second = ScheduledRideInvite(
      title: 'Peak District Loop',
      startTimeUtc: DateTime.utc(2026, 12, 28, 9),
      meetingPointName: 'Matlock Bath',
    );

    final ics1 = first.toIcsCalendar().replaceAll('\r\n ', '');
    final ics2 = second.toIcsCalendar().replaceAll('\r\n ', '');
    final uidPattern = RegExp(r'UID:([^\r\n]+)');
    final uid1 = uidPattern.firstMatch(ics1)?.group(1);
    final uid2 = uidPattern.firstMatch(ics2)?.group(1);

    expect(uid1, isNotNull);
    expect(uid2, isNotNull);
    expect(uid1, isNot(uid2));
    expect(uid1, isNot(contains('TBC')));
    expect(ics1, contains('Join details will be shared before departure.'));
    expect(ics1, isNot(contains('URL:')));

    final message = first.toShareMessage(DistanceUnit.kilometres);
    expect(message, contains('Join details will be shared before departure.'));
    expect(message, isNot(contains('TBC')));
    expect(message, isNot(contains('0 km')));
    expect(message, isNot(contains('0.0 km')));
  });
}
