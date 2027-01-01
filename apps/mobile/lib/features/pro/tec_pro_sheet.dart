import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.tecProTitle, style: textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              l10n.tecProSubtitle,
              style: const TextStyle(color: TecColors.textMuted, height: 1.35),
            ),
            const SizedBox(height: 16),
            const _AlwaysFreeBanner(),
            if (!_monetisationEnabled) ...[
              const SizedBox(height: 12),
              const _BetaNotice(),
            ],
            const SizedBox(height: 18),
            Text(l10n.tecProFreeAndPro, style: textTheme.titleMedium),
            const SizedBox(height: 10),
            const _FeatureComparison(),
            const SizedBox(height: 18),
            Text(l10n.tecProPlans, style: textTheme.titleMedium),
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
                    ? l10n.tecProContinueWith(_selected.displayName)
                    : l10n.tecProAvailableAtLaunch,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('tec-pro-restore'),
              onPressed: _restoring ? null : _restore,
              child: Text(
                _restoring ? l10n.tecProRestoring : l10n.tecProRestorePurchases,
              ),
            ),
            if (_restoreMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _restoreMessage!,
                key: const Key('tec-pro-restore-message'),
                style: const TextStyle(color: TecColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlwaysFreeBanner extends StatelessWidget {
  const _AlwaysFreeBanner();

  @override
  Widget build(BuildContext context) => _Notice(
    key: const Key('tec-pro-always-free-banner'),
    icon: Icons.verified_outlined,
    iconColor: TecColors.ok,
    text: context.l10n.tecProAlwaysFree,
    textColor: TecColors.text,
  );
}

class _BetaNotice extends StatelessWidget {
  const _BetaNotice();

  @override
  Widget build(BuildContext context) => _Notice(
    key: const Key('tec-pro-beta-copy'),
    icon: Icons.info_outline,
    iconColor: TecColors.textMuted,
    text: context.l10n.tecProOpenBeta,
    textColor: TecColors.textMuted,
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.textColor,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final Color textColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.card),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: textColor, fontSize: 15, height: 1.35),
            ),
          ),
        ],
      ),
    ),
  );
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
          accent: TecColors.ok,
          features: free,
        ),
        const SizedBox(height: 10),
        _ComparisonCard(
          key: const Key('tec-pro-paid-card'),
          title: 'Tail End Charlie Pro',
          accent: TecColors.brand,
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
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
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
      color: selected ? TecColors.surface3 : TecColors.surface2,
      borderRadius: BorderRadius.circular(TecRadius.card),
      child: InkWell(
        key: Key('tec-pro-plan-${product.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(TecRadius.card),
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
                  color: selected ? TecColors.brand : TecColors.textMuted,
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
                          color: TecColors.textMuted,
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
