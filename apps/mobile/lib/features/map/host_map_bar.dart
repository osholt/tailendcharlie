import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// Height of the Free Roam bar: one row of controls inside a panel.
const double hostMapBarHeight = TecSize.control + 2 * TecSize.gap;

/// Space between the bar and the edges of the map.
const double hostMapBarMargin = TecSize.margin;

/// The one row Free Roam puts on the map.
///
/// At the bottom, where a thumb is, and the only thing there: where to go, who
/// to go with, and everything else. It took the place of an app bar whose search
/// field, icons and overflow were all out of reach at the top of the phone.
class HostMapBar extends StatelessWidget {
  const HostMapBar({
    super.key,
    required this.search,
    required this.actions,
    required this.onMenu,
    this.menuKey = const Key('map-layer-actions'),
  });

  final Widget search;
  final List<Widget> actions;
  final VoidCallback onMenu;
  final Key menuKey;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomLeft,
    child: ConstrainedBox(
      // Held sideways the bar stops short, rather than stretching a search field
      // across the whole map.
      constraints: const BoxConstraints(maxWidth: 520),
      child: Container(
        height: hostMapBarHeight,
        padding: const EdgeInsets.all(TecSize.gap),
        decoration: tecHudPanel,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: search),
            for (final action in actions) ...[
              const SizedBox(width: TecSize.gap),
              action,
            ],
            const SizedBox(width: TecSize.gap),
            HostMapTile(
              key: menuKey,
              icon: Icons.menu_rounded,
              label: 'Menu',
              onPressed: onMenu,
            ),
          ],
        ),
      ),
    ),
  );
}

/// A button of the Free Roam bar: an icon and the word for it (#306).
class HostMapTile extends StatelessWidget {
  const HostMapTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null
        ? TecColors.text.withValues(alpha: 0.4)
        : TecColors.text;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: TecColors.surface3,
        borderRadius: BorderRadius.circular(TecRadius.control),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 64,
            height: TecSize.control,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A round control standing on the map: layers, centre on me.
class MapCircleButton extends StatelessWidget {
  const MapCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  static const double diameter = TecSize.control;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: TecColors.surface1,
      shape: BoxShape.circle,
      boxShadow: tecHudShadow,
    ),
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      color: TecColors.text,
      constraints: const BoxConstraints.tightFor(
        width: diameter,
        height: diameter,
      ),
      icon: Icon(icon, size: 26),
    ),
  );
}
