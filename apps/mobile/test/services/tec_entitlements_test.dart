import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/entitlements/tec_entitlements.dart';

void main() {
  const alwaysFree = <TecFeature>[
    TecFeature.soloNavigation,
    TecFeature.groupRideJoinAndLead,
    TecFeature.markerDropOffSystem,
    TecFeature.safetyAlertsAndSos,
    TecFeature.singleOfflineCorridor,
    TecFeature.publicPoiContributions,
    TecFeature.basicPersonalPois,
    TecFeature.openFuelPrices,
    TecFeature.personalHeatmap,
  ];

  const proFeatures = <TecFeature>[
    TecFeature.unlimitedOfflineRegions,
    TecFeature.circularAndAdvancedRouting,
    TecFeature.unlimitedPersonalPois,
    TecFeature.wholeGroupWatcherLink,
    TecFeature.liveEvChargerStatus,
    TecFeature.carPlayAndAndroidAuto,
    TecFeature.licensedCamerasAndTraffic,
  ];

  test('open beta leaves monetisation off unless the dart-define is set', () {
    expect(TecMonetisationConfig.enabled, isFalse);
    expect(freePersonalPoiLimit, 25);
  });

  test('plan products carry the UK launch prices and annual trial', () {
    expect(TecPlanProduct.proAnnual.priceLabel, '£29.99/yr');
    expect(TecPlanProduct.proAnnual.trialDays, 14);
    expect(TecPlanProduct.proAnnual.isDefaultHighlight, isTrue);
    expect(TecPlanProduct.proSeason.priceLabel, '£19.99');
    expect(TecPlanProduct.proMonthly.priceLabel, '£3.99');
    expect(TecPlanProduct.proLifetime.priceLabel, '£79.99');
    expect(TecPlanProduct.proSeason.trialDays, 0);
  });

  test('always-free features are never treated as Pro', () {
    for (final feature in alwaysFree) {
      expect(feature.isAlwaysFree, isTrue, reason: feature.name);
      expect(feature.requiresPro, isFalse, reason: feature.name);
    }
    for (final feature in proFeatures) {
      expect(feature.requiresPro, isTrue, reason: feature.name);
    }
  });

  test(
    'followers and safety features stay unlocked when monetisation is on',
    () {
      final service = LocalEntitlementService(
        monetisationEnabled: true,
        initialTier: TecSubscriptionTier.free,
      );

      for (final feature in alwaysFree) {
        final result = service.gate(feature);
        expect(result.allowed, isTrue, reason: feature.name);
        expect(
          result.reason,
          EntitlementDenialReason.none,
          reason: feature.name,
        );
      }

      expect(service.isUnlocked(TecFeature.groupRideJoinAndLead), isTrue);
      expect(service.isUnlocked(TecFeature.markerDropOffSystem), isTrue);
      expect(service.isUnlocked(TecFeature.safetyAlertsAndSos), isTrue);
      expect(service.isUnlocked(TecFeature.soloNavigation), isTrue);
    },
  );

  test(
    'Pro features lock only when monetisation is on and the rider is free',
    () {
      final locked = LocalEntitlementService(
        monetisationEnabled: true,
        initialTier: TecSubscriptionTier.free,
      );
      for (final feature in proFeatures) {
        final result = locked.gate(feature);
        expect(result.allowed, isFalse, reason: feature.name);
        expect(result.reason, EntitlementDenialReason.requiresPro);
      }

      final beta = LocalEntitlementService(monetisationEnabled: false);
      for (final feature in [...alwaysFree, ...proFeatures]) {
        expect(beta.isUnlocked(feature), isTrue, reason: feature.name);
      }

      locked.setDebugOverride(TecSubscriptionTier.pro);
      for (final feature in proFeatures) {
        expect(locked.isUnlocked(feature), isTrue, reason: feature.name);
      }
    },
  );

  test('free personal places stop at 25 only after monetisation is on', () {
    final beta = LocalEntitlementService(monetisationEnabled: false);
    expect(beta.gatePersonalPoiSave(currentCount: 25).allowed, isTrue);

    final live = LocalEntitlementService(
      monetisationEnabled: true,
      initialTier: TecSubscriptionTier.free,
    );
    expect(live.gatePersonalPoiSave(currentCount: 24).allowed, isTrue);
    final blocked = live.gatePersonalPoiSave(currentCount: 25);
    expect(blocked.allowed, isFalse);
    expect(
      live.gate(TecFeature.basicPersonalPois, personalPoiCount: 25).reason,
      EntitlementDenialReason.personalPoiLimitReached,
    );

    live.setDebugOverride(TecSubscriptionTier.pro);
    expect(live.gatePersonalPoiSave(currentCount: 80).allowed, isTrue);
  });

  test(
    'paywall is refused whenever the rider is moving, joining, in SOS or marking',
    () {
      expect(
        canPresentPaywall(
          isMoving: false,
          isJoiningGroup: false,
          isEmergencyActive: false,
          isInMarkerMode: false,
        ),
        isTrue,
      );
      expect(
        canPresentPaywall(
          isMoving: true,
          isJoiningGroup: false,
          isEmergencyActive: false,
          isInMarkerMode: false,
        ),
        isFalse,
      );
      expect(
        canPresentPaywall(
          isMoving: false,
          isJoiningGroup: true,
          isEmergencyActive: false,
          isInMarkerMode: false,
        ),
        isFalse,
      );
      expect(
        canPresentPaywall(
          isMoving: false,
          isJoiningGroup: false,
          isEmergencyActive: true,
          isInMarkerMode: false,
        ),
        isFalse,
      );
      expect(
        canPresentPaywall(
          isMoving: false,
          isJoiningGroup: false,
          isEmergencyActive: false,
          isInMarkerMode: true,
        ),
        isFalse,
      );
      expect(
        canPresentPaywall(
          isMoving: true,
          isJoiningGroup: true,
          isEmergencyActive: true,
          isInMarkerMode: true,
        ),
        isFalse,
      );
    },
  );

  test(
    'restore and refresh read the store and keep the debug override',
    () async {
      final store = MemoryEntitlementStore(tier: TecSubscriptionTier.free);
      final service = LocalEntitlementService(
        store: store,
        monetisationEnabled: true,
      );

      store.tier = TecSubscriptionTier.pro;
      await service.restorePurchases();
      expect(store.restoreCount, 1);
      expect(store.refreshCount, 1);
      expect(service.tier, TecSubscriptionTier.pro);

      service.setDebugOverride(TecSubscriptionTier.free);
      store.tier = TecSubscriptionTier.pro;
      await service.refresh();
      expect(service.tier, TecSubscriptionTier.free);
      expect(service.debugOverride, TecSubscriptionTier.free);

      service.setDebugOverride(null);
      expect(service.tier, TecSubscriptionTier.pro);
    },
  );

  test('TecEntitlements facade mirrors the local service', () async {
    final entitlements = TecEntitlements(
      service: LocalEntitlementService(monetisationEnabled: false),
    );
    expect(
      entitlements.isUnlocked(TecFeature.circularAndAdvancedRouting),
      isTrue,
    );
    entitlements.setMonetisationEnabled(true);
    expect(
      entitlements.isUnlocked(TecFeature.circularAndAdvancedRouting),
      isFalse,
    );
    expect(entitlements.isUnlocked(TecFeature.groupRideJoinAndLead), isTrue);
    entitlements.dispose();
  });
}
