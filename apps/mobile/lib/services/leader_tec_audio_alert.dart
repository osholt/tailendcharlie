/// Rate-limited spoken helmet prompts for a leader whose group is stretching.
///
/// The existing gap trend names a growing gap [TecGapTrend.opening]. This
/// policy treats that as the widening state: it is the one reading that tells
/// a leader to ease off.
library;

import 'tec_gap_trend.dart';

/// Spoken TEC-stretch alert policy for the ride leader.
class LeaderTecAudioAlertPolicy {
  LeaderTecAudioAlertPolicy({
    this.minGapSeconds = 180,
    this.minGapMeters = 1500,
    this.cooldown = const Duration(minutes: 4),
  }) : assert(minGapSeconds > 0),
       assert(minGapMeters > 0);

  /// Minimum time gap to the TEC before a prompt is useful.
  final int minGapSeconds;

  /// Minimum distance gap to the TEC before a prompt is useful.
  final double minGapMeters;

  /// Quiet period after a prompt, so a stretching group is not nagged.
  final Duration cooldown;

  DateTime? _lastSpokenAt;

  DateTime? get lastSpokenAt => _lastSpokenAt;

  void reset() => _lastSpokenAt = null;

  /// Calm helmet copy, or null when the prompt must stay silent.
  ///
  /// Fires only when the listener is the leader, the TEC gap is opening, the
  /// bike is moving, audio is not muted, both gap thresholds are met, and the
  /// cooldown has elapsed.
  String? maybePrompt({
    required bool isLeader,
    required TecGapTrend tecGapTrend,
    required bool moving,
    required bool muted,
    required double? gapMeters,
    required double? gapSeconds,
    required DateTime now,
  }) {
    if (!isLeader) return null;
    if (muted) return null;
    if (!moving) return null;
    if (tecGapTrend != TecGapTrend.opening) return null;
    if (gapMeters == null || !gapMeters.isFinite || gapMeters < minGapMeters) {
      return null;
    }
    if (gapSeconds == null ||
        !gapSeconds.isFinite ||
        gapSeconds < minGapSeconds) {
      return null;
    }
    final last = _lastSpokenAt;
    if (last != null && now.difference(last) < cooldown) return null;

    _lastSpokenAt = now;
    return formatPrompt(gapSeconds);
  }

  /// Brief helmet copy, e.g. `Group stretched. Tail End Charlie is 3 minutes back.`
  static String formatPrompt(double gapSeconds) {
    final minutes = (gapSeconds / 60).round().clamp(1, 999);
    final unit = minutes == 1 ? 'minute' : 'minutes';
    return 'Group stretched. Tail End Charlie is $minutes $unit back.';
  }
}
