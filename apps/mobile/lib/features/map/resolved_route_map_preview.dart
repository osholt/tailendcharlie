import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import 'map_camera_guard.dart';

import '../../app/tec_theme.dart';
import '../../domain/imported_route.dart';
import '../../services/basemap_configuration.dart';
import '../../services/map_style_repository.dart';
import '../../services/discovery_marker_selection.dart';

/// Lets a map embedded in a scrollable screen claim a drag that starts on the
/// map. Without this, the surrounding list wins vertical pans and the map feels
/// intermittently frozen.
final embeddedMapGestureRecognizers = <Factory<OneSequenceGestureRecognizer>>{
  Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
};

class RoutePreviewPin {
  const RoutePreviewPin({
    required this.point,
    required this.kind,
    this.id,
    this.label,
    this.interactive = false,
    this.includeInFraming = true,
    this.draggable = false,
  });

  final GeoPoint point;
  final String kind;
  final String? id;
  final String? label;
  final bool interactive;
  final bool includeInFraming;

  /// Whether a drag that begins on this pin, while drawing, moves the pin
  /// rather than the line under it: a plan's named places (#891).
  final bool draggable;
}

/// One selectable route alternative drawn on the preview canvas (for example
/// Direct, Flowing, or Twisty), paired with a compact Google Maps-style pill.
class RoutePreviewAlternativeLine {
  const RoutePreviewAlternativeLine({
    required this.id,
    required this.label,
    required this.paths,
    this.anchorPoint,
    this.selected = false,
  });

  final String id;
  final String label;
  final List<List<GeoPoint>> paths;
  final GeoPoint? anchorPoint;
  final bool selected;

  bool hasSamePaths(List<List<GeoPoint>> other) =>
      _samePreviewPaths(paths, other);
}

/// Picks a representative point along [paths] for a floating route pill,
/// preferring a point well separated from [avoidPoints] so callout pills for
/// parallel alternatives do not stack on top of each other.
GeoPoint? alternativeAnchorPoint(
  List<List<GeoPoint>> paths, {
  List<GeoPoint> avoidPoints = const [],
}) {
  List<GeoPoint>? longest;
  for (final path in paths) {
    if (path.length >= 2 && (longest == null || path.length > longest.length)) {
      longest = path;
    }
  }
  if (longest == null || longest.isEmpty) return null;
  if (longest.length == 1) return longest.first;
  // Interpolate by cumulative polyline distance so even sparse 2- or 3-point
  // routes produce interior anchor points well away from start/finish pins.
  final cumulative = <double>[0.0];
  for (var i = 1; i < longest.length; i += 1) {
    final dLat = longest[i].latitude - longest[i - 1].latitude;
    final dLon = longest[i].longitude - longest[i - 1].longitude;
    cumulative.add(cumulative.last + math.sqrt(dLat * dLat + dLon * dLon));
  }
  final total = cumulative.last;
  GeoPoint pointAtFraction(double fraction) {
    if (total <= 0) return longest![longest.length ~/ 2];
    final target = total * fraction;
    for (var i = 1; i < longest!.length; i += 1) {
      if (cumulative[i] >= target) {
        final segLen = cumulative[i] - cumulative[i - 1];
        final t = segLen <= 0 ? 0.0 : (target - cumulative[i - 1]) / segLen;
        return GeoPoint(
          latitude:
              longest[i - 1].latitude +
              (longest[i].latitude - longest[i - 1].latitude) * t,
          longitude:
              longest[i - 1].longitude +
              (longest[i].longitude - longest[i - 1].longitude) * t,
        );
      }
    }
    return longest[longest.length ~/ 2];
  }

  const fractions = [0.5, 0.35, 0.65, 0.25, 0.75];
  var best = pointAtFraction(0.5);
  var bestMinDistSq = -1.0;
  for (final fraction in fractions) {
    final candidate = pointAtFraction(fraction);
    if (avoidPoints.isEmpty) return candidate;
    var minDistSq = double.infinity;
    for (final other in avoidPoints) {
      final dLat = candidate.latitude - other.latitude;
      final dLon = candidate.longitude - other.longitude;
      final distSq = dLat * dLat + dLon * dLon;
      if (distSq < minDistSq) minDistSq = distSq;
    }
    if (minDistSq > bestMinDistSq) {
      bestMinDistSq = minDistSq;
      best = candidate;
    }
  }
  return best;
}

/// Returns the [RoutePreviewAlternativeLine.id] of the closest unselected
/// alternative polyline within [radius] pixels of [tap], or null.
String? hitTestAlternativeLine(
  List<RoutePreviewAlternativeLine> alternatives,
  Map<String, List<List<math.Point<num>>>> screenPaths,
  math.Point<num> tap, {
  required double radius,
}) {
  String? closestId;
  var closestDistance = double.infinity;
  for (final alt in alternatives) {
    if (alt.selected) continue;
    final paths = screenPaths[alt.id];
    if (paths == null) continue;
    for (final screens in paths) {
      for (var i = 1; i < screens.length; i += 1) {
        final distance = _pointToSegmentDistance(
          tap,
          screens[i - 1],
          screens[i],
        );
        if (distance < closestDistance) {
          closestDistance = distance;
          closestId = alt.id;
        }
      }
    }
  }
  return closestDistance <= radius ? closestId : null;
}

