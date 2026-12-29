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
  });

  final String title;
  final List<Widget> children;
  final Color surfaceColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroupTitle(title),
        Material(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(TecRadius.card),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            // The card has the inset, so a row's icon lines up with the words
            // and fields above and below it.
            child: ListTileTheme.merge(
              contentPadding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ],
    ),
  );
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
