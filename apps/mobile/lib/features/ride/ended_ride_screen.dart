import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../controllers/distance_unit_controller.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../controllers/internet_relay_controller.dart';
import '../../controllers/nearby_relay_controller.dart';
import '../../controllers/ride_controller.dart';
import '../../controllers/road_rating_controller.dart';
import '../../domain/completed_ride.dart';
import '../../domain/completed_ride_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/ride_alert_record.dart';
import '../../domain/ride_broadcast_record.dart';
import '../../domain/tour_journal.dart';
import '../../services/global_ride_heatmap.dart';
import '../../services/basemap_configuration.dart';
import '../../services/ride_alert_log.dart';
import '../../services/ride_broadcast_log.dart';
import '../../services/ride_diagnostics_sharer.dart';
import '../../services/ride_summary_exporter.dart';
import '../../services/transport_evidence_ledger.dart';
import '../../services/transport_evidence_presentation.dart';
import '../internet/internet_relay_status_card.dart';
import '../nearby/relay_status_card.dart';
import '../touring/tour_journal_sheet.dart';
import 'ride_alerts_card.dart';
import 'ride_broadcasts_card.dart';
import 'ride_recap_screen.dart';
import 'road_rating_card.dart';

class EndedRideScreen extends StatefulWidget {
  const EndedRideScreen({
    super.key,
    required this.controller,
    required this.distanceUnits,
    this.nearbyRelayController,
    this.internetRelayController,
    this.summarySharer,
    this.onRemoveRide,
    this.roadRatings,
    this.onSetAside,
    this.relayCanCarryReopen = true,
    this.diagnostics,
    this.diagnosticsSharer = shareRideDiagnosticsFile,
    this.transportEvidence,
    this.completedRideStore,
    this.globalRideHeatmap,
    this.tourJournalStore,
  });

  final RideController controller;
  final DistanceUnitController distanceUnits;
  final NearbyRelayController? nearbyRelayController;
  final InternetRelayController? internetRelayController;
  final RideSummarySharer? summarySharer;
  final Future<void> Function()? onRemoveRide;

  /// Absent in a build with no catalogue service configured, and in tests that
  /// are not about ratings. When absent, no rating card is built at all.
  final RoadRatingController? roadRatings;

  /// Leaves this screen without acting on the ride.
  ///
  /// Required, in practice: without it this screen is the whole app and its only
  /// exit files the ride (#207).
  final VoidCallback? onSetAside;

  /// The negotiated `ride-reopen-v1` capability. False hides the action rather
  /// than offering a reopen that could not reach the rest of the group.
  final bool relayCanCarryReopen;

  /// The recorded diagnostics log for this ride, if it was recorded (#456).
  ///
  /// A callback returning a future because the log may have to be read back from
  /// disk: this screen is also where a rider lands after restoring a ride that
  /// was recorded in a previous run of the app.
  ///
  /// The share here originally took no log at all, which made **Share ride
  /// summary** — the obvious button once a ride is over — the one door that
  /// silently dropped the evidence.
  final Future<String?> Function()? diagnostics;

  /// Shares the log on its own. A group ride's log used to leave the phone only
  /// bundled into **Share ride summary** or from Settings, while a solo Where To
  /// ride offered it by name; this is the same named door (#855).
  final RideDiagnosticsFileSharer diagnosticsSharer;

  /// Which route delivered each update from the other riders (#855). Present in
  /// a group ride; it is what the Bluetooth verdict below is built from.
  final TransportEvidenceLedger? transportEvidence;
  final CompletedRideStore? completedRideStore;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final TourJournalStore? tourJournalStore;

  @override
  State<EndedRideScreen> createState() => _EndedRideScreenState();
}

