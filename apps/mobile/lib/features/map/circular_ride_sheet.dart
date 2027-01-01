import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/ride_plan.dart';
import '../../services/biker_place_catalogue.dart';
import '../../services/circular_ride_planner.dart';
import '../../services/road_routing.dart';
import '../../services/spontaneous_loop_presets.dart';
import 'place_search_sheet.dart';

class CircularRideSheet extends StatefulWidget {
  const CircularRideSheet({
    super.key,
    required this.start,
    required this.distanceUnit,
    this.initialRequest,
    this.personalHeatmapCells = const [],
    this.globalHeatmapCells = const [],
    this.searchService,
  });

  /// The rider's location: where the loop starts and finishes unless the rider
  /// chooses somewhere else. Null while no fix is known, which no longer stops
  /// a loop being planned from a chosen start (#847).
  final GeoPoint? start;
  final DistanceUnit distanceUnit;
  final CircularRideRequest? initialRequest;
  final List<CircularRideHeatCell> personalHeatmapCells;
  final List<CircularRideHeatCell> globalHeatmapCells;

  /// Lets the start be changed with the same submit-only search as the plan
  /// surface. Without it the loop starts where the rider is.
  final DestinationSearchService? searchService;

  static Future<CircularRideRequest?> show(
    BuildContext context, {
    required GeoPoint? start,
    required DistanceUnit distanceUnit,
    CircularRideRequest? initialRequest,
    List<CircularRideHeatCell> personalHeatmapCells = const [],
    List<CircularRideHeatCell> globalHeatmapCells = const [],
    DestinationSearchService? searchService,
  }) => showModalBottomSheet<CircularRideRequest>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => CircularRideSheet(
      start: start,
      distanceUnit: distanceUnit,
      initialRequest: initialRequest,
      personalHeatmapCells: personalHeatmapCells,
      globalHeatmapCells: globalHeatmapCells,
      searchService: searchService,
    ),
  );

  @override
  State<CircularRideSheet> createState() => _CircularRideSheetState();
}

class _CircularRideSheetState extends State<CircularRideSheet> {
  final _formKey = GlobalKey<FormState>();
  final _startKey = GlobalKey();
  final _distanceKey = GlobalKey();
  late final TextEditingController _distanceController;
  CircularRideDirection _direction = CircularRideDirection.north;
  RideDayLength _dayLength = RideDayLength.custom;
  RouteStyle _style = RouteStyle.flowing;
  Duration _fuelEvery = const Duration(hours: 2);
  Duration _comfortEvery = const Duration(minutes: 90);
  Duration _mealAfter = const Duration(hours: 3);
  CircularRideHeatmapPreference _heatmapPreference =
      CircularRideHeatmapPreference.none;
  bool _avoidMotorways = true;
  bool _avoidMajorRoads = false;
  SpontaneousLoopPlanSpec? _preset;
  bool _loadingCafe = false;

  /// Stops kept from the loop being edited, such as a preset's café, until an
  /// edit moves the loop away from them.
  List<CircularRideStop> _carriedStops = const [];

  static const _labels = {
    SpontaneousLoopPreset.quickTwisty1h: '1 hr twisty',
    SpontaneousLoopPreset.halfDay2h: '2 hr twisty',
    SpontaneousLoopPreset.viaBikerCafe: 'Via biker café',
    SpontaneousLoopPreset.exploreUnridden: 'Explore new roads',
  };

  /// A start the rider chose instead of their location. Null follows them.
  RidePlanPlace? _chosenStart;
  String? _startError;

  GeoPoint? get _start => _chosenStart?.point ?? widget.start;

  bool get _miles => widget.distanceUnit == DistanceUnit.miles;

  double get _unitMetres => _miles ? 1609.344 : 1000;

  /// The planner takes 8 to 800 km. In miles, the round numbers inside that.
  static const _plannerMetres = (min: 8000.0, max: 800000.0);
  ({int min, int max}) get _distanceLimits =>
      _miles ? (min: 5, max: 500) : (min: 8, max: 800);

