import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/tec_theme.dart';
import '../../domain/completed_ride.dart';
import '../../domain/distance_unit.dart';
import '../../domain/imported_route.dart';
import '../../domain/tour_journal.dart';
import '../../domain/touring_trip.dart';
import '../../services/measurement_formatter.dart';
import '../../services/tour_recap_builder.dart';
import '../settings/settings_group.dart';

/// Optional share seam for the privacy-safe [TourRecap.shareableSummaryText].
typedef TourRecapTextSharer = Future<void> Function(String summaryText);

/// Obsidian sheet showing a ride or tour's [TourRecap] card alongside private,
/// on-device geotagged [TourJournalEntry] notes and stop pins.
class TourJournalSheet extends StatefulWidget {
  const TourJournalSheet({
    super.key,
    required this.title,
    this.rideId,
    this.tripId,
    this.rides = const [],
    this.trip,
    this.distanceUnit = DistanceUnit.kilometres,
    this.store,
    this.defaultPoint,
    this.additionalCountries = const [],
    this.onShareRecap,
    this.clock,
    this.idFactory,
  });

  final String title;
  final String? rideId;
  final String? tripId;
  final List<CompletedRide> rides;
  final TouringTrip? trip;
  final DistanceUnit distanceUnit;
  final TourJournalStore? store;
  final GeoPoint? defaultPoint;
  final List<String> additionalCountries;
  final TourRecapTextSharer? onShareRecap;
  final DateTime Function()? clock;
  final String Function()? idFactory;

  static const List<String> suggestedTags = [
    'café',
    'pass',
    'viewpoint',
    'fuel',
    'hotel',
    'scenic',
  ];

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? rideId,
    String? tripId,
    List<CompletedRide> rides = const [],
    TouringTrip? trip,
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    TourJournalStore? store,
    GeoPoint? defaultPoint,
    List<String> additionalCountries = const [],
    TourRecapTextSharer? onShareRecap,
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
      child: TourJournalSheet(
        title: title,
        rideId: rideId,
        tripId: tripId,
        rides: rides,
        trip: trip,
        distanceUnit: distanceUnit,
        store: store,
        defaultPoint: defaultPoint,
        additionalCountries: additionalCountries,
        onShareRecap: onShareRecap,
        clock: clock,
        idFactory: idFactory,
      ),
    ),
  );

  @override
  State<TourJournalSheet> createState() => _TourJournalSheetState();
}

class _TourJournalSheetState extends State<TourJournalSheet> {
  static const double _metersToFeet = 3.280839895;

  TourJournalStore? _store;
  List<TourJournalEntry> _entries = const [];
  bool _loading = true;
  String? _loadError;
  bool _savingPin = false;
  bool _showCoordinates = false;
  String? _formError;

  final _noteController = TextEditingController();
  final _countryController = TextEditingController();
  final _elevationController = TextEditingController();
  late final TextEditingController _latController;
  late final TextEditingController _lonController;
  final Set<String> _selectedTags = {};
  int _idCounter = 0;

  DateTime _now() => (widget.clock ?? DateTime.now)().toUtc();

  String _nextId() {
    if (widget.idFactory case final factory?) return factory();
    _idCounter += 1;
    return 'journal-${_now().microsecondsSinceEpoch}-$_idCounter';
  }

  GeoPoint _initialCoordinates() {
    if (widget.defaultPoint case final point?) return point;
    for (final ride in widget.rides) {
      final route = ride.traveledRoute ?? ride.plannedRoute;
      if (route == null) continue;
      for (final path in route.paths) {
        if (path.points.isNotEmpty) return path.points.last;
      }
    }
    return const GeoPoint(latitude: 0, longitude: 0);
  }

  @override
  void initState() {
    super.initState();
    final initial = _initialCoordinates();
    _latController = TextEditingController(
      text: initial.latitude.toStringAsFixed(5),
    );
    _lonController = TextEditingController(
      text: initial.longitude.toStringAsFixed(5),
    );
    unawaited(_loadEntries());
  }

