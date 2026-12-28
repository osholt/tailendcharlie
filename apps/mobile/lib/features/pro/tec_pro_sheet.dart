import 'package:flutter/material.dart';

import '../../services/entitlements/tec_entitlements.dart';

/// Honest, gloves-friendly Tail End Charlie Pro sheet.
///
/// Wave 2 can present this from Settings with [TecProSheet.show]. The sheet
/// never starts a purchase while the rider is moving, joining, in SOS or
/// marking: callers must consult [canPresentPaywall] before showing it on a
/// ride surface. Settings may open the preview at any time the phone is in
/// the rider's hands.
class TecProSheet extends StatefulWidget {
  const TecProSheet({
    super.key,
    this.entitlements,
    this.monetisationEnabled,
    this.onRestorePurchases,
    this.onSelectPlan,
  });

  final TecEntitlements? entitlements;

  /// Overrides [TecEntitlements.monetisationEnabled] when set. Tests use this
  /// to render both the open-beta copy and the launch plan picker.
  final bool? monetisationEnabled;

  final Future<void> Function()? onRestorePurchases;
  final ValueChanged<TecPlanProduct>? onSelectPlan;

  static const alwaysFreeBanner =
      'Always free for every rider & group. Joining a ride, safety alerts, '
      'marker drop-offs, solo navigation and public POI edits never require Pro.';

  static const openBetaCopy =
      'All features are unlocked during open beta. Pro plans will activate '
      'via the App Store / Google Play at public launch.';

  static Future<void> show(
    BuildContext context, {
    TecEntitlements? entitlements,
    bool? monetisationEnabled,
    Future<void> Function()? onRestorePurchases,
    ValueChanged<TecPlanProduct>? onSelectPlan,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171D25),
      builder: (_) => TecProSheet(
        entitlements: entitlements,
        monetisationEnabled: monetisationEnabled,
        onRestorePurchases: onRestorePurchases,
        onSelectPlan: onSelectPlan,
      ),
    );
  }

  @override
  State<TecProSheet> createState() => _TecProSheetState();
}

class _TecProSheetState extends State<TecProSheet> {
  TecPlanProduct _selected = TecPlanProduct.proAnnual;
  bool _restoring = false;
  String? _restoreMessage;

  TecEntitlements get _entitlements =>
      widget.entitlements ?? TecEntitlements.instance;

  bool get _monetisationEnabled =>
      widget.monetisationEnabled ?? _entitlements.monetisationEnabled;

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _restoreMessage = null;
    });
    try {
      if (widget.onRestorePurchases != null) {
        await widget.onRestorePurchases!();
      } else {
        await _entitlements.restorePurchases();
      }
      if (!mounted) return;
      setState(() {
        _restoreMessage = _monetisationEnabled
            ? 'Purchases restored.'
            : 'Nothing to restore during open beta.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _restoreMessage = 'Purchases could not be restored. Try again later.';
      });
    } finally {
      if (mounted) {
        setState(() => _restoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tail End Charlie Pro', style: textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text(
            'Optional extras for riders who want more planning tools. '
            'The group ride itself stays free.',
            style: TextStyle(color: Color(0xFF98A3B1), height: 1.35),
          ),
          const SizedBox(height: 16),
          _AlwaysFreeBanner(),
          if (!_monetisationEnabled) ...[
            const SizedBox(height: 12),
            const _BetaNotice(),
          ],
          const SizedBox(height: 18),
          Text('Free and Pro', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          const _FeatureComparison(),
          const SizedBox(height: 18),
          Text('Plans', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          for (final product in TecPlanProduct.values) ...[
            _PlanCard(
              product: product,
              selected: _selected == product,
              enabled: _monetisationEnabled,
              onTap: () {
                setState(() => _selected = product);
                widget.onSelectPlan?.call(product);
              },
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('tec-pro-continue'),
            onPressed: _monetisationEnabled
                ? () => widget.onSelectPlan?.call(_selected)
                : null,
            child: Text(
              _monetisationEnabled
                  ? 'Continue with ${_selected.displayName}'
                  : 'Available at public launch',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            key: const Key('tec-pro-restore'),
            onPressed: _restoring ? null : _restore,
            child: Text(_restoring ? 'Restoring…' : 'Restore purchases'),
          ),
          if (_restoreMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _restoreMessage!,
              key: const Key('tec-pro-restore-message'),
              style: const TextStyle(color: Color(0xFF98A3B1)),
            ),
          ],
        ],
      ),
    );
  }
}

class _AlwaysFreeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('tec-pro-always-free-banner'),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2A22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3DDC97)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          TecProSheet.alwaysFreeBanner,
          style: TextStyle(
            color: Color(0xFFE8FFF4),
            fontSize: 16,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BetaNotice extends StatelessWidget {
  const _BetaNotice();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const Key('tec-pro-beta-copy'),
      decoration: BoxDecoration(
        color: const Color(0xFF241C14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF7A1A)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          TecProSheet.openBetaCopy,
          style: TextStyle(
            color: Color(0xFFFFE6D4),
            fontSize: 15,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}

class _FeatureComparison extends StatelessWidget {
  const _FeatureComparison();

  @override
  Widget build(BuildContext context) {
    const free = [
      TecFeature.soloNavigation,
      TecFeature.groupRideJoinAndLead,
      TecFeature.markerDropOffSystem,
      TecFeature.safetyAlertsAndSos,
      TecFeature.singleOfflineCorridor,
      TecFeature.basicPersonalPois,
      TecFeature.openFuelPrices,
      TecFeature.personalHeatmap,
    ];
    const pro = [
      TecFeature.unlimitedOfflineRegions,
      TecFeature.circularAndAdvancedRouting,
      TecFeature.unlimitedPersonalPois,
      TecFeature.wholeGroupWatcherLink,
      TecFeature.liveEvChargerStatus,
      TecFeature.carPlayAndAndroidAuto,
      TecFeature.licensedCamerasAndTraffic,
    ];
    return Column(
      children: [
        _ComparisonCard(
          key: const Key('tec-pro-free-card'),
          title: 'Always free',
          accent: const Color(0xFF3DDC97),
          features: free,
        ),
        const SizedBox(height: 10),
        _ComparisonCard(
          key: const Key('tec-pro-paid-card'),
          title: 'TEC Pro',
          accent: const Color(0xFFFF7A1A),
          features: pro,
        ),
      ],
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    super.key,
    required this.title,
    required this.accent,
    required this.features,
  });

  final String title;
  final Color accent;
  final List<TecFeature> features;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF111720),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A3441)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, size: 18, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature.displayName,
                        style: const TextStyle(fontSize: 15, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.product,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final TecPlanProduct product;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highlight = product.isDefaultHighlight;
    return Material(
      color: selected ? const Color(0xFF2A2118) : const Color(0xFF111720),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('tec-pro-plan-${product.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected
                      ? const Color(0xFFFF7A1A)
                      : const Color(0xFF98A3B1),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        [
                          product.priceLabel,
                          product.billingPeriodLabel,
                          if (product.trialDays > 0)
                            '${product.trialDays}-day trial',
                          if (highlight) 'Best value',
                          if (!enabled) 'Preview',
                        ].join(' · '),
                        style: const TextStyle(
                          color: Color(0xFF98A3B1),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
