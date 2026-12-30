// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get doneLabel => 'Done';

  @override
  String get cancelLabel => 'Cancel';

  @override
  String get saveLabel => 'Save';

  @override
  String get backLabel => 'Back';

  @override
  String get openLabel => 'Open';

  @override
  String get loadLabel => 'Load';

  @override
  String get retryLabel => 'Retry';

  @override
  String get dismissLabel => 'Dismiss';

  @override
  String get offLabel => 'Off';

  @override
  String get systemDefaultLabel => 'System default';

  @override
  String get groupLabel => 'Group';

  @override
  String get rideWithOthersLabel => 'Ride with others';

  @override
  String get joinWithCodeLabel => 'Join with a code';

  @override
  String get startGroupRideLabel => 'Start a group ride';

  @override
  String get joinRideLabel => 'Join ride';

  @override
  String get editRouteLabel => 'Edit route';

  @override
  String get recordRouteLabel => 'Record a route';

  @override
  String get trySimulatedRideLabel => 'Try a simulated ride';

  @override
  String rejoinRideLabel(String code) {
    return 'Rejoin ride $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Recall a planned route';

  @override
  String get viewRideAndExportsLabel => 'View ride and exports';

  @override
  String get shareRideDiagnosticsLabel => 'Share ride diagnostics';

  @override
  String get retryRestoreLabel => 'Retry restore';

  @override
  String get keepCodeForNextTime => 'Keep this code for next time';

  @override
  String get forgetSavedCode => 'Forget saved code';

  @override
  String get updateAppLabel => 'Update Tail End Charlie';

  @override
  String get tryAgainLabel => 'Try again';

  @override
  String get scanInvitationTooltip => 'Scan an invitation code';

  @override
  String get pasteRideCodeTooltip => 'Paste ride code';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Report';

  @override
  String get tellGroupLabel => 'Tell group';

  @override
  String get leaveLabel => 'Leave';

  @override
  String get rainLockLabel => 'Rain lock';

  @override
  String get followMeLabel => 'Follow me';

  @override
  String get settingsSectionYou => 'You';

  @override
  String get setUpRiderProfile => 'Set up rider profile';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get languagePickerTitle => 'App language';

  @override
  String get languageSearchHint => 'Search languages';

  @override
  String get languageSystemSubtitle => 'Follows your phone language';

  @override
  String get settingsSectionRidingScreen => 'Riding screen';

  @override
  String get ridingDisplaySizeLabel => 'Riding display size';

  @override
  String get ridingDisplaySizeNote =>
      'Larger turn arrows, directions and distances.';

  @override
  String get showMappedSpeedLimit => 'Show mapped speed limit';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Mapped limits in local road units. Roadside signs always apply.';

  @override
  String get zoomMapWithSpeed => 'Zoom the map with speed';

  @override
  String get showRouteTimeAndDistance => 'Show route time and distance';

  @override
  String get showGroupMiniMap => 'Show the group mini-map';

  @override
  String get useRoleDefault => 'Use the default for my role';

  @override
  String get settingsSectionSpokenGuidance => 'Spoken guidance';

  @override
  String get speakTurnInstructions => 'Speak turn instructions';

  @override
  String get settingsSectionHelmetHandlebar => 'Helmet & handlebar';

  @override
  String get handlebarControllerLabel => 'Handlebar controller';

  @override
  String get duckBackgroundMusic => 'Duck background music during prompts';

  @override
  String get headsetWakeTone => 'Headset wake tone (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Use call audio for prompts';

  @override
  String get testHelmetAudio => 'Test helmet audio';

  @override
  String get playingHelmetAudioCheck => 'Playing helmet audio check…';

  @override
  String get settingsSectionSafetyRecording => 'Safety & automatic recording';

  @override
  String get crashDetectionTitle => 'Crash & tip-over detection';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Auto-record rides over $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline touring maps';

  @override
  String get regionalOfflinePacks => 'Regional offline packs';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Choose the touring regions you want at launch.';

  @override
  String get settingsSectionMap => 'Map';

  @override
  String get mapAppearanceLabel => 'Appearance';

  @override
  String get daytimeMapLabel => 'Daytime map';

  @override
  String get mapLayersTitle => 'Map layers';

  @override
  String get mapLayersSubtitle => 'Which optional layers appear on the map';

  @override
  String get settingsSectionDistanceUnits => 'Distance units';

  @override
  String get useAutomaticUnits => 'Use automatic units';

  @override
  String get settingsSectionHeatmap => 'Global rides heatmap';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get termsOfUseLabel => 'Terms of Use';

  @override
  String get betaSupportLabel => 'Beta support';

  @override
  String get bikeFuelRangeTitle => 'Bike fuel range';

  @override
  String customTypicalRange(String unit) {
    return 'Custom typical range ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reserve warning threshold ($unit)';
  }

  @override
  String get clearTankRange => 'Clear tank range';

  @override
  String get roadQualityPreference => 'Road quality preference';

  @override
  String get stayOnMainUrbanRoads => 'Stay on main roads in cities';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Avoid narrow residential shortcuts and alleys';

  @override
  String roadRulesForCountry(String country) {
    return 'Road rules · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Border crossings · $count countries';
  }

  @override
  String get driveOnLeft => 'Drive on left';

  @override
  String get driveOnRight => 'Drive on right';

  @override
  String get camerasProhibited => 'Cameras & alerts prohibited';

  @override
  String get fixedCamerasOnly => 'Fixed cameras only';

  @override
  String get cameraAlertsAllowed => 'Alerts allowed';

  @override
  String get noGeneralToll => 'No general toll';

  @override
  String get checkLocalTolls => 'Check local tolls';

  @override
  String get checkLocalFuelGrade => 'Check local fuel grade';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Optional extras for riders who want more planning tools. The group ride itself stays free.';

  @override
  String get tecProAlwaysFree =>
      'Always free for every rider & group. Joining a ride, safety alerts, marker drop-offs, solo navigation and public POI edits never require Pro.';

  @override
  String get tecProOpenBeta =>
      'All features are unlocked during open beta. Pro plans will activate via the App Store / Google Play at public launch.';

  @override
  String get tecProFreeAndPro => 'Free and Pro';

  @override
  String get tecProPlans => 'Plans';

  @override
  String get tecProAvailableAtLaunch => 'Available at public launch';

  @override
  String get tecProRestorePurchases => 'Restore purchases';

  @override
  String get tecProRestoring => 'Restoring…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continue with $plan';
  }

  @override
  String get routeStyleDirect => 'Direct';

  @override
  String get routeStyleFlowing => 'Flowing';

  @override
  String get routeStyleTwisty => 'Twisty';

  @override
  String get routeStyleVeryTwisty => 'Very twisty';

  @override
  String get navigateOrExportTitle => 'Navigate or export';

  @override
  String get plannedFuelStopsTitle => 'Planned fuel stops';

  @override
  String get addFuelStopsToRoute => 'Add fuel stops to route';

  @override
  String get contingencyBackupLabel => 'Backup stop';

  @override
  String get saveOnFuelStrategy => 'Save on fuel';

  @override
  String get balancedFuelStrategy => 'Balanced';

  @override
  String get minDetourStrategy => 'Min detour';

  @override
  String get navTurnLeft => 'Turn left';

  @override
  String get navTurnRight => 'Turn right';

  @override
  String get navSlightLeft => 'Bear left';

  @override
  String get navSlightRight => 'Bear right';

  @override
  String get navSharpLeft => 'Sharp left';

  @override
  String get navSharpRight => 'Sharp right';

  @override
  String get navMakeUTurn => 'Make a U-turn';

  @override
  String get navContinueStraight => 'Continue straight';

  @override
  String get navKeepLeft => 'Keep left';

  @override
  String get navKeepRight => 'Keep right';

  @override
  String get navArriveDestination => 'Arrive at the destination';

  @override
  String navRoundaboutExit(String exit) {
    return 'At the roundabout, take exit $exit';
  }
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class AppLocalizationsEnGb extends AppLocalizationsEn {
  AppLocalizationsEnGb() : super('en_GB');

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get doneLabel => 'Done';

  @override
  String get cancelLabel => 'Cancel';

  @override
  String get saveLabel => 'Save';

  @override
  String get backLabel => 'Back';

  @override
  String get openLabel => 'Open';

  @override
  String get loadLabel => 'Load';

  @override
  String get retryLabel => 'Retry';

  @override
  String get dismissLabel => 'Dismiss';

  @override
  String get offLabel => 'Off';

  @override
  String get systemDefaultLabel => 'System default';

  @override
  String get groupLabel => 'Group';

  @override
  String get rideWithOthersLabel => 'Ride with others';

  @override
  String get joinWithCodeLabel => 'Join with a code';

  @override
  String get startGroupRideLabel => 'Start a group ride';

  @override
  String get joinRideLabel => 'Join ride';

  @override
  String get editRouteLabel => 'Edit route';

  @override
  String get recordRouteLabel => 'Record a route';

  @override
  String get trySimulatedRideLabel => 'Try a simulated ride';

  @override
  String rejoinRideLabel(String code) {
    return 'Rejoin ride $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Recall a planned route';

  @override
  String get viewRideAndExportsLabel => 'View ride and exports';

  @override
  String get shareRideDiagnosticsLabel => 'Share ride diagnostics';

  @override
  String get retryRestoreLabel => 'Retry restore';

  @override
  String get keepCodeForNextTime => 'Keep this code for next time';

  @override
  String get forgetSavedCode => 'Forget saved code';

  @override
  String get updateAppLabel => 'Update Tail End Charlie';

  @override
  String get tryAgainLabel => 'Try again';

  @override
  String get scanInvitationTooltip => 'Scan an invitation code';

  @override
  String get pasteRideCodeTooltip => 'Paste ride code';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Report';

  @override
  String get tellGroupLabel => 'Tell group';

  @override
  String get leaveLabel => 'Leave';

  @override
  String get rainLockLabel => 'Rain lock';

  @override
  String get followMeLabel => 'Follow me';

  @override
  String get settingsSectionYou => 'You';

  @override
  String get setUpRiderProfile => 'Set up rider profile';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get languagePickerTitle => 'App language';

  @override
  String get languageSearchHint => 'Search languages';

  @override
  String get languageSystemSubtitle => 'Follows your phone language';

  @override
  String get settingsSectionRidingScreen => 'Riding screen';

  @override
  String get ridingDisplaySizeLabel => 'Riding display size';

  @override
  String get ridingDisplaySizeNote =>
      'Larger turn arrows, directions and distances.';

  @override
  String get showMappedSpeedLimit => 'Show mapped speed limit';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Mapped limits in local road units. Roadside signs always apply.';

  @override
  String get zoomMapWithSpeed => 'Zoom the map with speed';

  @override
  String get showRouteTimeAndDistance => 'Show route time and distance';

  @override
  String get showGroupMiniMap => 'Show the group mini-map';

  @override
  String get useRoleDefault => 'Use the default for my role';

  @override
  String get settingsSectionSpokenGuidance => 'Spoken guidance';

  @override
  String get speakTurnInstructions => 'Speak turn instructions';

  @override
  String get settingsSectionHelmetHandlebar => 'Helmet & handlebar';

  @override
  String get handlebarControllerLabel => 'Handlebar controller';

  @override
  String get duckBackgroundMusic => 'Duck background music during prompts';

  @override
  String get headsetWakeTone => 'Headset wake tone (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Use call audio for prompts';

  @override
  String get testHelmetAudio => 'Test helmet audio';

  @override
  String get playingHelmetAudioCheck => 'Playing helmet audio check…';

  @override
  String get settingsSectionSafetyRecording => 'Safety & automatic recording';

  @override
  String get crashDetectionTitle => 'Crash & tip-over detection';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Auto-record rides over $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline touring maps';

  @override
  String get regionalOfflinePacks => 'Regional offline packs';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Choose the touring regions you want at launch.';

  @override
  String get settingsSectionMap => 'Map';

  @override
  String get mapAppearanceLabel => 'Appearance';

  @override
  String get daytimeMapLabel => 'Daytime map';

  @override
  String get mapLayersTitle => 'Map layers';

  @override
  String get mapLayersSubtitle => 'Which optional layers appear on the map';

  @override
  String get settingsSectionDistanceUnits => 'Distance units';

  @override
  String get useAutomaticUnits => 'Use automatic units';

  @override
  String get settingsSectionHeatmap => 'Global rides heatmap';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get termsOfUseLabel => 'Terms of Use';

  @override
  String get betaSupportLabel => 'Beta support';

  @override
  String get bikeFuelRangeTitle => 'Bike fuel range';

  @override
  String customTypicalRange(String unit) {
    return 'Custom typical range ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reserve warning threshold ($unit)';
  }

  @override
  String get clearTankRange => 'Clear tank range';

  @override
  String get roadQualityPreference => 'Road quality preference';

  @override
  String get stayOnMainUrbanRoads => 'Stay on main roads in cities';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Avoid narrow residential shortcuts and alleys';

  @override
  String roadRulesForCountry(String country) {
    return 'Road rules · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Border crossings · $count countries';
  }

  @override
  String get driveOnLeft => 'Drive on left';

  @override
  String get driveOnRight => 'Drive on right';

  @override
  String get camerasProhibited => 'Cameras & alerts prohibited';

  @override
  String get fixedCamerasOnly => 'Fixed cameras only';

  @override
  String get cameraAlertsAllowed => 'Alerts allowed';

  @override
  String get noGeneralToll => 'No general toll';

  @override
  String get checkLocalTolls => 'Check local tolls';

  @override
  String get checkLocalFuelGrade => 'Check local fuel grade';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Optional extras for riders who want more planning tools. The group ride itself stays free.';

  @override
  String get tecProAlwaysFree =>
      'Always free for every rider & group. Joining a ride, safety alerts, marker drop-offs, solo navigation and public POI edits never require Pro.';

  @override
  String get tecProOpenBeta =>
      'All features are unlocked during open beta. Pro plans will activate via the App Store / Google Play at public launch.';

  @override
  String get tecProFreeAndPro => 'Free and Pro';

  @override
  String get tecProPlans => 'Plans';

  @override
  String get tecProAvailableAtLaunch => 'Available at public launch';

  @override
  String get tecProRestorePurchases => 'Restore purchases';

  @override
  String get tecProRestoring => 'Restoring…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continue with $plan';
  }

  @override
  String get routeStyleDirect => 'Direct';

  @override
  String get routeStyleFlowing => 'Flowing';

  @override
  String get routeStyleTwisty => 'Twisty';

  @override
  String get routeStyleVeryTwisty => 'Very twisty';

  @override
  String get navigateOrExportTitle => 'Navigate or export';

  @override
  String get plannedFuelStopsTitle => 'Planned fuel stops';

  @override
  String get addFuelStopsToRoute => 'Add fuel stops to route';

  @override
  String get contingencyBackupLabel => 'Backup stop';

  @override
  String get saveOnFuelStrategy => 'Save on fuel';

  @override
  String get balancedFuelStrategy => 'Balanced';

  @override
  String get minDetourStrategy => 'Min detour';

  @override
  String get navTurnLeft => 'Turn left';

  @override
  String get navTurnRight => 'Turn right';

  @override
  String get navSlightLeft => 'Bear left';

  @override
  String get navSlightRight => 'Bear right';

  @override
  String get navSharpLeft => 'Sharp left';

  @override
  String get navSharpRight => 'Sharp right';

  @override
  String get navMakeUTurn => 'Make a U-turn';

  @override
  String get navContinueStraight => 'Continue straight';

  @override
  String get navKeepLeft => 'Keep left';

  @override
  String get navKeepRight => 'Keep right';

  @override
  String get navArriveDestination => 'Arrive at the destination';

  @override
  String navRoundaboutExit(String exit) {
    return 'At the roundabout, take exit $exit';
  }
}