  /// Whether the loop could lean on these roads from where it will start, which
  /// need not be where the rider is.
  bool _heatmapAvailable(List<CircularRideHeatCell> cells) =>
      circularRideHeatmapBiasAvailable(cells, start: _start);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialRequest;
    if (initial != null) {
      // Editing a loop keeps the start it was planned from, which may not be
      // where the rider is any more.
      final current = widget.start;
      if (current == null ||
          current.latitude != initial.start.latitude ||
          current.longitude != initial.start.longitude) {
        _chosenStart = RidePlanPlace(
          point: initial.start,
          label: 'The loop\'s start',
        );
      }
      _direction = initial.direction;
      _dayLength = initial.dayLength;
      _style = initial.preferences.style;
      _fuelEvery = initial.fuelEvery;
      _comfortEvery = initial.comfortEvery;
      _mealAfter = initial.mealAfter;
      _heatmapPreference = initial.heatmapPreference;
      _avoidMotorways = initial.preferences.avoidMotorways;
      _avoidMajorRoads = initial.preferences.avoidMajorRoads;
      // A half or full day has its stops suggested again when it is planned.
      if (initial.dayLength == RideDayLength.custom) {
        _carriedStops = initial.plannedStops;
      }
    }
    final distance = initial?.distanceMeters;
    _distanceController = TextEditingController(
      text: distance == null
          ? widget.distanceUnit == DistanceUnit.miles
                ? '80'
                : '130'
          : _formatDistance(distance / _unitMetres),
    );
  }

  static String _formatDistance(double value) {
    final fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  @override
  void dispose() {
    _distanceController.dispose();
    super.dispose();
  }

  Future<void> _selectPreset(SpontaneousLoopPreset preset) async {
    final start = _start;
    if (start == null) return;
    FocusScope.of(context).unfocus();
    BikerPlaceCatalogue? catalogue;
    if (preset == SpontaneousLoopPreset.viaBikerCafe) {
      setState(() => _loadingCafe = true);
      try {
        catalogue = await BikerPlaceCatalogue.shared();
      } catch (_) {
        catalogue = BikerPlaceCatalogue.empty;
      }
      if (!mounted || !_loadingCafe) return;
    }
    final spec = const SpontaneousLoopPresetBuilder().build(
      preset: preset,
      start: start,
      preferredDirection: _direction,
      bikerPlaceCatalogue: catalogue,
      riddenPoints: widget.personalHeatmapCells.map((cell) => cell.point),
    );
    final request = spec.request;
    setState(() {
      _loadingCafe = false;
      _preset = spec;
      _carriedStops = const [];
      _dayLength = request.dayLength;
      _distanceController.text = _formatDistance(
        request.distanceMeters / _unitMetres,
      );
      _direction = request.direction;
      _style = request.preferences.style;
      _avoidMotorways = request.preferences.avoidMotorways;
      _avoidMajorRoads = request.preferences.avoidMajorRoads;
      _heatmapPreference = request.heatmapPreference;
    });
  }

  void _clearPreset() {
    _loadingCafe = false;
    _preset = null;
    _carriedStops = const [];
  }

  Widget _presets() => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 640 ? 4 : 2;
      final width =
          (constraints.maxWidth - (columns - 1) * TecSize.gap) / columns;
      return Wrap(
        key: const Key('spontaneous-loop-presets'),
        spacing: TecSize.gap,
        runSpacing: TecSize.gap,
        children: [
          for (final entry in _labels.entries)
            SizedBox(
              width: width,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, TecSize.control),
                  padding: const EdgeInsets.symmetric(horizontal: TecSize.gap),
                  backgroundColor: _preset?.preset == entry.key
                      ? TecColors.text
                      : TecColors.surface3,
                  foregroundColor: _preset?.preset == entry.key
                      ? TecColors.background
                      : TecColors.text,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(TecRadius.control),
                  ),
                ),
                onPressed: _start == null || _loadingCafe
                    ? null
                    : () => _selectPreset(entry.key),
                child: Text(entry.value, textAlign: TextAlign.center),
              ),
            ),
        ],
      );
    },
  );

  /// Two rows of four, N to SE over S to NW, so every target is the same size
  /// and none is left alone on a line.
  Widget _compass() => Column(
    children: [
      for (final row in [
        CircularRideDirection.values.sublist(0, 4),
        CircularRideDirection.values.sublist(4),
      ]) ...[
        if (row.first != CircularRideDirection.values.first)
          const SizedBox(height: TecSize.gap),
        Row(
          children: [
            for (final direction in row) ...[
              if (direction != row.first) const SizedBox(width: TecSize.gap),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: TecSize.control),
                  child: ChoiceChip(
                    key: Key('circular-direction-${direction.label}'),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    labelPadding: EdgeInsets.zero,
                    label: SizedBox(
                      width: double.infinity,
                      child: Text(direction.label, textAlign: TextAlign.center),
                    ),
                    selected: _direction == direction,
                    onSelected: (_) => setState(() {
                      _clearPreset();
                      _direction = direction;
                    }),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    ],
  );

  String _summary(SpontaneousLoopPlanSpec spec) {
    final label = spec.preset == SpontaneousLoopPreset.viaBikerCafe
        ? spec.selectedCafe?.name ??
              'No café ${_miles ? '12–43 mi' : '20–70 km'} away'
        : _labels[spec.preset]!;
    final unit = _miles ? 'mi' : 'km';
    return '${_direction.label} · ${_distanceController.text} $unit · $label';
  }

  void _selectDayLength(RideDayLength? value) {
    if (value == null) return;
    setState(() {
      _clearPreset();
      _dayLength = value;
      if (value.duration != null) {
        final metres = dayRideDistanceMeters(value);
        _distanceController.text = (metres / _unitMetres).round().toString();
      }
    });
  }

  Future<void> _changeStart() async {
    final search = widget.searchService;
    if (search == null) return;
    final choice = await PlaceSearchSheet.show(
      context,
      searchService: search,
      title: 'Start and finish at',
      offerCurrentLocation: true,
      currentLocationKnown: widget.start != null,
      currentPoint: widget.start,
    );
    if (choice == null || !mounted) return;
    setState(() {
      _clearPreset();
      _chosenStart = switch (choice) {
        PlaceSearchCurrentLocation() => null,
        PlaceSearchPlace(:final place) => place,
      };
      _startError = null;
      // The new start may have none of the roads the choice was made for.
      final cells = switch (_heatmapPreference) {
        CircularRideHeatmapPreference.personal => widget.personalHeatmapCells,
        CircularRideHeatmapPreference.global => widget.globalHeatmapCells,
        CircularRideHeatmapPreference.none => null,
      };
      if (cells != null && !_heatmapAvailable(cells)) {
        _heatmapPreference = CircularRideHeatmapPreference.none;
      }
    });
  }

  /// The button is always on screen and what it is complaining about may not be.
  void _reveal(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: const Duration(milliseconds: 200),
      ),
    );
  }

  void _submit() {
    final start = _start;
    final formValid = _formKey.currentState!.validate();
    if (start == null) {
      setState(
        () => _startError = widget.searchService == null
            ? 'Enable location so the circular ride can start and finish here.'
            : 'Choose where the loop starts, or allow location access.',
      );
      _reveal(_startKey);
      return;
    }
    if (!formValid) {
      _reveal(_distanceKey);
      return;
    }
    final distance =
        double.parse(_distanceController.text.trim()) * _unitMetres;
    Navigator.of(context).pop(
      CircularRideRequest(
        start: start,
        distanceMeters:
            _preset?.request.distanceMeters ??
            // 500 mi is a little over the longest loop the planner takes.
            distance.clamp(_plannerMetres.min, _plannerMetres.max),
        plannedStops: _preset?.request.plannedStops ?? _carriedStops,
        direction: _direction,
        preferences: RoutePreferences(
          style: _style,
          avoidMotorways: _avoidMotorways,
          avoidMajorRoads: _avoidMajorRoads,
        ),
        dayLength: _dayLength,
        fuelEvery: _fuelEvery,
        comfortEvery: _comfortEvery,
        mealAfter: _mealAfter,
        heatmapPreference: _heatmapPreference,
        heatmapCells: switch (_heatmapPreference) {
          CircularRideHeatmapPreference.personal => widget.personalHeatmapCells,
          CircularRideHeatmapPreference.global => widget.globalHeatmapCells,
          CircularRideHeatmapPreference.none => const [],
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(child: _options(context)),
          // Pinned, with one name, so it is in the same place whatever has been
          // chosen above it.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, TecSize.gap, 20, 20),
            child: FilledButton.icon(
              key: const Key('generate-circular-ride'),
              onPressed: _loadingCafe ? null : _submit,
              icon: const Icon(Icons.route),
              label: const Text('Plan ride'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _options(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Create a circular ride',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: TecSize.gap),
          _presets(),
          if (_loadingCafe)
            const LinearProgressIndicator()
          else if (_preset case final spec?) ...[
            const SizedBox(height: TecSize.gap),
            Text(_summary(spec), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 8),
          KeyedSubtree(
            key: _startKey,
            child: ListTile(
              key: const Key('circular-ride-start'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _chosenStart == null ? Icons.my_location : Icons.trip_origin,
                color: const Color(0xFF68A9FF),
              ),
              title: Text(_chosenStart?.label ?? 'Your location'),
              subtitle: Text(
                _startError ??
                    (_start == null
                        ? 'Waiting for your location, or choose a start'
                        : 'Start and finish'),
                style: TextStyle(
                  color: _startError == null
                      ? TecColors.textMuted
                      : Theme.of(context).colorScheme.error,
                ),
              ),
              trailing: widget.searchService == null
                  ? null
                  : TextButton(
                      key: const Key('circular-ride-change-start'),
                      onPressed: _changeStart,
                      child: const Text('Change'),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<RideDayLength>(
            key: const Key('circular-day-length'),
            initialValue: _dayLength,
            decoration: const InputDecoration(labelText: 'Ride length'),
            items: [
              for (final value in RideDayLength.values)
                DropdownMenuItem(value: value, child: Text(value.label)),
            ],
            onChanged: _selectDayLength,
          ),
          const SizedBox(height: 12),
          KeyedSubtree(
            key: _distanceKey,
            child: TextFormField(
              key: const Key('circular-distance'),
              controller: _distanceController,
              onChanged: (_) => setState(_clearPreset),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Approximate total distance',
                suffixText: widget.distanceUnit == DistanceUnit.miles
                    ? 'mi'
                    : 'km',
              ),
              validator: (value) {
                final number = double.tryParse(value?.trim() ?? '');
                if (number == null) return 'Enter a distance.';
                final limits = _distanceLimits;
                if (number < limits.min || number > limits.max) {
                  final unit = _miles ? 'mi' : 'km';
                  return 'Choose between ${limits.min} $unit and '
                      '${limits.max} $unit.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 16),
          Text('Direction', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          _compass(),
          const SizedBox(height: 16),
          DropdownButtonFormField<RouteStyle>(
            key: const Key('circular-road-style'),
            initialValue: _style,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Road character'),
            items: [
              for (final style in RouteStyle.values)
                DropdownMenuItem(
                  value: style,
                  child: Text(
                    style == RouteStyle.quickest ? 'Direct' : style.label,
                  ),
                ),
            ],
            onChanged: (value) => setState(() {
              if (_preset?.selectedCafe == null && _carriedStops.isEmpty) {
                _clearPreset();
              }
              _style = value ?? _style;
            }),
          ),
          SwitchListTile(
            value: _avoidMotorways,
            contentPadding: EdgeInsets.zero,
            title: const Text('Avoid motorways'),
            onChanged: (value) => setState(() => _avoidMotorways = value),
          ),
          ExpansionTile(
            key: const Key('circular-road-options'),
            initiallyExpanded:
                _avoidMajorRoads ||
                _heatmapPreference != CircularRideHeatmapPreference.none,
            title: const Text('More road options'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            shape: const Border(),
            collapsedShape: const Border(),
            subtitle: Text(
              [
                if (_avoidMajorRoads) 'Quieter roads',
                if (_heatmapPreference ==
                    CircularRideHeatmapPreference.personal)
                  'My ridden roads',
                if (_heatmapPreference == CircularRideHeatmapPreference.global)
                  'Popular roads',
                if (!_avoidMajorRoads &&
                    _heatmapPreference == CircularRideHeatmapPreference.none)
                  'Quieter roads and road popularity',
              ].join(' · '),
            ),
            children: [
              const SizedBox(height: 8),
              DropdownButtonFormField<CircularRideHeatmapPreference>(
                key: const Key('circular-heatmap-preference'),
                initialValue: _heatmapPreference,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Road popularity'),
                items: [
                  const DropdownMenuItem(
                    value: CircularRideHeatmapPreference.none,
                    child: Text('Off'),
                  ),
                  DropdownMenuItem(
                    value: CircularRideHeatmapPreference.personal,
                    enabled: _heatmapAvailable(widget.personalHeatmapCells),
                    child: Text(
                      _heatmapAvailable(widget.personalHeatmapCells)
                          ? 'Prefer my ridden roads'
                          : 'My ridden roads · not enough coverage',
                    ),
                  ),
                  DropdownMenuItem(
                    value: CircularRideHeatmapPreference.global,
                    enabled: _heatmapAvailable(widget.globalHeatmapCells),
                    child: Text(
                      _heatmapAvailable(widget.globalHeatmapCells)
                          ? 'Prefer popular public roads'
                          : 'Popular public roads · not enough coverage',
                    ),
                  ),
                ],
                onChanged: (value) => setState(
                  () => _heatmapPreference =
                      value ?? CircularRideHeatmapPreference.none,
                ),
              ),
              SwitchListTile(
                value: _avoidMajorRoads,
                contentPadding: EdgeInsets.zero,
                title: const Text('Prefer quieter roads'),
                onChanged: (value) => setState(() => _avoidMajorRoads = value),
              ),
            ],
          ),
          if (_dayLength != RideDayLength.custom) ...[
            DropdownButtonFormField<Duration>(
              key: const Key('circular-fuel-frequency'),
              initialValue: _fuelEvery,
              decoration: const InputDecoration(labelText: 'Fuel about every'),
              items: _intervalItems,
              onChanged: (value) =>
                  setState(() => _fuelEvery = value ?? _fuelEvery),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Duration>(
              key: const Key('circular-comfort-frequency'),
              initialValue: _comfortEvery,
              decoration: const InputDecoration(
                labelText: 'Bathroom / comfort about every',
              ),
              items: _intervalItems,
              onChanged: (value) =>
                  setState(() => _comfortEvery = value ?? _comfortEvery),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Duration>(
              key: const Key('circular-meal-time'),
              initialValue: _mealAfter,
              decoration: const InputDecoration(
                labelText: 'Meal after about',
                helperText: 'A nearby biker café is preferred when available.',
              ),
              items: const [
                DropdownMenuItem(
                  value: Duration(hours: 2),
                  child: Text('2 hours'),
                ),
                DropdownMenuItem(
                  value: Duration(hours: 3),
                  child: Text('3 hours'),
                ),
                DropdownMenuItem(
                  value: Duration(hours: 4),
                  child: Text('4 hours'),
                ),
                DropdownMenuItem(
                  value: Duration(hours: 5),
                  child: Text('5 hours'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _mealAfter = value ?? _mealAfter),
            ),
          ],
        ],
      ),
    ),
  );

  static const _intervalItems = [
    DropdownMenuItem(value: Duration(hours: 1), child: Text('1 hour')),
    DropdownMenuItem(value: Duration(minutes: 90), child: Text('1½ hours')),
    DropdownMenuItem(value: Duration(hours: 2), child: Text('2 hours')),
    DropdownMenuItem(value: Duration(hours: 3), child: Text('3 hours')),
  ];
}
