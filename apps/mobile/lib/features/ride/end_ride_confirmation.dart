import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../controllers/ride_controller.dart';
import 'marker_assistance_widgets.dart';

/// The one confirmation for ending a ride, wherever it is reached from.
///
/// Ending a ride is the app's most destructive action — it stops the group, not
/// just this phone. It used to be offered independently by the ride menu and
/// dashboard header, with different dialogs saying different things (#306).
///
/// The two were not merely worded differently. Only the ride menu's told the
/// leader whether the ride could be resumed, including the sentence "this
/// action cannot be undone for the group" when the relay cannot carry a reopen.
/// Only the dashboard's showed the marking summary and offered to share it
/// first. **So whether a leader learned that ending the ride was irreversible
/// depended on which button they happened to press.**
///
/// This is the union of the two, not the intersection: nothing either of them
/// said was lost. The consolidation now routes the map and Ride actions through
/// one combined Leave-or-end decision before this confirmation.
/// Whether this rider may end the ride for everyone.
///
/// One named decision for every surface that offers it, because there were
/// three separate expressions of it and two were wrong. `RideController.endRide`
/// accepts `isLocalRideLeader`, and the ride menu offers the action on the same
/// — but the shell's end-ride guard and the map's exit dialog both read
/// `session?.role == RideRole.lead`, which is **false while the leader is acting
/// as the marker**. So a leader marking a junction was refused an action the
/// controller would have accepted: End ride did nothing at all, and LEAVE showed
/// the follower's dialog with no "End for everyone" (#306).
bool canEndRideForEveryone(RideController controller) =>
    controller.isLocalRideLeader;

/// What leaving a Ride Lab simulation does. A simulation is never archived and
/// its riders are not real, so none of the wording about a group, other phones
/// or a kept recording applies to it.
const leaveSimulationConsequence =
    'The simulated ride closes. Nothing was shared and nothing is saved.';

Future<bool> confirmEndRide(
  BuildContext context, {
  required RideController controller,
  required bool relayCanCarryReopen,
  Future<void> Function()? onShareSummary,
}) async {
  // Offering an action and then silently refusing it is worse than not
  // offering it; see [canEndRideForEveryone].
  if (!canEndRideForEveryone(controller)) return false;
  final summary = controller.markingSummary;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('End this ride?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            endRideConsequence(
              relayCanCarryReopen: relayCanCarryReopen,
              isSolo: !controller.coordinationMode.isGroup,
            ),
          ),
          // Nobody marked anything on most rides, and a row of noughts between
          // the consequence and the button is a row to read for nothing.
          if (summary.sessions.isNotEmpty) ...[
            const SizedBox(height: 14),
            EndRideMarkingSummary(summary: summary),
          ],
        ],
      ),
      actions: [
        if (onShareSummary != null)
          TextButton.icon(
            key: const Key('end-ride-share-summary'),
            onPressed: () => onShareSummary(),
            icon: const Icon(Icons.summarize_outlined),
            label: const Text('Share summary'),
          ),
        TextButton(
          key: const Key('cancel-end-ride'),
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm-end-ride'),
          style: FilledButton.styleFrom(
            backgroundColor: TecColors.danger,
            foregroundColor: TecColors.onDanger,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('End ride'),
        ),
      ],
    ),
  );
  if (!(confirmed ?? false)) return false;
  await controller.endRide();
  return true;
}

/// What ending the ride actually does, in one place so the two entry points
/// cannot disagree about whether it can be undone.
///
/// The irreversibility sentence is the half that was missing from the dashboard
/// dialog, and it is the half a leader needs most.
String endRideConsequence({
  required bool relayCanCarryReopen,
  bool isSolo = false,
}) {
  // A solo ride has no group to end it for and no other phones to fail to
  // resume it on. Saying so anyway told a rider alone on a road that they were
  // about to affect people who were not there (#362).
  final ending = isSolo
      ? 'This ends your ride. Location sharing stops on this phone.'
      : 'This ends the group ride for everyone. Location sharing stops on this '
            'phone.';
  final after = relayCanCarryReopen
      ? 'You can resume it within 24 hours with the same ride code.'
      : isSolo
      ? 'This relay cannot resume an ended ride, so it cannot be undone.'
      : 'This relay cannot resume an ended ride, so it cannot be undone for the '
            'group.';
  return '$ending\n\n$after';
}
