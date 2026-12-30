import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/tec_theme.dart';
import '../../controllers/distance_unit_controller.dart';
import '../../controllers/internet_relay_controller.dart';
import '../../controllers/ride_controller.dart';
import '../../controllers/nearby_relay_controller.dart';
import '../../controllers/marker_assistance_controller.dart';
import '../../domain/quick_message.dart';
import '../../domain/ride_coordination_mode.dart';
import '../../domain/ride_event.dart';
import '../../domain/ride_role.dart';
import '../../services/ride_connectivity_summary.dart';
import '../../services/transport_evidence_ledger.dart';
import '../internet/internet_relay_status_card.dart';
import '../nearby/relay_status_card.dart';
import '../settings/settings_group.dart';
import 'ride_invitation_qr_sheet.dart';
import 'marker_assistance_widgets.dart';

class RideDashboard extends StatelessWidget {
  const RideDashboard({
    super.key,
    required this.controller,
    required this.distanceUnits,
    required this.rideActions,
    this.relayController,
    this.transportEvidence,
    this.markerAssistanceController,
    this.internetRelayController,
    this.onSendQuickMessage,
    this.localObserverAssistanceActive = false,
    this.serviceWarning,
    this.connectivity,
    this.sharingStatus,
  });

  final RideController controller;
  final DistanceUnitController distanceUnits;
  final Widget rideActions;
  final NearbyRelayController? relayController;

  /// Which route delivered each update from the other riders (#855), for the
  /// Bluetooth card's line about what has been received.
  final TransportEvidenceLedger? transportEvidence;
  final MarkerAssistanceController? markerAssistanceController;
  final InternetRelayController? internetRelayController;
  final Future<void> Function(QuickMessage)? onSendQuickMessage;

  final bool localObserverAssistanceActive;
  final String? serviceWarning;

  /// The reconciled answer to "is the group seeing where I am".
  final RideConnectivitySummary? connectivity;

  /// Whether this phone is sharing the rider's position, in words, with the one
  /// action that goes with it (#859). Null for a ride that shares with nobody.
  final Widget? sharingStatus;

  @override
  Widget build(BuildContext context) {
    final session = controller.session!;
    final mode = controller.coordinationMode;
    final isSolo = mode == RideCoordinationMode.solo;
    final usesMarkers = mode.usesSecondBikeDropOff;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride'),
        backgroundColor: Colors.transparent,
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([controller, ?markerAssistanceController]),
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CardTheme(
              // The same card as the groups between them.
              data: Theme.of(
                context,
              ).cardTheme.copyWith(color: TecColors.surface1),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  _RideHeader(
                    rideCode: session.rideCode,
                    displayName: session.displayName,
                    role: controller.session!.role,
                    coordinationMode: mode,
                    onRoleChanged: controller.setRole,
                  ),
                  rideActions,
                  // One answer above the per-channel cards (#174). Three accurate
                  // cards that disagreed left a rider unable to tell whether the
                  // app was working; the channels keep their own detail below.
                  if (!isSolo)
                    _CardSection(
                      title: 'Connection',
                      children: [
                        ?sharingStatus,
                        if (connectivity case final connectivity?)
                          _ConnectivitySummaryCard(summary: connectivity),
                        if (internetRelayController case final internet?)
                          InternetRelayStatusCard(controller: internet),
                        if (relayController case final relay?)
                          RelayStatusCard(
                            controller: relay,
                            evidence: transportEvidence,
                          ),
                        _EventQueueCard(controller: controller),
                      ],
                    ),
                  if (serviceWarning case final warning?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: _ServiceWarning(message: warning),
                    ),
                  if (usesMarkers)
                    _CardSection(
                      title: 'Marking',
                      children: [
                        if (markerAssistanceController case final assistance?
                            when assistance.hasSuggestion)
                          MarkerAssistancePrompt(
                            controller: assistance,
                            distanceUnit: distanceUnits.value,
                          ),
                        _MarkerCard(controller: controller),
                        MarkerStatisticsCard(
                          summary: controller.markingSummary,
                        ),
                      ],
                    ),
                  if (!isSolo) ...[
                    SettingsGroup(
                      title: 'Quick messages',
                      children: [
                        QuickMessageGrid(
                          busy: controller.busy,
                          onSend:
                              onSendQuickMessage ?? controller.sendQuickMessage,
                          showResolved: localObserverAssistanceActive,
                        ),
                      ],
                    ),
                    if (session.role == RideRole.lead)
                      _RideCodeCard(controller: controller),
                  ],
                  _EventTimeline(controller: controller),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A heading over cards that each stand on their own, spaced like the buttons.
class _CardSection extends StatelessWidget {
  const _CardSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroupTitle(title),
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: TecSize.gap),
          child,
        ],
      ],
    ),
  );
}

