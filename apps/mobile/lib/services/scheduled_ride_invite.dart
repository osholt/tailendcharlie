/// Scheduled pre-ride invites: a calendar event and a shareable ride card.
library;

import 'package:flutter/foundation.dart';

import '../domain/distance_unit.dart';
import '../domain/geo_point.dart';
import 'measurement_formatter.dart';

/// A ride a leader can put in a calendar or send over WhatsApp / SMS.
@immutable
class ScheduledRideInvite {
  const ScheduledRideInvite({
    required this.title,
    required this.startTimeUtc,
    required this.meetingPointName,
    required this.meetingPoint,
    required this.rideCode,
    required this.routeName,
    required this.distanceMeters,
    required this.joinUrl,
    this.duration = const Duration(hours: 8),
    this.uid,
  });

  final String title;
  final DateTime startTimeUtc;
  final String meetingPointName;
  final GeoPoint meetingPoint;
  final String rideCode;
  final String routeName;
  final double distanceMeters;
  final String joinUrl;

  /// Calendar block length. Touring days default to eight hours.
  final Duration duration;

  /// Stable calendar UID. Defaults to a ride-code based identifier.
  final String? uid;

  DateTime get endTimeUtc => startTimeUtc.toUtc().add(duration);

  /// RFC 5545 calendar invite, UTF-8, CRLF line endings, escaped text.
  String toIcsCalendar({DateTime? stampUtc}) {
    final start = startTimeUtc.toUtc();
    final end = endTimeUtc;
    final stamp = (stampUtc ?? DateTime.now().toUtc());
    final eventUid = uid ?? 'ride-$rideCode@tailendcharlie.app';
    final description = [
      'Ride: $routeName',
      'Meet: $meetingPointName',
      'Ride code: $rideCode',
      'Join: $joinUrl',
      'Download offline maps on Wi-Fi before leaving.',
    ].join('\n');

    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Tail End Charlie//Ride Invite//EN',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:${_escapeIcs(eventUid)}',
      'DTSTAMP:${_formatUtc(stamp)}',
      'DTSTART:${_formatUtc(start)}',
      'DTEND:${_formatUtc(end)}',
      'SUMMARY:${_escapeIcs(title)}',
      'LOCATION:${_escapeIcs(meetingPointName)}',
      'GEO:${meetingPoint.latitude};${meetingPoint.longitude}',
      'DESCRIPTION:${_escapeIcs(description)}',
      'URL:${_escapeIcs(joinUrl)}',
      'END:VEVENT',
      'END:VCALENDAR',
    ];
    return '${lines.map(_foldIcsLine).join('\r\n')}\r\n';
  }

  /// Crisp WhatsApp / SMS ride card.
  String toShareMessage(DistanceUnit unit) {
    final formatter = MeasurementFormatter(unit);
    final start = startTimeUtc.toUtc();
    final when =
        '${_weekday(start.weekday)} ${start.day} ${_month(start.month)} · '
        '${_two(start.hour)}:${_two(start.minute)} UTC';
    final distance = formatter.distance(distanceMeters);
    return [
      title,
      when,
      'Meet: $meetingPointName',
      '$routeName · $distance',
      'Ride code $rideCode',
      joinUrl,
      'Download offline maps on Wi-Fi before you leave.',
    ].join('\n');
  }
}

String _formatUtc(DateTime value) {
  final utc = value.toUtc();
  return '${utc.year.toString().padLeft(4, '0')}'
      '${_two(utc.month)}${_two(utc.day)}T'
      '${_two(utc.hour)}${_two(utc.minute)}${_two(utc.second)}Z';
}

String _two(int value) => value.toString().padLeft(2, '0');

String _escapeIcs(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', r'\n')
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\n');

/// RFC 5545 content lines SHOULD be folded at 75 octets.
String _foldIcsLine(String line) {
  if (line.length <= 75) return line;
  final buffer = StringBuffer(line.substring(0, 75));
  var index = 75;
  while (index < line.length) {
    final end = (index + 74).clamp(0, line.length);
    buffer
      ..write('\r\n ')
      ..write(line.substring(index, end));
    index = end;
  }
  return buffer.toString();
}

String _weekday(int weekday) => switch (weekday) {
  DateTime.monday => 'Mon',
  DateTime.tuesday => 'Tue',
  DateTime.wednesday => 'Wed',
  DateTime.thursday => 'Thu',
  DateTime.friday => 'Fri',
  DateTime.saturday => 'Sat',
  _ => 'Sun',
};

String _month(int month) => switch (month) {
  1 => 'Jan',
  2 => 'Feb',
  3 => 'Mar',
  4 => 'Apr',
  5 => 'May',
  6 => 'Jun',
  7 => 'Jul',
  8 => 'Aug',
  9 => 'Sep',
  10 => 'Oct',
  11 => 'Nov',
  _ => 'Dec',
};
