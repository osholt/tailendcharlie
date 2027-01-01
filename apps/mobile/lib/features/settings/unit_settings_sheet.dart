import '../../app/tec_theme.dart';
import 'eta_settings_section.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/distance_unit_controller.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../controllers/map_style_mode_controller.dart';
import '../../controllers/mini_map_display_controller.dart';
import '../../controllers/speed_adaptive_zoom_controller.dart';
import '../../controllers/rider_profile_controller.dart';
import '../../controllers/route_progress_display_controller.dart';
import '../../controllers/speed_limit_display_controller.dart';
import '../../controllers/ride_diagnostics_controller.dart';
import '../../controllers/spoken_guidance_controller.dart';
import '../../controllers/test_control_controller.dart';
import '../map/discovery_layer_toggles.dart';
import 'fuel_preference_settings.dart';
import 'settings_group.dart';
import '../../domain/completed_ride_store.dart';
import '../../domain/distance_unit.dart';
import '../../domain/map_style_mode.dart';
import '../../domain/ride_role.dart';
import '../../domain/riding_display_size.dart';
import '../../domain/rider_color.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/app_locale_service.dart';
import '../../services/basemap_configuration.dart';
import '../../services/build_identity.dart';
import '../../services/natural_voice_pack.dart';
import '../../services/spoken_guidance.dart';
import '../../services/global_ride_heatmap.dart';
import '../pro/tec_pro_sheet.dart';
import '../../services/entitlements/tec_entitlements.dart';
import 'about_build_sheet.dart';
import 'rider_experience_settings_section.dart';
import 'rider_profile_sheet.dart';
import 'ride_diagnostics_section.dart';
import 'test_control_section.dart';

class UnitSettingsSheet extends StatelessWidget {
  const UnitSettingsSheet({
    super.key,
    required this.controller,
    required this.mapStyleMode,
    required this.riderProfile,
    required this.speedLimitDisplay,
    this.routeProgressDisplay,
    this.miniMapDisplay,
    this.miniMapRole,
    this.speedAdaptiveZoom,
    this.currentRideActive = false,
    this.lastRelaySync,
    this.buildIdentity,
    this.testControl,
    this.spokenGuidance,
    this.rideDiagnostics,
    this.globalRideHeatmap,
    this.completedRideStore,
    this.localeService,
    this.embedded = false,
    this.showTitle = true,
  });

  final DistanceUnitController controller;
  final MapStyleModeController mapStyleMode;
  final RiderProfileController riderProfile;
  final SpeedLimitDisplayController speedLimitDisplay;
  final RouteProgressDisplayController? routeProgressDisplay;

  /// Whether to show the group mini-map, and the role that decides it when the
  /// rider has not chosen (#850). The role is null where there is no ride, which
  /// reads as a follower.
  final MiniMapDisplayController? miniMapDisplay;
  final RideRole? miniMapRole;

  /// Whether the follow camera zooms with speed (#936). Null hides the switch.
  final SpeedAdaptiveZoomController? speedAdaptiveZoom;
  final bool currentRideActive;

  /// Whether these settings are the body of a primary destination rather than
  /// a dismissible sheet. Nested editors must not pop the active ride when
  /// Settings occupies the bottom-bar slot (#306).
  final bool embedded;
  final bool showTitle;

  /// Whether turn instructions are spoken. Off by default: most riders already
  /// have an intercom carrying music or another app's prompts, and a second
  /// uninvited voice is worse than silence (#286).
  final SpokenGuidanceController? spokenGuidance;

  /// Off, and absent from an ordinary build (#419).
  final RideDiagnosticsController? rideDiagnostics;
  final GlobalRideHeatmapController? globalRideHeatmap;
  final CompletedRideStore? completedRideStore;
  final AppLocaleService? localeService;

  /// Present only in a build carrying the test-control define. Null everywhere
  /// else, and [TestControlSection] renders nothing when the define is absent,
  /// so an ordinary build shows no trace of this surface.
  final TestControlController? testControl;

  /// Most recent successful relay sync, when the caller knows it. Shown on the
  /// About & build sheet so a bug report can say whether the app was talking to
  /// the relay at all.
  final DateTime? lastRelaySync;

  /// Injected in tests; production reads the stamped-in dart-defines.
  final BuildIdentity? buildIdentity;