class _RideHeader extends StatelessWidget {
  const _RideHeader({
    required this.rideCode,
    required this.displayName,
    required this.role,
    required this.coordinationMode,
    required this.onRoleChanged,
  });

  final String rideCode;
  final String displayName;
  final RideRole role;
  final RideCoordinationMode coordinationMode;
  final ValueChanged<RideRole> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TecColors.surface1,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  coordinationMode == RideCoordinationMode.solo
                      ? 'Solo ride'
                      : 'Ride $rideCode',
                  style: const TextStyle(color: TecColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (coordinationMode != RideCoordinationMode.solo)
            DropdownButtonHideUnderline(
              child: DropdownButton<RideRole>(
                value: role,
                borderRadius: BorderRadius.circular(TecRadius.control),
                items: RideRole.values
                    .where((item) => item != RideRole.marker || role == item)
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: role == RideRole.marker
                    ? null
                    : (value) {
                        if (value != null) {
                          onRoleChanged(value);
                        }
                      },
              ),
            ),
        ],
      ),
    );
  }
}

/// What this phone has stored and not yet handed on. The roster is a row in
/// **Ride actions**, so it is not repeated under this.
class _EventQueueCard extends StatelessWidget {
  const _EventQueueCard({required this.controller});

  final RideController controller;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.cloud_queue),
      title: const Text('Event queue'),
      subtitle: Text(
        '${controller.pendingEventCount} events stored on this phone until '
        'they can be sent',
      ),
    ),
  );
}

/// The one connectivity answer, above the channels that produced it (#174).
class _ConnectivitySummaryCard extends StatelessWidget {
  const _ConnectivitySummaryCard({required this.summary});

  final RideConnectivitySummary summary;

  @override
  Widget build(BuildContext context) {
    final (icon, colour) = switch (summary.state) {
      RideConnectivityState.reaching => (
        Icons.check_circle_outline,
        TecColors.ok,
      ),
      RideConnectivityState.degraded => (Icons.access_time, TecColors.caution),
      RideConnectivityState.notReaching => (
        Icons.error_outline,
        TecColors.dangerText,
      ),
      RideConnectivityState.inactive => (
        Icons.cloud_off_outlined,
        TecColors.textMuted,
      ),
    };
    return Card(
      key: const Key('ride-connectivity-summary'),
      child: ListTile(
        leading: Icon(icon, color: colour),
        title: Text(summary.headline),
        subtitle: Text(summary.detail),
      ),
    );
  }
}

class _ServiceWarning extends StatelessWidget {
  const _ServiceWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: TecColors.surface2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TecRadius.card),
    ),
    child: ListTile(
      leading: const Icon(Icons.info_outline, color: TecColors.caution),
      title: const Text('Service limitation'),
      subtitle: Text(message),
    ),
  );
}

class _MarkerCard extends StatelessWidget {
  const _MarkerCard({required this.controller});

  final RideController controller;

