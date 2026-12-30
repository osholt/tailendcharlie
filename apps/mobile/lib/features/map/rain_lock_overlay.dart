import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../app/tec_theme.dart';
import '../../services/rain_lock_controller.dart';
import 'ride_dock.dart';

/// Stops rain from panning the map, and says how to get it back.
///
/// Fills its parent, which must be bounded. Give it the map as [child], or leave
/// that out and stack it over the ride screen.
///
/// **SOS is never locked.** Whatever this covers, the SOS control has to be named
/// in one of three ways: passed as [sosButton], which is drawn above the lock;
/// found through [sosKey]; or described by [sosExclusionRect]. Prefer the key
/// where SOS already stands in the dock, because its place is read at the moment
/// of the touch and cannot be left behind when the phone is turned.
class RainLockOverlay extends StatelessWidget {
  const RainLockOverlay({
    super.key,
    required this.controller,
    this.child,
    this.sosButton,
    this.sosAlignment = Alignment.bottomRight,
    this.sosKey,
    this.sosExclusionRect,
    this.pillAlignment = Alignment.bottomCenter,
    this.pillLink,
  });

  /// Tall enough for a wet glove: this is held while the bike is moving.
  static const double pillHeight = TecSize.riding;

  final RainLockController controller;
  final Widget? child;

  /// Drawn above the lock whether or not it is on, so it never moves.
  final Widget? sosButton;
  final Alignment sosAlignment;

  /// The key of an SOS control underneath this overlay.
  final GlobalKey? sosKey;

  /// Where an SOS control underneath this overlay is, in its own coordinates.
  final Rect? sosExclusionRect;

  /// Where the pill stands when nothing under this overlay keeps a place for it.
  /// Never the middle: that is the road ahead of the rider.
  final Alignment pillAlignment;

  /// Leads to a [CompositedTransformTarget] of [pillHeight] that the screen
  /// underneath has made room for. The pill is drawn over it, so it cannot cover
  /// what stands beside that place, whatever the dock is doing.
  final LayerLink? pillLink;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Stack(
      fit: StackFit.expand,
      children: [
        KeyedSubtree(
          key: const ValueKey('rain-lock-child'),
          child: child ?? const SizedBox.shrink(),
        ),
        if (controller.locked)
          _SosPassThrough(
            key: const Key('rain-lock-barrier'),
            sosKey: sosKey,
            rect: sosExclusionRect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Listener(behavior: HitTestBehavior.opaque),
                SafeArea(
                  minimum: const EdgeInsets.all(TecSize.margin),
                  child: Align(
                    alignment: pillAlignment,
                    child: switch (pillLink) {
                      final link? => CompositedTransformFollower(
                        link: link,
                        targetAnchor: Alignment.center,
                        followerAnchor: Alignment.center,
                        child: ConstrainedBox(
                          // The narrowest place it is given is the riding column.
                          constraints: const BoxConstraints(
                            maxWidth: rideHudColumnWidth,
                          ),
                          child: _HoldToUnlockPill(onUnlock: controller.unlock),
                        ),
                      ),
                      null => _HoldToUnlockPill(onUnlock: controller.unlock),
                    },
                  ),
                ),
              ],
            ),
          ),
        if (sosButton case final button?)
          Padding(
            key: const ValueKey('rain-lock-sos'),
            padding: const EdgeInsets.all(TecSize.margin),
            child: Align(alignment: sosAlignment, child: button),
          ),
      ],
    ),
  );
}

/// Lets a touch on SOS fall through everything the lock draws, pill included.
class _SosPassThrough extends SingleChildRenderObjectWidget {
  const _SosPassThrough({super.key, this.sosKey, this.rect, super.child});

  final GlobalKey? sosKey;
  final Rect? rect;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSosPassThrough(sosKey, rect);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSosPassThrough renderObject,
  ) => renderObject
    ..sosKey = sosKey
    ..rect = rect;
}

class _RenderSosPassThrough extends RenderProxyBox {
  _RenderSosPassThrough(this.sosKey, this.rect);

  // Only read while hit testing, so a change needs no layout or paint.
  GlobalKey? sosKey;
  Rect? rect;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (rect?.contains(position) ?? false) return false;
    final sos = sosKey?.currentContext?.findRenderObject();
    if (sos is RenderBox &&
        sos.attached &&
        sos.hasSize &&
        sos.size.contains(sos.globalToLocal(localToGlobal(position)))) {
      return false;
    }
    return super.hitTest(result, position: position);
  }
}

class _HoldToUnlockPill extends StatefulWidget {
  const _HoldToUnlockPill({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  State<_HoldToUnlockPill> createState() => _HoldToUnlockPillState();
}

class _HoldToUnlockPillState extends State<_HoldToUnlockPill>
    with SingleTickerProviderStateMixin {
  /// Preserved, because this is a duration and not decoration: with "reduce
  /// motion" on, Flutter runs ordinary animations at twenty times the speed and
  /// a single raindrop would unlock the map.
  late final _hold =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        // The finger is still down, and will move and lift after this is gone.
        _pointer = null;
        unawaited(HapticFeedback.mediumImpact());
        widget.onUnlock();
      });

  /// The finger doing the holding. Drops landing beside it change nothing.
  int? _pointer;

  void _start(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _hold.forward(from: 0);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final size = context.size;
    if (size != null && !size.contains(event.localPosition)) _release(event);
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _hold.reset();
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Rain lock is on. Unlock the map',
    // Only a screen reader can send this, and it has already asked twice.
    onTap: widget.onUnlock,
    excludeSemantics: true,
    child: Listener(
      key: const Key('rain-lock-pill'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _start,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: DecoratedBox(
        decoration: tecHudPanel,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TecRadius.card),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _hold,
                  builder: (context, _) => FractionallySizedBox(
                    key: const Key('rain-lock-progress'),
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: _hold.value,
                    child: const ColoredBox(color: TecColors.surface3),
                  ),
                ),
              ),
              const SizedBox(
                height: RainLockOverlay.pillHeight,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.water_drop_rounded,
                          size: 24,
                          color: TecColors.text,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Rain lock · Hold 1.5 s to unlock',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: TecColors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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
