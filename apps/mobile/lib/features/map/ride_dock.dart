import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app/tec_theme.dart';
import '../../l10n/l10n_extensions.dart';

/// Width of the landscape riding column: the turn card and the dock.
///
/// Narrow enough that the rider's marker, two thirds of the way across, keeps
/// clear of it on every phone, and wide enough for three glove-sized targets.
const double rideHudColumnWidth = 336;

/// Where each child of a [RideHudLayout] goes.
enum RideHudSlot { top, alerts, dock, leadingAside, trailingAside }

/// Lays the riding surfaces out from the two ends towards the road.
///
/// The dock is laid out first and at its full height, so nothing can push a
/// target off the screen. The turn card is next, and keeps back enough room for
/// one alert when there is one. The alerts stand on the dock in what is left and
/// scroll if there are more than fit. The asides (Follow me, the group overview)
/// stand on those, and everything between them and the turn card is map.
class RideHudLayout extends StatelessWidget {
  const RideHudLayout({
    super.key,
    this.top,
    this.alerts,
    this.dock,
    this.leadingAside,
    this.trailingAside,
  });

  final Widget? top;
  final Widget? alerts;
  final Widget? dock;
  final Widget? leadingAside;
  final Widget? trailingAside;

  static const double gap = TecSize.gap;

  /// How far the alerts' scroll view reaches past them on either side.
  static const double alertBleed = 12;

  /// The height one alert needs, which the turn card leaves free.
  static const double _alertReserve = TecSize.control + 2 * TecSize.gap;

  /// The most of the height the alerts may take, so that on a tall screen a pile
  /// of them still leaves the rider's marker somewhere to be.
  static const double _alertShare = 0.36;

  @override
  Widget build(BuildContext context) => CustomMultiChildLayout(
    delegate: _RideHudDelegate(),
    children: [
      if (leadingAside case final child?)
        LayoutId(id: RideHudSlot.leadingAside, child: child),
      if (trailingAside case final child?)
        LayoutId(id: RideHudSlot.trailingAside, child: child),
      if (top case final child?)
        LayoutId(
          id: RideHudSlot.top,
          // Scaled into the room there is rather than cut off by it. The riding
          // display size makes this card large, and on a short landscape phone
          // it is the one surface that can give way without costing a target.
          child: _ShrinkToHeight(child: child),
        ),
      if (alerts case final child?)
        LayoutId(
          id: RideHudSlot.alerts,
          child: SingleChildScrollView(
            reverse: true,
            // Room for the shadows, which the scroll view would otherwise cut
            // off square. The delegate lets it out by the same amount.
            padding: const EdgeInsets.fromLTRB(alertBleed, 0, alertBleed, gap),
            child: child,
          ),
        ),
      if (dock case final child?) LayoutId(id: RideHudSlot.dock, child: child),
    ],
  );
}