  @override
  Widget build(BuildContext context) {
    final active = controller.markerActive;
    final rideStarted = controller.rideStarted;
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: active
            ? Color.alphaBlend(
                primary.withValues(alpha: 0.16),
                TecColors.surface1,
              )
            : TecColors.surface1,
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
      child: Row(
        children: [
          Icon(
            Icons.signpost_outlined,
            color: active ? primary : TecColors.textMuted,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active ? 'Marking this junction' : 'Marker mode',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  active
                      ? controller.tecPassedCurrentMarker
                            ? 'TEC passed · ${controller.verifiedMarkerPassCount} '
                                  'verified riders'
                            : '${controller.verifiedMarkerPassCount} verified · '
                                  '${controller.markerPassCount} total riders'
                      : rideStarted
                      ? 'Assistance only suggests; you always confirm marker mode'
                      : 'Marker assistance begins after the leader starts the ride',
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonal(
            onPressed: controller.busy || !rideStarted
                ? null
                : active
                ? controller.endMarker
                : controller.startMarker,
            child: Text(active ? 'Finish' : 'Start'),
          ),
        ],
      ),
    );
  }
}

class QuickMessageGrid extends StatelessWidget {
  const QuickMessageGrid({
    super.key,
    required this.busy,
    required this.onSend,
    this.showResolved = false,
  });

  final bool busy;
  final Future<void> Function(QuickMessage) onSend;
  final bool showResolved;

  static const _messages = [
    (QuickMessage.stopped, Icons.pause_circle_outline),
    (QuickMessage.mechanical, Icons.build_outlined),
    (QuickMessage.fuel, Icons.local_gas_station_outlined),
    (QuickMessage.assistance, Icons.sos_outlined),
    (QuickMessage.routeBlocked, Icons.block_outlined),
    (QuickMessage.emergencyStop, Icons.warning_amber_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    // Two to a row on a phone, so the longest label ("Emergency stop") needs
    // the room the usual button inset would take.
    final style = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 540 ? 3 : 2;
        return GridView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: TecSize.gap,
            mainAxisSpacing: TecSize.gap,
            mainAxisExtent: TecSize.control,
          ),
          children: [
            for (final (message, icon) in _messages)
              OutlinedButton.icon(
                style: style,
                onPressed: busy ? null : () => onSend(message),
                icon: Icon(
                  icon,
                  color: message.priority == EventPriority.critical
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
                label: Text(
                  message.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (showResolved)
              OutlinedButton.icon(
                key: const Key('observer-assistance-resolved'),
                style: style,
                onPressed: busy ? null : () => onSend(QuickMessage.resolved),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Resolved / I’m OK'),
              ),
          ],
        );
      },
    );
  }
}

class _RideCodeCard extends StatelessWidget {
  const _RideCodeCard({required this.controller});

  final RideController controller;