/// The pin a drawing drag that began at [tap] takes hold of, if any.
///
/// Shaping handles and draggable pins compete on distance alone, within
/// [radius] screen pixels, so whichever the finger is actually on wins. [pins]
/// and [screens] are parallel: each pin's on-screen position.
RoutePreviewPin? grabbedRoutePreviewPin(
  List<RoutePreviewPin> pins,
  List<math.Point<num>> screens,
  math.Point<num> tap, {
  required double radius,
}) {
  RoutePreviewPin? closest;
  var closestDistance = double.infinity;
  for (var index = 0; index < pins.length && index < screens.length; index++) {
    final pin = pins[index];
    if (pin.kind != 'shape' && !pin.draggable) continue;
    final distance = _screenDistance(tap, screens[index]);
    if (distance < closestDistance) {
      closestDistance = distance;
      closest = pin;
    }
  }
  return closestDistance <= radius ? closest : null;
}

/// Route controls always remain visible; optional discoveries share one density
/// budget and never affect the bounds used to frame a route.
List<RoutePreviewPin> visibleRoutePreviewPins(
  List<RoutePreviewPin> pins, {
  required double zoom,
  List<GeoPoint> viewport = const [],
  double tileSize = 512,
}) => [
  ...pins.where((pin) => pin.kind != 'poi' && pin.kind != 'discovery'),
  ...selectDiscoveryMarkers(
    pins
        .where((pin) => pin.kind == 'poi' || pin.kind == 'discovery')
        .map(
          (pin) => DiscoveryMarkerCandidate(
            id:
                pin.id ??
                '${pin.kind}-${pin.point.latitude}-${pin.point.longitude}',
            point: pin.point,
            value: pin,
            group: pin.kind == 'poi' ? 'cafes' : 'roads',
          ),
        ),
    zoom: zoom,
    viewport: viewport,
    tileSize: tileSize,
  ),
];

class RoutePreviewReshapeStart {
  const RoutePreviewReshapeStart({
    required this.point,
    this.shapingPointIndex,
    this.draggedPin,
  });

  final GeoPoint point;

  /// Null when the drag began on the route line and should create a new
  /// shaping point. Otherwise this is the index among pins whose kind is
  /// `shape`.
  final int? shapingPointIndex;

  /// The [RoutePreviewPin.draggable] pin the drag began on, which moves with
  /// the finger instead of the line (#891).
  final RoutePreviewPin? draggedPin;
}

/// A small MapLibre route canvas for review/recording surfaces that do not own
/// the app's main map dependencies. It resolves and normalises the remote style
/// before mounting MapLibre, matching the production ride map.
class ResolvedRouteMapPreview extends StatefulWidget {
  const ResolvedRouteMapPreview({
    super.key,
    required this.paths,
    required this.basemapConfiguration,
    this.referencePaths = const [],
    this.alternativeLines = const [],
    this.pins = const [],
    this.mapStyleString,
    this.lineColor = '#3478F6',
    this.onPointTap,
    this.onPinTap,
    this.onAlternativeTap,
    this.onControllerReady,
    this.onStyleReady,
    this.reshapeEnabled = false,
    this.preserveCameraOnUpdate = false,
    this.fitPadding = defaultFitPadding,
    this.onReshapeStart,
    this.onReshapeUpdate,
    this.onReshapeEnd,
  });

  /// Default camera bounds padding: clears the floating `+`/`-` zoom controls
  /// on the right edge so the destination pin is never covered by `-`.
  static const defaultFitPadding = EdgeInsets.fromLTRB(34, 34, 72, 34);

  final List<List<GeoPoint>> paths;
  final List<List<GeoPoint>> referencePaths;
  final List<RoutePreviewAlternativeLine> alternativeLines;
  final List<RoutePreviewPin> pins;
  final BasemapConfiguration basemapConfiguration;
  final String? mapStyleString;
  final String lineColor;
  final ValueChanged<int>? onPointTap;
  final ValueChanged<RoutePreviewPin>? onPinTap;
  final ValueChanged<String>? onAlternativeTap;
  final bool reshapeEnabled;
  final bool preserveCameraOnUpdate;
  final EdgeInsets fitPadding;
  final ValueChanged<RoutePreviewReshapeStart>? onReshapeStart;
  final ValueChanged<GeoPoint>? onReshapeUpdate;
  final VoidCallback? onReshapeEnd;

  /// Handed the map's controller once created, so a caller can snapshot it.
  /// Exposed for the recap export, which needs MapLibre's own snapshot because
  /// `RepaintBoundary.toImage` cannot capture a platform view (#157).
  final ValueChanged<ml.MapLibreMapController>? onControllerReady;

  /// Called once the style and this route's layers are on the map. A snapshot
  /// taken before this returns tiles that have not arrived.
  final VoidCallback? onStyleReady;

  @override
  State<ResolvedRouteMapPreview> createState() =>
      _ResolvedRouteMapPreviewState();
}