  static Future<void> show(
    BuildContext context,
    DistanceUnitController controller,
    MapStyleModeController mapStyleMode,
    RiderProfileController riderProfile, {
    required SpeedLimitDisplayController speedLimitDisplay,
    RouteProgressDisplayController? routeProgressDisplay,
    MiniMapDisplayController? miniMapDisplay,
    RideRole? miniMapRole,
    SpeedAdaptiveZoomController? speedAdaptiveZoom,
    bool currentRideActive = false,
    DateTime? lastRelaySync,
    BuildIdentity? buildIdentity,
    TestControlController? testControl,
    SpokenGuidanceController? spokenGuidance,
    RideDiagnosticsController? rideDiagnostics,
    GlobalRideHeatmapController? globalRideHeatmap,
    CompletedRideStore? completedRideStore,
    AppLocaleService? localeService,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (routeContext) => Scaffold(
        appBar: AppBar(title: Text(routeContext.l10n.settingsTitle)),
        body: UnitSettingsSheet(
          embedded: true,
          showTitle: false,
          controller: controller,
          mapStyleMode: mapStyleMode,
          riderProfile: riderProfile,
          speedLimitDisplay: speedLimitDisplay,
          routeProgressDisplay: routeProgressDisplay,
          miniMapDisplay: miniMapDisplay,
          miniMapRole: miniMapRole,
          speedAdaptiveZoom: speedAdaptiveZoom,
          currentRideActive: currentRideActive,
          lastRelaySync: lastRelaySync,
          buildIdentity: buildIdentity,
          testControl: testControl,
          spokenGuidance: spokenGuidance,
          rideDiagnostics: rideDiagnostics,
          globalRideHeatmap: globalRideHeatmap,
          completedRideStore: completedRideStore,
          localeService: localeService,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final activeLocaleService = localeService ?? AppLocaleService.shared;
    return AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        mapStyleMode,
        riderProfile,
        speedLimitDisplay,
        activeLocaleService,
        ?routeProgressDisplay,
        ?miniMapDisplay,
        ?speedAdaptiveZoom,
        ?globalRideHeatmap,
      ]),
      builder: (context, _) {
        final l10n = context.l10n;
        final selectedLanguage = activeLocaleService.selectedLanguage;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showTitle)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 16),
                    child: Text(
                      l10n.settingsTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                SettingsGroup(
                  title: l10n.settingsSectionYou,
                  children: [
                    ListTile(
                      key: const Key('open-rider-profile'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.two_wheeler),
                      title: Text(
                        riderProfile.displayName.isEmpty
                            ? l10n.setUpRiderProfile
                            : riderProfile.displayName,
                      ),
                      subtitle: Text(
                        '${riderProfile.riderSymbol.label(riderProfile.displayName, riderProfile.motorcycleStyle)} · ${riderProfile.riderColor.label}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final appContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        unawaited(
                          RiderProfileSheet.show(
                            appContext,
                            riderProfile,
                            currentRideActive: currentRideActive,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SettingsGroup(
                  title: l10n.settingsSectionLanguage,
                  children: [
                    ListTile(
                      key: const Key('open-app-language-picker'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.translate_outlined),
                      title: Text(l10n.languagePickerTitle),
                      subtitle: Text(
                        selectedLanguage == null
                            ? l10n.systemDefaultLabel
                            : selectedLanguage.nativeName,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => unawaited(
                        _AppLanguagePickerSheet.show(
                          context,
                          activeLocaleService,
                        ),
                      ),
                    ),
                  ],
                ),
                SettingsGroup(
                  title: l10n.settingsSectionRidingScreen,
                  children: [
                    SettingsLabel(l10n.ridingDisplaySizeLabel),
                    SegmentedButton<RidingDisplaySize>(
                      key: const Key('riding-display-size'),
                      showSelectedIcon: false,
                      segments: [
                        for (final size in RidingDisplaySize.values)
                          ButtonSegment(value: size, label: Text(size.label)),
                      ],
                      selected: {mapStyleMode.ridingDisplaySize},
                      onSelectionChanged: (sizes) => unawaited(
                        mapStyleMode.setRidingDisplaySize(sizes.single),
                      ),
                    ),
                    SettingsNote(l10n.ridingDisplaySizeNote),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      key: const Key('posted-speed-limit-toggle'),
                      contentPadding: EdgeInsets.zero,
                      value: speedLimitDisplay.enabled,
                      onChanged: speedLimitDisplay.setEnabled,
                      title: Text(l10n.showMappedSpeedLimit),
                      subtitle: Text(l10n.showMappedSpeedLimitSubtitle),
                    ),
                    if (speedAdaptiveZoom case final speedZoom?) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('speed-adaptive-zoom-toggle'),
                        contentPadding: EdgeInsets.zero,
                        value: speedZoom.enabled,
                        onChanged: speedZoom.setEnabled,
                        title: Text(l10n.zoomMapWithSpeed),
                        subtitle: const Text(
                          'While the map follows you: closer around town, further out '
                          'on faster roads.',
                        ),
                      ),
                    ],
                    if (routeProgressDisplay case final progressDisplay?) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('route-progress-display-toggle'),
                        contentPadding: EdgeInsets.zero,
                        value: progressDisplay.enabled,
                        onChanged: progressDisplay.setEnabled,
                        title: Text(l10n.showRouteTimeAndDistance),
                        subtitle: const Text(
                          'Distance remaining, arrival time and the next stop. Uses the '
                          'route estimate with suitable ride history when available.',
                        ),
                      ),
                    ],
                    if (miniMapDisplay case final miniMap?) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const Key('mini-map-display-toggle'),
                        contentPadding: EdgeInsets.zero,
                        value: miniMap.visibleFor(miniMapRole),
                        onChanged: miniMap.setVisible,
                        title: Text(l10n.showGroupMiniMap),
                        subtitle: Text(
                          miniMap.hasExplicitChoice
                              ? 'A map of the whole group beside the ride controls. '
                                    'Your choice, whatever your role.'
                              : 'A map of the whole group beside the ride controls. '
                                    'On for the leader and Tail End Charlie, off for '
                                    'other riders.',
                        ),
                      ),
                      if (miniMap.hasExplicitChoice)
                        OutlinedButton(
                          key: const Key('mini-map-display-use-role-default'),
                          onPressed: () => unawaited(miniMap.useRoleDefault()),
                          child: Text(l10n.useRoleDefault),
                        ),
                    ],
                  ],
                ),
                if (spokenGuidance case final spoken?)
                  SettingsGroup(
                    title: l10n.settingsSectionSpokenGuidance,
                    children: [
                      AnimatedBuilder(
                        animation: spoken,
                        builder: (context, _) => SwitchListTile(
                          key: const Key('spoken-guidance-toggle'),
                          contentPadding: EdgeInsets.zero,
                          value: spoken.enabled,
                          onChanged: spoken.setEnabled,
                          title: Text(l10n.speakTurnInstructions),
                          subtitle: const Text(
                            'Reads the next turn aloud so you do not have to look '
                            'down. Mixes with music or an intercom rather than '
                            'stopping it.',
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _NaturalVoicePackSetting(controller: spoken),
                      const SizedBox(height: 18),
                      const SettingsLabel(
                        'Phone voice, when there is no voice pack',
                      ),
                      _SpokenVoiceSetting(controller: spoken),
                    ],
                  ),
                RiderExperienceSettingsSection(
                  spokenGuidance: spokenGuidance,
                  distanceUnit: controller.value,
                ),
                SettingsGroup(
                  title: l10n.settingsSectionMap,
                  children: [
                    SettingsLabel(l10n.mapAppearanceLabel),
                    SegmentedButton<MapStyleMode>(
                      key: const Key('map-style-mode-selector'),
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        padding: WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                      segments: MapStyleMode.values
                          .map(
                            (mode) => ButtonSegment<MapStyleMode>(
                              value: mode,
                              tooltip: mode.label,
                              label: Text(switch (mode) {
                                MapStyleMode.system => 'Device',
                                MapStyleMode.sunriseSunset => 'Sun',
                                _ => mode.label,
                              }),
                            ),
                          )
                          .toList(growable: false),
                      selected: {mapStyleMode.value},
                      onSelectionChanged: (selection) {
                        unawaited(mapStyleMode.setMode(selection.single));
                      },
                    ),
                    SettingsNote(_mapAppearanceStatus(context, mapStyleMode)),
                    const SizedBox(height: 16),
                    SettingsLabel(l10n.daytimeMapLabel),
                    SegmentedButton<DayMapStyle>(
                      key: const Key('day-map-style-selector'),
                      showSelectedIcon: false,
                      segments: DayMapStyle.values
                          .map(
                            (style) => ButtonSegment<DayMapStyle>(
                              value: style,
                              label: Text(style.label),
                            ),
                          )
                          .toList(growable: false),
                      selected: {mapStyleMode.dayStyle},
                      onSelectionChanged: (selection) {
                        unawaited(mapStyleMode.setDayStyle(selection.single));
                      },
                    ),
                    const SettingsNote(
                      'Restrained is quieter and puts the roads first. Original keeps '
                      'the full OpenFreeMap colours and labels.',
                    ),
                    const SizedBox(height: 8),
                    // Here as well as in the map's own menu, which a rider following
                    // a route does not have (#593).
                    ListTile(
                      key: const Key('open-discovery-layers'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.layers_outlined),
                      title: Text(l10n.mapLayersTitle),
                      subtitle: Text(l10n.mapLayersSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final appContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        unawaited(DiscoveryLayersScreen.show(appContext));
                      },
                    ),
                    // What the bike takes, for Navigate to fuel and the prices on the
                    // map (#951).
                    const FuelPreferenceTile(),
                    SettingsNote(
                      BasemapConfiguration.fromEnvironment().attribution,
                    ),
                  ],
                ),
                SettingsGroup(
                  title: l10n.settingsSectionDistanceUnits,
                  children: [
                    SegmentedButton<DistanceUnit>(
                      key: const Key('distance-unit-selector'),
                      showSelectedIcon: false,
                      segments: DistanceUnit.values
                          .map(
                            (unit) => ButtonSegment<DistanceUnit>(
                              value: unit,
                              label: Text(unit.label),
                            ),
                          )
                          .toList(growable: false),
                      selected: {controller.value},
                      onSelectionChanged: (selection) {
                        unawaited(controller.setUnit(selection.single));
                      },
                    ),
                    SettingsNote(
                      controller.followsAutomatic
                          ? controller.roadJurisdiction == null
                                ? 'Automatic: using the device locale default '
                                      '(${controller.localeDefault.label.toLowerCase()}) until your road country is known.'
                                : 'Automatic for ${controller.roadJurisdiction!.name}: '
                                      '${controller.automaticDefault.label.toLowerCase()}.'
                          : 'Manual override. Automatic is '
                                '${controller.automaticDefault.label.toLowerCase()}'
                                '${controller.roadJurisdiction == null ? ' from the device locale' : ' for ${controller.roadJurisdiction!.name}'}.',
                    ),
                    if (!controller.followsAutomatic) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        key: const Key('use-locale-distance-unit'),
                        onPressed: () =>
                            unawaited(controller.useAutomaticDefault()),
                        child: Text(l10n.useAutomaticUnits),
                      ),
                    ],
                  ],
                ),
                const EtaSettingsSection(),
                if (globalRideHeatmap case final heatmap?)
                  SettingsGroup(
                    title: l10n.settingsSectionHeatmap,
                    disclosureIcon: Icons.public_rounded,
                    summary: !heatmap.consentAnswered
                        ? 'No rides shared'
                        : switch (heatmap.consent) {
                            HeatmapContributionConsent.never => 'Sharing off',
                            HeatmapContributionConsent.askAfterEachRide =>
                              'Ask before sharing each ride',
                            HeatmapContributionConsent.always =>
                              'Sharing coverage after every ride',
                          },
                    children: [
                      DropdownButtonFormField<HeatmapContributionConsent>(
                        key: const Key('global-heatmap-consent'),
                        isExpanded: true,
                        // Empty until the rider has chosen (#957), rather than showing
                        // Never as though they had. Nothing is shared meanwhile.
                        initialValue: heatmap.consentAnswered
                            ? heatmap.consent
                            : null,
                        hint: const Text('Not chosen yet: nothing is shared'),
                        decoration: const InputDecoration(
                          labelText: 'Contribute completed rides',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: HeatmapContributionConsent.never,
                            child: Text('Never'),
                          ),
                          DropdownMenuItem(
                            value: HeatmapContributionConsent.askAfterEachRide,
                            child: Text('Ask after each ride'),
                          ),
                          DropdownMenuItem(
                            value: HeatmapContributionConsent.always,
                            child: Text('Always after a ride'),
                          ),
                        ],
                        onChanged: (value) async {
                          if (value == null ||
                              (value == heatmap.consent &&
                                  heatmap.consentAnswered)) {
                            return;
                          }
                          if (value != HeatmapContributionConsent.never &&
                              !await _confirmHeatmapContribution(
                                context,
                                heatmap,
                                controller.value,
                              )) {
                            return;
                          }
                          await heatmap.setConsent(value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: const Key('global-heatmap-trim'),
                        isExpanded: true,
                        initialValue: heatmap.trimMeters,
                        decoration: const InputDecoration(
                          labelText: 'Hide at each end',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 0,
                            child: Text('Nothing'),
                          ),
                          for (final meters in const [500, 1000, 2000])
                            DropdownMenuItem(
                              value: meters,
                              child: Text(
                                '${_trimLabel(meters, controller.value)}'
                                '${meters == 1000 ? ' (recommended)' : ''}',
                              ),
                            ),
                        ],
                        onChanged:
                            heatmap.consent == HeatmapContributionConsent.never
                            ? null
                            : (value) {
                                if (value != null) {
                                  unawaited(heatmap.setTrimMeters(value));
                                }
                              },
                      ),
                      const SettingsNote(
                        'The phone removes both ends, converts the travelled track to an '
                        'unordered set of coarse cells, and sends no ride name, route '
                        'order, time, speed, rider identity or ride code. Public cells '
                        'appear only after at least three contributors. Viewing the map '
                        'layer never opts you in.',
                      ),
                      if (heatmap.consent !=
                          HeatmapContributionConsent.never) ...[
                        const SizedBox(height: 8),
                        if (completedRideStore case final rides?) ...[
                          OutlinedButton.icon(
                            key: const Key('global-heatmap-share-history'),
                            onPressed: heatmap.sharingHistory
                                ? null
                                : () => unawaited(
                                    _shareHeatmapHistory(
                                      context,
                                      heatmap,
                                      rides,
                                    ),
                                  ),
                            icon: heatmap.sharingHistory
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload_outlined),
                            label: Text(
                              heatmap.sharingHistory
                                  ? 'Sharing saved coverage…'
                                  : 'Share existing ride history',
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        OutlinedButton.icon(
                          key: const Key('global-heatmap-remove-data'),
                          onPressed: () => unawaited(
                            _removeHeatmapContributions(context, heatmap),
                          ),
                          icon: const Icon(Icons.delete_sweep_outlined),
                          label: const Text(
                            'Stop contributing and remove my data',
                          ),
                        ),
                      ],
                    ],
                  ),
                SettingsGroup(
                  title: l10n.settingsSectionAbout,
                  children: [
                    if (testControl case final testControl?)
                      TestControlSection(controller: testControl),
                    if (rideDiagnostics case final diagnostics?)
                      RideDiagnosticsSection(controller: diagnostics),
                    ListTile(
                      key: const Key('open-tec-pro'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.workspace_premium_outlined),
                      title: Text(l10n.tecProTitle),
                      subtitle: Text(
                        TecEntitlements.instance.monetisationEnabled
                            ? (TecEntitlements.instance.tier ==
                                      TecSubscriptionTier.pro
                                  ? 'Pro active'
                                  : 'Offline regions, curvy planner & unlimited places')
                            : 'All features unlocked during open beta',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final appContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        unawaited(TecProSheet.show(appContext));
                      },
                    ),
                    _AboutBuildTile(
                      identity:
                          buildIdentity ?? BuildIdentity.fromEnvironment(),
                      lastRelaySync: lastRelaySync,
                      dismissSettingsBeforeOpening: false,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('open-privacy-policy'),
                      onPressed: () =>
                          unawaited(_openLegalPage(context, 'privacy.html')),
                      child: Text(l10n.privacyPolicyLabel),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('open-terms-of-use'),
                      onPressed: () =>
                          unawaited(_openLegalPage(context, 'terms.html')),
                      child: Text(l10n.termsOfUseLabel),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('open-beta-support'),
                      onPressed: () => unawaited(
                        emailBetaSupport(
                          context,
                          buildIdentity ?? BuildIdentity.fromEnvironment(),
                        ),
                      ),
                      child: Text(l10n.betaSupportLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<bool> _confirmHeatmapContribution(
    BuildContext context,
    GlobalRideHeatmapController controller,
    DistanceUnit unit,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Contribute road coverage?'),
          content: Text(
            'Only travelled coverage cells are sent after a ride. The first '
            'and last ${_trimLabel(controller.trimMeters, unit)} are removed on this '
            'phone. A monthly opaque contributor record is retained for up to '
            '24 months; it is not anonymous and can still describe familiar '
            'areas. You can remove all of it here while this phone retains its '
            'heatmap credential.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('I understand'),
            ),
          ],
        ),
      ) ??
      false;

  static Future<void> _shareHeatmapHistory(
    BuildContext context,
    GlobalRideHeatmapController controller,
    CompletedRideStore store,
  ) async {
    final rides = await store.list();
    if (!context.mounted) return;
    if (rides.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no saved rides to share yet.')),
      );
      return;
    }
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Share saved ride coverage?'),
            content: Text(
              'This combines coverage from ${rides.length} saved '
              '${rides.length == 1 ? 'ride' : 'rides'} into one unordered '
              'upload. Each ride is trimmed separately first, so the upload '
              'does not join one ride to the next. No ride names, times, '
              'speeds, route order, rider identity or ride codes are sent.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('confirm-global-heatmap-share-history'),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Share coverage'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    try {
      final result = await controller.contributeHistory(rides);
      if (!context.mounted) return;
      final message = result.shared
          ? 'Shared coverage from ${result.rideCount} saved '
                '${result.rideCount == 1 ? 'ride' : 'rides'}. Public coverage '
                'updates after the next snapshot and still requires three contributors.'
          : 'All eligible saved rides have already been shared.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not share saved coverage. Your rides remain on this phone.',
          ),
        ),
      );
    }
  }

  static Future<void> _removeHeatmapContributions(
    BuildContext context,
    GlobalRideHeatmapController controller,
  ) async {
    try {
      await controller.stopAndRemoveContributions();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Contribution stopped. Public removal updates with the next daily snapshot.',
          ),
        ),
      );
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not remove heatmap data. Try again when online.',
          ),
        ),
      );
    }
  }

  /// The stored distances are metric, so the miles are the nearest that a rider
  /// would say, and are marked as approximate.
  static String _trimLabel(int meters, DistanceUnit unit) =>
      switch ((unit, meters)) {
        (DistanceUnit.miles, 0) => '0 mi',
        (DistanceUnit.miles, 500) => 'About 0.3 mi',
        (DistanceUnit.miles, 1000) => 'About 0.6 mi',
        (DistanceUnit.miles, 2000) => 'About 1.2 mi',
        (DistanceUnit.miles, _) =>
          'About ${(meters / 1609.344).toStringAsFixed(1)} mi',
        (_, 1000) => '1 km',
        (_, 2000) => '2 km',
        _ => '$meters m',
      };
}

