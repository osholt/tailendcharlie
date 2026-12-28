import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/tec_theme.dart';

enum CrashCountdownOutcome { cancelled, escalated }

/// Asks a rider who may have crashed whether they are all right, and calls for
/// help if they do not answer.
///
/// Exactly one of [onCancel] and [onEscalate] is called, once.
class CrashCountdownDialog extends StatefulWidget {
  const CrashCountdownDialog({
    super.key,
    required this.onCancel,
    required this.onEscalate,
    this.recipients = const [],
    this.sharesIceDetails = false,
    this.countdownSeconds = 30,
  }) : assert(countdownSeconds > 0);

  final VoidCallback onCancel;

  /// The countdown ran out, or the rider pressed "Send SOS now".
  final VoidCallback onEscalate;

  /// Who the SOS goes to, as the rider knows them: "Sam (Leader)". Empty reads
  /// as the ride group.
  final List<String> recipients;

  /// Whether the rider's emergency details go with it. Say so only if they will.
  final bool sharesIceDetails;

  final int countdownSeconds;

  /// Shows the dialog over everything. Neither the back button nor a tap beside
  /// it closes it. Null if the app removed it before there was an answer.
  static Future<CrashCountdownOutcome?> show(
    BuildContext context, {
    required VoidCallback onCancel,
    required VoidCallback onEscalate,
    List<String> recipients = const [],
    bool sharesIceDetails = false,
    int countdownSeconds = 30,
  }) => showDialog<CrashCountdownOutcome>(
    context: context,
    barrierDismissible: false,
    barrierColor: TecColors.background.withValues(alpha: 0.92),
    builder: (dialogContext) {
      // This route by name rather than whichever is on top: the countdown can
      // run out while something else has opened over it.
      void close(CrashCountdownOutcome outcome) {
        final route = ModalRoute.of(dialogContext);
        if (route == null || !route.isActive) return;
        Navigator.of(dialogContext).removeRoute(route, outcome);
      }

      return PopScope(
        canPop: false,
        child: CrashCountdownDialog(
          recipients: recipients,
          sharesIceDetails: sharesIceDetails,
          countdownSeconds: countdownSeconds,
          onCancel: () {
            close(CrashCountdownOutcome.cancelled);
            onCancel();
          },
          onEscalate: () {
            close(CrashCountdownOutcome.escalated);
            onEscalate();
          },
        ),
      );
    },
  );

  @override
  State<CrashCountdownDialog> createState() => _CrashCountdownDialogState();
}

class _CrashCountdownDialogState extends State<CrashCountdownDialog> {
  /// A timer and not an animation, which stops when the screen goes off.
  late final Timer _timer;
  late int _remaining = widget.countdownSeconds;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), _onSecond);
  }

  void _onSecond(Timer timer) {
    // Counts the seconds that passed, not the calls: a busy phone skips some.
    final remaining = widget.countdownSeconds - timer.tick;
    if (remaining <= 0) return _finish(widget.onEscalate);
    // Felt through a glove by a rider who is not looking at the phone.
    unawaited(HapticFeedback.vibrate());
    setState(() => _remaining = remaining);
  }

  void _finish(VoidCallback callback) {
    if (_finished) return;
    _finished = true;
    _timer.cancel();
    callback();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _consequence {
    final recipients = widget.recipients;
    final who = switch (recipients.length) {
      0 => 'the ride group',
      1 => recipients.single,
      _ =>
        '${recipients.take(recipients.length - 1).join(', ')} '
            'and ${recipients.last}',
    };
    return widget.sharesIceDetails
        ? 'If you do not answer, an SOS with your location and emergency (ICE) '
              'details goes to $who.'
        : 'If you do not answer, an SOS with your location goes to $who. Your '
              'emergency (ICE) details are not included.';
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: TecColors.surface1,
    insetPadding: const EdgeInsets.all(TecSize.margin),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TecRadius.sheet),
      side: const BorderSide(color: TecColors.danger, width: 3),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The words scroll when there is no room for them. The buttons are
            // always there.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _CountdownRing(
                          remaining: _remaining,
                          total: widget.countdownSeconds,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Are you OK?',
                              style: TextStyle(
                                color: TecColors.text,
                                fontSize: 28,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '$_consequence This app does not call the emergency '
                      'services.',
                      key: const Key('crash-consequence'),
                      style: const TextStyle(
                        color: TecColors.text,
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // White rather than brand: orange beside the red one is hard to tell
            // apart through a visor.
            FilledButton(
              key: const Key('crash-cancel'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, TecSize.riding),
                backgroundColor: TecColors.text,
                foregroundColor: TecColors.background,
              ),
              onPressed: () => _finish(widget.onCancel),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  "I'm OK — cancel",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: TecSize.gap),
            FilledButton(
              key: const Key('crash-send-now'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, TecSize.control),
                backgroundColor: TecColors.danger,
                foregroundColor: TecColors.onDanger,
              ),
              onPressed: () => _finish(widget.onEscalate),
              child: const Text('Send SOS now'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CountdownRing extends StatelessWidget {
  const _CountdownRing({required this.remaining, required this.total});

  final int remaining;
  final int total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$remaining seconds until SOS',
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: 88,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: remaining / total,
            strokeWidth: 8,
            color: TecColors.danger,
            backgroundColor: TecColors.surface3,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: FittedBox(
              child: Text(
                '$remaining',
                key: const Key('crash-remaining'),
                style: const TextStyle(
                  color: TecColors.text,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
