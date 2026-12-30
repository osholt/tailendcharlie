import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which key table a handlebar controller is read with.
///
/// Every supported controller is a Bluetooth keyboard as far as the phone is
/// concerned, but they do not agree on what a key means: an up arrow pans the
/// map on a BarButtons and is the zoom wheel on a WunderLINQ.
enum HandlebarControllerPreset {
  /// BarButtons, Chigee, DMD-style remotes and ordinary keyboards.
  standardHid('Standard controller'),
  wunderlinq('WunderLINQ'),
  carpeIter('Carpe Iter'),

  /// Remotes that only send previous, next and play.
  mediaRemote('Media remote'),
  disabled('Off');

  const HandlebarControllerPreset(this.label);

  final String label;
}

/// What a press on the handlebar asks the ride screen to do.
enum HandlebarAction {
  zoomIn,
  zoomOut,
  panNorth,
  panSouth,
  panEast,
  panWest,
  recenter,
  toggleMute,
  reportHazard,
  skipWaypoint,
  acknowledgeAlert,
  toggleRainLock;

  /// Whether holding the button keeps doing it. Anything that toggles, or that
  /// the rest of the group hears about, happens once per press.
  bool get repeatsWhileHeld => switch (this) {
    zoomIn || zoomOut || panNorth || panSouth || panEast || panWest => true,
    _ => false,
  };
}

/// Turns a key into an action.
///
/// The zoom, pan, centre and skip keys are the ones these controllers already
/// send to other navigation apps, from the tables at
/// https://support.myrouteapp.com/en/support/solutions/articles/12000100670.
/// The remaining keys are this app's own. None of it has been checked against a
/// physical controller.
abstract final class HandlebarKeyMapper {
  static HandlebarAction? resolve(
    LogicalKeyboardKey key,
    HandlebarControllerPreset preset,
  ) => switch (preset) {
    HandlebarControllerPreset.standardHid => _standardHid[key],
    HandlebarControllerPreset.wunderlinq => _wunderlinq[key],
    HandlebarControllerPreset.carpeIter => _carpeIter[key],
    HandlebarControllerPreset.mediaRemote => _mediaRemote[key],
    HandlebarControllerPreset.disabled => null,
  };

  static final _arrowsPan = <LogicalKeyboardKey, HandlebarAction>{
    LogicalKeyboardKey.arrowUp: HandlebarAction.panNorth,
    LogicalKeyboardKey.arrowDown: HandlebarAction.panSouth,
    LogicalKeyboardKey.arrowRight: HandlebarAction.panEast,
    LogicalKeyboardKey.arrowLeft: HandlebarAction.panWest,
  };

  static final _plusMinusZoom = <LogicalKeyboardKey, HandlebarAction>{
    LogicalKeyboardKey.add: HandlebarAction.zoomIn,
    // The same physical key without shift, which is what some firmwares send.
    LogicalKeyboardKey.equal: HandlebarAction.zoomIn,
    LogicalKeyboardKey.numpadAdd: HandlebarAction.zoomIn,
    LogicalKeyboardKey.minus: HandlebarAction.zoomOut,
    LogicalKeyboardKey.numpadSubtract: HandlebarAction.zoomOut,
  };

  static final _standardHid = <LogicalKeyboardKey, HandlebarAction>{
    ..._arrowsPan,
    ..._plusMinusZoom,
    LogicalKeyboardKey.f6: HandlebarAction.zoomIn,
    LogicalKeyboardKey.f7: HandlebarAction.zoomOut,
    LogicalKeyboardKey.keyC: HandlebarAction.recenter,
    LogicalKeyboardKey.enter: HandlebarAction.recenter,
    LogicalKeyboardKey.numpadEnter: HandlebarAction.recenter,
    LogicalKeyboardKey.select: HandlebarAction.recenter,
    LogicalKeyboardKey.keyD: HandlebarAction.skipWaypoint,
    LogicalKeyboardKey.keyM: HandlebarAction.toggleMute,
    LogicalKeyboardKey.keyH: HandlebarAction.reportHazard,
    LogicalKeyboardKey.keyR: HandlebarAction.toggleRainLock,
    LogicalKeyboardKey.escape: HandlebarAction.acknowledgeAlert,
  };

  /// Six inputs: the wheel, a press each way, and a long press each way. The
  /// long press left is Escape, which goes back to the WunderLINQ app, so it is
  /// left alone.
  static final _wunderlinq = <LogicalKeyboardKey, HandlebarAction>{
    LogicalKeyboardKey.arrowUp: HandlebarAction.zoomIn,
    LogicalKeyboardKey.arrowDown: HandlebarAction.zoomOut,
    LogicalKeyboardKey.arrowRight: HandlebarAction.recenter,
    LogicalKeyboardKey.arrowLeft: HandlebarAction.acknowledgeAlert,
    LogicalKeyboardKey.enter: HandlebarAction.reportHazard,
  };

