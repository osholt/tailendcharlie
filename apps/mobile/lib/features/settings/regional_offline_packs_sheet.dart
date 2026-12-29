import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/tec_theme.dart';
import '../../services/entitlements/tec_entitlements.dart';
import '../../services/regional_offline_pack_planner.dart';

/// A pack's size in gigabytes, which is the scale every pack is on.
String formatStorageMb(int megabytes) {
  final gigabytes = megabytes / 1024;
  return gigabytes > 0 && gigabytes < 0.1
      ? 'under 0.1 GB'
      : '${gigabytes.toStringAsFixed(1)} GB';
}

/// Regional touring packs the rider wants at launch, stored on this phone.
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
  Set<String> _savedIds = {};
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
      final saved = await RegionalOfflinePackSelection.load();
      if (!mounted) return;
      setState(() {
        _savedIds = saved;
        _loaded = true;
      });
    } on Object {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _toggle(RegionalOfflinePack pack) async {
    final next = {..._savedIds};
    if (!next.add(pack.id)) next.remove(pack.id);
    setState(() => _savedIds = next);
    await RegionalOfflinePackSelection.save(next);
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _entitlements.isUnlocked(
      TecFeature.unlimitedOfflineRegions,
    );
    final openBeta = !_entitlements.monetisationEnabled;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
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
              'Corridor downloads work today for any planned route. Full '
              'regional map & routing packs are coming soon.',
              style: TextStyle(color: TecColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              openBeta
                  ? 'All features are unlocked during open beta. These packs '
                        'are the Pro touring set after launch.'
                  : unlocked
                  ? 'Pro is active, so regional packs are included when they launch.'
                  : 'Regional packs are a Pro touring feature. Corridor downloads '
                        'remain free.',
              style: const TextStyle(color: TecColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nothing downloads yet. Saving a region remembers it on this '
              'phone for when regional downloads launch.',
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
                  saved: _savedIds.contains(pack.id),
                  onToggle: () => unawaited(_toggle(pack)),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _RegionalPackCard extends StatelessWidget {
  const _RegionalPackCard({
    required this.pack,
    required this.saved,
    required this.onToggle,
  });

  final RegionalOfflinePack pack;
  final bool saved;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final estimate = RegionalOfflinePackPlanner.estimate(pack);
    return Material(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.card),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The pill drops under a long name rather than running off the card.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  pack.name,
                  style: const TextStyle(
                    color: TecColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(pack.tierLabel),
                  backgroundColor: TecColors.surface3,
                  side: BorderSide.none,
                  labelStyle: const TextStyle(
                    color: TecColors.textMuted,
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
              'About ${formatStorageMb(estimate.estimatedTotalMb)}: '
              '${formatStorageMb(estimate.estimatedVectorTileMb)} maps · '
              '${formatStorageMb(estimate.estimatedRoutingTileMb)} routing',
              style: const TextStyle(color: TecColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 12),
            Semantics(
              selected: saved,
              child: OutlinedButton.icon(
                key: Key('regional-pack-action-${pack.id}'),
                onPressed: onToggle,
                icon: Icon(
                  saved ? Icons.bookmark_added : Icons.bookmark_add_outlined,
                ),
                label: Text(saved ? 'Saved for launch' : 'Save for launch'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
