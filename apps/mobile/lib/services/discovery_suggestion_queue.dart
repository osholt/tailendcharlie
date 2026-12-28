import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../domain/imported_route.dart';
import 'motorcycle_discovery.dart';

abstract final class DiscoverySuggestionAction {
  static const add = 'add';
  static const correct = 'correct';
  static const close = 'close';
  static const stillOpen = 'still_open';
}

class DiscoverySuggestionDraft {
  const DiscoverySuggestionDraft({
    required this.clientSubmissionId,
    required this.category,
    this.action = DiscoverySuggestionAction.add,
    required this.name,
    required this.reason,
    required this.points,
    required this.createdAt,
    String? targetFeatureId,
    String? targetId,
    this.bikerTags = const [],
    this.openingHours,
    this.observation,
    this.evidenceUrl,
  }) : targetFeatureId = targetId ?? targetFeatureId;

  final String clientSubmissionId;
  final DiscoveryCategory category;
  final String action;
  final String? targetFeatureId;
  String? get targetId => targetFeatureId;
  final List<String> bikerTags;
  final String? openingHours;
  final String? observation;
  final String name;
  final String reason;
  final String? evidenceUrl;
  final List<GeoPoint> points;
  final DateTime createdAt;

  GeoPoint get point => points[points.length ~/ 2];

  Map<String, Object?> toJson() => {
    'clientSubmissionId': clientSubmissionId,
    'category': category.apiValue,
    'action': action == 'stillOpen'
        ? DiscoverySuggestionAction.stillOpen
        : action,
    if (bikerTags.isNotEmpty) 'biker_tags': bikerTags,
    'opening_hours': ?openingHours,
    'observation': ?observation,
    'targetFeatureId': targetFeatureId,
    'name': name,
    'reason': reason,
    'evidenceUrl': evidenceUrl,
    'geometry': points.length == 1
        ? {
            'type': 'Point',
            'coordinates': [point.longitude, point.latitude],
          }
        : {
            'type': 'LineString',
            'coordinates': [
              for (final point in points) [point.longitude, point.latitude],
            ],
          },
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory DiscoverySuggestionDraft.fromJson(Map<String, Object?> json) {
    final category = DiscoveryCategory.fromApiValue(json['category']);
    final geometry = json['geometry'];
    final coordinates = geometry is Map ? geometry['coordinates'] : null;
    final pointCoordinates = geometry is Map && geometry['type'] == 'Point'
        ? [coordinates]
        : coordinates;
    if (category == null ||
        pointCoordinates is! List ||
        pointCoordinates.isEmpty ||
        pointCoordinates.length > 200) {
      throw const FormatException('Queued discovery suggestion is invalid.');
    }
    return DiscoverySuggestionDraft(
      clientSubmissionId: json['clientSubmissionId'] as String,
      category: category,
      action: json['action'] as String? ?? DiscoverySuggestionAction.add,
      targetId:
          (json['targetFeatureId'] ?? json['target_id'] ?? json['targetId'])
              as String?,
      bikerTags: List<String>.unmodifiable(
        (json['biker_tags'] ?? json['bikerTags'] ?? const []) as List,
      ),
      openingHours: (json['opening_hours'] ?? json['openingHours']) as String?,
      observation: json['observation'] as String?,
      name: json['name'] as String,
      reason: json['reason'] as String,
      evidenceUrl: json['evidenceUrl'] as String?,
      points: pointCoordinates
          .map((rawPoint) {
            if (rawPoint is! List ||
                rawPoint.length != 2 ||
                rawPoint[0] is! num ||
                rawPoint[1] is! num) {
              throw const FormatException(
                'Queued discovery coordinate is invalid.',
              );
            }
            return GeoPoint(
              longitude: (rawPoint[0] as num).toDouble(),
              latitude: (rawPoint[1] as num).toDouble(),
            );
          })
          .toList(growable: false),
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
    );
  }
}

class DiscoverySuggestionQueue {
  DiscoverySuggestionQueue._(this._preferences);

  static const _key = 'ride-relay-discovery-suggestions-v1';
  static const maximumDrafts = 250;
  static const _uuid = Uuid();

  final SharedPreferences _preferences;
  final _drafts = <DiscoverySuggestionDraft>[];
  final _rejected = <DiscoverySuggestionDraft, String>{};
  final _unreadable = <Object?>[];
  int get unreadableCount => _unreadable.length;
  bool _sending = false;

  /// Only pending items count towards the confirmation dialog.
  List<DiscoverySuggestionDraft> get drafts => List.unmodifiable(_drafts);
  Map<DiscoverySuggestionDraft, String> get rejected =>
      Map.unmodifiable(_rejected);

  static Future<DiscoverySuggestionQueue> openDefault() async {
    final preferences = await SharedPreferences.getInstance();
    final queue = DiscoverySuggestionQueue._(preferences);
    final raw = jsonDecode(preferences.getString(_key) ?? '[]');
    if (raw is! List) throw const FormatException('Invalid discovery queue.');
    for (final item in raw) {
      try {
        final draft = DiscoverySuggestionDraft.fromJson(
          Map<String, Object?>.from(item as Map),
        );
        if (item['status'] == 'rejected') {
          queue._rejected[draft] =
              item['rejectionReason'] as String? ?? 'Rejected by relay';
        } else {
          queue._drafts.add(draft);
        }
      } on FormatException {
        // Retain unknown future formats without blocking other drafts.
        queue._unreadable.add(item);
      } on TypeError {
        queue._unreadable.add(item);
      }
    }
    return queue;
  }