class _ResolvedRouteMapPreviewState extends State<ResolvedRouteMapPreview> {
  static const _routeSource = 'route-preview-lines';
  static const _alternativeRouteSource = 'route-preview-alternative-lines';
  static const _referenceRouteSource = 'route-preview-reference-lines';
  static const _pinSource = 'route-preview-pins';
  ml.MapLibreMapController? _controller;
  bool _styleReady = false;
  bool _initialFitComplete = false;
  bool _initialFitInProgress = false;
  List<GeoPoint> _discoveryViewport = const [];
  Map<String, Offset> _alternativePillOffsets = const {};
  List<RoutePreviewPin> get _visiblePins => visibleRoutePreviewPins(
    widget.pins,
    zoom: _controller?.cameraPosition?.zoom ?? 13,
    viewport: _discoveryViewport,
  );
  bool _syncing = false;
  bool _syncAgain = false;
  bool _syncAgainShouldFit = false;
  Future<void>? _reshapeStartFuture;
  int _reshapeGesture = 0;
  int _reshapeUpdate = 0;
  bool _reshapeAccepted = false;
  Offset? _latestReshapePosition;
  late final String? _immediateStyle =
      widget.mapStyleString ??
      MapStyleRepository.cachedStyleFor(widget.basemapConfiguration);
  late final Future<String>? _style = _immediateStyle != null
      ? null
      : _resolveStyle();

  List<List<GeoPoint>> get _unselectedAlternativePaths => [
    for (final alt in widget.alternativeLines)
      if (!alt.selected) ...alt.paths,
  ];

  List<GeoPoint> get _points => routePreviewFramingPoints([
    ...widget.referencePaths,
    ..._unselectedAlternativePaths,
    ...widget.paths,
  ], widget.pins);

  double get _platformPixelScale => previewPlatformPixelScale(
    platform: defaultTargetPlatform,
    devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
  );

  math.Point<double> _platformPoint(Offset position) => math.Point<double>(
    position.dx * _platformPixelScale,
    position.dy * _platformPixelScale,
  );

