import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// One line of the app's unified bottom-sheet menu.
class MapMenuEntry {
  const MapMenuEntry({
    this.key,
    required this.icon,
    required this.label,
    required this.onSelected,
    this.subtitle,
    this.iconColor,
    this.labelColor,
    this.selected = false,
    this.checked,
    this.keepOpen = false,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? iconColor;
  final Color? labelColor;

  /// Marks the currently active destination in a navigation menu.
  final bool selected;

  /// Null draws the line greyed out, so a rider can see that a thing exists and
  /// is not available now.
  final VoidCallback? onSelected;

  /// Non-null for something that is on or off rather than somewhere to go.
  final bool? checked;

  /// When true, tapping runs [onSelected] without dismissing the menu sheet
  /// (used for live in-place toggles such as cycling spoken guidance).
  final bool keepOpen;
}

typedef MapMenuSections = List<(String? title, List<MapMenuEntry> entries)>;

/// Shows the app's unified menu sheet and runs the chosen action after the
/// sheet closes (or in place when [MapMenuEntry.keepOpen] is true).
///
/// Running navigation actions after the pop ensures a screen or dialog opened
/// from the menu is never stacked on top of a sheet that is still dismissing.
/// Supply [listenable] + [sectionsBuilder] when rows (such as live voice mode
/// or location sharing) can change while the sheet is open.
Future<void> showMapMenuSheet(
  BuildContext context, {
  MapMenuSections? sections,
  Listenable? listenable,
  MapMenuSections Function()? sectionsBuilder,
}) async {
  assert(
    sections != null || sectionsBuilder != null,
    'Provide either sections or sectionsBuilder',
  );
  final buildSections = sectionsBuilder ?? () => sections!;
  final chosen = await showModalBottomSheet<MapMenuEntry>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) =>
        _MapMenuSheet(listenable: listenable, sectionsBuilder: buildSections),
  );
  chosen?.onSelected?.call();
}

class _MapMenuSheet extends StatelessWidget {
  const _MapMenuSheet({
    required this.listenable,
    required this.sectionsBuilder,
  });

  final Listenable? listenable;
  final MapMenuSections Function() sectionsBuilder;

  Widget _buildContent() {
    final nonEmpty = [
      for (final section in sectionsBuilder())
        if (section.$2.isNotEmpty) section,
    ];
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('map-menu-sheet'),
        padding: const EdgeInsets.fromLTRB(
          TecSize.margin,
          4,
          TecSize.margin,
          TecSize.margin + 4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < nonEmpty.length; i += 1) ...[
              if (i > 0) const SizedBox(height: 16),
              _MapMenuCard(title: nonEmpty[i].$1, entries: nonEmpty[i].$2),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeListenable = listenable;
    if (activeListenable == null) return _buildContent();
    return AnimatedBuilder(
      animation: activeListenable,
      builder: (context, _) => _buildContent(),
    );
  }
}

class _MapMenuCard extends StatelessWidget {
  const _MapMenuCard({required this.title, required this.entries});

  final String? title;
  final List<MapMenuEntry> entries;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title case final heading?)
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              heading,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: TecColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      Material(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < entries.length; i += 1) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 56,
                  color: TecColors.hairline,
                ),
              _MapMenuRow(entry: entries[i]),
            ],
          ],
        ),
      ),
    ],
  );
}

class _MapMenuRow extends StatelessWidget {
  const _MapMenuRow({required this.entry});

  final MapMenuEntry entry;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onSelected != null;
    final defaultColor = enabled
        ? TecColors.text
        : TecColors.text.withValues(alpha: 0.4);
    final labelColor = enabled
        ? (entry.labelColor ?? defaultColor)
        : defaultColor;
    final iconColor = enabled ? (entry.iconColor ?? labelColor) : defaultColor;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: entry.selected,
      toggled: entry.checked,
      child: Material(
        color: entry.selected ? TecColors.surface3 : Colors.transparent,
        child: InkWell(
          key: entry.key,
          onTap: !enabled
              ? null
              : entry.keepOpen
              ? entry.onSelected
              : () => Navigator.of(context).pop(entry),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TecSize.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(entry.icon, size: 24, color: iconColor),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.label,
                          style: TextStyle(
                            color: labelColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (entry.subtitle case final subtitle?)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: TecColors.textMuted,
                                fontSize: 13,
                                height: 1.25,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (entry.checked case final checked?)
                    // The same switch as Settings. The row is what is pressed,
                    // so this only shows the state.
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Switch(
                          value: checked,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: enabled ? (_) {} : null,
                        ),
                      ),
                    )
                  else if (entry.selected)
                    const Icon(
                      Icons.check_rounded,
                      size: 22,
                      color: TecColors.text,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
