import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/tec_theme.dart';
import '../../data/touring_trip_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/touring_trip.dart';
import '../map/club_gpx_share.dart';
import '../../services/measurement_formatter.dart';
import '../map/ride_library_browser.dart';
import '../settings/settings_group.dart';

/// Callback invoked when a rider chooses to load a specific day leg from a
/// multi-day [TouringTrip].
///
/// Return `true` when the day's route actually loaded, or `false` if loading
/// was cancelled or unavailable.
typedef TouringTripDayLoader =
    FutureOr<bool> Function(TouringTrip trip, TouringTripDay day);

/// Optional offline map downloader hook invoked per day leg with its corridor
/// geometry from [TouringTrip.batchOfflineCorridorPoints].
typedef TouringTripDayOfflineDownloader =
    Future<void> Function(
      TouringTrip trip,
      TouringTripDay day,
      List<GeoPoint> corridorPoints,
    );

/// Optional share seam for encoded [TouringTripBundle] JSON payloads.
typedef TouringTripBundleSharer =
    Future<void> Function(String bundleJson, TouringTrip trip);

/// Optional share seam for per-day mixed-device Club GPX 1.1 exports.
typedef TouringTripDayClubGpxSharer =
    Future<void> Function(
      String gpxXml,
      String fileName,
      TouringTrip trip,
      TouringTripDay day,
    );

enum _DayOfflineProgressState { idle, queued, downloading, ready }

class _DraftTripDay {
  const _DraftTripDay({
    required this.title,
    this.routeId,
    this.embeddedRoute,
    this.distanceMeters = 0,
    this.overnightStopName,
  });

  final String title;
  final String? routeId;
  final ImportedRoute? embeddedRoute;
  final double distanceMeters;
  final String? overnightStopName;
}

/// Obsidian bottom sheet for creating, inspecting, downloading offline maps
/// for, sharing, and importing multi-day [TouringTrip] itineraries.
class TouringTripsSheet extends StatefulWidget {
  const TouringTripsSheet({
    super.key,
    this.store,
    this.distanceUnit = DistanceUnit.kilometres,
    this.libraryEntries = const [],
    this.routesById = const {},
    this.onLoadDay,
    this.onDownloadDayOffline,
    this.onShareBundle,
    this.onShareDayClubGpx,
    this.clock,
    this.idFactory,
  });

  final TouringTripStore? store;
  final DistanceUnit distanceUnit;
  final List<RideLibraryEntry> libraryEntries;
  final Map<String, ImportedRoute> routesById;
  final TouringTripDayLoader? onLoadDay;
  final TouringTripDayOfflineDownloader? onDownloadDayOffline;
  final TouringTripBundleSharer? onShareBundle;
  final TouringTripDayClubGpxSharer? onShareDayClubGpx;
  final DateTime Function()? clock;
  final String Function()? idFactory;

  static Future<void> show(
    BuildContext context, {
    TouringTripStore? store,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    List<RideLibraryEntry> libraryEntries = const [],
    Map<String, ImportedRoute> routesById = const {},
    TouringTripDayLoader? onLoadDay,
    TouringTripDayOfflineDownloader? onDownloadDayOffline,
    TouringTripBundleSharer? onShareBundle,
    TouringTripDayClubGpxSharer? onShareDayClubGpx,
    DateTime Function()? clock,
    String Function()? idFactory,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: TecColors.surface1,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: TouringTripsSheet(
        store: store,
        distanceUnit: distanceUnit,
        libraryEntries: libraryEntries,
        routesById: routesById,
        onLoadDay: onLoadDay,
        onDownloadDayOffline: onDownloadDayOffline,
        onShareBundle: onShareBundle,
        onShareDayClubGpx: onShareDayClubGpx,
        clock: clock,
        idFactory: idFactory,
      ),
    ),
  );

  @override
  State<TouringTripsSheet> createState() => _TouringTripsSheetState();
}

class _TouringTripsSheetState extends State<TouringTripsSheet> {
  TouringTripStore? _store;
  List<TouringTrip> _trips = const [];
  bool _loading = true;
  String? _loadError;
  String? _expandedTripId;
  bool _creatingTrip = false;

