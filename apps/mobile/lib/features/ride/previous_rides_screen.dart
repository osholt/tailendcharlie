import '../../app/tec_theme.dart';
import '../../services/ride_timing_analysis.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../map/map_camera_guard.dart';

import '../../controllers/completed_rides_controller.dart';
import '../../controllers/distance_unit_controller.dart';
import '../../domain/completed_ride.dart';
import '../../domain/recorded_route_store.dart';
import '../../domain/ride_alert_record.dart';
import '../../data/json_file_recorded_route_store.dart';
import '../map/route_review_screen.dart' show routeLengthMeters;
import '../../domain/imported_route.dart';
import '../../services/basemap_configuration.dart';
import '../../services/completed_ride_sharer.dart';
import '../../services/map_geojson.dart';
import '../../services/map_style_repository.dart';
import '../../services/measurement_formatter.dart';
import '../../services/ride_alert_log.dart';
import '../../services/ride_summary_exporter.dart';
import '../../services/stored_route_library.dart';
import '../../services/trail_direction_arrows.dart';
import '../map/motorcycle_icon.dart';
import '../map/route_trail_style.dart';
import '../map/resolved_route_map_preview.dart'
    show embeddedMapGestureRecognizers;
import '../map/stored_route_picker.dart';
import '../../services/ride_replay.dart';
import 'ride_alerts_card.dart';
import 'ride_broadcasts_card.dart';
import 'ride_recap_screen.dart';
import 'ride_replay_screen.dart';

class PreviousRidesScreen extends StatelessWidget {
  const PreviousRidesScreen({
    super.key,
    required this.completedRides,
    required this.distanceUnits,
  });

  final CompletedRidesController completedRides;
  final DistanceUnitController distanceUnits;

  static Future<StoredRouteSelection?> show(
    BuildContext context,
    CompletedRidesController completedRides,
    DistanceUnitController distanceUnits,
  ) => Navigator.of(context).push<StoredRouteSelection>(
    MaterialPageRoute<StoredRouteSelection>(
      builder: (_) => PreviousRidesScreen(
        completedRides: completedRides,
        distanceUnits: distanceUnits,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Previous rides')),
    body: AnimatedBuilder(
      animation: completedRides,
      builder: (context, _) {
        final rides = completedRides.rides;
        if (rides.isEmpty) {
          return const _EmptyArchive();
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          itemCount: rides.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == 0) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'These records stay on this phone until you delete them. '
                  'Exported files are saved wherever you choose in the native '
                  'share sheet.',
                  style: TextStyle(color: TecColors.textMuted, height: 1.4),
                ),
              );
            }
            final ride = rides[index - 1];
            return _RideTile(
              ride: ride,
              distance: MeasurementFormatter(
                distanceUnits.value,
              ).distance(ride.totalDistanceMeters),
              onTap: () async {
                final selection = await Navigator.of(context).push(
                  MaterialPageRoute<StoredRouteSelection>(
                    builder: (_) => PreviousRideDetailScreen(
                      ride: ride,
                      completedRides: completedRides,
                      distanceUnits: distanceUnits,
                    ),
                  ),
                );
                if (selection != null && context.mounted) {
                  Navigator.of(context).pop(selection);
                }
              },
            );
          },
        );
      },
    ),
  );
}

class _EmptyArchive extends StatelessWidget {
  const _EmptyArchive();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.route_outlined, size: 52, color: TecColors.textMuted),
          SizedBox(height: 16),
          Text(
            'No previous rides yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text(
            'A real ride will appear here after it ends or you leave it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TecColors.textMuted),
          ),
        ],
      ),
    ),
  );
}

class _RideTile extends StatelessWidget {
  const _RideTile({
    required this.ride,
    required this.distance,
    required this.onTap,
  });

  final CompletedRide ride;
  final String distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      leading: const CircleAvatar(child: Icon(Icons.two_wheeler)),
      title: Text(ride.title),
      subtitle: Text(
        '${_date(ride.startedAt)} · $distance · ${ride.riderCount} riders\n'
        '${ride.traveledRoute == null
            ? 'No GPX trail recorded'
            : ride.hasRecordingGaps
            ? 'Recorded trail has location gaps'
            : 'GPX ready'}',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class PreviousRideDetailScreen extends StatefulWidget {
  const PreviousRideDetailScreen({
    super.key,
    required this.ride,
    required this.completedRides,
    required this.distanceUnits,
    this.sharer = const SystemCompletedRideSharer(),
    this.recordedRoutes,
  });

  final CompletedRide ride;
  final CompletedRidesController completedRides;
  final DistanceUnitController distanceUnits;
  final CompletedRideSharer sharer;
  final RecordedRouteStore? recordedRoutes;