/// The translations for English, as used in the United States (`en_US`).
class AppLocalizationsEnUs extends AppLocalizationsEn {
  AppLocalizationsEnUs() : super('en_US');

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get doneLabel => 'Done';

  @override
  String get cancelLabel => 'Cancel';

  @override
  String get saveLabel => 'Save';

  @override
  String get backLabel => 'Back';

  @override
  String get openLabel => 'Open';

  @override
  String get loadLabel => 'Load';

  @override
  String get retryLabel => 'Retry';

  @override
  String get dismissLabel => 'Dismiss';

  @override
  String get offLabel => 'Off';

  @override
  String get systemDefaultLabel => 'System default';

  @override
  String get groupLabel => 'Group';

  @override
  String get rideWithOthersLabel => 'Ride with others';

  @override
  String get joinWithCodeLabel => 'Join with a code';

  @override
  String get startGroupRideLabel => 'Start a group ride';

  @override
  String get joinRideLabel => 'Join ride';

  @override
  String get editRouteLabel => 'Edit route';

  @override
  String get recordRouteLabel => 'Record a route';

  @override
  String get trySimulatedRideLabel => 'Try a simulated ride';

  @override
  String rejoinRideLabel(String code) {
    return 'Rejoin ride $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Recall a planned route';

  @override
  String get viewRideAndExportsLabel => 'View ride and exports';

  @override
  String get shareRideDiagnosticsLabel => 'Share ride diagnostics';

  @override
  String get retryRestoreLabel => 'Retry restore';

  @override
  String get keepCodeForNextTime => 'Keep this code for next time';

  @override
  String get forgetSavedCode => 'Forget saved code';

  @override
  String get updateAppLabel => 'Update Tail End Charlie';

  @override
  String get tryAgainLabel => 'Try again';

  @override
  String get scanInvitationTooltip => 'Scan an invitation code';

  @override
  String get pasteRideCodeTooltip => 'Paste ride code';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Report';

  @override
  String get tellGroupLabel => 'Tell group';

  @override
  String get leaveLabel => 'Leave';

  @override
  String get rainLockLabel => 'Rain lock';

  @override
  String get followMeLabel => 'Follow me';

  @override
  String get settingsSectionYou => 'You';

  @override
  String get setUpRiderProfile => 'Set up rider profile';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get languagePickerTitle => 'App language';

  @override
  String get languageSearchHint => 'Search languages';

  @override
  String get languageSystemSubtitle => 'Follows your phone language';

  @override
  String get settingsSectionRidingScreen => 'Riding screen';

  @override
  String get ridingDisplaySizeLabel => 'Riding display size';

  @override
  String get ridingDisplaySizeNote =>
      'Larger turn arrows, directions and distances.';

  @override
  String get showMappedSpeedLimit => 'Show mapped speed limit';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Mapped limits in local road units. Roadside signs always apply.';

  @override
  String get zoomMapWithSpeed => 'Zoom the map with speed';

  @override
  String get showRouteTimeAndDistance => 'Show route time and distance';

  @override
  String get showGroupMiniMap => 'Show the group mini-map';

  @override
  String get useRoleDefault => 'Use the default for my role';

  @override
  String get settingsSectionSpokenGuidance => 'Spoken guidance';

  @override
  String get speakTurnInstructions => 'Speak turn instructions';

  @override
  String get settingsSectionHelmetHandlebar => 'Helmet & handlebar';

  @override
  String get handlebarControllerLabel => 'Handlebar controller';

  @override
  String get duckBackgroundMusic => 'Duck background music during prompts';

  @override
  String get headsetWakeTone => 'Headset wake tone (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Use call audio for prompts';

  @override
  String get testHelmetAudio => 'Test helmet audio';

  @override
  String get playingHelmetAudioCheck => 'Playing helmet audio check…';

  @override
  String get settingsSectionSafetyRecording => 'Safety & automatic recording';

  @override
  String get crashDetectionTitle => 'Crash & tip-over detection';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Auto-record rides over $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline touring maps';

  @override
  String get regionalOfflinePacks => 'Regional offline packs';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Choose the touring regions you want at launch.';

  @override
  String get settingsSectionMap => 'Map';

  @override
  String get mapAppearanceLabel => 'Appearance';

  @override
  String get daytimeMapLabel => 'Daytime map';

  @override
  String get mapLayersTitle => 'Map layers';

  @override
  String get mapLayersSubtitle => 'Which optional layers appear on the map';

  @override
  String get settingsSectionDistanceUnits => 'Distance units';

  @override
  String get useAutomaticUnits => 'Use automatic units';

  @override
  String get settingsSectionHeatmap => 'Global rides heatmap';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get termsOfUseLabel => 'Terms of Use';

  @override
  String get betaSupportLabel => 'Beta support';

  @override
  String get bikeFuelRangeTitle => 'Bike fuel range';

  @override
  String customTypicalRange(String unit) {
    return 'Custom typical range ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reserve warning threshold ($unit)';
  }

  @override
  String get clearTankRange => 'Clear tank range';

  @override
  String get roadQualityPreference => 'Road quality preference';

  @override
  String get stayOnMainUrbanRoads => 'Stay on main roads in cities';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Avoid narrow residential shortcuts and alleys';

  @override
  String roadRulesForCountry(String country) {
    return 'Road rules · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Border crossings · $count countries';
  }

  @override
  String get driveOnLeft => 'Drive on left';

  @override
  String get driveOnRight => 'Drive on right';

  @override
  String get camerasProhibited => 'Cameras & alerts prohibited';

  @override
  String get fixedCamerasOnly => 'Fixed cameras only';

  @override
  String get cameraAlertsAllowed => 'Alerts allowed';

  @override
  String get noGeneralToll => 'No general toll';

  @override
  String get checkLocalTolls => 'Check local tolls';

  @override
  String get checkLocalFuelGrade => 'Check local fuel grade';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Optional extras for riders who want more planning tools. The group ride itself stays free.';

  @override
  String get tecProAlwaysFree =>
      'Always free for every rider & group. Joining a ride, safety alerts, marker drop-offs, solo navigation and public POI edits never require Pro.';

  @override
  String get tecProOpenBeta =>
      'All features are unlocked during open beta. Pro plans will activate via the App Store / Google Play at public launch.';

  @override
  String get tecProFreeAndPro => 'Free and Pro';

  @override
  String get tecProPlans => 'Plans';

  @override
  String get tecProAvailableAtLaunch => 'Available at public launch';

  @override
  String get tecProRestorePurchases => 'Restore purchases';

  @override
  String get tecProRestoring => 'Restoring…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continue with $plan';
  }