  Future<DiscoverySuggestionDraft> enqueue({
    required DiscoveryCategory category,
    String action = DiscoverySuggestionAction.add,
    required String name,
    required String reason,
    required GeoPoint point,
    List<GeoPoint>? geometryPoints,
    String? targetFeatureId,
    String? targetId,
    List<String> bikerTags = const [],
    String? openingHours,
    String? observation,
    String? evidenceUrl,
  }) async {
    if (_drafts.length + _rejected.length >= maximumDrafts) {
      throw StateError(
        'Suggestion queue full. Send pending drafts or discard rejected drafts first.',
      );
    }
    final draft = DiscoverySuggestionDraft(
      clientSubmissionId: _uuid.v4(),
      category: category,
      action: action,
      targetId: targetId ?? targetFeatureId,
      bikerTags: List.unmodifiable(bikerTags),
      openingHours: openingHours,
      observation: observation,
      name: _truncate(name, 120),
      reason: _truncate(reason, 500),
      evidenceUrl: (evidenceUrl?.trim().isEmpty ?? true)
          ? null
          : evidenceUrl!.trim(),
      points: List.unmodifiable(
        _sampleGeometry(
          geometryPoints?.isNotEmpty ?? false ? geometryPoints! : [point],
        ),
      ),
      createdAt: DateTime.now().toUtc(),
    );
    _drafts.add(draft);
    try {
      await _save();
    } catch (_) {
      _drafts.remove(draft);
      rethrow;
    }
    return draft;
  }

  Future<int> sendAfterConfirmation({
    required http.Client client,
    required Uri apiOrigin,
  }) async {
    if (_sending) throw StateError('Already sending suggestions.');
    _sending = true;
    var sent = 0;
    try {
      for (final draft in List.of(_drafts)) {
        final response = await client.post(
          apiOrigin.resolve('/api/v1/discovery/suggestions'),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(draft.toJson()),
        );
        final code = response.statusCode;
        final accepted = code >= 200 && code < 300;
        final permanent =
            code >= 400 && code < 500 && !const {408, 425, 429}.contains(code);
        if (!accepted && !permanent) break;
        _drafts.remove(draft);
        if (permanent) _rejected[draft] = _rejectionReason(response);
        try {
          // Commit each receipt before attempting another network request.
          await _save();
        } catch (_) {
          _rejected.remove(draft);
          _drafts.insert(0, draft);
          rethrow;
        }
        if (accepted) sent++;
      }
      return sent;
    } finally {
      _sending = false;
    }
  }

  Future<void> discardRejected(DiscoverySuggestionDraft draft) async {
    final reason = _rejected.remove(draft);
    if (reason == null) return;
    try {
      await _save();
    } catch (_) {
      _rejected[draft] = reason;
      rethrow;
    }
  }

  static String _rejectionReason(http.Response response) {
    final status = 'HTTP ${response.statusCode}';
    try {
      final body = jsonDecode(response.body);
      final reason = body is Map ? body['error'] ?? body['detail'] : null;
      if (reason is String && reason.trim().isNotEmpty) {
        return '$status: ${_truncate(reason, 200)}';
      }
    } on FormatException {
      // Some proxies return HTML. Never store the entire response.
    }
    return status;
  }

  Future<void> _save() async {
    final saved = await _preferences.setString(
      _key,
      jsonEncode([
        ..._unreadable,
        for (final draft in _drafts) draft.toJson(),
        for (final entry in _rejected.entries)
          {
            ...entry.key.toJson(),
            'status': 'rejected',
            'rejectionReason': entry.value,
          },
      ]),
    );
    if (!saved) throw StateError('Unable to save offline suggestions.');
  }

  static String _truncate(String value, int maximumLength) {
    final trimmed = value.trim();
    return trimmed.length <= maximumLength
        ? trimmed
        : trimmed.substring(0, maximumLength);
  }

  static List<GeoPoint> _sampleGeometry(List<GeoPoint> points) {
    if (points.length <= 200) return points;
    return [
      for (var index = 0; index < 200; index += 1)
        points[((index * (points.length - 1)) / 199).round()],
    ];
  }
}

class DiscoverySuggestionConfiguration {
  const DiscoverySuggestionConfiguration(this.apiOrigin);

  factory DiscoverySuggestionConfiguration.fromEnvironment() =>
      DiscoverySuggestionConfiguration.fromUrls(
        discoveryUrl: const String.fromEnvironment(
          'RIDE_RELAY_DISCOVERY_API_URL',
        ),
        relayUrl: const String.fromEnvironment('RIDE_RELAY_API_BASE_URL'),
      );

  factory DiscoverySuggestionConfiguration.fromUrls({
    String discoveryUrl = '',
    String relayUrl = '',
  }) {
    final value = discoveryUrl.trim().isEmpty
        ? relayUrl.trim()
        : discoveryUrl.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return const DiscoverySuggestionConfiguration(null);
    }
    return DiscoverySuggestionConfiguration(uri);
  }

  final Uri? apiOrigin;
}
