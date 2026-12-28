/// Platform-neutral freemium entitlements for Tail End Charlie.
///
/// StoreKit 2 and Google Play Billing adapters implement [EntitlementStore].
/// The rest of the app talks only to [TecEntitlements] / [LocalEntitlementService]
/// so a purchase never has to know which store sold it.
///
/// Open beta keeps [TecMonetisationConfig.enabled] false, which unlocks every
/// implemented feature. The Pro preview can still be opened from Settings.
/// Followers, joining a ride, marker drop-offs and safety alerts are never
/// gated, even after monetisation is switched on.
library;

import 'package:flutter/foundation.dart';

/// How many personal places a free rider may keep once monetisation is on.
const int freePersonalPoiLimit = 25;

/// Whether a paywall may be shown. Stationary, not joining, no SOS, not marking.
///
/// Any one of the ride-critical states returns false. The four flags are
/// independent on purpose: a caller cannot "average" them into a maybe.
bool canPresentPaywall({
  required bool isMoving,
  required bool isJoiningGroup,
  required bool isEmergencyActive,
  required bool isInMarkerMode,
}) {
  if (isMoving) return false;
  if (isJoiningGroup) return false;
  if (isEmergencyActive) return false;
  if (isInMarkerMode) return false;
  return true;
}

/// Compile-time and runtime monetisation switch.
///
/// `--dart-define=RIDE_RELAY_MONETISATION_ENABLED=true` turns charging on.
/// The default is false so the open beta stays frictionless.
class TecMonetisationConfig {
  const TecMonetisationConfig._();

  /// Compile-time default. Tests and debug builds may override at runtime
  /// through [LocalEntitlementService].
  static const bool enabled = bool.fromEnvironment(
    'RIDE_RELAY_MONETISATION_ENABLED',
    defaultValue: false,
  );
}

/// Free forever, or TEC Pro.
enum TecSubscriptionTier { free, pro }

/// Products a store adapter may sell. Prices are the UK launch figures.
enum TecPlanProduct {
  /// £29.99 a year, with a 14-day trial. Default highlighted plan.
  proAnnual,

  /// £19.99 for six months.
  proSeason,

  /// £3.99 a month.
  proMonthly,

  /// £79.99 once, as a lifetime supporter.
  proLifetime,
}

extension TecPlanProductDetails on TecPlanProduct {
  /// Store product identifier shared by StoreKit and Play Billing adapters.
  String get storeProductId => switch (this) {
    TecPlanProduct.proAnnual => 'tec_pro_annual',
    TecPlanProduct.proSeason => 'tec_pro_season',
    TecPlanProduct.proMonthly => 'tec_pro_monthly',
    TecPlanProduct.proLifetime => 'tec_pro_lifetime',
  };

  String get displayName => switch (this) {
    TecPlanProduct.proAnnual => 'Annual',
    TecPlanProduct.proSeason => '6-Month Season Pass',
    TecPlanProduct.proMonthly => 'Monthly',
    TecPlanProduct.proLifetime => 'Lifetime Supporter',
  };

  String get priceLabel => switch (this) {
    TecPlanProduct.proAnnual => '£29.99/yr',
    TecPlanProduct.proSeason => '£19.99',
    TecPlanProduct.proMonthly => '£3.99',
    TecPlanProduct.proLifetime => '£79.99',
  };

  String get billingPeriodLabel => switch (this) {
    TecPlanProduct.proAnnual => 'per year',
    TecPlanProduct.proSeason => 'for 6 months',
    TecPlanProduct.proMonthly => 'per month',
    TecPlanProduct.proLifetime => 'once',
  };

  /// Introductory trial, in days. Zero when the plan has none.
  int get trialDays => this == TecPlanProduct.proAnnual ? 14 : 0;

  bool get isDefaultHighlight => this == TecPlanProduct.proAnnual;
}

/// Features the entitlement gate knows about.
///
/// Always-free features stay available to every rider and every follower.
/// Pro features may be gated only when [TecMonetisationConfig.enabled] is true.
enum TecFeature {
  soloNavigation,
  groupRideJoinAndLead,
  markerDropOffSystem,
  safetyAlertsAndSos,
  singleOfflineCorridor,
  publicPoiContributions,
  basicPersonalPois,
  openFuelPrices,
  personalHeatmap,
  unlimitedOfflineRegions,
  circularAndAdvancedRouting,
  unlimitedPersonalPois,
  wholeGroupWatcherLink,
  liveEvChargerStatus,
  carPlayAndAndroidAuto,
  licensedCamerasAndTraffic,
}

