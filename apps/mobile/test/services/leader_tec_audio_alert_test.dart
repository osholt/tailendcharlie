import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/leader_tec_audio_alert.dart';
import 'package:ride_relay/services/tec_gap_trend.dart';

void main() {
  final start = DateTime.utc(2026, 12, 28, 11);

  String? prompt(
    LeaderTecAudioAlertPolicy policy, {
    bool isLeader = true,
    TecGapTrend trend = TecGapTrend.opening,
    bool moving = true,
    bool muted = false,
    double? gapMeters = 2400,
    double? gapSeconds = 200,
    DateTime? now,
  }) => policy.maybePrompt(
    isLeader: isLeader,
    tecGapTrend: trend,
    moving: moving,
    muted: muted,
    gapMeters: gapMeters,
    gapSeconds: gapSeconds,
    now: now ?? start,
  );

  test('speaks calm copy when the leader group is stretching', () {
    final policy = LeaderTecAudioAlertPolicy();
    expect(
      prompt(policy),
      'Group stretched. Tail End Charlie is 3 minutes back.',
    );
  });

  test('stays silent unless the listener is the leader', () {
    expect(prompt(LeaderTecAudioAlertPolicy(), isLeader: false), isNull);
  });

  test('stays silent when muted or stationary', () {
    expect(prompt(LeaderTecAudioAlertPolicy(), muted: true), isNull);
    expect(prompt(LeaderTecAudioAlertPolicy(), moving: false), isNull);
  });

  test('stays silent unless the gap is opening', () {
    expect(
      prompt(LeaderTecAudioAlertPolicy(), trend: TecGapTrend.holding),
      isNull,
    );
    expect(
      prompt(LeaderTecAudioAlertPolicy(), trend: TecGapTrend.closing),
      isNull,
    );
  });

  test('requires both the metre and second gap floors', () {
    expect(prompt(LeaderTecAudioAlertPolicy(), gapMeters: 1400), isNull);
    expect(prompt(LeaderTecAudioAlertPolicy(), gapSeconds: 120), isNull);
  });

  test('rate-limits repeats inside the four-minute cooldown', () {
    final policy = LeaderTecAudioAlertPolicy();
    expect(prompt(policy), isNotNull);
    expect(prompt(policy, now: start.add(const Duration(minutes: 3))), isNull);
    expect(
      prompt(policy, now: start.add(const Duration(minutes: 4))),
      'Group stretched. Tail End Charlie is 3 minutes back.',
    );
  });

  test('one minute uses the singular', () {
    expect(
      LeaderTecAudioAlertPolicy.formatPrompt(60),
      'Group stretched. Tail End Charlie is 1 minute back.',
    );
  });
}
