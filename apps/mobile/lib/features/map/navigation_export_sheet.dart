import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/navigation_export.dart';

class NavigationExportSheet extends StatelessWidget {
  const NavigationExportSheet({super.key});

  static Future<NavigationTarget?> show(BuildContext context) =>
      showModalBottomSheet<NavigationTarget>(
        context: context,
        backgroundColor: TecColors.surface1,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => const NavigationExportSheet(),
      );

  static NavigationPlatform get _currentPlatform =>
      switch (defaultTargetPlatform) {
        TargetPlatform.android => NavigationPlatform.android,
        _ => NavigationPlatform.iOS,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Filtered through the capability registry - not just for today's list
    // (every entry currently supports both platforms), but so a future
    // platform-exclusive integration is actually excluded here rather than
    // requiring someone to remember to update this sheet separately.
    final capabilities = navigationCapabilitiesFor(_currentPlatform).toList();
    final directLinks = capabilities
        .where(
          (capability) =>
              capability.transport == NavigationHandoffTransport.directLink,
        )
        .toList();
    final gpxShares = capabilities
        .where(
          (capability) =>
              capability.transport == NavigationHandoffTransport.gpxShare,
        )
        .toList();
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 18, 6),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('navigation-export-back'),
                    tooltip: l10n.backLabel,
                    onPressed: () => Navigator.of(context).pop(),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.arrow_back, color: TecColors.text),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      l10n.navigateOrExportTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                children: [
                  const Text(
                    'Direct links cannot transfer an exact GPX route. Use GPX '
                    'sharing for motorcycle navigation apps and connected bike '
                    'devices.',
                    style: TextStyle(color: TecColors.textMuted, height: 1.35),
                  ),
                  if (directLinks.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _SectionHeading('Quick navigation links'),
                    const SizedBox(height: 8),
                    for (var i = 0; i < directLinks.length; i += 1)
                      _GroupedTargetRow(
                        target: directLinks[i].target,
                        isFirst: i == 0,
                        isLast: i == directLinks.length - 1,
                      ),
                  ],
                  if (gpxShares.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const _SectionHeading('Exact route · GPX & sat-nav apps'),
                    const SizedBox(height: 8),
                    for (var i = 0; i < gpxShares.length; i += 1)
                      _GroupedTargetRow(
                        target: gpxShares[i].target,
                        isFirst: i == 0,
                        isLast: i == gpxShares.length - 1,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      title,
      style: const TextStyle(
        color: TecColors.textMuted,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    ),
  );
}

class _GroupedTargetRow extends StatelessWidget {
  const _GroupedTargetRow({
    required this.target,
    required this.isFirst,
    required this.isLast,
  });

  final NavigationTarget target;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(TecRadius.card) : Radius.zero,
      bottom: isLast ? const Radius.circular(TecRadius.card) : Radius.zero,
    );
    return Material(
      color: TecColors.surface2,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isFirst)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 68,
              color: TecColors.hairline,
            ),
          _TargetTile(target: target),
        ],
      ),
    );
  }
}

class _TargetTile extends StatelessWidget {
  const _TargetTile({required this.target});

  final NavigationTarget target;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Navigator.pop(context, target),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: TecColors.surface3,
                borderRadius: BorderRadius.circular(TecRadius.control),
              ),
              alignment: Alignment.center,
              child: Icon(_icon(target), size: 22, color: TecColors.text),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    target.label,
                    style: const TextStyle(
                      color: TecColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    target.limitation,
                    style: const TextStyle(
                      color: TecColors.textMuted,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              target.hasDocumentedDirectLink
                  ? Icons.open_in_new
                  : Icons.ios_share_outlined,
              size: 20,
              color: TecColors.textMuted,
            ),
          ],
        ),
      ),
    ),
  );

  static IconData _icon(NavigationTarget target) => switch (target) {
    NavigationTarget.shareGpx => Icons.file_upload_outlined,
    NavigationTarget.googleMaps => Icons.map_outlined,
    NavigationTarget.waze => Icons.navigation_outlined,
    NavigationTarget.calimoto => Icons.route_outlined,
    NavigationTarget.myRouteApp => Icons.alt_route,
    NavigationTarget.garmin => Icons.gps_fixed,
    NavigationTarget.bmwMotorrad => Icons.two_wheeler,
    NavigationTarget.harleyDavidson => Icons.two_wheeler,
  };
}
