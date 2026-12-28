import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// One line of the map's menu.
class MapMenuEntry {
  const MapMenuEntry({
    this.key,
    required this.icon,
    required this.label,
    required this.onSelected,
    this.checked,
  });

  final Key? key;
  final IconData icon;
  final String label;

  /// Null draws the line greyed out, so a rider can see that a thing exists and
  /// is not available now.
  final VoidCallback? onSelected;

  /// Non-null for something that is on or off rather than somewhere to go.
  final bool? checked;
}

/// Shows the map's menu and runs what was chosen once the sheet has gone.
///
/// The action runs after the pop, so a screen or dialog it opens is never
/// stacked on a menu that is on its way out.
Future<void> showMapMenuSheet(
  BuildContext context, {
  required List<(String? title, List<MapMenuEntry> entries)> sections,
}) async {
  final chosen = await showModalBottomSheet<MapMenuEntry>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _MapMenuSheet(sections: sections),
  );
  chosen?.onSelected?.call();
}

class _MapMenuSheet extends StatelessWidget {
  const _MapMenuSheet({required this.sections});

  final List<(String?, List<MapMenuEntry>)> sections;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      key: const Key('map-menu-sheet'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (title, entries) in sections)
            if (entries.isNotEmpty) ...[
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TecColors.textMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              for (final entry in entries) _MapMenuRow(entry: entry),
            ],
        ],
      ),
    ),
  );
}

class _MapMenuRow extends StatelessWidget {
  const _MapMenuRow({required this.entry});

  final MapMenuEntry entry;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onSelected != null;
    final color = enabled
        ? TecColors.text
        : TecColors.text.withValues(alpha: 0.4);
    return Semantics(
      button: true,
      enabled: enabled,
      checked: entry.checked,
      child: InkWell(
        key: entry.key,
        onTap: enabled ? () => Navigator.of(context).pop(entry) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Icon(entry.icon, size: 24, color: color),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    entry.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (entry.checked case final checked?)
                  Icon(
                    checked
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 24,
                    color: checked ? TecColors.brand : TecColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