  @override
  void didUpdateWidget(ResolvedRouteMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Parent state changes such as pressing Share used to re-fit the route here,
    // discarding the framing the rider had just chosen before the snapshot.
    if (_styleReady &&
        (!_samePreviewPaths(oldWidget.paths, widget.paths) ||
            !_samePreviewPaths(
              oldWidget.referencePaths,
              widget.referencePaths,
            ) ||
            !_samePreviewAlternatives(
              oldWidget.alternativeLines,
              widget.alternativeLines,
            ) ||
            !_samePreviewPins(oldWidget.pins, widget.pins))) {
      unawaited(
        _syncAndFit(
          fit: !widget.reshapeEnabled && !widget.preserveCameraOnUpdate,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = _points;
    final initial = points.firstOrNull;
    final immediate = _immediateStyle;
    if (immediate != null) {
      return _buildMapStack(context, immediate, initial);
    }
    return FutureBuilder<String>(
      future: _style,
      builder: (context, snapshot) {
        final style = snapshot.data;
        if (style == null) {
          return const ColoredBox(
            color: Color(0xFF111820),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildMapStack(context, style, initial);
      },
    );
  }

  Widget _buildMapStack(
    BuildContext context,
    String style,
    GeoPoint? initial,
  ) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      children: [
        Positioned.fill(
          child: ml.MapLibreMap(
            key: const Key('resolved-route-map-preview'),
            styleString: style,
            initialCameraPosition: ml.CameraPosition(
              target: ml.LatLng(
                initial?.latitude ?? 54.5,
                initial?.longitude ?? -3.2,
              ),
              zoom: initial == null ? 5 : 13,
            ),
            onMapCreated: (controller) {
              _controller = controller;
              widget.onControllerReady?.call(controller);
            },
            onStyleLoadedCallback: () => unawaited(_prepareStyle()),
            onMapIdle: () => unawaited(_onMapIdle()),
            onMapClick:
                widget.onPointTap == null &&
                    widget.onPinTap == null &&
                    widget.onAlternativeTap == null
                ? null
                : (point, _) => unawaited(_handlePointTap(point)),
            featureTapsTriggersMapClick: true,
            gestureRecognizers: embeddedMapGestureRecognizers,
            logoEnabled: false,
            // The native compass defaults to top-right, underneath this
            // preview's zoom control. Use the app-owned control below so
            // it remains visible and tappable in drawing mode too (#671).
            compassEnabled: false,
            minMaxZoomPreference: ml.MinMaxZoomPreference(
              3,
              widget.basemapConfiguration.maximumNativeZoom.toDouble(),
            ),
          ),
        ),
        if (!widget.reshapeEnabled &&
            widget.alternativeLines.length > 1 &&
            _alternativePillOffsets.isNotEmpty)
          for (final alt in widget.alternativeLines)
            if (_alternativePillOffsets[alt.id] case final offset?)
              if (offset.dx > 8 &&
                  offset.dx < constraints.maxWidth - 8 &&
                  offset.dy > 8 &&
                  offset.dy < constraints.maxHeight - 8)
                Positioned(
                  left: (offset.dx - 54).clamp(
                    8.0,
                    math.max(8.0, constraints.maxWidth - 136),
                  ),
                  top: (offset.dy - 16).clamp(
                    8.0,
                    math.max(8.0, constraints.maxHeight - 36),
                  ),
                  child: _AlternativeMapCalloutPill(
                    key: Key('map-alternative-pill-${alt.id}'),
                    label: alt.label,
                    selected: alt.selected,
                    onTap: widget.onAlternativeTap == null
                        ? null
                        : () => widget.onAlternativeTap!(alt.id),
                  ),
                ),
        if (widget.reshapeEnabled)
          Positioned.fill(
            child: GestureDetector(
              key: const Key('route-preview-reshape-surface'),
              behavior: HitTestBehavior.opaque,
              onPanStart: _beginReshape,
              onPanUpdate: _updateReshape,
              onPanEnd: (_) => _endReshape(),
              onPanCancel: _endReshape,
              onTapUp: (details) => unawaited(
                _handlePointTap(_platformPoint(details.localPosition)),
              ),
            ),
          ),
        Positioned(
          left: 8,
          top: 64,
          child: Material(
            color: const Color(0xD9182029),
            shape: const CircleBorder(),
            child: IconButton(
              key: const Key('route-preview-fit-route'),
              tooltip: 'Fit the whole route',
              onPressed: _fit,
              color: Colors.white,
              icon: const Icon(Icons.fit_screen),
            ),
          ),
        ),
        Positioned(
          left: 8,
          top: 8,
          child: Material(
            color: const Color(0xD9182029),
            shape: const CircleBorder(),
            child: IconButton(
              key: const Key('route-preview-north-up'),
              tooltip: 'Reset map to north',
              onPressed: () => unawaited(_resetNorth()),
              color: Colors.white,
              icon: const Icon(Icons.explore_outlined),
            ),
          ),
        ),
        if (widget.referencePaths.isNotEmpty)
          const Positioned(right: 8, top: 8, child: _RouteComparisonLegend()),
        Positioned(
          right: 8,
          top: widget.referencePaths.isEmpty ? 8 : 66,
          child: RoutePreviewZoomControls(
            onZoomIn: () => unawaited(_zoomBy(1)),
            onZoomOut: () => unawaited(_zoomBy(-1)),
          ),
        ),
        if (widget.reshapeEnabled)
          const Positioned(
            left: 58,
            right: 58,
            bottom: 10,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xE61A2029),
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Text(
                    'Drag route, handle or stop · +/− zoom · Finish drawing to pan',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Future<String> _resolveStyle() async {
    final supplied = widget.mapStyleString;
    if (supplied != null) return supplied;
    final repository = await MapStyleRepository.openDefault(
      widget.basemapConfiguration,
    );
    try {
      // A still preview of a route, not the live ride map: it has no chrome to
      // report a basemap failure through, so the outcome is dropped here
      // deliberately rather than by omission (#281).
      return (await repository.resolve()).style;
    } finally {
      repository.dispose();
    }
  }

  Future<void> _prepareStyle() async {
    final controller = _controller;
    if (controller == null) return;
    _styleReady = false;
    try {
      await controller.addGeoJsonSource(
        _referenceRouteSource,
        _routeGeoJson(widget.referencePaths),
      );
      await controller.addLineLayer(
        _referenceRouteSource,
        'route-preview-reference-line',
        const ml.LineLayerProperties(
          lineColor: '#B8C0CC',
          lineWidth: 5,
          lineOpacity: 0.9,
          lineDasharray: [2, 2],
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(
        _alternativeRouteSource,
        _routeGeoJson(_unselectedAlternativePaths),
      );
      await controller.addLineLayer(
        _alternativeRouteSource,
        'route-preview-alternative-border',
        const ml.LineLayerProperties(
          lineColor: '#10151C',
          lineWidth: 7.5,
          lineOpacity: 0.85,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _alternativeRouteSource,
        'route-preview-alternative-line',
        const ml.LineLayerProperties(
          lineColor: '#7A8A9E',
          lineWidth: 4.5,
          lineOpacity: 0.82,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(
        _routeSource,
        _routeGeoJson(widget.paths),
      );
      await controller.addLineLayer(
        _routeSource,
        'route-preview-border',
        const ml.LineLayerProperties(
          lineColor: '#10151C',
          lineWidth: 8,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _routeSource,
        'route-preview-line',
        ml.LineLayerProperties(
          lineColor: widget.lineColor,
          lineWidth: 5,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(_pinSource, _pinGeoJson());
      await controller.addCircleLayer(
        _pinSource,
        'route-preview-points',
        const ml.CircleLayerProperties(
          circleRadius: [
            'case',
            [
              '==',
              ['get', 'kind'],
              'poi',
            ],
            7,
            [
              '==',
              ['get', 'kind'],
              'discovery',
            ],
            7,
            [
              '==',
              ['get', 'kind'],
              'safety',
            ],
            8,
            6,
          ],
          circleColor: [
            'case',
            [
              '==',
              ['get', 'kind'],
              'start',
            ],
            '#FFFFFF',
            [
              '==',
              ['get', 'kind'],
              'marker',
            ],
            '#6ED89A',
            [
              '==',
              ['get', 'kind'],
              'safety',
            ],
            '#FF8A4C',
            [
              '==',
              ['get', 'kind'],
              'muster',
            ],
            '#68A9FF',
            [
              '==',
              ['get', 'kind'],
              'shape',
            ],
            '#B37CFF',
            [
              '==',
              ['get', 'kind'],
              'poi',
            ],
            '#F97316',
            [
              '==',
              ['get', 'kind'],
              'discovery',
            ],
            // The twisty-highlight colour free roam already uses, so the same
            // road reads as the same thing on both surfaces (#578).
            '#8CD98C',
            '#FFC857',
          ],
          circleStrokeColor: '#10151C',
          circleStrokeWidth: 2,
        ),
        enableInteraction: false,
      );
      _styleReady = true;
      await _syncAndFit(fit: false);
      // MapLibre can report the style before the native view has its final
      // dimensions. Waiting one frame keeps initial framing snappy while
      // onMapIdle remains a second safe opportunity (#543).
      await WidgetsBinding.instance.endOfFrame;
      await _fitInitialRoute();
      await _refreshAlternativePillOffsets();
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Could not prepare route preview map: $error');
    }
  }

  Future<void> _syncAndFit({bool fit = true}) async {
    if (_syncing) {
      _syncAgain = true;
      _syncAgainShouldFit = _syncAgainShouldFit || fit;
      return;
    }
    final controller = _controller;
    if (!_styleReady || controller == null) return;
    _syncing = true;
    try {
      await controller.setGeoJsonSource(
        _referenceRouteSource,
        _routeGeoJson(widget.referencePaths),
      );
      await controller.setGeoJsonSource(
        _alternativeRouteSource,
        _routeGeoJson(_unselectedAlternativePaths),
      );
      await controller.setGeoJsonSource(
        _routeSource,
        _routeGeoJson(widget.paths),
      );
      await controller.setGeoJsonSource(_pinSource, _pinGeoJson());
      if (fit) await _fit();
      await _refreshAlternativePillOffsets();
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Could not refresh route preview map: $error');
    } finally {
      _syncing = false;
      if (_syncAgain) {
        _syncAgain = false;
        final shouldFit = _syncAgainShouldFit;
        _syncAgainShouldFit = false;
        unawaited(_syncAndFit(fit: shouldFit));
      }
    }
  }

  Future<bool> _fit() async {
    final controller = _controller;
    final points = _points;
    if (controller == null || points.isEmpty) return false;
    if (points.length == 1) {
      final only = ml.LatLng(points.single.latitude, points.single.longitude);
      if (!mapLibreCameraIsUsable(only, zoom: 15)) return false;
      await controller.animateCamera(ml.CameraUpdate.newLatLngZoom(only, 15));
      return true;
    }
    final bounds = routePreviewBounds(points);
    if (!bounds.isUsableCamera) return false;
    await controller.animateCamera(
      ml.CameraUpdate.newLatLngBounds(
        bounds,
        left: widget.fitPadding.left,
        top: widget.fitPadding.top,
        right: widget.fitPadding.right,
        bottom: widget.fitPadding.bottom,
      ),
      duration: const Duration(milliseconds: 350),
    );
    return true;
  }

  Future<void> _onMapIdle() async {
    await _fitInitialRoute();
    final controller = _controller;
    if (controller == null || !_styleReady || !mounted) return;
    try {
      final bounds = await controller.getVisibleRegion();
      if (!mounted || controller != _controller) return;
      _discoveryViewport = [
        GeoPoint(
          latitude: bounds.southwest.latitude,
          longitude: bounds.southwest.longitude,
        ),
        GeoPoint(
          latitude: bounds.northeast.latitude,
          longitude: bounds.northeast.longitude,
        ),
      ];
      await controller.setGeoJsonSource(_pinSource, _pinGeoJson());
      await _refreshAlternativePillOffsets();
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Could not refresh discovery pins: $error');
    }
  }

  Future<void> _refreshAlternativePillOffsets() async {
    final controller = _controller;
    if (controller == null || !_styleReady || !mounted) return;
    final lines = widget.alternativeLines;
    if (lines.length <= 1) {
      if (_alternativePillOffsets.isNotEmpty) {
        setState(() => _alternativePillOffsets = const {});
      }
      return;
    }
    final anchors = <(String id, GeoPoint point)>[];
    final placed = <GeoPoint>[];
    for (final alt in lines) {
      final anchor =
          alt.anchorPoint ??
          alternativeAnchorPoint(alt.paths, avoidPoints: placed);
      if (anchor != null) {
        anchors.add((alt.id, anchor));
        placed.add(anchor);
      }
    }
    if (anchors.isEmpty) return;
    try {
      final screens = await controller.toScreenLocationBatch(
        anchors.map((a) => ml.LatLng(a.$2.latitude, a.$2.longitude)),
      );
      if (!mounted || controller != _controller) return;
      final scale = _platformPixelScale;
      final next = <String, Offset>{
        for (var i = 0; i < anchors.length && i < screens.length; i += 1)
          anchors[i].$1: Offset(screens[i].x / scale, screens[i].y / scale),
      };
      setState(() => _alternativePillOffsets = next);
    } on Object {
      // Ignore projection races while camera is still attaching.
    }
  }

  Future<void> _fitInitialRoute() async {
    if (!routePreviewNeedsInitialFit(
          styleReady: _styleReady,
          initialFitComplete: _initialFitComplete,
        ) ||
        _initialFitInProgress) {
      return;
    }
    _initialFitInProgress = true;
    try {
      final fitSucceeded = await _fit();
      if (!routePreviewShouldCompleteInitialFit(fitSucceeded: fitSucceeded)) {
        return;
      }
      _initialFitComplete = true;
      // After the fit, so a snapshot taken on this signal frames the route
      // rather than wherever the camera started (#157).
      widget.onStyleReady?.call();
    } on Object catch (error) {
      // A native view can report idle while it is still attaching. Keep the
      // fit eligible for the next idle callback instead of surfacing an
      // unhandled async error or freezing the initial camera too close.
      if (kDebugMode) debugPrint('Could not fit initial route preview: $error');
    } finally {
      _initialFitInProgress = false;
    }
  }

  Future<void> _zoomBy(double delta) async {
    final controller = _controller;
    if (controller == null) return;
    final currentZoom = controller.cameraPosition?.zoom ?? 13;
    await controller.animateCamera(
      ml.CameraUpdate.zoomTo(
        routePreviewZoomTarget(
          currentZoom: currentZoom,
          delta: delta,
          maximumZoom: widget.basemapConfiguration.maximumNativeZoom.toDouble(),
        ),
      ),
      duration: const Duration(milliseconds: 180),
    );
  }

  Future<void> _resetNorth() async {
    final controller = _controller;
    if (controller == null) return;
    await controller.animateCamera(
      routePreviewNorthUpCameraUpdate(),
      duration: const Duration(milliseconds: 220),
    );
  }

  Future<void> _handlePointTap(math.Point<double> tap) async {
    final controller = _controller;
    if (controller == null) return;

    final pinCallback = widget.onPinTap;
    final interactivePins = _visiblePins
        .where((pin) => pin.interactive)
        .toList(growable: false);
    if (pinCallback != null && interactivePins.isNotEmpty) {
      final screens = await controller.toScreenLocationBatch(
        interactivePins.map(
          (pin) => ml.LatLng(pin.point.latitude, pin.point.longitude),
        ),
      );
      var closest = -1;
      var closestDistance = double.infinity;
      for (var index = 0; index < screens.length; index += 1) {
        final distance = _screenDistance(tap, screens[index]);
        if (distance < closestDistance) {
          closest = index;
          closestDistance = distance;
        }
      }
      if (closest >= 0 && closestDistance <= 36 * _platformPixelScale) {
        pinCallback(interactivePins[closest]);
        return;
      }
    }

    final altCallback = widget.onAlternativeTap;
    final unselectedAlternatives = widget.alternativeLines
        .where((alt) => !alt.selected)
        .toList(growable: false);
    if (altCallback != null && unselectedAlternatives.isNotEmpty) {
      final screenPaths = <String, List<List<math.Point<num>>>>{};
      for (final alt in unselectedAlternatives) {
        final projected = <List<math.Point<num>>>[];
        for (final path in alt.paths) {
          if (path.length < 2) continue;
          // Sample long lines to keep screen projection responsive.
          final step = math.max(1, (path.length / 80).ceil());
          final sampled = <GeoPoint>[
            for (var i = 0; i < path.length; i += step) path[i],
            if ((path.length - 1) % step != 0) path.last,
          ];
          final screens = await controller.toScreenLocationBatch(
            sampled.map((p) => ml.LatLng(p.latitude, p.longitude)),
          );
          projected.add(screens);
        }
        screenPaths[alt.id] = projected;
      }
      final hitId = hitTestAlternativeLine(
        unselectedAlternatives,
        screenPaths,
        tap,
        radius: 28 * _platformPixelScale,
      );
      if (hitId != null) {
        altCallback(hitId);
        return;
      }
    }

    final callback = widget.onPointTap;
    final points = _points;
    if (callback == null || points.length < 2) return;
    final screenPoints = await controller.toScreenLocationBatch(
      points.map((point) => ml.LatLng(point.latitude, point.longitude)),
    );
    var closest = -1;
    var closestDistance = double.infinity;
    for (var index = 0; index < screenPoints.length; index += 1) {
      final candidate = screenPoints[index];
      final dx = candidate.x - tap.x;
      final dy = candidate.y - tap.y;
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < closestDistance) {
        closest = index;
        closestDistance = distance;
      }
    }
    if (closest >= 0 && closestDistance <= 30 * _platformPixelScale) {
      callback(closest);
    }
  }

  void _beginReshape(DragStartDetails details) {
    final gesture = ++_reshapeGesture;
    _reshapeUpdate += 1;
    _reshapeAccepted = false;
    _latestReshapePosition = details.localPosition;
    _reshapeStartFuture = _resolveReshapeStart(details.localPosition, gesture);
  }

  Future<void> _resolveReshapeStart(Offset localPosition, int gesture) async {
    final controller = _controller;
    final callback = widget.onReshapeStart;
    if (controller == null || callback == null) return;
    final tap = _platformPoint(localPosition);
    final grabbable = widget.pins
        .where((pin) => pin.kind == 'shape' || pin.draggable)
        .toList(growable: false);
    RoutePreviewPin? grabbed;
    if (grabbable.isNotEmpty) {
      final screens = await controller.toScreenLocationBatch(
        grabbable.map(
          (pin) => ml.LatLng(pin.point.latitude, pin.point.longitude),
        ),
      );
      grabbed = grabbedRoutePreviewPin(
        grabbable,
        screens,
        tap,
        radius: 32 * _platformPixelScale,
      );
    }
    final shapeIndex = grabbed == null || grabbed.kind != 'shape'
        ? null
        : widget.pins
              .where((pin) => pin.kind == 'shape')
              .toList(growable: false)
              .indexOf(grabbed);
    final draggedPin = grabbed != null && grabbed.kind != 'shape'
        ? grabbed
        : null;
    if (grabbed == null && !await _tapIsNearRoute(controller, tap)) return;
    final location = await controller.toLatLng(tap);
    if (gesture != _reshapeGesture) return;
    _reshapeAccepted = true;
    callback(
      RoutePreviewReshapeStart(
        point: GeoPoint(
          latitude: location.latitude,
          longitude: location.longitude,
        ),
        shapingPointIndex: shapeIndex,
        draggedPin: draggedPin,
      ),
    );
  }

  void _updateReshape(DragUpdateDetails details) {
    final gesture = _reshapeGesture;
    final update = ++_reshapeUpdate;
    _latestReshapePosition = details.localPosition;
    unawaited(_resolveReshapeUpdate(details.localPosition, gesture, update));
  }

  Future<void> _resolveReshapeUpdate(
    Offset localPosition,
    int gesture,
    int update,
  ) async {
    await _reshapeStartFuture;
    final controller = _controller;
    final callback = widget.onReshapeUpdate;
    if (!_reshapeAccepted ||
        controller == null ||
        callback == null ||
        gesture != _reshapeGesture ||
        update != _reshapeUpdate) {
      return;
    }
    final location = await controller.toLatLng(_platformPoint(localPosition));
    if (gesture != _reshapeGesture || update != _reshapeUpdate) return;
    callback(
      GeoPoint(latitude: location.latitude, longitude: location.longitude),
    );
  }

  void _endReshape() {
    final gesture = _reshapeGesture;
    final update = ++_reshapeUpdate;
    unawaited(_resolveReshapeEnd(gesture, update, _latestReshapePosition));
  }

  Future<void> _resolveReshapeEnd(
    int gesture,
    int update,
    Offset? localPosition,
  ) async {
    await _reshapeStartFuture;
    if (gesture != _reshapeGesture || !_reshapeAccepted) return;
    if (localPosition != null) {
      await _resolveReshapeUpdate(localPosition, gesture, update);
    }
    if (gesture != _reshapeGesture || update != _reshapeUpdate) return;
    _reshapeAccepted = false;
    _latestReshapePosition = null;
    widget.onReshapeEnd?.call();
  }

  Future<bool> _tapIsNearRoute(
    ml.MapLibreMapController controller,
    math.Point<double> tap,
  ) async {
    for (final path in widget.paths) {
      if (path.length < 2) continue;
      final screens = await controller.toScreenLocationBatch(
        path.map((point) => ml.LatLng(point.latitude, point.longitude)),
      );
      for (var index = 1; index < screens.length; index += 1) {
        if (_pointToSegmentDistance(tap, screens[index - 1], screens[index]) <=
            28 * _platformPixelScale) {
          return true;
        }
      }
    }
    return false;
  }

  Map<String, dynamic> _routeGeoJson(List<List<GeoPoint>> paths) => {
    'type': 'FeatureCollection',
    'features': [
      for (final path in paths)
        if (path.length >= 2)
          {
            'type': 'Feature',
            'properties': const <String, dynamic>{},
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                for (final point in path) [point.longitude, point.latitude],
              ],
            },
          },
    ],
  };

  Map<String, dynamic> _pinGeoJson() {
    final pins = widget.pins.isNotEmpty
        ? _visiblePins
        : switch (_points) {
            [] => const <RoutePreviewPin>[],
            [final point] => [RoutePreviewPin(point: point, kind: 'start')],
            final points => [
              RoutePreviewPin(point: points.first, kind: 'start'),
              RoutePreviewPin(point: points.last, kind: 'finish'),
            ],
          };
    return {
      'type': 'FeatureCollection',
      'features': [
        for (final pin in pins)
          {
            'type': 'Feature',
            'properties': {
              'kind': pin.kind,
              if (pin.id != null) 'id': pin.id,
              if (pin.label != null) 'label': pin.label,
            },
            'geometry': {
              'type': 'Point',
              'coordinates': [pin.point.longitude, pin.point.latitude],
            },
          },
      ],
    };
  }
}

/// A bearing-only update preserves the rider's chosen centre, zoom and tilt.
ml.CameraUpdate routePreviewNorthUpCameraUpdate() =>
    ml.CameraUpdate.bearingTo(0);

bool routePreviewNeedsInitialFit({
  required bool styleReady,
  required bool initialFitComplete,
}) => styleReady && !initialFitComplete;

bool routePreviewShouldCompleteInitialFit({required bool fitSucceeded}) =>
    fitSucceeded;

class _RouteComparisonLegend extends StatelessWidget {
  const _RouteComparisonLegend();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      key: Key('route-comparison-legend'),
      decoration: BoxDecoration(
        color: Color(0xE61A2029),
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RouteLegendRow(color: Color(0xFF3478F6), label: 'Navigable'),
            SizedBox(height: 4),
            _RouteLegendRow(color: Color(0xFFB8C0CC), label: 'Original'),
          ],
        ),
      ),
    ),
  );
}

class RoutePreviewZoomControls extends StatelessWidget {
  const RoutePreviewZoomControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xE61A2029),
    borderRadius: const BorderRadius.all(Radius.circular(18)),
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('route-preview-zoom-in'),
          tooltip: 'Zoom in',
          onPressed: onZoomIn,
          color: Colors.white,
          icon: const Icon(Icons.add),
        ),
        const SizedBox(width: 32, child: Divider(height: 1)),
        IconButton(
          key: const Key('route-preview-zoom-out'),
          tooltip: 'Zoom out',
          onPressed: onZoomOut,
          color: Colors.white,
          icon: const Icon(Icons.remove),
        ),
      ],
    ),
  );
}

class _RouteLegendRow extends StatelessWidget {
  const _RouteLegendRow({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 20, height: 3, color: color),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
    ],
  );
}

/// MapLibre Android reports and accepts native-view pixels, while Flutter
/// gestures arrive in logical pixels. iOS uses points for both. Comparing the
/// two coordinate spaces made every Android drag look far away from the route,
/// so reshaping never began on physical Android devices (#242).
@visibleForTesting
double previewPlatformPixelScale({
  required TargetPlatform platform,
  required double devicePixelRatio,
}) => platform == TargetPlatform.android ? devicePixelRatio : 1;

@visibleForTesting
double routePreviewZoomTarget({
  required double currentZoom,
  required double delta,
  required double maximumZoom,
}) => (currentZoom + delta).clamp(3.0, maximumZoom).toDouble();

double _screenDistance(math.Point<num> first, math.Point<num> second) {
  final dx = first.x - second.x;
  final dy = first.y - second.y;
  return math.sqrt(dx * dx + dy * dy);
}

double _pointToSegmentDistance(
  math.Point<num> point,
  math.Point<num> start,
  math.Point<num> end,
) {
  final dx = end.x - start.x;
  final dy = end.y - start.y;
  if (dx == 0 && dy == 0) return _screenDistance(point, start);
  final position =
      (((point.x - start.x) * dx + (point.y - start.y) * dy) /
              (dx * dx + dy * dy))
          .clamp(0.0, 1.0);
  return _screenDistance(
    point,
    math.Point(start.x + position * dx, start.y + position * dy),
  );
}

bool _samePreviewPaths(
  List<List<GeoPoint>> first,
  List<List<GeoPoint>> second,
) {
  if (first.length != second.length) return false;
  for (var pathIndex = 0; pathIndex < first.length; pathIndex += 1) {
    final firstPath = first[pathIndex];
    final secondPath = second[pathIndex];
    if (firstPath.length != secondPath.length) return false;
    for (var pointIndex = 0; pointIndex < firstPath.length; pointIndex += 1) {
      if (!_samePoint(firstPath[pointIndex], secondPath[pointIndex])) {
        return false;
      }
    }
  }
  return true;
}

bool _samePreviewAlternatives(
  List<RoutePreviewAlternativeLine> first,
  List<RoutePreviewAlternativeLine> second,
) {
  if (first.length != second.length) return false;
  for (var i = 0; i < first.length; i += 1) {
    if (first[i].id != second[i].id ||
        first[i].label != second[i].label ||
        first[i].selected != second[i].selected ||
        !_samePreviewPaths(first[i].paths, second[i].paths)) {
      return false;
    }
  }
  return true;
}

class _AlternativeMapCalloutPill extends StatelessWidget {
  const _AlternativeMapCalloutPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xF23478F6) : const Color(0xE6182029),
    elevation: selected ? 4 : 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: selected ? Colors.white : const Color(0xFF7A8A9E),
        width: selected ? 1.5 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: selected ? Colors.white : TecColors.text,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

bool _samePreviewPins(
  List<RoutePreviewPin> first,
  List<RoutePreviewPin> second,
) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index += 1) {
    if (first[index].kind != second[index].kind ||
        first[index].id != second[index].id ||
        first[index].label != second[index].label ||
        first[index].interactive != second[index].interactive ||
        first[index].includeInFraming != second[index].includeInFraming ||
        !_samePoint(first[index].point, second[index].point)) {
      return false;
    }
  }
  return true;
}

bool _samePoint(GeoPoint first, GeoPoint second) =>
    first.latitude == second.latitude && first.longitude == second.longitude;

@visibleForTesting
List<GeoPoint> routePreviewFramingPoints(
  List<List<GeoPoint>> paths,
  List<RoutePreviewPin> pins,
) => List.unmodifiable([
  ...paths.expand((path) => path),
  ...pins.where((pin) => pin.includeInFraming).map((pin) => pin.point),
]);

@visibleForTesting
ml.LatLngBounds routePreviewBounds(List<GeoPoint> points) {
  if (points.isEmpty) {
    throw ArgumentError.value(points, 'points', 'Must not be empty');
  }
  var south = points.first.latitude;
  var north = points.first.latitude;
  var west = points.first.longitude;
  var east = points.first.longitude;
  for (final point in points.skip(1)) {
    south = math.min(south, point.latitude);
    north = math.max(north, point.latitude);
    west = math.min(west, point.longitude);
    east = math.max(east, point.longitude);
  }
  return ml.LatLngBounds(
    southwest: ml.LatLng(south, west),
    northeast: ml.LatLng(north, east),
  );
}