extension TecFeatureAccess on TecFeature {
  /// True for the features that must never require Pro.
  bool get isAlwaysFree => switch (this) {
    TecFeature.soloNavigation ||
    TecFeature.groupRideJoinAndLead ||
    TecFeature.markerDropOffSystem ||
    TecFeature.safetyAlertsAndSos ||
    TecFeature.singleOfflineCorridor ||
    TecFeature.publicPoiContributions ||
    TecFeature.basicPersonalPois ||
    TecFeature.openFuelPrices ||
    TecFeature.personalHeatmap => true,
    TecFeature.unlimitedOfflineRegions ||
    TecFeature.circularAndAdvancedRouting ||
    TecFeature.unlimitedPersonalPois ||
    TecFeature.wholeGroupWatcherLink ||
    TecFeature.liveEvChargerStatus ||
    TecFeature.carPlayAndAndroidAuto ||
    TecFeature.licensedCamerasAndTraffic => false,
  };

  bool get requiresPro => !isAlwaysFree;

  String get displayName => switch (this) {
    TecFeature.soloNavigation => 'Solo navigation',
    TecFeature.groupRideJoinAndLead => 'Join and lead group rides',
    TecFeature.markerDropOffSystem => 'Marker drop-off system',
    TecFeature.safetyAlertsAndSos => 'Safety alerts and SOS',
    TecFeature.singleOfflineCorridor => 'One offline corridor',
    TecFeature.publicPoiContributions => 'Public POI contributions',
    TecFeature.basicPersonalPois => 'Personal places (up to 25)',
    TecFeature.openFuelPrices => 'Open fuel prices',
    TecFeature.personalHeatmap => 'Personal heatmap',
    TecFeature.unlimitedOfflineRegions => 'Unlimited offline regions',
    TecFeature.circularAndAdvancedRouting => 'Circular and advanced routing',
    TecFeature.unlimitedPersonalPois => 'Unlimited personal places',
    TecFeature.wholeGroupWatcherLink => 'Whole-group watcher link',
    TecFeature.liveEvChargerStatus => 'Live EV charger status',
    TecFeature.carPlayAndAndroidAuto => 'CarPlay and Android Auto',
    TecFeature.licensedCamerasAndTraffic => 'Licensed cameras and traffic',
  };
}

/// Why a gate allowed or refused a feature.
enum EntitlementDenialReason {
  none,
  requiresPro,
  personalPoiLimitReached,
}

/// Result of asking whether a feature may be used.
class EntitlementGateResult {
  const EntitlementGateResult({
    required this.allowed,
    required this.feature,
    required this.tier,
    required this.monetisationEnabled,
    this.reason = EntitlementDenialReason.none,
    this.remainingFreePersonalPois,
  });

  final bool allowed;
  final TecFeature feature;
  final TecSubscriptionTier tier;
  final bool monetisationEnabled;
  final EntitlementDenialReason reason;
  final int? remainingFreePersonalPois;

  bool get denied => !allowed;
}

/// Store-facing adapter. StoreKit 2 and Play Billing implement this.
abstract class EntitlementStore {
  Future<TecSubscriptionTier> currentTier();

  Future<void> restorePurchases();

  Future<void> refresh();
}

/// In-memory store used by tests, the open beta, and as a stand-in until a
/// billing adapter is wired.
class MemoryEntitlementStore implements EntitlementStore {
  MemoryEntitlementStore({this.tier = TecSubscriptionTier.free});

  TecSubscriptionTier tier;
  int restoreCount = 0;
  int refreshCount = 0;

  @override
  Future<TecSubscriptionTier> currentTier() async => tier;

  @override
  Future<void> restorePurchases() async {
    restoreCount += 1;
  }

  @override
  Future<void> refresh() async {
    refreshCount += 1;
  }
}

/// Local entitlement cache with restore, refresh, and a dev/beta override.
class LocalEntitlementService extends ChangeNotifier {
  LocalEntitlementService({
    EntitlementStore? store,
    bool? monetisationEnabled,
    TecSubscriptionTier initialTier = TecSubscriptionTier.free,
  }) : _store = store ?? MemoryEntitlementStore(tier: initialTier),
       _monetisationEnabled = monetisationEnabled ?? TecMonetisationConfig.enabled,
       _tier = initialTier;

  final EntitlementStore _store;
  bool _monetisationEnabled;
  TecSubscriptionTier _tier;
  TecSubscriptionTier? _devOverride;

  EntitlementStore get store => _store;

  bool get monetisationEnabled => _monetisationEnabled;

  /// Effective tier after any debug/beta override.
  TecSubscriptionTier get tier => _devOverride ?? _tier;