class _EndedRideScreenState extends State<EndedRideScreen> {
  @override
  void initState() {
    super.initState();
    // After the first frame, never during it. Matching a track against the
    // catalogue means loading and scanning it, and #165 was about exactly this
    // screen taking too long to appear.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareRatings();
      _prepareHeatmapContribution();
      unawaited(_prepareDiagnostics());
    });
  }

  /// Whether a recorded log exists for this ride, so the button for it is only
  /// offered when there is something behind it.
  bool _hasDiagnostics = false;

  Future<void> _prepareDiagnostics() async {
    try {
      final text = await widget.diagnostics?.call();
      if (!mounted || text == null || text.isEmpty) return;
      setState(() => _hasDiagnostics = true);
    } on Object {
      // No log is offered, which is what a rider who recorded nothing sees too.
    }
  }

  Future<void> _shareDiagnostics(BuildContext context) async {
    final renderObject = context.findRenderObject();
    final origin = renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
    try {
      final text = await widget.diagnostics?.call();
      if (text == null || text.isEmpty) return;
      await widget.diagnosticsSharer(
        fileName: rideDiagnosticsFileName(widget.controller.session!.rideCode),
        text: text,
        sharePositionOrigin: origin,
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share the diagnostics: $error')),
      );
    }
  }

  CompletedRide? _completedRide;
  bool _heatmapSharing = false;
  bool _heatmapShared = false;
  String? _heatmapError;

  Future<void> _prepareHeatmapContribution() async {
    final store = widget.completedRideStore;
    final heatmap = widget.globalRideHeatmap;
    final rideId = widget.controller.session?.rideId;
    if (store == null || heatmap == null || rideId == null) return;
    final ride = (await store.list())
        .where((item) => item.rideId == rideId)
        .firstOrNull;
    if (!mounted || ride == null) return;
    setState(() => _completedRide = ride);
    if (heatmap.consent == HeatmapContributionConsent.always) {
      await _shareHeatmapRide();
    }
  }

  Future<void> _shareHeatmapRide() async {
    final ride = _completedRide;
    final controller = widget.globalRideHeatmap;
    if (ride == null || controller == null || _heatmapSharing) return;
    setState(() {
      _heatmapSharing = true;
      _heatmapError = null;
    });
    try {
      final shared = await controller.contribute(ride);
      if (!mounted) return;
      setState(() => _heatmapShared = shared);
    } on Object {
      if (!mounted) return;
      setState(() {
        _heatmapError =
            'Could not contribute coverage. Your ride is still saved locally.';
      });
    } finally {
      if (mounted) setState(() => _heatmapSharing = false);
    }
  }

  Future<void> _prepareRatings() async {
    final ratings = widget.roadRatings;
    final session = widget.controller.session;
    if (ratings == null || ratings.prepared || session == null) return;
    final route = const RideSummaryExporter().traveledRoute(
      session,
      widget.controller.events,
      generatedAt: DateTime.now(),
    );
    await ratings.prepare(riddenTrack: route?.paths.single.points ?? const []);
  }

  /// Every alert this ride raised, read from the journal the screen already
  /// holds. The ride has ended, so this is the whole log, not a window of it.
  List<RideAlertRecord> get _alerts {
    final session = widget.controller.session;
    if (session == null) return const [];
    return const RideAlertLogReducer().fromEvents(
      rideId: session.rideId,
      inviteSecret: session.inviteSecret,
      events: widget.controller.events,
      localRiderId: session.localRiderId,
    );
  }

  /// What the leader told the group, from the same journal (#854).
  List<RideBroadcastRecord> get _broadcasts {
    final session = widget.controller.session;
    if (session == null) return const [];
    return const RideBroadcastLogReducer().fromEvents(
      rideId: session.rideId,
      inviteSecret: session.inviteSecret,
      events: widget.controller.events,
      localRiderId: session.localRiderId,
    );
  }

  /// The way off this screen that gives nothing up (#207).
  VoidCallback get _setAside =>
      widget.onSetAside ?? widget.controller.setEndedRideAside;

  bool get _isSimulation => widget.controller.session?.isSimulation == true;

  /// A finished simulation is closed rather than set aside: there is no last
  /// event to deliver and nothing to come back to.
  void _leave() {
    final remove = widget.onRemoveRide;
    if (_isSimulation && remove != null) {
      unawaited(remove());
    } else {
      _setAside();
    }
  }

  bool _reopening = false;
  bool _retryingArchive = false;

  Future<void> _retryArchive() async {
    if (_retryingArchive) return;
    setState(() => _retryingArchive = true);
    try {
      await widget.controller.reloadEvents();
    } finally {
      if (mounted) setState(() => _retryingArchive = false);
    }
  }

  /// Only the leader, only while the relay can carry it.
  ///
  /// The window is not checked here — [RideController.reopenRide] owns that, and
  /// it is the same 24 hours the ended ride survives for anyway, so a screen that
  /// exists at all is inside it.
  bool get _canOfferReopen =>
      !_isSimulation &&
      widget.relayCanCarryReopen &&
      widget.controller.isLocalRideLeader;

  Future<void> _confirmReopen(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Resume this ride?'),
        content: const Text(
          'The ride goes back to running for everyone, on the same ride code. '
          'Riders who already left stay out until they rejoin.\n\n'
          'One thing does not come back: emergency contact details other '
          'riders shared with you were cleared when the ride ended.',
        ),
        actions: [
          TextButton(
            key: const Key('cancel-reopen-ride-button'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Leave it ended'),
          ),
          FilledButton(
            key: const Key('confirm-reopen-ride-button'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Resume ride'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    setState(() => _reopening = true);
    final outcome = await widget.controller.reopenRide(
      relayCanCarryReopen: widget.relayCanCarryReopen,
    );
    if (mounted) setState(() => _reopening = false);
    if (outcome == RideReopenOutcome.reopened || !context.mounted) return;
    // Anything short of success is said out loud. A leader must never be left
    // believing the group is riding again when it is not.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_reopenFailure(outcome))));
  }

  static String _reopenFailure(RideReopenOutcome outcome) => switch (outcome) {
    RideReopenOutcome.notLeader => 'Only the ride leader can resume a ride.',
    RideReopenOutcome.windowExpired =>
      'This ride ended too long ago to resume. Start a new one.',
    RideReopenOutcome.relayUnsupported =>
      'The ride service cannot carry a resume yet, so the rest of the group '
          'would not see it. Start a new ride instead.',
    RideReopenOutcome.notEnded => 'This ride is already running.',
    RideReopenOutcome.failed || RideReopenOutcome.reopened =>
      'Could not resume the ride. Please try again.',
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, widget.distanceUnits]),
    builder: (context, _) {
      final mediaWidth = MediaQuery.sizeOf(context).width;
      final textScale = MediaQuery.textScalerOf(context).scale(1.0);
      final compactAppBar = mediaWidth < 370 || (mediaWidth / textScale) < 340;
      final archiveError = widget.controller.rideArchiveError;

      return Scaffold(
        appBar: AppBar(
          title: Text(_isSimulation ? 'Simulation ended' : 'Ride ended'),
          automaticallyImplyLeading: false,
          // The one way out, and it gives nothing up (#207). Pinned here so no
          // card below can push it off the screen, and in words because an
          // unlabelled close was not recognised as the way back to the map
          // (#440).
          actions: [
            // Capped as the bar caps its own title: the bar does not grow, so
            // larger text would only push the label off the side.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: TextButton(
                key: const Key('leave-ended-ride-screen-button'),
                style: TextButton.styleFrom(minimumSize: const Size(0, 56)),
                onPressed: _leave,
                child: Text(
                  _isSimulation
                      ? (compactAppBar ? 'Leave' : 'Leave simulation')
                      : (compactAppBar ? 'Map' : 'Back to the map'),
                  maxLines: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (widget.globalRideHeatmap?.consent ==
                      HeatmapContributionConsent.askAfterEachRide &&
                  _completedRide != null)
                Card(
                  key: const Key('post-ride-heatmap-card'),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _heatmapShared
                              ? 'Coverage contributed'
                              : 'Contribute road coverage?',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _heatmapShared
                              ? 'Thank you. Only thresholded public coverage can appear.'
                              : 'The first and last ${_heatmapTrimLabel(widget.globalRideHeatmap!.trimMeters, widget.distanceUnits.value)} are removed on this phone before unordered cells are sent.',
                        ),
                        if (_heatmapError case final error?) ...[
                          const SizedBox(height: 6),
                          Text(
                            error,
                            style: const TextStyle(color: TecColors.caution),
                          ),
                        ],
                        if (!_heatmapShared) ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            key: const Key('contribute-completed-ride'),
                            onPressed: _heatmapSharing
                                ? null
                                : _shareHeatmapRide,
                            icon: _heatmapSharing
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.local_fire_department_outlined,
                                  ),
                            label: const Text('Contribute this ride'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              // Above everything, including who ended the ride. Recording the
              // ride is the premise of the app; a rider who has lost one needs
              // to know before they read its summary, not after (#299).
              if (archiveError != null)
                Padding(
                  key: const Key('ride-archive-failed-notice'),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: TecColors.surface2,
                      borderRadius: BorderRadius.circular(TecRadius.card),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.save_as_outlined,
                          color: TecColors.dangerText,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'This ride was not saved',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: TecColors.dangerText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                archiveError,
                                style: const TextStyle(
                                  color: TecColors.textMuted,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                key: const Key('retry-ride-archive-button'),
                                onPressed: _retryingArchive
                                    ? null
                                    : () => unawaited(_retryArchive()),
                                icon: _retryingArchive
                                    ? const SizedBox.square(
                                        dimension: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.refresh),
                                label: const Text('Try saving again'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Named, prominent, and first. A tester read an unexplained end
              // as a crash (#283): the screen said the ride had ended but not
              // that somebody had ended it, nor who, so it was
              // indistinguishable from the app falling over. "Ride summary
              // ready" is the wrong first thing to say to a rider who did not
              // ask for the ride to stop.
              if (widget.controller.rideEndedBy case final endedBy?
                  when !endedBy.isLocalRider)
                Padding(
                  key: const Key('ride-ended-by-notice'),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: TecColors.surface2,
                      borderRadius: BorderRadius.circular(TecRadius.card),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: TecColors.caution,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                endedBy.displayName == null
                                    ? 'The ride leader ended this ride for everyone'
                                    : '${endedBy.displayName} ended this ride for '
                                          'everyone',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: TecColors.caution),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'The app did not stop on its own and nothing '
                                'has gone wrong. Your position is no longer '
                                'being shared with the group.',
                                style: TextStyle(
                                  color: TecColors.textMuted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Text(
                _isSimulation ? 'Simulation finished' : 'Ride summary ready',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              if (_isSimulation)
                const Text(
                  'Nothing was shared, and this run is not kept with your rides.',
                  style: TextStyle(color: TecColors.textMuted, height: 1.45),
                )
              else ...[
                const Text(
                  'Location sharing is stopped. Relay recovery stays available '
                  'so the final marker and ride-ended events can still be '
                  'delivered after a temporary loss of signal.',
                  style: TextStyle(color: TecColors.textMuted, height: 1.45),
                ),
                if (archiveError == null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'This ride is already saved in Previous rides. You can '
                    'leave this screen any time — nothing here has to be done '
                    'now.',
                    style: TextStyle(color: TecColors.textMuted, height: 1.45),
                  ),
                ],
              ],
              const SizedBox(height: 16),
              // Sharing first: it is what a rider opens this screen for, and it
              // used to sit below every card about how the links behaved.
              FilledButton.icon(
                onPressed: () => _shareSummary(context),
                icon: const Icon(Icons.ios_share),
                label: const Text('Share ride summary'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('share-recap-image-entry-button'),
                onPressed: () => _openRecap(context),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Share ride recap image'),
              ),
              // Geotagged notes and shareable tour recap are only for real
              // recorded rides, never for simulated runs.
              if (!_isSimulation) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('ended-ride-journal-button'),
                  onPressed: () => unawaited(_openTourJournal(context)),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Tour journal & recap'),
                ),
              ],
              // The log by itself, named, the way a solo Where To ride offers
              // it. Only when one was recorded (#855).
              if (_hasDiagnostics) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('share-ride-diagnostics-button'),
                  onPressed: () => unawaited(_shareDiagnostics(context)),
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Share ride diagnostics'),
                ),
              ],
              // Above the cards, because a leader who is here by mistake is
              // mid-ride and has a group waiting (#206).
              if (_canOfferReopen) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('reopen-ended-ride-button'),
                  onPressed: _reopening ? null : () => _confirmReopen(context),
                  icon: const Icon(Icons.play_arrow_outlined),
                  label: const Text("This ride hasn't finished — resume it"),
                ),
              ],
              const SizedBox(height: 18),
              if (widget.roadRatings case final ratings?)
                RoadRatingCard(controller: ratings),
              // The group's alerts with their times (#849), so a rider with
              // dash-cam footage can go straight to each moment.
              if (_alerts case final alerts when alerts.isNotEmpty) ...[
                RideAlertsCard(alerts: alerts),
                const SizedBox(height: 18),
              ],
              // What the leader told the group (#854).
              if (_broadcasts case final broadcasts
                  when broadcasts.isNotEmpty) ...[
                RideBroadcastsCard(broadcasts: broadcasts),
                const SizedBox(height: 18),
              ],
              if (widget.transportEvidence != null ||
                  widget.nearbyRelayController != null ||
                  widget.internetRelayController != null)
                _buildSyncDetails(),
            ],
          ),
        ),
      );
    },
  );

  /// How the links behaved, for whoever is looking into it. Closed until asked
  /// for: a rider who has just finished has no use for it.
  Widget _buildSyncDetails() => Card(
    child: ExpansionTile(
      key: const Key('sync-relay-details'),
      shape: const Border(),
      leading: const Icon(Icons.sync),
      title: const Text('Sync & relay details'),
      childrenPadding: const EdgeInsets.all(12),
      children: [
        // First, above the two cards that describe the links as they are now:
        // this is what the ride showed (#855).
        if (widget.transportEvidence case final evidence?) ...[
          _BluetoothVerdictCard(
            evidence: evidence,
            nearbyRelayController: widget.nearbyRelayController,
            internetRelayController: widget.internetRelayController,
            rideStartedAt: widget.controller.rideStartedAt,
          ),
          const SizedBox(height: 12),
        ],
        if (widget.nearbyRelayController case final nearby?) ...[
          RelayStatusCard(
            controller: nearby,
            evidence: widget.transportEvidence,
          ),
          const SizedBox(height: 12),
        ],
        if (widget.internetRelayController case final internet?)
          InternetRelayStatusCard(controller: internet),
      ],
    ),
  );

  Future<void> _shareSummary(BuildContext context) async {
    final renderObject = context.findRenderObject();
    final origin = renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : null;
    try {
      final diagnostics = await widget.diagnostics?.call();
      await (widget.summarySharer ?? const SystemRideSummarySharer()).share(
        widget.controller.session!,
        widget.controller.events,
        distanceUnit: widget.distanceUnits.value,
        sharePositionOrigin: origin,
        diagnostics: diagnostics == null || diagnostics.isEmpty
            ? null
            : diagnostics,
      );
    } on Object catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share ride summary: $error')),
      );
    }
  }

  Future<void> _openTourJournal(BuildContext context) async {
    final session = widget.controller.session;
    if (session == null || _isSimulation) return;
    const exporter = RideSummaryExporter();
    final generatedAt = DateTime.now().toUtc();
    final summary = exporter.summarize(
      session,
      widget.controller.events,
      generatedAt: generatedAt,
    );
    final traveledRoute = exporter.traveledRoute(
      session,
      widget.controller.events,
      generatedAt: generatedAt,
    );
    final ride =
        _completedRide ??
        CompletedRide(
          rideId: session.rideId,
          rideCode: session.rideCode,
          rideName: session.rideName,
          localDisplayName: session.displayName,
          localRole: session.role,
          startedAt: summary.startedAt,
          endedAt: summary.endedAt ?? generatedAt,
          archivedAt: generatedAt,
          riderCount: summary.riderCount,
          eventCount: summary.eventCount,
          totalDistanceMeters: summary.totalDistanceMeters,
          markerSessions: const [],
          plannedRoute: widget.controller.authoritativeRoute,
          traveledRoute: traveledRoute,
        );
    final title = (ride.rideName ?? '').trim().isNotEmpty
        ? ride.rideName!.trim()
        : 'Ride ${session.rideCode}';
    final points = traveledRoute?.paths
        .expand((path) => path.points)
        .toList(growable: false);
    await TourJournalSheet.show(
      context,
      title: title,
      rideId: session.rideId,
      rides: [ride],
      distanceUnit: widget.distanceUnits.value,
      store: widget.tourJournalStore,
      defaultPoint: points != null && points.isNotEmpty ? points.last : null,
    );
  }

  Future<void> _openRecap(BuildContext context) async {
    const exporter = RideSummaryExporter();
    final generatedAt = DateTime.now();
    final summary = exporter.summarize(
      widget.controller.session!,
      widget.controller.events,
      generatedAt: generatedAt,
    );
    final route = exporter.traveledRoute(
      widget.controller.session!,
      widget.controller.events,
      generatedAt: generatedAt,
    );
    await RideRecapScreen.show(
      context,
      // The real configuration, not the empty default: without a style there is
      // no basemap to snapshot and the recap falls back to the outline (#157).
      basemapConfiguration: BasemapConfiguration.fromEnvironment(),
      summary: summary,
      routePoints: rideRecapRoutePoints(traveledRoute: route),
      distanceUnit: widget.distanceUnits.value,
    );
  }

  static String _heatmapTrimLabel(int meters, DistanceUnit unit) {
    if (meters <= 0) return unit == DistanceUnit.miles ? '0 mi' : '0 m';
    if (unit == DistanceUnit.miles) {
      final miles = meters / 1609.344;
      if (miles < 0.25) {
        final yards = (meters * 1.0936133).round();
        return '$yards yd';
      }
      final rounded = (miles * 10).round() / 10;
      final value = rounded == rounded.truncateToDouble()
          ? '${rounded.toInt()}'
          : rounded.toStringAsFixed(1);
      return '$value mi';
    }
    return switch (meters) {
      500 => '500 m',
      1000 => '1 km',
      2000 => '2 km',
      _ when meters >= 1000 && meters % 1000 == 0 => '${meters ~/ 1000} km',
      _ => '$meters m',
    };
  }
}