/// Draws its child smaller when it is too tall, and always as wide as it may be.
///
/// A plain scale-down shrinks both ways, which left the turn card narrower than
/// the dock under it. Here the child is laid out again with the width it will
/// need once it has been scaled.
class _ShrinkToHeight extends SingleChildRenderObjectWidget {
  const _ShrinkToHeight({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderShrinkToHeight();
}

class _RenderShrinkToHeight extends RenderProxyBox {
  /// Past this the words would be too small to be worth keeping whole.
  static const double _smallest = 0.4;

  double _scale = 1;

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void performLayout() {
    final child = this.child!;
    final width = constraints.maxWidth;
    child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    _scale = child.size.height <= constraints.maxHeight
        ? 1
        : math.max(_smallest, constraints.maxHeight / child.size.height);
    if (_scale < 1) {
      child.layout(
        BoxConstraints.tightFor(width: width / _scale),
        parentUsesSize: true,
      );
    }
    size = constraints.constrain(Size(width, child.size.height * _scale));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );
}

class _RideHudDelegate extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    BoxConstraints full(double height) => BoxConstraints(
      minWidth: size.width,
      maxWidth: size.width,
      maxHeight: math.max(0, height),
    );
    // The top edge of what has been stacked from the bottom so far.
    var floor = size.height;
    void stack(RideHudSlot slot, double maxHeight) {
      if (!hasChild(slot)) return;
      final child = layoutChild(slot, full(maxHeight));
      positionChild(slot, Offset(0, floor - child.height));
      if (child.height > 0) floor -= child.height + RideHudLayout.gap;
    }

    stack(RideHudSlot.dock, size.height);
    var ceiling = 0.0;
    if (hasChild(RideHudSlot.top)) {
      final reserve = hasChild(RideHudSlot.alerts)
          ? RideHudLayout._alertReserve + RideHudLayout.gap
          : 0.0;
      final top = layoutChild(RideHudSlot.top, full(floor - reserve));
      positionChild(RideHudSlot.top, Offset.zero);
      if (top.height > 0) ceiling = top.height + RideHudLayout.gap;
    }
    if (hasChild(RideHudSlot.alerts)) {
      const bleed = RideHudLayout.alertBleed;
      final room = math.min(
        floor - ceiling,
        math.max(
          RideHudLayout._alertReserve,
          size.height * RideHudLayout._alertShare,
        ),
      );
      final child = layoutChild(
        RideHudSlot.alerts,
        BoxConstraints(
          minWidth: size.width + 2 * bleed,
          maxWidth: size.width + 2 * bleed,
          maxHeight: math.max(0, room) + RideHudLayout.gap,
        ),
      );
      // Its last few points are the gap above the dock.
      positionChild(
        RideHudSlot.alerts,
        Offset(-bleed, floor + RideHudLayout.gap - child.height),
      );
      if (child.height > RideHudLayout.gap) floor -= child.height;
    }
    final aside = BoxConstraints(
      maxWidth: size.width,
      maxHeight: math.max(0, floor),
    );
    for (final slot in const [
      RideHudSlot.leadingAside,
      RideHudSlot.trailingAside,
    ]) {
      if (!hasChild(slot)) continue;
      final child = layoutChild(slot, aside);
      // The group overview is the one thing here that can wait. With enough
      // alerts up there is nowhere for it that is not on the turn card, so it is
      // moved off the screen until one of them goes.
      final fits =
          slot == RideHudSlot.leadingAside || child.height <= floor - ceiling;
      positionChild(
        slot,
        Offset(
          slot == RideHudSlot.leadingAside ? 0 : size.width - child.width,
          fits ? floor - child.height : -2 * size.height,
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_RideHudDelegate oldDelegate) => false;
}

/// A passing message, standing where [margin] puts it.
SnackBar hudMessage(String message, {required EdgeInsets margin}) => SnackBar(
  behavior: SnackBarBehavior.floating,
  margin: margin,
  content: Text(message),
);

/// Where a passing message goes so that it covers no riding target.
///
/// Portrait stands it above [below], which is whatever is at the bottom of the
/// screen. Landscape puts it beside the riding column, and above Leave when that
/// is offered.
EdgeInsets hudMessageMargin({
  required bool landscape,
  double below = 0,
  bool leaveShown = false,
}) => landscape
    ? EdgeInsets.fromLTRB(
        10 + rideHudColumnWidth + TecSize.gap,
        0,
        10,
        10 + (leaveShown ? RideDockTarget.standstillHeight + TecSize.gap : 0),
      )
    : EdgeInsets.fromLTRB(
        TecSize.margin,
        0,
        TecSize.margin,
        below > 0 ? below + TecSize.gap : TecSize.margin,
      );

/// The dock while riding, and the space under it, for a caller that is not the
/// map and so cannot measure it.
const double rideDockRidingHeight =
    TecSize.gap +
    48 +
    TecSize.gap +
    RideDockTarget.targetHeight +
    TecSize.gap +
    TecSize.margin;

/// The one bottom panel of the riding screen.
///
/// Everything a rider reads or presses that is not the next turn is in here, in
/// a fixed order from the bottom up: the targets, the trip line, and - only at a
/// standstill - a row of secondary actions. Extra rows only ever arrive at the
/// top, so no target is anywhere else when the bike stops than it was when it
/// was moving (#142).
class RideDock extends StatelessWidget {
  const RideDock({
    super.key,
    this.trip,
    this.tec,
    this.note,
    this.onOpenMenu,
    this.menuDecorator,
    this.standstillActions = const [],
    this.targets = const [],
    this.locked = false,
  });

  /// How much is left of a control the rain lock has switched off.
  static const double lockedOpacity = 0.45;

  /// Arrival, time and distance left.
  final Widget? trip;

  /// The gap to the Tail End Charlie.
  final Widget? tec;

  /// What the line says when there is neither a trip nor a gap to report: a ride
  /// with no planned route is an ordinary ride (#124), not an empty panel.
  final String? note;

  /// Opens the ride menu. The whole trip line answers to it, and the word is on
  /// the end of it, because a menu reachable only through an unlabelled icon is
  /// a menu riders do not find (#306).
  final VoidCallback? onOpenMenu;

  /// Dresses the menu tile with the sharing dot (#859).
  final Widget Function(Widget child)? menuDecorator;

  final List<Widget> standstillActions;
  final List<Widget> targets;

  /// Whether the rain lock is on. Menu and the standstill row fade; the trip
  /// line does not, because it is still read. Each target says so for itself,
  /// with [RideDockTarget.locked], because SOS never is.
  final bool locked;

  Widget _fade(Widget control) =>
      Opacity(opacity: locked ? lockedOpacity : 1, child: control);

  @override
  Widget build(BuildContext context) {
    final hasInfo = trip != null || tec != null || onOpenMenu != null;
    final rows = <Widget>[
      if (standstillActions.isNotEmpty)
        Row(
          key: const Key('ride-dock-standstill-row'),
          children: _spaced([
            for (final action in standstillActions)
              Expanded(child: _fade(action)),
          ]),
        ),
      if (hasInfo) _infoRow(context),
      if (targets.isNotEmpty)
        Row(key: const Key('ride-dock-targets'), children: _spaced(targets)),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TecRadius.card),
        boxShadow: tecHudShadow,
      ),
      child: Material(
        key: const Key('ride-dock'),
        color: TecColors.surface1,
        borderRadius: BorderRadius.circular(TecRadius.card),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(TecSize.gap),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < rows.length; index += 1) ...[
                if (index > 0) const SizedBox(height: TecSize.gap),
                rows[index],
              ],
            ],
          ),
        ),
      ),
    );
  }

  static List<Widget> _spaced(List<Widget> children) => [
    for (var index = 0; index < children.length; index += 1) ...[
      if (index > 0) const SizedBox(width: TecSize.gap),
      children[index],
    ],
  ];

  Widget _infoRow(BuildContext context) {
    final open = onOpenMenu;
    final menuLabel = context.l10n.menuLabel;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?trip,
                ?tec,
                if (trip == null && tec == null)
                  if (note case final note?)
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TecColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
              ],
            ),
          ),
          if (open != null) ...[
            const SizedBox(width: 8),
            Semantics(
              key: const Key('ride-menu-button'),
              button: true,
              label: menuLabel,
              onTap: open,
              excludeSemantics: true,
              child: _fade(_MenuTile(decorator: menuDecorator)),
            ),
          ],
        ],
      ),
    );
    if (open == null) return row;
    return InkWell(
      onTap: open,
      excludeFromSemantics: true,
      borderRadius: BorderRadius.circular(TecRadius.control),
      child: row,
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({this.decorator});

  final Widget Function(Widget child)? decorator;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      constraints: const BoxConstraints(minWidth: 88, minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: TecColors.surface3,
        borderRadius: BorderRadius.circular(TecRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.menu_rounded, size: 24, color: TecColors.text),
          const SizedBox(width: 6),
          Text(
            context.l10n.menuLabel,
            style: const TextStyle(
              color: TecColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return decorator?.call(tile) ?? tile;
  }
}

/// One glove-sized target of the dock.
///
/// Its box comes from the row it sits in and never from its label, so a control
/// that changes what it says cannot change what it occupies (#142).
class RideDockTarget extends StatelessWidget {
  const RideDockTarget({
    super.key,
    required this.label,
    required this.fill,
    required this.ink,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.semanticLabel,
    this.height = targetHeight,
    this.locked = false,
  });

  /// Report, Tell group and SOS.
  static const double targetHeight = TecSize.riding;

  /// The secondary actions a standstill adds.
  static const double standstillHeight = TecSize.control;

  /// SOS keeps one width in every layout. It is large enough to hit and never
  /// the largest target in the row, because the cost of hitting it by mistake is
  /// a group that turns round.
  static const double sosWidth = 96;

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final String? semanticLabel;
  final double height;

  /// Faded while the rain lock is on, so that SOS is the one lit target.
  final bool locked;

  @override
  Widget build(BuildContext context) =>
      Opacity(opacity: locked ? RideDock.lockedOpacity : 1, child: _target());

  Widget _target() => Semantics(
    button: true,
    enabled: onPressed != null,
    label: semanticLabel ?? label,
    onTap: onPressed,
    excludeSemantics: true,
    child: Material(
      color: fill,
      borderRadius: BorderRadius.circular(TecRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Beside each other when there is room, because the word can then
              // be drawn half as big again. "Tell group" needs this much.
              final beside = constraints.maxWidth >= 148;
              final glyph = busy
                  ? SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: ink,
                      ),
                    )
                  : icon == null
                  ? null
                  : Icon(icon, size: beside ? 28 : 30, color: ink);
              final word = Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: ink,
                  fontSize: glyph == null
                      ? 24
                      : beside
                      ? 18
                      : 14,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              );
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Flex(
                      direction: beside ? Axis.horizontal : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?glyph,
                        if (glyph != null)
                          SizedBox.square(dimension: beside ? 10 : 4),
                        word,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
