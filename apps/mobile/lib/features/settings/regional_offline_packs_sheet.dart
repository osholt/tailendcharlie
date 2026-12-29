import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/tec_theme.dart';
import '../../services/entitlements/tec_entitlements.dart';
import '../../services/regional_offline_pack_planner.dart';

/// Queued regional touring packs, stored on this phone.
abstract final class RegionalOfflinePackSelection {
  static const preferenceKey = 'regional_offline_pack_queued_ids_v1';

  static Future<Set<String>> load({SharedPreferences? preferences}) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    return {...?prefs.getStringList(preferenceKey)};
  }

  static Future<void> save(
    Set<String> ids, {
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    await prefs.setStringList(preferenceKey, ids.toList()..sort());
  }
}

/// Curated regional offline touring packs, opened from Settings.
class RegionalOfflinePacksSheet extends StatefulWidget {
  const RegionalOfflinePacksSheet({super.key, this.entitlements});

  final TecEntitlements? entitlements;

  static Future<void> show(
    BuildContext context, {
    TecEntitlements? entitlements,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => RegionalOfflinePacksSheet(entitlements: entitlements),
  );

  @override
  State<RegionalOfflinePacksSheet> createState() =>
      _RegionalOfflinePacksSheetState();
}

class _RegionalOfflinePacksSheetState extends State<RegionalOfflinePacksSheet> {
  Set<String> _queuedIds = {};
  bool _loaded = false;

  TecEntitlements get _entitlements =>
      widget.entitlements ?? TecEntitlements.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final queued = await RegionalOfflinePackSelection.load();
      if (!mounted) return;
      setState(() {
        _queuedIds = queued;
        _loaded = true;
      });
    } on Object {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _toggle(RegionalOfflinePack pack) async {
    final next = {..._queuedIds};
    if (!next.add(pack.id)) next.remove(pack.id);
    setState(() => _queuedIds = next);
    await RegionalOfflinePackSelection.save(next);
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _entitlements.isUnlocked(
      TecFeature.unlimitedOfflineRegions,
    );
    final openBeta = !_entitlements.monetisationEnabled;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Regional offline packs',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Curated touring regions for maps and routing when you leave '
            'coverage. Free corridor downloads stay available either way.',
            style: TextStyle(color: TecColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 12),
          Text(
            openBeta
                ? 'All features are unlocked during open beta. These packs '
                      'are the Pro touring set after launch.'
                : unlocked
                ? 'Pro is active, so regional packs can be queued on this phone.'
                : 'Regional packs are a Pro touring feature. Corridor downloads '
                      'remain free.',
            style: const TextStyle(color: TecColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text(
            'Offline corridor downloads are live now. Regional routing tile '
            'downloads follow the self-hosted Valhalla cut-over. Queueing a '
            'pack stores your choice on this phone.',
            style: TextStyle(color: TecColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 18),
          if (!_loaded)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final pack in RegionalOfflinePackPlanner.packs) ...[
              _RegionalPackCard(
                pack: pack,
                queued: _queuedIds.contains(pack.id),
                onToggle: () => unawaited(_toggle(pack)),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _RegionalPackCard extends StatelessWidget {
  const _RegionalPackCard({
    required this.pack,
    required this.queued,
    required this.onToggle,
  });

  final RegionalOfflinePack pack;
  final bool queued;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final estimate = RegionalOfflinePackPlanner.estimate(pack);
    return Material(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.control),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pack.name,
                    style: const TextStyle(
                      color: TecColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(pack.tierLabel),
                  backgroundColor: TecColors.surface3,
                  side: BorderSide.none,
                  labelStyle: const TextStyle(
                    color: TecColors.caution,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              pack.countryCodes.join(' · '),
              style: const TextStyle(color: TecColors.textMuted),
            ),
            const SizedBox(height: 6),
            Text(
              '${estimate.estimatedVectorTileMb} MB vector tiles · '
              '${estimate.estimatedRoutingTileMb} MB offline routing · '
              '${estimate.estimatedTotalMb} MB total',
              style: const TextStyle(color: TecColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: queued
                  ? OutlinedButton(
                      key: Key('regional-pack-action-${pack.id}'),
                      onPressed: onToggle,
                      child: const Text('Queued · tap to remove'),
                    )
                  : FilledButton(
                      key: Key('regional-pack-action-${pack.id}'),
                      onPressed: onToggle,
                      child: const Text('Queue pack'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