  @override
  Widget build(BuildContext context) {
    final session = controller.session!;
    return SettingsGroup(
      title: 'Share this ride code',
      children: [
        Text(
          session.rideCode,
          style: const TextStyle(
            color: TecColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 28,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 12),
        // The only way in that needs no signal. Sharing a code or an invite
        // both end in a relay lookup, so in a car park with no bars they do
        // nothing at all (#279).
        OutlinedButton.icon(
          key: const Key('show-invitation-qr'),
          onPressed: () => RideInvitationQrSheet.show(context, session),
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Show QR'),
        ),
        const SizedBox(height: TecSize.gap),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: session.rideCode)),
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Copy'),
              ),
            ),
            const SizedBox(width: TecSize.gap),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text: controller.rideCodeShareText,
                    subject: 'Join my Tail End Charlie group',
                  ),
                ),
                icon: const Icon(Icons.ios_share),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EventTimeline extends StatelessWidget {
  const _EventTimeline({required this.controller});

  final RideController controller;

  @override
  Widget build(BuildContext context) {
    final events = controller.events.reversed.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsGroupTitle('Latest ${events.length} events'),
        Card(
          child: events.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No ride events yet.'),
                )
              : Column(
                  children: [
                    for (var index = 0; index < events.length; index++) ...[
                      _EventRow(event: events[index]),
                      if (index != events.length - 1)
                        const Divider(height: 1, indent: 56),
                    ],
                  ],
                ),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: 10),
          const Text(
            'Debug build: transport acknowledgements are not yet connected, so '
            'events correctly remain queued.',
            style: TextStyle(color: TecColors.textMuted, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// One journal row for a status message: its label, and for one of the leader's
/// broadcasts who sent it, so the journal reads "Oliver: Pull over" rather than a
/// bare instruction (#854).
@visibleForTesting
String statusMessageRowTitle(RideEvent event) {
  final label = event.payload['label'] as String? ?? 'Status message';
  final kind = tryParseQuickMessage(event.payload['message']);
  if (kind == null || !kind.isLeaderBroadcast) return label;
  final sender = event.payload['senderDisplayName'];
  return sender is String && sender.trim().isNotEmpty
      ? '${sender.trim()}: $label'
      : 'Leader: $label';
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final RideEvent event;

  @override
  Widget build(BuildContext context) {
    final title = switch (event.type) {
      RideEventType.rideCreated => 'Ride created',
      RideEventType.riderJoined => 'Joined ride',
      RideEventType.riderLeft => 'Left ride',
      RideEventType.roleChanged => 'Role changed',
      RideEventType.rideStarted => 'Ride started',
      RideEventType.markerStarted => 'Marker started',
      RideEventType.markerPass => 'Rider passed marker',
      RideEventType.markerEnded => 'Marker finished',
      // Also the acknowledgement of another rider's message, which is a
      // `statusMessage` carrying `acknowledgesQuickMessageEventId` and the label
      // "Seen: <what they raised>" (#151). One row either way: the log records
      // what went into the journal, and the ride surface is where a rider is
      // actually told (`_QuickMessageAlertCard` in the map).
      RideEventType.statusMessage => statusMessageRowTitle(event),
      RideEventType.riderLocationUpdated => 'Location updated',
      RideEventType.hazardReported => 'Hazard reported',
      RideEventType.hazardCleared => 'Hazard cleared',
      RideEventType.routeDeviationChanged => 'Route status changed',
      RideEventType.routeAlertAcknowledged => 'Route alert acknowledged',
      RideEventType.routeRevisionChunk => 'Route revision received',
      RideEventType.routeRevisionPublished => 'Group route updated',
      RideEventType.routeCleared => 'Group route cleared',
      RideEventType.ridePaused => 'Ride paused',
      RideEventType.rideResumed => 'Ride resumed',
      RideEventType.rideEnded => 'Ride ended',
      // Says what happened rather than what it undid: the journal keeps both
      // events, and a rider reading the log should see the sequence.
      RideEventType.rideReopened => 'Ride reopened by the leader',
      RideEventType.iceInfoShared => 'Emergency contact shared',
      RideEventType.iceInfoViewed => 'Emergency contact viewed',
      RideEventType.tecRoleRequested => 'Tail End Charlie requested',
      RideEventType.tecRoleResponded =>
        event.payload['accepted'] == true
            ? 'Tail End Charlie accepted'
            : 'Tail End Charlie declined',
      RideEventType.rejoinRouteShared =>
        (event.payload['share'] as Map?)?['cleared'] == true
            ? 'Rejoin route cleared'
            : 'Rejoin route shared with the leader',
      // #188. The activity list says a number was shared and with whom, never
      // what the number is: this is a log, not a place to read a number off a
      // screen.
      RideEventType.riderContactShared =>
        event.payload['recipientRiderIds'] == null
            ? 'Phone number shared with the ride'
            : 'Phone number shared with the leader and TEC',
    };
    final time = TimeOfDay.fromDateTime(event.createdAt).format(context);
    return ListTile(
      dense: true,
      leading: Icon(
        event.acknowledged ? Icons.cloud_done_outlined : Icons.schedule_send,
        size: 20,
        color: event.acknowledged ? TecColors.ok : TecColors.caution,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(event.acknowledged ? 'Delivered' : 'Stored locally'),
      trailing: Text(time, style: const TextStyle(color: TecColors.textMuted)),
    );
  }
}
