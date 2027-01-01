import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// One subject of a screen the rider reads parked: its name, and everything
/// about it in a card. Settings and the Ride tab are both made of these.
///
/// Settings was one column of headings in three styles with nothing around
/// what belonged to them, and a row of buttons at the top to find a way through
/// it. The card is what says where one subject stops and the next starts.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.title,
    required this.children,
    this.surfaceColor = TecColors.surface1,
    this.disclosureIcon,
    this.summary,
  });

  final String title;
  final List<Widget> children;
  final Color surfaceColor;

  /// Specialist controls open in place. The summary can keep a sharing
  /// choice or other important state readable while the group is closed.
  final IconData? disclosureIcon;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final contents = ListTileTheme.merge(
      contentPadding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final icon = disclosureIcon;
    return Padding(
      padding: EdgeInsets.only(bottom: icon == null ? 24 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (icon == null) SettingsGroupTitle(title),
          Material(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(TecRadius.card),
            clipBehavior: Clip.antiAlias,
            child: icon == null
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: contents,
                  )
                : ExpansionTile(
                    leading: Icon(icon),
                    title: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: summary == null ? null : Text(summary!),
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    children: [contents],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The name of a [SettingsGroup], or of a run of cards that need the same one.
class SettingsGroupTitle extends StatelessWidget {
  const SettingsGroupTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: const TextStyle(
          color: TecColors.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// The name of one choice inside a [SettingsGroup].
class SettingsLabel extends StatelessWidget {
  const SettingsLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: TecColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// What a choice does, under it.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: const TextStyle(color: TecColors.textMuted, height: 1.35),
    ),
  );
}
