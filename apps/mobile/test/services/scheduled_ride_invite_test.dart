import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/scheduled_ride_invite.dart';

void main() {
  final invite = ScheduledRideInvite(
    title: 'Alps loop; bring layers, rain',
    startTimeUtc: DateTime.utc(2026, 12, 28, 9),
    meetingPointName: 'Café de la Gare, Annecy',
    meetingPoint: GeoPoint(latitude: 45.8992, longitude: 6.1294),
    rideCode: '123456',
    routeName: 'Col de la Colombière',
    distanceMeters: 185074.56,
    joinUrl: 'https://tailendcharlie.app/join.html#123456%23TOKEN',
  );

  test(
    'ICS uses UTC stamps, escaped text, GEO and the offline-map reminder',
    () {
      final ics = invite.toIcsCalendar(
        stampUtc: DateTime.utc(2026, 12, 27, 18, 30),
      );

      expect(ics, contains('BEGIN:VCALENDAR\r\n'));
      expect(ics, contains('VERSION:2.0'));
      expect(ics, contains('DTSTART:20261228T090000Z'));
      expect(ics, contains('DTEND:20261228T170000Z'));
      expect(ics, contains('DTSTAMP:20261227T183000Z'));
      expect(ics, contains(r'SUMMARY:Alps loop\; bring layers\, rain'));
      expect(ics, contains(r'LOCATION:Café de la Gare\, Annecy'));
      expect(ics, contains('GEO:45.8992;6.1294'));
      expect(ics, contains('Download offline maps on Wi-Fi before leaving.'));
      expect(ics, contains('UID:ride-123456@tailendcharlie.app'));
      expect(ics, contains('END:VCALENDAR'));
      expect(ics.endsWith('\r\n'), isTrue);
    },
  );

  test('share message is a crisp WhatsApp-ready ride card', () {
    final message = invite.toShareMessage(DistanceUnit.kilometres);
    expect(
      message,
      'Alps loop; bring layers, rain\n'
      'Mon 28 Dec · 09:00 UTC\n'
      'Meet: Café de la Gare, Annecy\n'
      'Col de la Colombière · 185.1 km\n'
      'Ride code 123456\n'
      'https://tailendcharlie.app/join.html#123456%23TOKEN\n'
      'Download offline maps on Wi-Fi before you leave.',
    );
  });

  test('share message respects miles', () {
    final message = invite.toShareMessage(DistanceUnit.miles);
    expect(message, contains('115.0 mi'));
  });
}