  static Future<StoredRouteSelection?> show(
    BuildContext context, {
    required CompletedRide ride,
    required CompletedRidesController completedRides,
    required DistanceUnitController distanceUnits,
  }) => Navigator.of(context).push<StoredRouteSelection>(
    MaterialPageRoute(
      builder: (_) => PreviousRideDetailScreen(
        ride: ride,
        completedRides: completedRides,
        distanceUnits: distanceUnits,
      ),
    ),
  );

  @override
  State<PreviousRideDetailScreen> createState() =>
      _PreviousRideDetailScreenState();
}

class _PreviousRideDetailScreenState extends State<PreviousRideDetailScreen> {
  bool _sharing = false;
  late CompletedRide _ride;

  @override
  void initState() {
    super.initState();
    _ride = widget.ride;
  }

  @override
  Widget build(BuildContext context) {
    final ride = _ride;
    final formatter = MeasurementFormatter(widget.distanceUnits.value);
    return Scaffold(
      appBar: AppBar(
        title: Text(ride.title),
        actions: [
          PopupMenuButton<_RideRecordAction>(
            tooltip: 'Manage ride',
            onSelected: _handleRecordAction,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _RideRecordAction.rename,
                child: Text('Rename ride'),
              ),
              if (ride.libraryStatus == RideLibraryStatus.active)
                const PopupMenuItem(
                  value: _RideRecordAction.archive,
                  child: Text('Archive ride'),
                ),
              if (ride.libraryStatus != RideLibraryStatus.active)
                const PopupMenuItem(
                  value: _RideRecordAction.restore,
                  child: Text('Restore to Ride Library'),
                ),
              if (ride.libraryStatus != RideLibraryStatus.deleted)
                const PopupMenuItem(
                  value: _RideRecordAction.delete,
                  child: Text('Move to Recently deleted'),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
        children: [
          SizedBox(
            height: 320,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ArchivedRideMap(
                      plannedRoute: ride.comparisonPlan,
                      traveledRoute: ride.traveledRoute,
                      alerts: ride.alerts,
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Material(
                    color: TecColors.surface1,
                    shape: const CircleBorder(),
                    child: IconButton(
                      key: const Key('archived-ride-expand-map'),
                      tooltip: 'Open full-screen map',
                      color: Colors.white,
                      onPressed: _openFullScreenMap,
                      icon: const Icon(Icons.open_in_full),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_legendKeys(ride) case final keys when keys.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              key: const Key('archived-ride-legend'),
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 8,
              children: keys,
            ),
          ],
          // Under the map they are plotted on, and above everything that is
          // about the ride rather than its moments (#849).
          if (ride.alerts.isNotEmpty) ...[
            const SizedBox(height: 12),
            RideAlertsCard(alerts: ride.alerts),
          ],
          // What the leader told the group (#854).
          if (ride.broadcasts.isNotEmpty) ...[
            const SizedBox(height: 12),
            RideBroadcastsCard(broadcasts: ride.broadcasts),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('archived-ride-again'),
            onPressed: ride.plannedRoute == null && ride.traveledRoute == null
                ? null
                : _rideAgain,
            icon: const Icon(Icons.route_outlined),
            label: const Text('Ride again'),
          ),
          // Only a ride with a timed track of its own can be replayed (#305).
          // One recorded before times were kept, or too short, has none, and
          // the button is not offered rather than offered and empty.
          if (RideReplayTimeline.fromRoute(ride.traveledRoute)
              case final timeline?) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('archived-ride-replay'),
              onPressed: () => _openReplay(timeline),
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Replay this ride'),
            ),
          ],
          if (ride.hasRecordingGaps) ...[
            const SizedBox(height: 10),
            Card(
              key: const Key('archived-ride-recording-gap'),
              color: TecColors.surface2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TecRadius.card),
              ),
              child: const ListTile(
                leading: Icon(
                  Icons.location_disabled_outlined,
                  color: TecColors.caution,
                ),
                title: Text('This recording has gaps'),
                subtitle: Text(
                  'Location stopped for part of the ride. Missing sections are '
                  'left blank rather than shown as straight lines, and are not '
                  'included in the distance.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Card(
            key: const Key('archived-ride-personal-details'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your ride notes',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('archived-ride-edit-notes'),
                        onPressed: _editNotes,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                  Wrap(
                    key: const Key('archived-ride-rating'),
                    spacing: 2,
                    children: [
                      for (var value = 1; value <= 5; value += 1)
                        IconButton(
                          tooltip: 'Rate $value star${value == 1 ? '' : 's'}',
                          onPressed: () => _setRating(value),
                          icon: Icon(
                            value <= (ride.rating ?? 0)
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: TecColors.caution,
                          ),
                        ),
                      if (ride.rating != null)
                        TextButton(
                          onPressed: () => _setRating(null),
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  Text(
                    ride.notes?.trim().isNotEmpty == true
                        ? ride.notes!.trim()
                        : 'No notes yet.',
                    style: TextStyle(
                      color: ride.notes?.trim().isNotEmpty == true
                          ? null
                          : TecColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                runSpacing: 14,
                spacing: 24,
                children: [
                  _Metric(label: 'Date', value: _date(ride.startedAt)),
                  _Metric(label: 'Duration', value: _duration(ride.duration)),
                  _Metric(
                    label: 'Distance',
                    value: formatter.distance(ride.totalDistanceMeters),
                  ),
                  _Metric(label: 'Riders', value: '${ride.riderCount}'),
                  _Metric(label: 'Role', value: ride.localRole.name),
                  _Metric(label: 'Ride code', value: ride.rideCode),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Planned vs actual',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (ride.sourceRoute case final source?)
                    Text('GPX: ${source.name} · ${source.sourceFileName}')
                  else
                    const Text(
                      'Link the original GPX to compare it with your recorded trail.',
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 24,
                    runSpacing: 14,
                    children: [
                      if (ride.comparisonPlan case final plan?)
                        _Metric(
                          label: 'Planned distance',
                          value: formatter.distance(routeLengthMeters(plan)),
                        ),
                      _Metric(
                        label: 'Ridden distance',
                        value: formatter.distance(ride.totalDistanceMeters),
                      ),
                      if (ride.plannedRoute?.plannedDuration
                          case final duration?)
                        _Metric(
                          label: 'Original estimate',
                          value: _duration(duration),
                        ),
                      if (RideTimingAnalysis.fromRoute(ride.traveledRoute)
                          case final timing?) ...[
                        _Metric(
                          label: 'Travel, excluding long breaks',
                          value: _duration(timing.travelling),
                        ),
                        _Metric(
                          label: 'Breaks, including probable gaps',
                          value: _duration(timing.breaks),
                        ),
                        if (timing.unknownGaps > Duration.zero)
                          _Metric(
                            label: 'Uncertain recording gaps',
                            value: _duration(timing.unknownGaps),
                          ),
                      ],
                      _Metric(
                        label: 'Elapsed, including stops',
                        value: _duration(ride.duration),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    key: const Key('link-imported-plan'),
                    onPressed: _linkImportedPlan,
                    icon: const Icon(Icons.link),
                    label: Text(
                      ride.sourceRoute == null
                          ? 'Link imported GPX'
                          : 'Change linked GPX',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _sharing ? null : () => _shareSummary(),
            icon: const Icon(Icons.ios_share),
            label: const Text('Share summary'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('archived-ride-export-gpx'),
            onPressed: _sharing || ride.traveledRoute == null
                ? null
                : _exportGpx,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(
              ride.traveledRoute == null
                  ? 'No recorded GPX trail'
                  : 'Export GPX',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _openRecap,
            icon: const Icon(Icons.image_outlined),
            label: const Text('Share recap image'),
          ),
          const SizedBox(height: 14),
          const Text(
            'Ride history is stored locally on this phone. Tail End Charlie '
            'does not upload a permanent copy. The native share destination '
            'determines where an exported GPX is saved.',
            style: TextStyle(color: TecColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _linkImportedPlan() async {
    try {
      final store =
          widget.recordedRoutes ??
          await JsonFileRecordedRouteStore.openDefault();
      final routes = (await store.list())
          .where((route) => route.libraryStatus == RideLibraryStatus.active)
          .toList();
      if (!mounted) return;
      final selected = await showDialog<ImportedRoute>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choose the original GPX'),
          children: [
            if (routes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Import the GPX into Ride Library first.'),
              ),
            for (final route in routes)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, route),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(route.name),
                    Text(
                      route.sourceFileName,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
      if (selected == null) return;
      final updated = _ride.copyWith(sourceRoute: selected);
      await widget.completedRides.save(updated);
      if (mounted) setState(() => _ride = updated);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The GPX link could not be saved. Try again.'),
          ),
        );
      }
    }
  }

  Future<void> _shareSummary() => _runShare(
    () => widget.sharer.shareSummary(
      _ride,
      distanceUnit: widget.distanceUnits.value,
      sharePositionOrigin: _shareOrigin(),
    ),
  );

  Future<void> _rideAgain() async {
    final ride = _ride;
    final candidates = <StoredRouteCandidate>[
      if (ride.plannedRoute case final route?)
        StoredRouteCandidate(
          id: 'ride:${ride.rideId}:plan',
          origin: StoredRouteOrigin.previousRidePlan,
          title: ride.title,
          storedAt: ride.startedAt,
          geometry: route,
          rideCode: ride.rideCode,
        ),
      if (ride.traveledRoute case final route?)
        StoredRouteCandidate(
          id: 'ride:${ride.rideId}:track',
          origin: StoredRouteOrigin.previousRideTrack,
          title: ride.title,
          storedAt: ride.startedAt,
          geometry: route,
          rideCode: ride.rideCode,
        ),
    ];
    if (candidates.isEmpty) return;
    // A plan is the default because it describes the intended ride. The track
    // remains an explicit choice where both exist.
    var candidate = candidates.first;
    if (candidates.length > 1) {
      final chosen = await showModalBottomSheet<StoredRouteCandidate>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('Which route should be reused?'),
                subtitle: Text(
                  'The planned route is recommended. The recorded track '
                  'includes where the bike actually went.',
                ),
              ),
              for (final option in candidates)
                ListTile(
                  key: Key('ride-again-${option.origin.name}'),
                  leading: Icon(
                    option.origin == StoredRouteOrigin.previousRidePlan
                        ? Icons.route_outlined
                        : Icons.timeline_outlined,
                  ),
                  title: Text(
                    option.origin == StoredRouteOrigin.previousRidePlan
                        ? 'Planned route · recommended'
                        : 'Recorded track',
                  ),
                  onTap: () => Navigator.pop(sheetContext, option),
                ),
            ],
          ),
        ),
      );
      if (chosen == null || !mounted) return;
      candidate = chosen;
    }
    final selection = await showModalBottomSheet<StoredRouteSelection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StoredRouteOptionsSheet(
        candidate: candidate,
        distanceUnit: widget.distanceUnits.value,
      ),
    );
    if (selection != null && mounted) {
      Navigator.of(context).pop(selection);
    }
  }

  Future<void> _exportGpx() => _runShare(
    () => widget.sharer.exportGpx(_ride, sharePositionOrigin: _shareOrigin()),
  );

  Future<void> _runShare(Future<void> Function() action) async {
    setState(() => _sharing = true);
    try {
      await action();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not share: $error')));
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Rect? _shareOrigin() {
    final renderObject = context.findRenderObject();
    return renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
  }

  Future<void> _openRecap() async {
    final ride = _ride;
    final summary = RideSummary(
      rideId: ride.rideId,
      rideCode: ride.rideCode,
      displayName: ride.localDisplayName,
      startedAt: ride.startedAt,
      endedAt: ride.endedAt,
      generatedAt: ride.archivedAt,
      eventCount: ride.eventCount,
      markerSessions: [
        for (final (index, marker) in ride.markerSessions.indexed)
          MarkerSessionSummary(
            markerDeviceId: 'archived-marker-$index',
            startedAt: marker.startedAt,
            endedAt: marker.endedAt,
            uniquePassCount: marker.uniquePassCount,
            duration: (marker.endedAt ?? ride.endedAt)
                .difference(marker.startedAt)
                .abs(),
          ),
      ],
      riderCount: ride.riderCount,
      totalDistanceMeters: ride.totalDistanceMeters,
    );
    await RideRecapScreen.show(
      context,
      // The real configuration, not the empty default: without a style there is
      // no basemap to snapshot and the recap falls back to the outline (#157).
      basemapConfiguration: BasemapConfiguration.fromEnvironment(),
      summary: summary,
      routePoints: rideRecapRoutePoints(
        traveledRoute: ride.traveledRoute,
        plannedRoute: ride.comparisonPlan,
      ),
      distanceUnit: widget.distanceUnits.value,
    );
  }

  static List<Widget> _legendKeys(CompletedRide ride) {
    final legend = archivedRideLegend(ride);
    final hasDirection = legend.traveled || legend.planned;
    return [
      if (legend.planned)
        const _Legend(color: Color(0xFFFF7A1A), label: 'Planned route'),
      if (legend.traveled)
        const _Legend(color: Color(0xFF42C9E8), label: 'Your recorded trail'),
      if (hasDirection) ...const [
        _EndpointLegend(color: Color(0xFF63D98B), label: 'Start'),
        _EndpointLegend(color: Color(0xFFFF6470), label: 'Finish'),
      ],
      if (ride.alerts.isNotEmpty)
        const _EndpointLegend(color: Color(0xFFFFC857), label: 'Alert'),
    ];
  }

  Future<void> _handleRecordAction(_RideRecordAction action) async {
    switch (action) {
      case _RideRecordAction.rename:
        await _rename();
      case _RideRecordAction.archive:
        await widget.completedRides.archive(_ride.rideId);
        if (mounted) {
          setState(
            () => _ride = _ride.copyWith(
              libraryStatus: RideLibraryStatus.archived,
              clearDeletedAt: true,
            ),
          );
        }
      case _RideRecordAction.restore:
        await widget.completedRides.restore(_ride.rideId);
        if (mounted) {
          setState(
            () => _ride = _ride.copyWith(
              libraryStatus: RideLibraryStatus.active,
              clearDeletedAt: true,
            ),
          );
        }
      case _RideRecordAction.delete:
        await _confirmDelete();
    }
  }

  Future<void> _rename() async {
    final controller = TextEditingController(text: _ride.title);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename ride'),
        content: TextField(
          key: const Key('archived-ride-name-field'),
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Ride name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('save-archived-ride-name'),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    await widget.completedRides.rename(_ride.rideId, name);
    if (mounted) {
      setState(
        () => _ride = _ride.copyWith(
          libraryName: name.trim(),
          clearLibraryName: name.trim().isEmpty,
        ),
      );
    }
  }

  Future<void> _editNotes() async {
    final controller = TextEditingController(text: _ride.notes ?? '');
    final notes = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ride notes'),
        content: TextField(
          key: const Key('archived-ride-notes-field'),
          controller: controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          maxLength: 2000,
          decoration: const InputDecoration(
            hintText: 'What made this ride memorable?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('save-archived-ride-notes'),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (notes == null) return;
    await widget.completedRides.setNotes(_ride.rideId, notes);
    if (mounted) {
      setState(
        () => _ride = _ride.copyWith(
          notes: notes.trim(),
          clearNotes: notes.trim().isEmpty,
        ),
      );
    }
  }

  Future<void> _setRating(int? rating) async {
    await widget.completedRides.rate(_ride.rideId, rating);
    if (mounted) {
      setState(
        () =>
            _ride = _ride.copyWith(rating: rating, clearRating: rating == null),
      );
    }
  }

  Future<void> _openReplay(RideReplayTimeline timeline) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => RideReplayScreen(
            ride: _ride,
            timeline: timeline,
            mapBuilder: (context, position) => ArchivedRideMap(
              plannedRoute: _ride.comparisonPlan,
              traveledRoute: _ride.traveledRoute,
              alerts: _ride.alerts,
              replayPosition: position,
            ),
          ),
        ),
      );

  Future<void> _openFullScreenMap() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(_ride.title)),
        body: ArchivedRideMap(
          plannedRoute: _ride.comparisonPlan,
          traveledRoute: _ride.traveledRoute,
          alerts: _ride.alerts,
        ),
      ),
    ),
  );

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move this ride to Recently deleted?'),
        content: const Text(
          'The ride will be hidden from your active library and local heatmap, '
          'but can be restored from Recently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.completedRides.moveToTrash(_ride.rideId);
    if (mounted) {
      setState(
        () => _ride = _ride.copyWith(
          libraryStatus: RideLibraryStatus.deleted,
          deletedAt: DateTime.now().toUtc(),
        ),
      );
    }
  }
}

enum _RideRecordAction { rename, archive, restore, delete }

class ArchivedRideMap extends StatefulWidget {
  const ArchivedRideMap({
    super.key,
    required this.plannedRoute,
    required this.traveledRoute,
    this.alerts = const [],
    this.basemapConfiguration,
    this.mapStyleString,
    this.replayPosition,
  });

  final ImportedRoute? plannedRoute;
  final ImportedRoute? traveledRoute;

  /// Where the replay marker is (#305): a dot moved along the track. Null on
  /// every screen but the replay, which leaves the map exactly as it was.
  final ValueListenable<GeoPoint?>? replayPosition;

  /// The ride's alerts, drawn as labelled markers where each was raised (#849).
  final List<RideAlertRecord> alerts;
  final BasemapConfiguration? basemapConfiguration;
  final String? mapStyleString;

  @override
  State<ArchivedRideMap> createState() => _ArchivedRideMapState();
}

class _ArchivedRideMapState extends State<ArchivedRideMap> {
  static const _plannedSource = 'archived-planned-source';
  static const _trackSource = 'archived-track-source';
  static const _endpointSource = 'archived-endpoint-source';
  static const _alertSource = 'archived-alert-source';
  static const _directionSource = 'archived-direction-source';
  static const _directionImage = 'archived-direction-arrow';
  static const _replaySource = 'archived-replay-source';
  ml.MapLibreMapController? _controller;
  bool _styleReady = false;
  bool _initialFitComplete = false;
  late final Future<String> _mapStyle = _resolveMapStyle();
  Timer? _replayThrottle;
  bool _replayDirty = false;

  @override
  void initState() {
    super.initState();
    widget.replayPosition?.addListener(_onReplayMoved);
  }

  @override
  void dispose() {
    widget.replayPosition?.removeListener(_onReplayMoved);
    _replayThrottle?.cancel();
    super.dispose();
  }

  /// The replay marker moves every frame; the native map is told about it at
  /// most about fifteen times a second, with a trailing update so it always
  /// ends where the replay does.
  void _onReplayMoved() {
    if (!_styleReady) return;
    if (_replayThrottle?.isActive ?? false) {
      _replayDirty = true;
      return;
    }
    unawaited(_pushReplayPosition());
    _replayThrottle = Timer(const Duration(milliseconds: 66), () {
      if (!_replayDirty) return;
      _replayDirty = false;
      unawaited(_pushReplayPosition());
    });
  }

  Map<String, Object?> _replayGeoJson() {
    final point = widget.replayPosition?.value;
    return {
      'type': 'FeatureCollection',
      'features': [
        if (point != null)
          {
            'type': 'Feature',
            'properties': const <String, Object?>{},
            'geometry': {
              'type': 'Point',
              'coordinates': [point.longitude, point.latitude],
            },
          },
      ],
    };
  }

  Future<void> _pushReplayPosition() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    try {
      await controller.setGeoJsonSource(_replaySource, _replayGeoJson());
    } on Object catch (error) {
      // A frame dropped from a moving marker costs nothing; the next one lands.
      if (kDebugMode) debugPrint('Replay marker update failed: $error');
    }
  }

  ArchivedRideDirectionOverlay? get _directionOverlay =>
      archivedRideDirectionOverlay(
        plannedRoute: widget.plannedRoute,
        traveledRoute: widget.traveledRoute,
      );

  List<GeoPoint> get _points => [
    ...?widget.plannedRoute?.allPoints,
    ...?widget.traveledRoute?.allPoints,
  ];

  @override
  Widget build(BuildContext context) {
    final points = _points;
    if (points.isEmpty) {
      return const ColoredBox(
        color: TecColors.surface2,
        child: Center(child: Text('No route geometry was recorded')),
      );
    }
    final configuration =
        widget.basemapConfiguration ??
        BasemapConfiguration.fromEnvironment().forBrightness(dark: true);
    final first = points.first;
    return FutureBuilder<String>(
      future: _mapStyle,
      builder: (context, snapshot) {
        final style = snapshot.data;
        if (style == null) {
          return const ColoredBox(
            color: TecColors.surface2,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return Stack(
          children: [
            Positioned.fill(
              child: ml.MapLibreMap(
                key: const Key('archived-ride-map'),
                styleString: style,
                initialCameraPosition: ml.CameraPosition(
                  target: ml.LatLng(first.latitude, first.longitude),
                  zoom: points.length == 1 ? 14 : 10,
                ),
                onMapCreated: (controller) => _controller = controller,
                onStyleLoadedCallback: () => unawaited(_prepareStyle()),
                onMapIdle: () => unawaited(_fitInitialRide()),
                gestureRecognizers: embeddedMapGestureRecognizers,
                logoEnabled: false,
                compassEnabled: true,
                minMaxZoomPreference: ml.MinMaxZoomPreference(
                  3,
                  configuration.maximumNativeZoom.toDouble(),
                ),
              ),
            ),
            const Positioned(
              right: 6,
              bottom: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xB3000000)),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'OpenFreeMap · © OSM',
                    style: TextStyle(color: Colors.white, fontSize: 8),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: Material(
                color: TecColors.surface1,
                shape: const CircleBorder(),
                child: IconButton(
                  key: const Key('archived-ride-fit-route'),
                  tooltip: 'Fit the whole ride',
                  onPressed: _fit,
                  color: Colors.white,
                  icon: const Icon(Icons.fit_screen),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<String> _resolveMapStyle() async {
    final supplied = widget.mapStyleString;
    if (supplied != null) return supplied;
    final configuration =
        widget.basemapConfiguration ??
        BasemapConfiguration.fromEnvironment().forBrightness(dark: true);
    final repository = await MapStyleRepository.openDefault(configuration);
    try {
      // As in `resolved_route_map_preview.dart`: a history thumbnail has
      // nowhere to report a basemap failure, so the outcome is dropped on
      // purpose rather than overlooked (#281).
      return (await repository.resolve()).style;
    } finally {
      repository.dispose();
    }
  }

  Future<void> _prepareStyle() async {
    final controller = _controller;
    if (controller == null) return;
    // Read before the first await: the arrows below are sized by it. The ratio
    // the native map divides every image by, as on the live ride map (see
    // `_nativeMarkerPixelRatio` in `ride_map_feature.dart`).
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    try {
      await controller.addGeoJsonSource(
        _plannedSource,
        MapGeoJson.route(widget.plannedRoute),
      );
      await controller.addLineLayer(
        _plannedSource,
        'archived-planned-line',
        const ml.LineLayerProperties(
          lineColor: '#FF7A1A',
          lineWidth: 4,
          lineOpacity: 0.8,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(
        _trackSource,
        MapGeoJson.route(widget.traveledRoute),
      );
      await controller.addLineLayer(
        _trackSource,
        'archived-track-line',
        const ml.LineLayerProperties(
          lineColor: '#42C9E8',
          lineWidth: 5,
          lineCap: 'round',
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      final overlay = _directionOverlay;
      if (overlay != null) {
        // The camera owns these points, just as it owns the track. Projecting
        // them into a separate Flutter overlay left stale positions during
        // gestures and raced camera-idle callbacks (#801).
        await controller.addGeoJsonSource(
          _endpointSource,
          archivedRideEndpointGeoJson(overlay),
        );
        await controller.addCircleLayer(
          _endpointSource,
          'archived-endpoint-circles',
          const ml.CircleLayerProperties(
            circleRadius: 10,
            circleColor: ['get', 'color'],
            circleStrokeColor: '#10151C',
            circleStrokeWidth: 2,
            circlePitchAlignment: 'map',
          ),
          enableInteraction: false,
        );
        await controller.addSymbolLayer(
          _endpointSource,
          'archived-endpoint-labels',
          const ml.SymbolLayerProperties(
            textField: ['get', 'letter'],
            textFont: ['Noto Sans Regular'],
            textSize: 12,
            textColor: '#10151C',
            textAllowOverlap: true,
            textIgnorePlacement: true,
          ),
          enableInteraction: false,
        );
        await controller.addImage(
          _directionImage,
          await rasterizeIconGlyphPng(Icons.navigation_rounded),
          true,
        );
        await controller.addGeoJsonSource(
          _directionSource,
          archivedRideDirectionGeoJson(overlay),
        );
        // The same arrow as the live ride map's, at the same size on any density
        // and with the same dark edge: a larger dark copy beneath it, because the
        // image is a plain mask and an `icon-halo` on it is nothing at the right
        // size and a solid square at any other (#900).
        final arrowSize = iconGlyphIconSize(
          glyphSize: RouteTrailStyle.directionArrowSize,
          pixelRatio: pixelRatio,
        );
        for (final (layerId, colour, scale) in <(String, Object, double)>[
          (
            'archived-direction-arrow-casing',
            RouteTrailStyle.casingHex,
            RouteTrailStyle.directionArrowCasingScale,
          ),
          ('archived-direction-arrows', const ['get', 'color'], 1.0),
        ]) {
          await controller.addSymbolLayer(
            _directionSource,
            layerId,
            ml.SymbolLayerProperties(
              iconImage: _directionImage,
              iconColor: colour,
              iconSize: arrowSize * scale,
              iconRotate: const ['get', 'bearing'],
              iconRotationAlignment: 'map',
              iconPitchAlignment: 'map',
              iconAllowOverlap: true,
              iconIgnorePlacement: true,
            ),
            enableInteraction: false,
          );
        }
      }
      if (widget.alerts.isNotEmpty) {
        // Above the track and the direction arrows, so a marker is never hidden
        // under the line it was raised on. Each carries its clock time, so a row
        // in the list can be found on the map and the other way round (#849).
        await controller.addGeoJsonSource(
          _alertSource,
          archivedRideAlertGeoJson(widget.alerts),
        );
        await controller.addCircleLayer(
          _alertSource,
          'archived-alert-circles',
          const ml.CircleLayerProperties(
            circleRadius: 9,
            circleColor: '#FFC857',
            circleStrokeColor: '#10151C',
            circleStrokeWidth: 2.5,
            circlePitchAlignment: 'map',
          ),
          enableInteraction: false,
        );
        await controller.addSymbolLayer(
          _alertSource,
          'archived-alert-labels',
          const ml.SymbolLayerProperties(
            textField: ['get', 'label'],
            textFont: ['Noto Sans Regular'],
            textSize: 12,
            textColor: '#FFE9B0',
            textHaloColor: '#10151C',
            textHaloWidth: 1.6,
            textAnchor: 'top',
            textOffset: [0, 1.1],
            textAllowOverlap: true,
            textIgnorePlacement: true,
          ),
          enableInteraction: false,
        );
      }
      if (widget.replayPosition != null) {
        // Last, so the marker sits above the track, the arrows and the alerts.
        await controller.addGeoJsonSource(_replaySource, _replayGeoJson());
        await controller.addCircleLayer(
          _replaySource,
          'archived-replay-dot',
          const ml.CircleLayerProperties(
            circleRadius: 9,
            circleColor: '#FFC857',
            circleStrokeColor: '#10151C',
            circleStrokeWidth: 3,
            circlePitchAlignment: 'map',
          ),
          enableInteraction: false,
        );
      }
      _styleReady = true;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _fitInitialRide();
    } on Object {
      // Summary and exports remain usable if a style cannot be loaded.
    }
  }

  Future<void> _fitInitialRide() async {
    if (!_styleReady || _initialFitComplete || !mounted) return;
    _initialFitComplete = true;
    await _fit();
  }

  Future<void> _fit() async {
    final controller = _controller;
    final points = _points;
    if (controller == null || points.isEmpty) return;
    if (points.length == 1) {
      final only = ml.LatLng(points.single.latitude, points.single.longitude);
      // An archived ride is replayed from stored coordinates, so a bad one
      // outlives the ride that produced it and crashes the screen every time it
      // is opened (#359).
      if (!mapLibreCameraIsUsable(only, zoom: 14)) return;
      await controller.animateCamera(ml.CameraUpdate.newLatLngZoom(only, 14));
      return;
    }
    final bounds = archivedRideBounds(points);
    if (!bounds.isUsableCamera) return;
    await controller.animateCamera(
      ml.CameraUpdate.newLatLngBounds(
        bounds,
        left: 28,
        top: 28,
        right: 28,
        bottom: 28,
      ),
      duration: const Duration(milliseconds: 450),
    );
  }
}

/// Which legend keys the archived-ride map warrants.
///
/// A key is only honest when the line it describes is on the map. A ride started
/// without a route used to show a Planned route key with no orange line under
/// it, which sends the rider hunting for geometry that was never there (#211).
///
/// The `length >= 2` test deliberately mirrors `MapGeoJson.lines`, which is what
/// decides whether a line exists at all; the two have to move together.
@visibleForTesting
({bool planned, bool traveled}) archivedRideLegend(CompletedRide ride) => (
  planned: _hasDrawableLine(ride.comparisonPlan),
  traveled: _hasDrawableLine(ride.traveledRoute),
);

bool _hasDrawableLine(ImportedRoute? route) =>
    route?.paths.any((path) => path.points.length >= 2) ?? false;

class ArchivedRideDirectionOverlay {
  const ArchivedRideDirectionOverlay({
    required this.start,
    required this.finish,
    required this.lineColor,
    required this.arrows,
  });

  final GeoPoint start;
  final GeoPoint finish;
  final String lineColor;
  final List<TrailDirectionArrow> arrows;
}

/// Direction cues use the recording when it contains a line, because that is
/// where the bike actually went. A planned route is the honest fallback for a
/// ride whose location recording is absent. One-fix fragments remain stored,
/// but cannot establish a direction and do not become a detached endpoint.
@visibleForTesting
ArchivedRideDirectionOverlay? archivedRideDirectionOverlay({
  required ImportedRoute? plannedRoute,
  required ImportedRoute? traveledRoute,
  TrailDirectionArrowSampler sampler = const TrailDirectionArrowSampler(
    spacingMeters: 900,
    minimumTrailMeters: 30,
    maximumArrows: 40,
  ),
}) {
  final traveledPaths = _drawablePaths(traveledRoute);
  final plannedPaths = _drawablePaths(plannedRoute);
  final paths = traveledPaths.isNotEmpty ? traveledPaths : plannedPaths;
  if (paths.isEmpty) return null;
  return ArchivedRideDirectionOverlay(
    start: paths.first.first,
    finish: paths.last.last,
    lineColor: traveledPaths.isNotEmpty ? '#42C9E8' : '#FF7A1A',
    arrows: sampler.sample(paths),
  );
}

List<List<GeoPoint>> _drawablePaths(ImportedRoute? route) =>
    route?.paths
        .where((path) => path.points.length >= 2)
        .map((path) => path.points)
        .toList(growable: false) ??
    const [];

@visibleForTesting
Map<String, dynamic> archivedRideEndpointGeoJson(
  ArchivedRideDirectionOverlay overlay,
) => MapGeoJson.points([
  MapGeoJsonPoint(
    id: 'start',
    point: overlay.start,
    properties: {'color': '#63D98B', 'letter': 'S'},
  ),
  MapGeoJsonPoint(
    id: 'finish',
    point: overlay.finish,
    properties: {'color': '#FF6470', 'letter': 'F'},
  ),
]);

/// One labelled point per alert, in the order raised (#849).
///
/// The label is the clock time to the second, in this phone's time zone: the same
/// text the list shows and the copy button puts on the clipboard.
@visibleForTesting
Map<String, dynamic> archivedRideAlertGeoJson(List<RideAlertRecord> alerts) =>
    MapGeoJson.points([
      for (final alert in alerts)
        MapGeoJsonPoint(
          id: alert.id,
          point: GeoPoint(
            latitude: alert.position.latitude,
            longitude: alert.position.longitude,
          ),
          properties: {
            'label': alert.clockLabel,
            'raisedBy': alert.raisedBy,
            'time': alert.timestampLabel,
          },
        ),
    ]);

Map<String, dynamic> archivedRideDirectionGeoJson(
  ArchivedRideDirectionOverlay overlay,
) => MapGeoJson.points(
  overlay.arrows.indexed.map(
    (entry) => MapGeoJsonPoint(
      id: 'archived-direction-${entry.$1}',
      point: entry.$2.point,
      properties: {
        'bearing': entry.$2.bearingDegrees,
        'color': overlay.lineColor,
      },
    ),
  ),
);

@visibleForTesting
ml.LatLngBounds archivedRideBounds(List<GeoPoint> points) {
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

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 18,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 11)),
    ],
  );
}

class _EndpointLegend extends StatelessWidget {
  const _EndpointLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 130,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: TecColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

String _date(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _duration(Duration value) {
  final hours = value.inHours;
  final minutes = value.inMinutes.remainder(60);
  return hours == 0 ? '${minutes}m' : '${hours}h ${minutes}m';
}