class _SpokenVoiceSetting extends StatefulWidget {
  const _SpokenVoiceSetting({required this.controller});

  final SpokenGuidanceController controller;

  @override
  State<_SpokenVoiceSetting> createState() => _SpokenVoiceSettingState();
}

class _SpokenVoiceSettingState extends State<_SpokenVoiceSetting> {
  static const _systemDefaultKey = '__system_default__';
  late Future<List<SpokenGuidanceVoice>> _voices;
  bool _showAllVoices = false;

  @override
  void initState() {
    super.initState();
    _voices = widget.controller.availableVoices();
  }

  @override
  void didUpdateWidget(covariant _SpokenVoiceSetting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _voices = widget.controller.availableVoices();
    }
  }

  void _refreshVoices() {
    setState(() {
      _voices = widget.controller.availableVoices();
    });
  }

  Future<void> _showIosVoiceInstallationHelp() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Add a more natural iPhone voice'),
      content: const Text(
        'Tail End Charlie can use Enhanced and Premium Apple speech voices '
        'after they are downloaded.\n\n'
        '1. Open iPhone Settings.\n'
        '2. Go to Accessibility → Read & Speak → Voices.\n'
        '3. Choose English → British English, then download an Enhanced or '
        'Premium named voice.\n'
        '4. Return here and tap Refresh installed voices.\n\n'
        'A Siri Voice choice can remain reserved for Siri or VoiceOver and may '
        'not appear in third-party apps. The Natural voice pack above does not '
        'have that limitation.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<SpokenGuidanceVoice>>(
    future: _voices,
    builder: (context, snapshot) {
      final isIos = Theme.of(context).platform == TargetPlatform.iOS;
      final voices = snapshot.data ?? const <SpokenGuidanceVoice>[];
      final highQualityVoiceCount = voices
          .where((voice) => voice.isHighQuality)
          .length;
      return AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final chosen = widget.controller.voice;
          final installedVoice = chosen == null
              ? null
              : _installedMatch(chosen, voices);
          final installed = chosen == null || installedVoice != null;
          final selectedKey = installedVoice?.key ?? _systemDefaultKey;
          final recommended = voices
              .where((voice) => voice.isRecommended)
              .toList(growable: false);
          final visibleVoices =
              (_showAllVoices || recommended.isEmpty
                    ? List<SpokenGuidanceVoice>.of(voices)
                    : <SpokenGuidanceVoice>{
                        ...recommended,
                        ?installedVoice,
                      }.toList())
                ..sort(compareSpokenGuidanceVoices);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('spoken-voice-$selectedKey'),
                // Voice names are long: without this the row sizes to the
                // longest one and runs off the screen.
                isExpanded: true,
                initialValue: selectedKey,
                decoration: InputDecoration(
                  labelText: 'Fallback/system voice',
                  helperText:
                      snapshot.connectionState == ConnectionState.waiting
                      ? 'Loading installed voices…'
                      : !installed
                      ? 'The saved voice is unavailable; using the system default.'
                      : 'Used for directions and safety alerts. Selecting one plays a preview.',
                ),
                items: [
                  const DropdownMenuItem(
                    value: _systemDefaultKey,
                    child: Text('System default'),
                  ),
                  for (final voice in visibleVoices)
                    DropdownMenuItem(
                      value: voice.key,
                      child: Text(voice.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: snapshot.connectionState == ConnectionState.waiting
                    ? null
                    : (key) => unawaited(
                        widget.controller.setVoiceAndPreview(
                          key == null || key == _systemDefaultKey
                              ? null
                              : voices.firstWhere((voice) => voice.key == key),
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                highQualityVoiceCount == 0
                    ? isIos
                          ? 'No Enhanced or Premium voices are installed. Only '
                                'voices installed on this iPhone appear here.'
                          : 'No high-quality offline voices were reported by '
                                'this device. Only voices installed by the '
                                'system speech engine appear here.'
                    : '$highQualityVoiceCount '
                          '${isIos ? 'Enhanced or Premium' : 'high-quality'} '
                          '${highQualityVoiceCount == 1 ? 'voice' : 'voices'} '
                          'installed.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('refresh-spoken-voices'),
                onPressed: snapshot.connectionState == ConnectionState.waiting
                    ? null
                    : _refreshVoices,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh installed voices'),
              ),
              if (isIos) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('add-natural-ios-voice-help'),
                  onPressed: _showIosVoiceInstallationHelp,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('How to add natural voices'),
                ),
              ],
              if (!_showAllVoices && visibleVoices.length < voices.length) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('show-all-spoken-voices'),
                  onPressed: () => setState(() => _showAllVoices = true),
                  child: Text(
                    'Show all ${voices.length} installed English voices',
                  ),
                ),
              ],
            ],
          );
        },
      );
    },
  );

  SpokenGuidanceVoice? _installedMatch(
    SpokenGuidanceVoice chosen,
    List<SpokenGuidanceVoice> installed,
  ) {
    for (final voice in installed) {
      if (voice == chosen || voice.hasSameNameAndLocale(chosen)) return voice;
    }
    return null;
  }
}

