/// Scheduled pre-ride invites: a calendar event and a shareable ride card.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../domain/distance_unit.dart';
import '../domain/geo_point.dart';
import 'measurement_formatter.dart';
import 'ride_invitation_link.dart';

/// A ride a leader can put in a calendar or send over WhatsApp / SMS.
@immutable
class ScheduledRideInvite {
  const ScheduledRideInvite({
    required this.title,
    required this.startTimeUtc,
    required this.meetingPointName,
    this.meetingPoint,
    this.rideCode = '',
    this.routeName = '',
    this.distanceMeters,
    this.joinUrl,
    this.prepNote,
    this.duration = const Duration(hours: 8),
    this.uid,
  });

  final String title;
  final DateTime startTimeUtc;
  final String meetingPointName;
  final GeoPoint? meetingPoint;
  final String rideCode;
  final String routeName;
  final double? distanceMeters;
  final String? joinUrl;
  final String? prepNote;

  /// Calendar block length. Touring days default to eight hours.
  final Duration duration;

  /// Stable calendar UID. Defaults to a ride-code or per-invitation identifier.
  final String? uid;

  DateTime get endTimeUtc => startTimeUtc.toUtc().add(duration);

  static final RegExp _sixDigitCodePattern = RegExp(r'^\d{6}$');

  String get _normalizedRideCode {
    final trimmed = rideCode.trim();
    if (_sixDigitCodePattern.hasMatch(trimmed)) return trimmed;
    return '';
  }

  /// Only returns [joinUrl] when it is a valid, full invitation link carrying
  /// a join token that [rideInvitationFromLink] accepts.
  String? get _validJoinUrl {
    final candidate = joinUrl?.trim();
    if (candidate == null || candidate.isEmpty) return null;
    if (rideInvitationFromLink(candidate) == null) return null;
    return candidate;
  }

  String? get _normalizedPrepNote {
    final trimmed = prepNote?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  String _effectiveUid(DateTime startUtc) {
    final explicit = uid?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final code = _normalizedRideCode;
    if (code.isNotEmpty) return 'ride-$code@tailendcharlie.app';
    final epochSec = startUtc.millisecondsSinceEpoch ~/ 1000;
    final fingerprint = sha256
        .convert(
          utf8.encode(
            '$epochSec|${title.trim().toLowerCase()}|'
            '${meetingPointName.trim().toLowerCase()}|'
            '${routeName.trim().toLowerCase()}',
          ),
        )
        .toString()
        .substring(0, 12);
    return 'ride-$epochSec-$fingerprint@tailendcharlie.app';
  }

  /// RFC 5545 calendar invite, UTF-8, CRLF line endings, escaped text.
  String toIcsCalendar({DateTime? stampUtc}) {
    final start = startTimeUtc.toUtc();
    final end = endTimeUtc;
    final stamp = (stampUtc ?? DateTime.now().toUtc());
    final eventUid = _effectiveUid(start);
    final validUrl = _validJoinUrl;
    final code = _normalizedRideCode;
    final trimmedRoute = routeName.trim();
    final note = _normalizedPrepNote;

    final descriptionLines = <String>[
      if (trimmedRoute.isNotEmpty) 'Ride: $trimmedRoute',
      'Meet: $meetingPointName',
      if (note != null) 'Note: $note',
      if (code.isNotEmpty) 'Ride code: $code',
      if (validUrl != null) 'Join: $validUrl',
      if (code.isEmpty && validUrl == null)
        'Join details will be shared before departure.',
      'Download offline maps on Wi-Fi before leaving.',
    ];
    final description = descriptionLines.join('\n');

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
      if (meetingPoint case final point?)
        'GEO:${point.latitude};${point.longitude}',
      'DESCRIPTION:${_escapeIcs(description)}',
      if (validUrl != null) 'URL:${_escapeIcs(validUrl)}',
      'END:VEVENT',
      'END:VCALENDAR',
    ];
    return '${lines.map(_foldIcsLine).join('\r\n')}\r\n';
  }

  /// Crisp WhatsApp / SMS ride card displayed in the rider's local time.
  String toShareMessage(DistanceUnit unit) {
    final formatter = MeasurementFormatter(unit);
    final start = startTimeUtc.toLocal();
    final when =
        '${_weekday(start.weekday)} ${start.day} ${_month(start.month)} · '
        '${_two(start.hour)}:${_two(start.minute)}';
    final hasDistance =
        distanceMeters != null &&
        distanceMeters!.isFinite &&
        distanceMeters! > 0;
    final trimmedRoute = routeName.trim();
    final routeDistanceLine = switch ((trimmedRoute.isNotEmpty, hasDistance)) {
      (true, true) => '$trimmedRoute · ${formatter.distance(distanceMeters!)}',
      (true, false) => trimmedRoute,
      (false, true) => formatter.distance(distanceMeters!),
      (false, false) => null,
    };

    final validUrl = _validJoinUrl;
    final code = _normalizedRideCode;
    final note = _normalizedPrepNote;

    return [
      title,
      when,
      'Meet: $meetingPointName',
      ?routeDistanceLine,
      if (note != null) 'Note: $note',
      if (code.isNotEmpty) 'Ride code: $code',
      ?validUrl,
      if (code.isEmpty && validUrl == null)
        'Join details will be shared before departure.',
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