  @override
  void dispose() {
    _noteController.dispose();
    _countryController.dispose();
    _elevationController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  Future<TourJournalStore> _ensureStore() async {
    final existing = _store ?? widget.store;
    if (existing != null) {
      _store = existing;
      return existing;
    }
    final opened = await TourJournalStore.openDefault();
    _store = opened;
    return opened;
  }

  Future<void> _loadEntries() async {
    try {
      final store = await _ensureStore();
      final entries = await _queryEntries(store);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
        _loadError = null;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not load journal pins: $error';
      });
    }
  }

  Future<List<TourJournalEntry>> _queryEntries(TourJournalStore store) {
    if (widget.tripId case final tripId?) {
      return store.listForTrip(tripId);
    }
    if (widget.rideId case final rideId?) {
      return store.listForRide(rideId);
    }
    return store.listAll();
  }

  TourRecap get _recap => TourRecapBuilder.build(
    title: widget.title,
    rides: widget.rides,
    trip: widget.trip,
    journalEntries: _entries,
    additionalCountries: widget.additionalCountries,
    distanceUnit: widget.distanceUnit,
  );

  Future<void> _shareRecap(TourRecap recap) async {
    // Strictly privacy-safe summary text built by TourRecapBuilder: local photo
    // paths on TourJournalEntry are never included or uploaded.
    final summary = recap.shareableSummaryText;
    if (widget.onShareRecap case final sharer?) {
      await sharer(summary);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Tour recap ready to share.')),
        );
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(text: summary, subject: recap.title),
      );
    } on Object {
      await Clipboard.setData(ClipboardData(text: summary));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Tour recap copied to clipboard.')),
      );
    }
  }

  Future<void> _addPin() async {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(() => _formError = 'Write a short note for this stop pin.');
      return;
    }
    final lat = double.tryParse(_latController.text.trim());
    final lon = double.tryParse(_lonController.text.trim());
    if (lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      setState(() => _formError = 'Enter valid latitude and longitude values.');
      return;
    }
    final elevationText = _elevationController.text.trim();
    double? elevationMeters;
    if (elevationText.isNotEmpty) {
      final parsedElevation = double.tryParse(elevationText);
      if (parsedElevation == null || !parsedElevation.isFinite) {
        setState(() => _formError = 'Enter a valid elevation value.');
        return;
      }
      elevationMeters = widget.distanceUnit == DistanceUnit.miles
          ? parsedElevation / _metersToFeet
          : parsedElevation;
    }
    final country = _countryController.text.trim();

    setState(() {
      _savingPin = true;
      _formError = null;
    });

    try {
      final store = await _ensureStore();
      final entry = TourJournalEntry(
        id: _nextId(),
        rideId: widget.rideId,
        tripId: widget.tripId,
        timestampUtc: _now(),
        point: GeoPoint(
          latitude: lat,
          longitude: lon,
          elevationMeters: elevationMeters,
        ),
        note: note,
        elevationMeters: elevationMeters,
        countryCode: country.isEmpty ? null : country,
        tags: _selectedTags.toList(growable: false),
      );
      await store.upsert(entry);
      final updated = await _queryEntries(store);
      if (!mounted) return;
      setState(() {
        _entries = updated;
        _savingPin = false;
        _noteController.clear();
        _countryController.clear();
        _elevationController.clear();
        _selectedTags.clear();
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _savingPin = false;
        _formError = 'Could not save journal pin: $error';
      });
    }
  }

  Future<void> _deletePin(TourJournalEntry entry) async {
    final store = await _ensureStore();
    await store.delete(entry.id);
    final updated = await _queryEntries(store);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  static String _formatDuration(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  static String _formatTimestamp(DateTime utc) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
        '${two(utc.hour)}:${two(utc.minute)} UTC';
  }

  String _formatElevation(double? meters) {
    if (meters == null) return '—';
    return switch (widget.distanceUnit) {
      DistanceUnit.miles => '${(meters * _metersToFeet).round()} ft',
      DistanceUnit.kilometres => '${meters.round()} m',
    };
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final recap = _recap;
    final formatter = MeasurementFormatter(recap.distanceUnit);

    return SafeArea(
      top: false,
      child: Column(
        key: const Key('tour-journal-sheet'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tour journal & recap',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  recap.title,
                  style: const TextStyle(color: TecColors.textMuted),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + bottomInset),
                    children: [
                      if (_loadError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _loadError!,
                            style: const TextStyle(color: TecColors.dangerText),
                          ),
                        ),
                      _buildRecapCard(recap, formatter),
                      const SizedBox(height: 20),
                      SettingsGroup(
                        title: 'Journal pins (${_entries.length})',
                        surfaceColor: TecColors.surface2,
                        children: [
                          if (_entries.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No stop pins yet. Add café stops, passes, or '
                                'viewpoints below — photos stay strictly on this '
                                'device.',
                                style: TextStyle(
                                  color: TecColors.textMuted,
                                  height: 1.4,
                                ),
                              ),
                            )
                          else
                            for (var i = 0; i < _entries.length; i += 1) ...[
                              _buildJournalEntryTile(_entries[i]),
                              if (i < _entries.length - 1)
                                const Divider(height: 20),
                            ],
                        ],
                      ),
                      _buildAddPinForm(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecapCard(TourRecap recap, MeasurementFormatter formatter) {
    final stats = [
      (label: 'Distance', value: formatter.distance(recap.totalDistanceMeters)),
      (label: 'Moving time', value: _formatDuration(recap.movingDuration)),
      (
        label: 'Countries',
        value: recap.countriesCrossed.isEmpty
            ? '—'
            : recap.countriesCrossed.join(' → '),
      ),
      (
        label: 'Highest point',
        value: _formatElevation(recap.highestElevationMeters),
      ),
      (label: 'Hairpins', value: '${recap.hairpinCount}'),
      (label: 'Journal pins', value: '${recap.journalEntryCount}'),
    ];
    return Container(
      key: const Key('tour-recap-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                color: TecColors.brand,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tour recap',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final columns = constraints.maxWidth >= 460 ? 3 : 2;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final stat in stats)
                    SizedBox(
                      width: tileWidth,
                      child: _RecapStatTile(
                        label: stat.label,
                        value: stat.value,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: TecSize.control,
            child: FilledButton.icon(
              key: const Key('tour-journal-share-recap-button'),
              onPressed: () => unawaited(_shareRecap(recap)),
              icon: const Icon(Icons.ios_share),
              label: const Text('Share recap'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Shares summary stats only — local photo attachments stay private on '
            'your phone.',
            style: TextStyle(color: TecColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildJournalEntryTile(TourJournalEntry entry) => Column(
    key: Key('tour-journal-entry-${entry.id}'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.push_pin_outlined,
              size: 18,
              color: TecColors.brand,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.note,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: TecColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatTimestamp(entry.timestampUtc)} · '
                  '${entry.point.latitude.toStringAsFixed(4)}, '
                  '${entry.point.longitude.toStringAsFixed(4)}'
                  '${entry.countryCode != null ? ' · ${entry.countryCode}' : ''}'
                  '${entry.elevationMeters != null ? ' · ${_formatElevation(entry.elevationMeters)}' : ''}',
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                if (entry.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in entry.tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: TecColors.surface3,
                            borderRadius: BorderRadius.circular(TecRadius.chip),
                          ),
                          child: Text(
                            '#$tag',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: TecColors.text,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (entry.hasLocalPhoto) ...[
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: TecColors.ok),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Local photo linked (device only)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: TecColors.ok,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove pin',
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: TecColors.textMuted,
            ),
            onPressed: () => unawaited(_deletePin(entry)),
          ),
        ],
      ),
    ],
  );

  Widget _buildAddPinForm() {
    final isImperial = widget.distanceUnit == DistanceUnit.miles;
    return SettingsGroup(
      title: 'Add note / stop pin',
      surfaceColor: TecColors.surface2,
      children: [
        TextField(
          key: const Key('tour-journal-note-field'),
          controller: _noteController,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Note',
            hintText: 'Coffee at Stelvio summit, great viewpoint…',
          ),
        ),
        const SizedBox(height: 12),
        const SettingsLabel('Tags (optional)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in TourJournalSheet.suggestedTags)
              FilterChip(
                key: Key('tour-journal-tag-$tag'),
                label: Text(tag),
                selected: _selectedTags.contains(tag),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _selectedTags.add(tag);
                  } else {
                    _selectedTags.remove(tag);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('tour-journal-country-field'),
                controller: _countryController,
                maxLength: 3,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Country (optional)',
                  hintText: 'e.g. CH',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: TecSize.gap),
            Expanded(
              child: TextField(
                key: const Key('tour-journal-elevation-field'),
                controller: _elevationController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: isImperial
                      ? 'Elevation ft (optional)'
                      : 'Elevation m (optional)',
                  hintText: isImperial ? 'e.g. 9045' : 'e.g. 2757',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('tour-journal-edit-coordinates-toggle'),
            onPressed: () =>
                setState(() => _showCoordinates = !_showCoordinates),
            icon: Icon(
              _showCoordinates ? Icons.expand_less : Icons.expand_more,
              size: 20,
            ),
            label: const Text('Edit coordinates'),
          ),
        ),
        if (_showCoordinates) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('tour-journal-lat-field'),
                  controller: _latController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
              ),
              const SizedBox(width: TecSize.gap),
              Expanded(
                child: TextField(
                  key: const Key('tour-journal-lon-field'),
                  controller: _lonController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
              ),
            ],
          ),
        ],
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 16,
                color: TecColors.textMuted,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'On-device gallery photo attachments require gallery picker '
                  'integration and stay strictly private on your phone.',
                  style: TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Timestamp: ${_formatTimestamp(_now())}',
            style: const TextStyle(color: TecColors.textMuted, fontSize: 12),
          ),
        ),
        if (_formError != null) ...[
          const SizedBox(height: 8),
          Text(
            _formError!,
            key: const Key('tour-journal-form-error'),
            style: const TextStyle(color: TecColors.dangerText),
          ),
        ],
        const SizedBox(height: 14),
        SizedBox(
          height: TecSize.control,
          child: OutlinedButton.icon(
            key: const Key('tour-journal-save-pin-button'),
            onPressed: _savingPin ? null : () => unawaited(_addPin()),
            icon: _savingPin
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add note / stop pin'),
          ),
        ),
      ],
    );
  }
}

class _RecapStatTile extends StatelessWidget {
  const _RecapStatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: TecColors.surface1,
      borderRadius: BorderRadius.circular(TecRadius.control),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: TecColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: TecColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