/// What the ride showed about phone-to-phone sharing, in plain words (#855).
///
/// Diagnostic evidence, not a product claim: it says what arrived over the direct
/// link on this ride and nothing about how well a mesh would work. It refreshes
/// whenever either link reports, because the ended ride's relays keep running to
/// deliver the last events.
class _BluetoothVerdictCard extends StatelessWidget {
  const _BluetoothVerdictCard({
    required this.evidence,
    required this.nearbyRelayController,
    required this.internetRelayController,
    required this.rideStartedAt,
  });

  final TransportEvidenceLedger evidence;
  final NearbyRelayController? nearbyRelayController;
  final InternetRelayController? internetRelayController;
  final DateTime? rideStartedAt;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      ?nearbyRelayController,
      ?internetRelayController,
    ]),
    builder: (context, _) {
      final wording = bluetoothVerdictWording(
        evidence.verdict(),
        status: nearbyRelayController?.status,
        rideStartedAt: rideStartedAt,
      );
      return Card(
        key: const Key('bluetooth-verdict-card'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bluetooth peer-to-peer',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                wording.headline,
                key: const Key('bluetooth-verdict-text'),
                style: const TextStyle(height: 1.4),
              ),
              for (final detail in wording.details)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    detail,
                    style: const TextStyle(
                      color: TecColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