  TecSubscriptionTier? get debugOverride => _devOverride;

  /// Runtime switch used by tests and a future Settings debug control.
  /// Does not change the compile-time default for production builds.
  void setMonetisationEnabled(bool enabled) {
    if (_monetisationEnabled == enabled) return;
    _monetisationEnabled = enabled;
    notifyListeners();
  }

  /// Force a tier for development or beta inspection. Null clears the override.
  void setDebugOverride(TecSubscriptionTier? tier) {
    if (_devOverride == tier) return;
    _devOverride = tier;
    notifyListeners();
  }

  /// Whether [feature] may be used right now.
  bool isUnlocked(TecFeature feature) => gate(feature).allowed;

  /// Gate [feature]. Always-free features never fail this check.
  ///
  /// [personalPoiCount] is required when asking about personal places: free
  /// riders keep [TecFeature.basicPersonalPois] up to [freePersonalPoiLimit].
  EntitlementGateResult gate(
    TecFeature feature, {
    int personalPoiCount = 0,
  }) {
    if (feature.isAlwaysFree) {
      if (feature == TecFeature.basicPersonalPois &&
          _monetisationEnabled &&
          tier != TecSubscriptionTier.pro &&
          personalPoiCount >= freePersonalPoiLimit) {
        return EntitlementGateResult(
          allowed: false,
          feature: feature,
          tier: tier,
          monetisationEnabled: _monetisationEnabled,
          reason: EntitlementDenialReason.personalPoiLimitReached,
          remainingFreePersonalPois: 0,
        );
      }
      return EntitlementGateResult(
        allowed: true,
        feature: feature,
        tier: tier,
        monetisationEnabled: _monetisationEnabled,
        remainingFreePersonalPois: feature == TecFeature.basicPersonalPois
            ? (freePersonalPoiLimit - personalPoiCount).clamp(
                0,
                freePersonalPoiLimit,
              ).toInt()
            : null,
      );
    }

    if (!_monetisationEnabled || tier == TecSubscriptionTier.pro) {
      return EntitlementGateResult(
        allowed: true,
        feature: feature,
        tier: tier,
        monetisationEnabled: _monetisationEnabled,
      );
    }

    return EntitlementGateResult(
      allowed: false,
      feature: feature,
      tier: tier,
      monetisationEnabled: _monetisationEnabled,
      reason: EntitlementDenialReason.requiresPro,
    );
  }

  /// Whether another personal place may be saved.
  EntitlementGateResult gatePersonalPoiSave({required int currentCount}) {
    if (!_monetisationEnabled ||
        tier == TecSubscriptionTier.pro ||
        currentCount < freePersonalPoiLimit) {
      return gate(
        currentCount < freePersonalPoiLimit
            ? TecFeature.basicPersonalPois
            : TecFeature.unlimitedPersonalPois,
        personalPoiCount: currentCount,
      );
    }
    return gate(
      TecFeature.unlimitedPersonalPois,
      personalPoiCount: currentCount,
    );
  }

  Future<void> restorePurchases() async {
    await _store.restorePurchases();
    await refresh();
  }

  Future<void> refresh() async {
    await _store.refresh();
    _tier = await _store.currentTier();
    notifyListeners();
  }
}

/// App-facing facade Wave 2 can hold from Settings and the map.
class TecEntitlements extends ChangeNotifier {
  TecEntitlements({LocalEntitlementService? service})
    : service = service ?? LocalEntitlementService() {
    this.service.addListener(notifyListeners);
  }

  /// Shared instance for a process that has not injected a billing adapter yet.
  static final TecEntitlements instance = TecEntitlements();

  final LocalEntitlementService service;

  bool get monetisationEnabled => service.monetisationEnabled;

  TecSubscriptionTier get tier => service.tier;

  bool isUnlocked(TecFeature feature) => service.isUnlocked(feature);

  EntitlementGateResult gate(
    TecFeature feature, {
    int personalPoiCount = 0,
  }) => service.gate(feature, personalPoiCount: personalPoiCount);

  EntitlementGateResult gatePersonalPoiSave({required int currentCount}) =>
      service.gatePersonalPoiSave(currentCount: currentCount);

  Future<void> restorePurchases() => service.restorePurchases();

  Future<void> refresh() => service.refresh();

  void setDebugOverride(TecSubscriptionTier? tier) =>
      service.setDebugOverride(tier);

  void setMonetisationEnabled(bool enabled) =>
      service.setMonetisationEnabled(enabled);

  @override
  void dispose() {
    service.removeListener(notifyListeners);
    super.dispose();
  }
}