  // Trip creator draft state.
  final _tripNameController = TextEditingController();
  final _tripNotesController = TextEditingController();
  final _customDayTitleController = TextEditingController();
  final _customDayOvernightController = TextEditingController();
  final _customDayDistanceController = TextEditingController();
  final List<_DraftTripDay> _draftDays = [];
  String? _createError;
  bool _savingTrip = false;

  // Per-trip offline download state.
  final Map<String, Map<int, _DayOfflineProgressState>> _offlineProgress = {};
  final Set<String> _downloadingTrips = {};
  final Map<String, String> _downloadStatusMessage = {};

  // Tracks the last loaded day per trip so we can prompt for the next leg.
  final Map<String, int> _loadedDayByTrip = {};

  int _idCounter = 0;

  DateTime _now() => (widget.clock ?? DateTime.now)().toUtc();

  String _nextId() {
    if (widget.idFactory case final factory?) return factory();
    _idCounter += 1;
    return 'trip-${_now().microsecondsSinceEpoch}-$_idCounter';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_initStoreAndLoad());
  }

  @override
  void dispose() {
    _tripNameController.dispose();
    _tripNotesController.dispose();
    _customDayTitleController.dispose();
    _customDayOvernightController.dispose();
    _customDayDistanceController.dispose();
    super.dispose();
  }

  Future<TouringTripStore> _ensureStore() async {
    final existing = _store ?? widget.store;
    if (existing != null) {
      _store = existing;
      return existing;
    }
    final opened = await TouringTripStore.openDefault(clock: widget.clock);
    _store = opened;
    return opened;
  }

  Future<void> _initStoreAndLoad() async {
    try {
      final store = await _ensureStore();
      final trips = await store.list();
      if (!mounted) return;
      setState(() {
        _trips = trips;
        _loading = false;
        _loadError = null;
        if (_expandedTripId == null && trips.length == 1) {
          _expandedTripId = trips.single.id;
        }
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not load touring trips: $error';
      });
    }
  }

  Map<String, ImportedRoute> get _effectiveRouteLookup {
    final lookup = <String, ImportedRoute>{...widget.routesById};
    final now = _now();
    for (final entry in widget.libraryEntries) {
      if (lookup.containsKey(entry.id)) continue;
      final nonEmptyPaths = entry.paths
          .where((points) => points.isNotEmpty)
          .toList(growable: false);
      if (nonEmptyPaths.isEmpty) continue;
      lookup[entry.id] = ImportedRoute(
        id: entry.id,
        name: entry.title,
        importedAt: now,
        sourceFileName: '${entry.id}.gpx',
        paths: [
          for (final points in nonEmptyPaths)
            RoutePath(kind: RoutePathKind.route, points: points),
        ],
        waypoints: [
          RouteWaypoint(point: nonEmptyPaths.first.first, name: 'Start'),
          RouteWaypoint(point: nonEmptyPaths.last.last, name: 'Finish'),
        ],
      );
    }
    return lookup;
  }

  void _startCreatingTrip() {
    setState(() {
      _creatingTrip = true;
      _createError = null;
      _tripNameController.clear();
      _tripNotesController.clear();
      _customDayTitleController.clear();
      _customDayOvernightController.clear();
      _customDayDistanceController.clear();
      _draftDays.clear();
    });
  }

  void _addLibraryEntryAsDay(RideLibraryEntry entry) {
    final route = _effectiveRouteLookup[entry.id];
    setState(() {
      _draftDays.add(
        _DraftTripDay(
          title: entry.title,
          routeId: entry.id,
          embeddedRoute: route,
          distanceMeters: entry.distanceMeters,
        ),
      );
      _createError = null;
    });
  }

  void _addCustomDay() {
    final title = _customDayTitleController.text.trim();
    if (title.isEmpty) {
      setState(() => _createError = 'Enter a day title before adding a leg.');
      return;
    }
    final overnight = _customDayOvernightController.text.trim();
    final distanceInput = double.tryParse(
      _customDayDistanceController.text.trim(),
    );
    final distanceMeters = distanceInput == null || distanceInput <= 0
        ? 0.0
        : widget.distanceUnit == DistanceUnit.miles
        ? distanceInput * 1609.344
        : distanceInput * 1000.0;
    setState(() {
      _draftDays.add(
        _DraftTripDay(
          title: title,
          distanceMeters: distanceMeters,
          overnightStopName: overnight.isEmpty ? null : overnight,
        ),
      );
      _customDayTitleController.clear();
      _customDayOvernightController.clear();
      _customDayDistanceController.clear();
      _createError = null;
    });
  }

  Future<void> _saveNewTrip() async {
    final name = _tripNameController.text.trim();
    if (name.isEmpty) {
      setState(() => _createError = 'Give your trip a name.');
      return;
    }
    if (_draftDays.isEmpty) {
      setState(() => _createError = 'Add at least one day to the trip.');
      return;
    }
    setState(() {
      _savingTrip = true;
      _createError = null;
    });
    try {
      final store = await _ensureStore();
      final now = _now();
      final trip = TouringTrip(
        id: _nextId(),
        name: name,
        notes: _tripNotesController.text.trim().isEmpty
            ? null
            : _tripNotesController.text.trim(),
        days: [
          for (var i = 0; i < _draftDays.length; i += 1)
            TouringTripDay(
              dayNumber: i + 1,
              title: _draftDays[i].title,
              routeId: _draftDays[i].routeId,
              embeddedRoute: _draftDays[i].embeddedRoute,
              distanceMeters: _draftDays[i].distanceMeters,
              overnightStopName: _draftDays[i].overnightStopName,
            ),
        ],
        createdAt: now,
        updatedAt: now,
      );
      await store.upsert(trip);
      final trips = await store.list();
      if (!mounted) return;
      setState(() {
        _trips = trips;
        _creatingTrip = false;
        _savingTrip = false;
        _expandedTripId = trip.id;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _savingTrip = false;
        _createError = 'Could not save trip: $error';
      });
    }
  }

  ImportedRoute? _resolveDayRoute(TouringTripDay day) {
    if (day.embeddedRoute != null) return day.embeddedRoute;
    final routeId = day.routeId;
    if (routeId == null) return null;
    return _effectiveRouteLookup[routeId];
  }

  bool _hasLoadableRoute(TouringTripDay day) {
    if (day.embeddedRoute != null) return true;
    final routeId = day.routeId;
    if (routeId == null) return false;
    return _effectiveRouteLookup.containsKey(routeId) ||
        widget.libraryEntries.any((entry) => entry.id == routeId);
  }

  Future<void> _exportDayClubGpx(
    TouringTrip trip,
    TouringTripDay day,
    ImportedRoute route,
  ) async {
    final namedRoute = day.title.trim().isEmpty
        ? route
        : route.withLibraryDetails(
            name: 'Day ${day.dayNumber} - ${day.title.trim()}',
          );
    final share = widget.onShareDayClubGpx;
    await shareClubGpxFile(
      context,
      route: namedRoute,
      onShareClubGpx: share == null
          ? null
          : (xml, name, _) => share(xml, name, trip, day),
    );
  }

  bool _canLoadDay(TouringTripDay day) =>
      widget.onLoadDay != null && _hasLoadableRoute(day);

  Future<void> _loadDay(TouringTrip trip, TouringTripDay day) async {
    final loader = widget.onLoadDay;
    if (loader == null || !_hasLoadableRoute(day)) return;
    final loaded = await loader(trip, day);
    if (!loaded || !mounted) return;
    setState(() {
      _loadedDayByTrip[trip.id] = day.dayNumber;
      _expandedTripId = trip.id;
    });
    final nextDay = trip.nextDayAfter(day.dayNumber);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          nextDay == null
              ? 'Loaded Day ${day.dayNumber}: ${day.title} (final leg).'
              : 'Loaded Day ${day.dayNumber}: ${day.title}. Next up: Day ${nextDay.dayNumber}.',
        ),
      ),
    );
  }

  Future<void> _downloadAllOfflineMaps(TouringTrip trip) async {
    if (_downloadingTrips.contains(trip.id)) return;
    final downloader = widget.onDownloadDayOffline;
    final lookup = _effectiveRouteLookup;
    final batchLegs = trip.batchOfflineCorridorPoints(routeLookup: lookup);
    if (downloader == null || batchLegs.isEmpty) {
      setState(() {
        _downloadStatusMessage[trip.id] = batchLegs.isEmpty
            ? 'Add a route to each day, then open it on the map to download its offline corridor.'
            : 'Open each day on the map to download its offline corridor on Wi-Fi.';
      });
      return;
    }
    final totalCorridorPoints = batchLegs.fold<int>(
      0,
      (sum, leg) => sum + leg.length,
    );

    final initialStates = <int, _DayOfflineProgressState>{
      for (final day in trip.days)
        day.dayNumber: day.offlineMapReady
            ? _DayOfflineProgressState.ready
            : _DayOfflineProgressState.queued,
    };

    setState(() {
      _downloadingTrips.add(trip.id);
      _offlineProgress[trip.id] = initialStates;
      _downloadStatusMessage[trip.id] =
          'Preparing ${trip.dayCount} ${trip.dayCount == 1 ? 'day' : 'days'} '
          '(${batchLegs.length} corridor ${batchLegs.length == 1 ? 'leg' : 'legs'}, '
          '$totalCorridorPoints points)…';
    });

    try {
      final store = await _ensureStore();
      TouringTrip currentTrip = trip;
      var downloadedDays = 0;
      var skippedDays = 0;
      for (var i = 0; i < trip.days.length; i += 1) {
        final day = trip.days[i];
        final fallbackRoute = day.routeId == null ? null : lookup[day.routeId!];
        final points = day.corridorPoints(fallbackRoute: fallbackRoute);
        if (points.isEmpty) {
          skippedDays += 1;
          if (!mounted) return;
          setState(() {
            _offlineProgress[trip.id]![day.dayNumber] =
                _DayOfflineProgressState.idle;
          });
          continue;
        }
        if (!mounted) return;
        setState(() {
          _offlineProgress[trip.id]![day.dayNumber] =
              _DayOfflineProgressState.downloading;
          _downloadStatusMessage[trip.id] =
              'Downloading Day ${day.dayNumber} of ${trip.dayCount}: ${day.title}…';
        });

        await downloader(currentTrip, day, points);

        final updated = await store.markDayOfflineReady(
          trip.id,
          day.dayNumber,
          true,
        );
        if (updated != null) {
          currentTrip = updated;
        }
        downloadedDays += 1;
        if (!mounted) return;
        setState(() {
          _offlineProgress[trip.id]![day.dayNumber] =
              _DayOfflineProgressState.ready;
          _trips = [
            for (final item in _trips)
              if (item.id == currentTrip.id) currentTrip else item,
          ];
        });
      }

      if (!mounted) return;
      setState(() {
        _downloadingTrips.remove(trip.id);
        _downloadStatusMessage[trip.id] = skippedDays == 0
            ? 'All ${trip.dayCount} ${trip.dayCount == 1 ? 'day' : 'days'} ready offline '
                  '($totalCorridorPoints corridor points).'
            : 'Downloaded $downloadedDays of ${trip.dayCount} '
                  '${trip.dayCount == 1 ? 'day' : 'days'} '
                  '($totalCorridorPoints corridor points). Add a route to '
                  'remaining days to download their offline corridors.';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _downloadingTrips.remove(trip.id);
        _downloadStatusMessage[trip.id] =
            'Offline download interrupted: $error';
      });
    }
  }

  Future<void> _shareWholeTrip(TouringTrip trip) async {
    final encoded = TouringTripBundle.encode(
      trip,
      routesById: _effectiveRouteLookup,
      exportedAt: _now(),
    );
    if (widget.onShareBundle case final sharer?) {
      await sharer(encoded, trip);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('Shared ${trip.name} trip bundle.')),
        );
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: encoded,
          subject: '${trip.name} · Tail End Charlie multi-day trip',
        ),
      );
    } on Object {
      await Clipboard.setData(ClipboardData(text: encoded));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Trip bundle copied to clipboard.')),
      );
    }
  }

  Future<void> _showImportDialog() async {
    final imported = await showDialog<TouringTrip>(
      context: context,
      builder: (_) => const _ImportTripBundleDialog(),
    );
    if (imported == null || !mounted) return;
    final store = await _ensureStore();
    final stamped = imported.copyWith(updatedAt: _now());
    await store.upsert(stamped);
    final trips = await store.list();
    if (!mounted) return;
    setState(() {
      _trips = trips;
      _expandedTripId = stamped.id;
      _creatingTrip = false;
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          'Imported ${imported.name} (${imported.dayCount} '
          '${imported.dayCount == 1 ? 'day' : 'days'}).',
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTrip(TouringTrip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "${trip.name}"?'),
        content: const Text(
          'This removes the multi-day trip itinerary from this phone. '
          'Routes saved in your Ride library are not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: Key('touring-trip-confirm-delete-${trip.id}'),
            style: FilledButton.styleFrom(
              backgroundColor: TecColors.danger,
              foregroundColor: TecColors.onDanger,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _deleteTrip(trip);
  }

  Future<void> _deleteTrip(TouringTrip trip) async {
    final store = await _ensureStore();
    await store.delete(trip.id);
    final trips = await store.list();
    if (!mounted) return;
    setState(() {
      _trips = trips;
      if (_expandedTripId == trip.id) _expandedTripId = null;
    });
  }

  String _tripSummaryLine(TouringTrip trip) {
    final formatter = MeasurementFormatter(widget.distanceUnit);
    final dayLabel = trip.dayCount == 1 ? '1 day' : '${trip.dayCount} days';
    if (trip.totalDistanceMeters <= 0) return dayLabel;
    return '$dayLabel · ${formatter.distance(trip.totalDistanceMeters)}';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Column(
        key: const Key('touring-trips-sheet'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _creatingTrip
                            ? 'New multi-day trip'
                            : 'Multi-day trips',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _creatingTrip
                            ? 'Group routes into sequential riding days.'
                            : 'Plan tours, pre-download corridors, and share bundles.',
                        style: const TextStyle(color: TecColors.textMuted),
                      ),
                    ],
                  ),
                ),
                if (_creatingTrip)
                  TextButton(
                    onPressed: () => setState(() => _creatingTrip = false),
                    child: const Text('Back'),
                  ),
              ],
            ),
          ),
          if (!_creatingTrip)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: TecSize.control,
                      child: FilledButton.icon(
                        key: const Key('touring-trip-create-button'),
                        onPressed: _startCreatingTrip,
                        icon: const Icon(Icons.add),
                        label: const Text('New trip'),
                      ),
                    ),
                  ),
                  const SizedBox(width: TecSize.gap),
                  Expanded(
                    child: SizedBox(
                      height: TecSize.control,
                      child: OutlinedButton.icon(
                        key: const Key('touring-trip-import-button'),
                        onPressed: _showImportDialog,
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Import bundle'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _creatingTrip
                ? _buildCreateTripForm(bottomInset)
                : _buildTripsList(bottomInset),
          ),
        ],
      ),
    );
  }

  Widget _buildTripsList(double bottomInset) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _loadError!,
            style: const TextStyle(color: TecColors.dangerText),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (_trips.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: TecColors.surface2,
              borderRadius: BorderRadius.circular(TecRadius.card),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.luggage_outlined, color: TecColors.brand, size: 28),
                SizedBox(height: 12),
                Text(
                  'No multi-day trips yet',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Bundle your Day 1, Day 2, and Day 3 routes together so the '
                  'whole group can pre-download offline maps on Wi-Fi and load '
                  'each morning\'s leg in one tap.',
                  style: TextStyle(color: TecColors.textMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      itemCount: _trips.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildTripCard(_trips[index]),
    );
  }

  Widget _buildTripCard(TouringTrip trip) {
    final expanded = _expandedTripId == trip.id;
    final downloading = _downloadingTrips.contains(trip.id);
    final progressMap = _offlineProgress[trip.id] ?? const {};
    final statusMsg = _downloadStatusMessage[trip.id];
    final loadedDayNumber = _loadedDayByTrip[trip.id];
    final nextDay = loadedDayNumber == null
        ? null
        : trip.nextDayAfter(loadedDayNumber);
    final readyCount = trip.days
        .where(
          (day) =>
              day.offlineMapReady ||
              progressMap[day.dayNumber] == _DayOfflineProgressState.ready,
        )
        .length;
    final progressFraction = trip.dayCount == 0
        ? 0.0
        : readyCount / trip.dayCount;
    final batchLegs = trip.batchOfflineCorridorPoints(
      routeLookup: _effectiveRouteLookup,
    );
    final canDownloadOffline =
        widget.onDownloadDayOffline != null && batchLegs.isNotEmpty;

    return Container(
      key: Key('touring-trip-card-${trip.id}'),
      decoration: BoxDecoration(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: Key('touring-trip-toggle-${trip.id}'),
            borderRadius: BorderRadius.circular(TecRadius.card),
            onTap: () =>
                setState(() => _expandedTripId = expanded ? null : trip.id),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: TecColors.surface3,
                      borderRadius: BorderRadius.circular(TecRadius.control),
                    ),
                    child: const Icon(
                      Icons.map_outlined,
                      color: TecColors.brand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: TecColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _tripSummaryLine(trip),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TecColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              trip.allDaysOfflineReady
                                  ? Icons.offline_pin
                                  : Icons.cloud_download_outlined,
                              size: 15,
                              color: trip.allDaysOfflineReady
                                  ? TecColors.ok
                                  : TecColors.textMuted,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                trip.allDaysOfflineReady
                                    ? 'All ${trip.dayCount} days offline ready'
                                    : '$readyCount/${trip.dayCount} days offline ready',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: trip.allDaysOfflineReady
                                      ? TecColors.ok
                                      : TecColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: TecColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, color: TecColors.hairline),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (trip.notes case final notes?) ...[
                    Text(
                      notes,
                      style: const TextStyle(
                        color: TecColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (nextDay != null) ...[
                    Container(
                      key: Key('touring-trip-next-day-prompt-${trip.id}'),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: TecColors.surface3,
                        borderRadius: BorderRadius.circular(TecRadius.control),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Finished Day $loadedDayNumber? Ready for Day ${nextDay.dayNumber}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: TecColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nextDay.title,
                            style: const TextStyle(color: TecColors.textMuted),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: TecSize.control,
                            child: FilledButton.icon(
                              key: Key('touring-trip-load-next-day-${trip.id}'),
                              onPressed: _canLoadDay(nextDay)
                                  ? () => unawaited(_loadDay(trip, nextDay))
                                  : null,
                              icon: const Icon(Icons.play_arrow_outlined),
                              label: Text('Load Day ${nextDay.dayNumber}'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(
                    height: TecSize.control,
                    child: FilledButton.icon(
                      key: Key('touring-trip-download-all-${trip.id}'),
                      onPressed: downloading || !canDownloadOffline
                          ? null
                          : () => unawaited(_downloadAllOfflineMaps(trip)),
                      icon: downloading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_for_offline_outlined),
                      label: Text(
                        downloading
                            ? 'Downloading offline maps…'
                            : 'Download all offline maps',
                      ),
                    ),
                  ),
                  if (!canDownloadOffline && !downloading && statusMsg == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        batchLegs.isEmpty
                            ? 'Add a route to each day, then open it on the map to download its offline corridor.'
                            : 'Open each day on the map to download its offline corridor on Wi-Fi.',
                        key: Key('touring-trip-offline-helper-${trip.id}'),
                        style: const TextStyle(
                          color: TecColors.textMuted,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ),
                  if (downloading || statusMsg != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(TecRadius.chip),
                      child: LinearProgressIndicator(
                        value: progressFraction,
                        minHeight: 6,
                        backgroundColor: TecColors.surface3,
                        color: TecColors.ok,
                      ),
                    ),
                    if (statusMsg != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        statusMsg,
                        key: Key('touring-trip-offline-status-${trip.id}'),
                        style: const TextStyle(
                          color: TecColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: TecSize.gap),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: TecSize.control,
                          child: OutlinedButton.icon(
                            key: Key('touring-trip-share-${trip.id}'),
                            onPressed: () => unawaited(_shareWholeTrip(trip)),
                            icon: const Icon(Icons.ios_share),
                            label: const Text('Share whole trip'),
                          ),
                        ),
                      ),
                      const SizedBox(width: TecSize.gap),
                      Tooltip(
                        message: 'Delete trip',
                        child: Semantics(
                          button: true,
                          label: 'Delete trip',
                          child: SizedBox(
                            height: TecSize.control,
                            child: OutlinedButton(
                              key: Key('touring-trip-delete-${trip.id}'),
                              onPressed: () =>
                                  unawaited(_confirmDeleteTrip(trip)),
                              child: const Icon(
                                Icons.delete_outline,
                                color: TecColors.dangerText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SettingsGroupTitle('Day itinerary'),
                  for (final day in trip.days) ...[
                    _buildDayCard(
                      trip,
                      day,
                      progressMap[day.dayNumber] ??
                          (day.offlineMapReady
                              ? _DayOfflineProgressState.ready
                              : _DayOfflineProgressState.idle),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayCard(
    TouringTrip trip,
    TouringTripDay day,
    _DayOfflineProgressState offlineState,
  ) {
    final formatter = MeasurementFormatter(widget.distanceUnit);
    final isReady =
        day.offlineMapReady || offlineState == _DayOfflineProgressState.ready;
    final isDownloading = offlineState == _DayOfflineProgressState.downloading;
    final dayRoute = _resolveDayRoute(day);
    final hasRoute = _hasLoadableRoute(day);
    final canLoad = _canLoadDay(day);

    return Container(
      key: Key('touring-trip-day-${trip.id}-${day.dayNumber}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TecColors.surface1,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: TecColors.surface3,
                  borderRadius: BorderRadius.circular(TecRadius.chip),
                ),
                child: Text(
                  'Day ${day.dayNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: TecColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  day.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildOfflineDayBadge(
                isReady: isReady,
                isDownloading: isDownloading,
                isQueued: offlineState == _DayOfflineProgressState.queued,
              ),
              if (day.distanceMeters > 0)
                Text(
                  formatter.distance(day.distanceMeters),
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              if (day.startName != null && day.endName != null)
                Text(
                  '${day.startName} → ${day.endName}',
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              if (day.overnightStopName case final overnight?)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.hotel_outlined,
                      size: 14,
                      color: TecColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        overnight,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TecColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: TecSize.control,
                  child: OutlinedButton.icon(
                    key: Key(
                      'touring-trip-load-day-${trip.id}-${day.dayNumber}',
                    ),
                    onPressed: canLoad
                        ? () => unawaited(_loadDay(trip, day))
                        : null,
                    icon: const Icon(Icons.navigation_outlined),
                    label: const Text('Load day'),
                  ),
                ),
              ),
              if (dayRoute != null) ...[
                const SizedBox(width: TecSize.gap),
                Tooltip(
                  message: 'Export Club GPX (Garmin / TomTom)',
                  child: SizedBox(
                    height: TecSize.control,
                    child: OutlinedButton.icon(
                      key: Key(
                        'touring-trip-club-gpx-${trip.id}-${day.dayNumber}',
                      ),
                      onPressed: () =>
                          unawaited(_exportDayClubGpx(trip, day, dayRoute)),
                      icon: const Icon(Icons.ios_share_outlined, size: 18),
                      label: const Text('Club GPX'),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (!canLoad) ...[
            const SizedBox(height: 6),
            Text(
              hasRoute
                  ? 'Open from the Ride library to load this day'
                  : 'Link a route to load this day',
              key: Key(
                'touring-trip-load-day-helper-${trip.id}-${day.dayNumber}',
              ),
              style: const TextStyle(color: TecColors.textMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOfflineDayBadge({
    required bool isReady,
    required bool isDownloading,
    required bool isQueued,
  }) {
    final (IconData icon, String label, Color color) = isReady
        ? (Icons.offline_pin, 'Offline ready', TecColors.ok)
        : isDownloading
        ? (Icons.downloading, 'Downloading…', TecColors.navigation)
        : isQueued
        ? (Icons.schedule, 'Queued', TecColors.caution)
        : (Icons.cloud_off_outlined, 'Online only', TecColors.textMuted);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildCreateTripForm(double bottomInset) {
    final unit = widget.distanceUnit == DistanceUnit.miles ? 'mi' : 'km';
    final formatter = MeasurementFormatter(widget.distanceUnit);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
      children: [
        SettingsGroup(
          title: 'Trip details',
          surfaceColor: TecColors.surface2,
          children: [
            TextField(
              key: const Key('touring-trip-name-field'),
              controller: _tripNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Trip name',
                hintText: 'e.g. Wales Weekend',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('touring-trip-notes-field'),
              controller: _tripNotesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Ferry times, hotel check-in, gear notes…',
              ),
            ),
          ],
        ),
        if (widget.libraryEntries.isNotEmpty)
          SettingsGroup(
            title: 'Add days from Ride library',
            surfaceColor: TecColors.surface2,
            children: [
              for (final entry in widget.libraryEntries)
                ListTile(
                  key: Key('touring-trip-pick-library-${entry.id}'),
                  leading: const Icon(Icons.route, color: TecColors.brand),
                  title: Text(entry.title),
                  subtitle: Text(
                    '${formatter.distance(entry.distanceMeters)} · ${entry.locationLabel}',
                    style: const TextStyle(color: TecColors.textMuted),
                  ),
                  trailing: const Icon(Icons.add_circle_outline),
                  onTap: () => _addLibraryEntryAsDay(entry),
                ),
            ],
          ),
        SettingsGroup(
          title: 'Add a custom day',
          surfaceColor: TecColors.surface2,
          children: [
            TextField(
              key: const Key('touring-trip-custom-day-title'),
              controller: _customDayTitleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Day title',
                hintText: 'e.g. Bristol to Brecon Beacons',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('touring-trip-custom-day-overnight'),
                    controller: _customDayOvernightController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Overnight stop (optional)',
                      hintText: 'Hotel or town',
                    ),
                  ),
                ),
                const SizedBox(width: TecSize.gap),
                SizedBox(
                  width: 112,
                  child: TextField(
                    key: const Key('touring-trip-custom-day-distance'),
                    controller: _customDayDistanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: 'Dist ($unit)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: TecSize.control,
              child: OutlinedButton.icon(
                key: const Key('touring-trip-add-custom-day'),
                onPressed: _addCustomDay,
                icon: const Icon(Icons.add),
                label: const Text('Add day leg'),
              ),
            ),
          ],
        ),
        if (_draftDays.isNotEmpty)
          SettingsGroup(
            title: 'Planned legs (${_draftDays.length})',
            surfaceColor: TecColors.surface2,
            children: [
              for (var i = 0; i < _draftDays.length; i += 1)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: TecColors.surface3,
                    foregroundColor: TecColors.brand,
                    child: Text('${i + 1}'),
                  ),
                  title: Text(_draftDays[i].title),
                  subtitle: Text(
                    [
                      if (_draftDays[i].distanceMeters > 0)
                        formatter.distance(_draftDays[i].distanceMeters),
                      if (_draftDays[i].overnightStopName != null)
                        'Stay: ${_draftDays[i].overnightStopName}',
                    ].join(' · '),
                    style: const TextStyle(color: TecColors.textMuted),
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove leg',
                    icon: const Icon(Icons.close, color: TecColors.textMuted),
                    onPressed: () => setState(() => _draftDays.removeAt(i)),
                  ),
                ),
            ],
          ),
        if (_createError != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _createError!,
              key: const Key('touring-trip-create-error'),
              style: const TextStyle(color: TecColors.dangerText),
            ),
          ),
        ],
        SizedBox(
          height: TecSize.control,
          child: FilledButton.icon(
            key: const Key('touring-trip-save-button'),
            onPressed: _savingTrip ? null : () => unawaited(_saveNewTrip()),
            icon: _savingTrip
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: const Text('Save trip'),
          ),
        ),
      ],
    );
  }
}

class _ImportTripBundleDialog extends StatefulWidget {
  const _ImportTripBundleDialog();

  @override
  State<_ImportTripBundleDialog> createState() =>
      _ImportTripBundleDialogState();
}

class _ImportTripBundleDialogState extends State<_ImportTripBundleDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Import trip bundle'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Paste a shared Tail End Charlie multi-day trip bundle to add '
            'every day and embedded route to your library.',
            style: TextStyle(color: TecColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('touring-trip-import-field'),
            controller: _controller,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Paste shared trip text here',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                final text = data?.text;
                if (!mounted) return;
                if (text != null && text.isNotEmpty) {
                  _controller.text = text;
                  setState(() => _error = null);
                }
              },
              icon: const Icon(Icons.content_paste_outlined, size: 18),
              label: const Text('Paste from clipboard'),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              key: const Key('touring-trip-import-error'),
              style: const TextStyle(color: TecColors.dangerText),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('touring-trip-import-confirm'),
        onPressed: () {
          final raw = _controller.text.trim();
          if (raw.isEmpty) {
            setState(() => _error = 'Paste a trip bundle first.');
            return;
          }
          try {
            final bundle = TouringTripBundle.decode(raw);
            Navigator.pop(context, bundle.trip);
          } on FormatException catch (e) {
            setState(() => _error = e.message);
          } on Object catch (e) {
            setState(() => _error = 'Invalid trip bundle: $e');
          }
        },
        child: const Text('Import trip'),
      ),
    ],
  );
}