  static final _carpeIter = <LogicalKeyboardKey, HandlebarAction>{
    ..._arrowsPan,
    ..._plusMinusZoom,
    LogicalKeyboardKey.keyA: HandlebarAction.zoomIn,
    // Zoom out on every Carpe Iter model, not "back".
    LogicalKeyboardKey.escape: HandlebarAction.zoomOut,
    LogicalKeyboardKey.enter: HandlebarAction.recenter,
    LogicalKeyboardKey.keyB: HandlebarAction.reportHazard,
    LogicalKeyboardKey.keyC: HandlebarAction.toggleMute,
    LogicalKeyboardKey.keyD: HandlebarAction.skipWaypoint,
  };

  /// Volume is deliberately absent: the phone's own side buttons send the same
  /// keys, and a rider must always be able to turn the voice down.
  static final _mediaRemote = <LogicalKeyboardKey, HandlebarAction>{
    LogicalKeyboardKey.mediaTrackNext: HandlebarAction.zoomIn,
    LogicalKeyboardKey.mediaTrackPrevious: HandlebarAction.zoomOut,
    LogicalKeyboardKey.mediaPlayPause: HandlebarAction.recenter,
    LogicalKeyboardKey.mediaPlay: HandlebarAction.recenter,
    LogicalKeyboardKey.mediaPause: HandlebarAction.recenter,
    LogicalKeyboardKey.mediaStop: HandlebarAction.acknowledgeAlert,
  };
}

/// The rider's saved controller choice.
///
/// On by default: a rider with no controller never sends a key, so there is
/// nothing to see and nothing to turn off.
class HandlebarControllerPreferences extends ChangeNotifier {
  HandlebarControllerPreferences._(this._preferences, this._preset);

  factory HandlebarControllerPreferences.inMemory({
    HandlebarControllerPreset preset = defaultPreset,
  }) => HandlebarControllerPreferences._(null, preset);

  static const preferenceKey = 'handlebar_controller_preset_v1';
  static const defaultPreset = HandlebarControllerPreset.standardHid;

  final SharedPreferences? _preferences;
  HandlebarControllerPreset _preset;

  HandlebarControllerPreset get preset => _preset;

  bool get enabled => _preset != HandlebarControllerPreset.disabled;

  static Future<HandlebarControllerPreferences> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(preferenceKey);
    return HandlebarControllerPreferences._(
      preferences,
      HandlebarControllerPreset.values
              .where((preset) => preset.name == stored)
              .firstOrNull ??
          defaultPreset,
    );
  }

  Future<void> setPreset(HandlebarControllerPreset value) async {
    if (_preset == value) return;
    _preset = value;
    notifyListeners();
    await _preferences?.setString(preferenceKey, value.name);
  }
}

/// Listens for the handlebar controller around [child], and draws nothing.
///
/// Goes around the whole ride screen. Keys only arrive while its own route is in
/// front, so a dialog keeps the keyboard to itself.
class HandlebarInputScope extends StatefulWidget {
  const HandlebarInputScope({
    super.key,
    required this.preferences,
    required this.onAction,
    required this.child,
  });

  final HandlebarControllerPreferences preferences;
  final ValueChanged<HandlebarAction> onAction;
  final Widget child;

  @override
  State<HandlebarInputScope> createState() => _HandlebarInputScopeState();
}

class _HandlebarInputScopeState extends State<HandlebarInputScope> {
  final _node = FocusNode(debugLabel: 'HandlebarInputScope');

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_reclaimFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_reclaimFocus);
    _node.dispose();
    super.dispose();
  }

  /// Closing a text field leaves the focus on the route itself, which is above
  /// this widget, and the controller would then be dead for the rest of the
  /// ride. Nothing else is taken from: the route holding the focus means that no
  /// widget has it.
  void _reclaimFocus() {
    final primary = FocusManager.instance.primaryFocus;
    if (mounted && primary != null && primary == _node.enclosingScope) {
      _node.requestFocus();
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (_isTyping()) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    // Someone moving between buttons with a keyboard still has to press them.
    if (!node.hasPrimaryFocus && _activationKeys.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    final action = HandlebarKeyMapper.resolve(
      event.logicalKey,
      widget.preferences.preset,
    );
    if (action == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent ||
        (event is KeyRepeatEvent && action.repeatsWhileHeld)) {
      widget.onAction(action);
    }
    return KeyEventResult.handled;
  }

  static final _activationKeys = <LogicalKeyboardKey>{
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.select,
  };

  static bool _isTyping() {
    final context = FocusManager.instance.primaryFocus?.context;
    return context != null &&
        (context.widget is EditableText ||
            context.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    autofocus: true,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: _onKeyEvent,
    child: widget.child,
  );
}
