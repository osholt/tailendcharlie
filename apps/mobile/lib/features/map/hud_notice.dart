import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// One row that has something to say, standing on the ride dock.
///
/// Every alert, banner and status on the map is one of these: the same width as
/// the dock, the same corners, the same icon and type in the same places, and at
/// most two actions at the trailing end. They used to be pills, cards and badges
/// with a shape, a border and a height each, which is what made a few of them at
/// once look like a pile.
class HudNotice extends StatelessWidget {
  const HudNotice({
    super.key,
    required this.icon,
    required this.title,
    this.titleKey,
    this.titleMaxLines = 2,
    this.detail,
    this.detailKey,
    this.progress,
    this.accent = TecColors.textMuted,
    this.critical = false,
    this.actions = const [],
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Key? titleKey;
  final int titleMaxLines;
  final String? detail;
  final Key? detailKey;

  /// Zero to one, drawn as a bar under the words.
  final double? progress;

  /// The icon. The words are never coloured: they have to be read.
  final Color accent;

  /// Red all over, for the few things that are an emergency.
  final bool critical;
  final List<Widget> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: TecSize.control),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, actions.isEmpty ? 16 : 8, 8),
        child: Row(
          children: [
            Icon(icon, size: 24, color: critical ? TecColors.onDanger : accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    key: titleKey,
                    maxLines: titleMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TecColors.text,
                      fontSize: 16,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (progress case final value?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 8),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                        backgroundColor: TecColors.surface3,
                      ),
                    ),
                  if (detail case final detail?)
                    Text(
                      detail,
                      key: detailKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: critical
                            ? TecColors.onDanger
                            : TecColors.textMuted,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                ],
              ),
            ),
            for (final action in actions) ...[
              const SizedBox(width: TecSize.gap),
              action,
            ],
          ],
        ),
      ),
    );
    return DecoratedBox(
      decoration: tecHudPanel,
      child: Material(
        color: critical ? TecColors.danger : TecColors.surface1,
        borderRadius: BorderRadius.circular(TecRadius.card),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? row : InkWell(onTap: onTap, child: row),
      ),
    );
  }
}

/// An action at the end of a [HudNotice].
///
/// One size whatever it says, so an action that changes its word does not move.
class HudNoticeAction extends StatelessWidget {
  const HudNoticeAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.emphasised = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// White on a critical notice, where the neutral fill would be lost.
  final bool emphasised;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ink = emphasised ? TecColors.danger : TecColors.text;
    return Material(
      color: emphasised ? TecColors.onDanger : TecColors.surface3,
      borderRadius: BorderRadius.circular(TecRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: 80,
          height: TecSize.control,
          child: Center(
            child: busy
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: ink,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
