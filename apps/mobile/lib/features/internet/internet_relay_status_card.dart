import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/tec_theme.dart';
import '../../controllers/internet_relay_controller.dart';
import '../../internet/internet_relay_worker.dart';
import '../../services/build_identity.dart';

class InternetRelayStatusCard extends StatelessWidget {
  const InternetRelayStatusCard({
    super.key,
    required this.controller,
    this.identity,
    this.openUri = _launchExternally,
  });

  final InternetRelayController controller;

  /// This build's identity, for the update link. Null reads the real one; tests
  /// inject a stamped identity.
  final BuildIdentity? identity;

  /// Opens the update page. Injected so a test does not launch a browser.
  final Future<bool> Function(Uri uri) openUri;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final status = controller.status;
      final presentation = _presentation(status.phase);
      final build = identity ?? BuildIdentity.fromEnvironment();
      // The build's own track-aware destination first (a closed-testing Play
      // build needs the opt-in page, an iOS build TestFlight); the link the relay
      // sent is the fallback (#37).
      final updateUri = status.actionUrl == null
          ? null
          : build.updateDestination(status.actionUrl);
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(presentation.icon, color: presentation.color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      presentation.title,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _detail(status),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: TecColors.textMuted,
                      ),
                    ),
                    // A partial degradation is named here rather than left as an
                    // unexplained gap in the group.
                    for (final limitation in status.limitations)
                      Padding(
                        key: Key('relay-limitation-${limitation.kind.name}'),
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          limitation.message,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFFFFC857)),
                        ),
                      ),
                  ],
                ),
              ),
              if (updateUri != null)
                IconButton(
                  key: const Key('open-required-update'),
                  tooltip: build.updateActionLabel,
                  onPressed: () => unawaited(openUri(updateUri)),
                  icon: const Icon(Icons.system_update_alt),
                )
              else if (status.phase == InternetRelayPhase.failed ||
                  status.phase == InternetRelayPhase.retrying)
                IconButton(
                  key: const Key('retry-internet-relay'),
                  tooltip: 'Retry internet relay now',
                  onPressed: controller.synchronizeNow,
                  icon: const Icon(Icons.refresh),
                )
              else if (status.pendingEventCount > 0)
                Text(
                  '${status.pendingEventCount} queued',
                  style: TextStyle(
                    color: presentation.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  String _detail(InternetRelayStatus status) {
    if (status.phase == InternetRelayPhase.unconfigured) {
      return 'Set RIDE_RELAY_API_BASE_URL · no server traffic';
    }
    if (status.phase == InternetRelayPhase.updateRequired) {
      // Said here because a rider mid-ride reads this card, and the first
      // question is whether the app has stopped protecting them. It has not: the
      // gate only pauses sharing through the ride service (#37).
      return '${status.message} · SOS, alerts and navigation are not affected; '
          'sharing through the ride service is paused until you update.';
    }
    final nextAttempt = status.nextAttemptAt;
    if (nextAttempt != null) {
      final seconds = nextAttempt
          .difference(DateTime.now())
          .inSeconds
          .clamp(0, 300);
      return '${status.message} · retry in ${seconds}s';
    }
    return status.message;
  }

  _InternetPresentation _presentation(InternetRelayPhase phase) =>
      switch (phase) {
        InternetRelayPhase.unconfigured => const _InternetPresentation(
          title: 'Internet relay not configured',
          icon: Icons.cloud_off_outlined,
          color: TecColors.textMuted,
        ),
        InternetRelayPhase.stopped => const _InternetPresentation(
          title: 'Internet relay stopped',
          icon: Icons.cloud_off_outlined,
          color: TecColors.textMuted,
        ),
        InternetRelayPhase.syncing => const _InternetPresentation(
          title: 'Internet relay synchronizing',
          icon: Icons.cloud_sync_outlined,
          color: Color(0xFF62B5FF),
        ),
        InternetRelayPhase.synced => const _InternetPresentation(
          title: 'Server sync succeeded',
          icon: Icons.cloud_done_outlined,
          color: Color(0xFF6ED89A),
        ),
        InternetRelayPhase.retrying => const _InternetPresentation(
          title: 'Internet relay reconnecting',
          icon: Icons.cloud_sync_outlined,
          color: Color(0xFFFFC857),
        ),
        InternetRelayPhase.updateRequired => const _InternetPresentation(
          title: 'App update required',
          icon: Icons.system_update_alt,
          color: Color(0xFFFF5D73),
        ),
        InternetRelayPhase.serverUpgradeRequired => const _InternetPresentation(
          title: 'Ride service update required',
          icon: Icons.cloud_off_outlined,
          color: Color(0xFFFFC857),
        ),
        InternetRelayPhase.unauthorized => const _InternetPresentation(
          title: 'Internet relay credential rejected',
          icon: Icons.cloud_off_outlined,
          color: Color(0xFFFF8A4C),
        ),
        InternetRelayPhase.failed => const _InternetPresentation(
          title: 'Internet relay response rejected',
          icon: Icons.error_outline,
          color: Color(0xFFFF5D73),
        ),
      };
}

class _InternetPresentation {
  const _InternetPresentation({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;
}

Future<bool> _launchExternally(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);