class _NaturalVoicePackSetting extends StatelessWidget {
  const _NaturalVoicePackSetting({required this.controller});

  final SpokenGuidanceController controller;

  @override
  Widget build(BuildContext context) {
    final pack = controller.naturalVoicePack;
    return AnimatedBuilder(
      animation: pack,
      builder: (context, _) => Material(
        color: TecColors.surface2,
        borderRadius: BorderRadius.circular(TecRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.graphic_eq),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Natural offline voice · Beta',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (pack.installed)
                    const Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('Installed'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'A more expressive British voice generated on this phone for '
                'complete directions, road names and rider alerts. The same '
                'voice works on iPhone and Android without a connection.',
              ),
              const SizedBox(height: 8),
              if (pack.downloading) ...[
                LinearProgressIndicator(value: pack.downloadProgress),
                const SizedBox(height: 8),
                Text(
                  pack.downloadProgress == null
                      ? 'Downloading natural voice…'
                      : pack.downloadProgress! >= 1
                      ? 'Installing natural voice…'
                      : 'Downloading natural voice · '
                            '${(pack.downloadProgress! * 100).round()}%',
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('cancel-natural-voice-download'),
                  onPressed: pack.cancelInstall,
                  child: const Text('Cancel'),
                ),
              ] else if (!pack.installed) ...[
                if (pack.failure case final failure?) ...[
                  Text(
                    failure,
                    key: const Key('natural-voice-install-failure'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                OutlinedButton.icon(
                  key: const Key('install-natural-voice'),
                  onPressed: controller.installNaturalVoiceAndPreview,
                  icon: const Icon(Icons.download),
                  label: const Text('Download natural voice · 103 MB'),
                ),
              ] else ...[
                SwitchListTile(
                  key: const Key('natural-voice-toggle'),
                  contentPadding: EdgeInsets.zero,
                  value: pack.enabled,
                  onChanged: pack.setEnabled,
                  title: const Text('Use natural voice'),
                  subtitle: const Text(
                    'A prepared voice gets up to 2.5 seconds to generate a new '
                    'road or rider name. The phone voice remains the fail-safe.',
                  ),
                ),
                DropdownButtonFormField<NaturalNavigationVoice>(
                  key: ValueKey('natural-voice-${pack.voice.name}'),
                  initialValue: pack.voice,
                  decoration: const InputDecoration(labelText: 'Natural voice'),
                  items: [
                    for (final voice in NaturalNavigationVoice.values)
                      DropdownMenuItem(
                        value: voice,
                        child: Text(
                          voice.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (voice) {
                    if (voice != null) {
                      unawaited(controller.setNaturalVoiceAndPreview(voice));
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('preview-natural-voice'),
                  onPressed: controller.previewNaturalVoice,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Preview'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('remove-natural-voice'),
                  onPressed: () => _confirmRemove(context, pack),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove download'),
                ),
              ],
              const SizedBox(height: 4),
              const Text(
                'Kokoro English v0.19 via Sherpa-ONNX · Apache 2.0. About '
                '153 MB installed. Audio and text stay on this device.',
                style: TextStyle(fontSize: 11, color: TecColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    NaturalVoicePackController pack,
  ) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove natural voice?'),
        content: const Text(
          'This frees about 153 MB. Navigation will continue with the selected '
          'phone voice, and the natural voice can be downloaded again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) await pack.remove();
  }
}

/// Settings row that both shows the running build and opens the full
/// About & build detail. Two taps from the settings button, and the build
/// number is legible without opening anything.
class _AboutBuildTile extends StatelessWidget {
  const _AboutBuildTile({
    required this.identity,
    required this.dismissSettingsBeforeOpening,
    this.lastRelaySync,
  });

  final BuildIdentity identity;
  final bool dismissSettingsBeforeOpening;
  final DateTime? lastRelaySync;

  @override
  Widget build(BuildContext context) {
    final updateLikely =
        identity.updateStateAt(DateTime.now()) ==
        TesterUpdateState.newerBuildLikely;
    return ListTile(
      key: const Key('open-about-build'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        updateLikely ? Icons.system_update_alt : Icons.info_outline,
        color: updateLikely ? TecColors.caution : null,
      ),
      title: const Text('About & build'),
      subtitle: Text(
        updateLikely
            ? '${identity.versionLabel} · a newer tester build is probably available'
            : '${identity.versionLabel} · ${identity.track.label}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        final appContext = Navigator.of(context, rootNavigator: true).context;
        if (dismissSettingsBeforeOpening) Navigator.of(context).pop();
        unawaited(
          AboutBuildSheet.show(
            appContext,
            identity: identity,
            lastRelaySync: lastRelaySync,
          ),
        );
      },
    );
  }
}

Future<void> _openLegalPage(BuildContext context, String page) async {
  final opened = await launchUrl(
    Uri.https('tailendcharlie.app', '/$page'),
    mode: LaunchMode.externalApplication,
  );
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open the page.')));
  }
}

String _mapAppearanceStatus(
  BuildContext context,
  MapStyleModeController mapStyleMode,
) {
  final resolvedDark = mapStyleMode.resolveDark(
    MediaQuery.platformBrightnessOf(context),
  );
  return switch (mapStyleMode.value) {
    MapStyleMode.system =>
      'Matching your device: currently ${resolvedDark ? 'dark' : 'light'}.',
    MapStyleMode.sunriseSunset =>
      mapStyleMode.hasSunPosition
          ? 'Following sunrise/sunset: currently ${resolvedDark ? 'dark' : 'light'}.'
          : "Following sunrise/sunset - waiting for a location fix; matching "
                'your device for now.',
    MapStyleMode.light ||
    MapStyleMode.dark => 'Takes effect next time you open the map.',
  };
}

class _AppLanguagePickerSheet extends StatefulWidget {
  const _AppLanguagePickerSheet({required this.localeService});

  final AppLocaleService localeService;

  static Future<void> show(
    BuildContext context,
    AppLocaleService localeService,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _AppLanguagePickerSheet(localeService: localeService),
  );

  @override
  State<_AppLanguagePickerSheet> createState() =>
      _AppLanguagePickerSheetState();
}

class _AppLanguagePickerSheetState extends State<_AppLanguagePickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SupportedAppLanguage> get _filteredLanguages {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return AppLocaleService.supportedLanguages;
    return [
      for (final lang in AppLocaleService.supportedLanguages)
        if (lang.nativeName.toLowerCase().contains(trimmed) ||
            lang.englishName.toLowerCase().contains(trimmed) ||
            lang.storageTag.toLowerCase().contains(trimmed))
          lang,
    ];
  }

  bool _matchesSystem(String systemLabel) {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return true;
    return systemLabel.toLowerCase().contains(trimmed) ||
        'system'.contains(trimmed);
  }

  Future<void> _choose(Locale? locale) async {
    await widget.localeService.setLocale(locale);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filtered = _filteredLanguages;
    final showSystem = _matchesSystem(l10n.systemDefaultLabel);
    final selected = widget.localeService.selectedLanguage;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.languagePickerTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('language-search-field'),
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.languageSearchHint,
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Material(
                  color: TecColors.surface2,
                  borderRadius: BorderRadius.circular(TecRadius.card),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: (showSystem ? 1 : 0) + filtered.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: TecColors.hairline,
                    ),
                    itemBuilder: (context, index) {
                      if (showSystem && index == 0) {
                        final isSelected = widget.localeService.followsSystem;
                        return ListTile(
                          key: const Key('language-option-system'),
                          minVerticalPadding: 14,
                          title: Text(l10n.systemDefaultLabel),
                          subtitle: Text(l10n.languageSystemSubtitle),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: TecColors.brand,
                                )
                              : null,
                          onTap: () => unawaited(_choose(null)),
                        );
                      }
                      final lang = filtered[index - (showSystem ? 1 : 0)];
                      final isSelected =
                          selected?.storageTag == lang.storageTag;
                      return ListTile(
                        key: Key('language-option-${lang.storageTag}'),
                        minVerticalPadding: 14,
                        title: Text(lang.nativeName),
                        subtitle: lang.englishName == lang.nativeName
                            ? null
                            : Text(lang.englishName),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                color: TecColors.brand,
                              )
                            : null,
                        onTap: () => unawaited(_choose(lang.locale)),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