  @override
  String get routeStyleDirect => 'Direct';

  @override
  String get routeStyleFlowing => 'Flowing';

  @override
  String get routeStyleTwisty => 'Twisty';

  @override
  String get routeStyleVeryTwisty => 'Very twisty';

  @override
  String get navigateOrExportTitle => 'Navigate or export';

  @override
  String get plannedFuelStopsTitle => 'Planned fuel stops';

  @override
  String get addFuelStopsToRoute => 'Add fuel stops to route';

  @override
  String get contingencyBackupLabel => 'Backup stop';

  @override
  String get saveOnFuelStrategy => 'Save on fuel';

  @override
  String get balancedFuelStrategy => 'Balanced';

  @override
  String get minDetourStrategy => 'Min detour';

  @override
  String get navTurnLeft => 'Turn left';

  @override
  String get navTurnRight => 'Turn right';

  @override
  String get navSlightLeft => 'Bear left';

  @override
  String get navSlightRight => 'Bear right';

  @override
  String get navSharpLeft => 'Sharp left';

  @override
  String get navSharpRight => 'Sharp right';

  @override
  String get navMakeUTurn => 'Make a U-turn';

  @override
  String get navContinueStraight => 'Continue straight';

  @override
  String get navKeepLeft => 'Keep left';

  @override
  String get navKeepRight => 'Keep right';

  @override
  String get navArriveDestination => 'Arrive at the destination';

  @override
  String navRoundaboutExit(String exit) {
    return 'At the traffic circle, take exit $exit';
  }
}
