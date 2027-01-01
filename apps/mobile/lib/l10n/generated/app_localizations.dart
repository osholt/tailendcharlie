import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bg.dart';
import 'app_localizations_bs.dart';
import 'app_localizations_ca.dart';
import 'app_localizations_cs.dart';
import 'app_localizations_da.dart';
import 'app_localizations_de.dart';
import 'app_localizations_el.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_et.dart';
import 'app_localizations_fi.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_hr.dart';
import 'app_localizations_hu.dart';
import 'app_localizations_id.dart';
import 'app_localizations_is.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_lt.dart';
import 'app_localizations_lv.dart';
import 'app_localizations_mk.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_nb.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_sk.dart';
import 'app_localizations_sl.dart';
import 'app_localizations_sq.dart';
import 'app_localizations_sr.dart';
import 'app_localizations_sv.dart';
import 'app_localizations_th.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('bg'),
    Locale('bs'),
    Locale('ca'),
    Locale('cs'),
    Locale('da'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('en', 'GB'),
    Locale('en', 'US'),
    Locale('es'),
    Locale('es', '419'),
    Locale('et'),
    Locale('fi'),
    Locale('fr'),
    Locale('hi'),
    Locale('hr'),
    Locale('hu'),
    Locale('id'),
    Locale('is'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('lt'),
    Locale('lv'),
    Locale('mk'),
    Locale('ms'),
    Locale('nb'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('ro'),
    Locale('sk'),
    Locale('sl'),
    Locale('sq'),
    Locale('sr'),
    Locale('sv'),
    Locale('th'),
    Locale('tr'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Tail End Charlie'**
  String get appTitle;

  /// No description provided for @menuLabel.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuLabel;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @doneLabel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneLabel;

  /// No description provided for @cancelLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelLabel;

  /// No description provided for @saveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveLabel;

  /// No description provided for @backLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// No description provided for @openLabel.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openLabel;

  /// No description provided for @loadLabel.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get loadLabel;

  /// No description provided for @retryLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryLabel;

  /// No description provided for @dismissLabel.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissLabel;

  /// No description provided for @offLabel.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offLabel;

  /// No description provided for @systemDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefaultLabel;

  /// No description provided for @groupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupLabel;

  /// No description provided for @rideWithOthersLabel.
  ///
  /// In en, this message translates to:
  /// **'Ride with others'**
  String get rideWithOthersLabel;

  /// No description provided for @joinWithCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get joinWithCodeLabel;

  /// No description provided for @startGroupRideLabel.
  ///
  /// In en, this message translates to:
  /// **'Start a group ride'**
  String get startGroupRideLabel;

  /// No description provided for @joinRideLabel.
  ///
  /// In en, this message translates to:
  /// **'Join ride'**
  String get joinRideLabel;

  /// No description provided for @editRouteLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit route'**
  String get editRouteLabel;

  /// No description provided for @recordRouteLabel.
  ///
  /// In en, this message translates to:
  /// **'Record a route'**
  String get recordRouteLabel;

  /// No description provided for @trySimulatedRideLabel.
  ///
  /// In en, this message translates to:
  /// **'Try a simulated ride'**
  String get trySimulatedRideLabel;

  /// No description provided for @rejoinRideLabel.
  ///
  /// In en, this message translates to:
  /// **'Rejoin ride {code}'**
  String rejoinRideLabel(String code);

  /// No description provided for @recallPlannedRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'Recall a planned route'**
  String get recallPlannedRouteTitle;

  /// No description provided for @viewRideAndExportsLabel.
  ///
  /// In en, this message translates to:
  /// **'View ride and exports'**
  String get viewRideAndExportsLabel;

  /// No description provided for @shareRideDiagnosticsLabel.
  ///
  /// In en, this message translates to:
  /// **'Share ride diagnostics'**
  String get shareRideDiagnosticsLabel;

  /// No description provided for @retryRestoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry restore'**
  String get retryRestoreLabel;

  /// No description provided for @keepCodeForNextTime.
  ///
  /// In en, this message translates to:
  /// **'Keep this code for next time'**
  String get keepCodeForNextTime;

  /// No description provided for @forgetSavedCode.
  ///
  /// In en, this message translates to:
  /// **'Forget saved code'**
  String get forgetSavedCode;

  /// No description provided for @updateAppLabel.
  ///
  /// In en, this message translates to:
  /// **'Update Tail End Charlie'**
  String get updateAppLabel;

  /// No description provided for @tryAgainLabel.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainLabel;

  /// No description provided for @scanInvitationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan an invitation code'**
  String get scanInvitationTooltip;

  /// No description provided for @pasteRideCodeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Paste ride code'**
  String get pasteRideCodeTooltip;

  /// No description provided for @sosLabel.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sosLabel;

  /// No description provided for @reportLabel.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportLabel;

  /// No description provided for @tellGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Tell group'**
  String get tellGroupLabel;

  /// No description provided for @leaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveLabel;

  /// No description provided for @rainLockLabel.
  ///
  /// In en, this message translates to:
  /// **'Rain lock'**
  String get rainLockLabel;

  /// No description provided for @followMeLabel.
  ///
  /// In en, this message translates to:
  /// **'Follow me'**
  String get followMeLabel;

  /// No description provided for @settingsSectionYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get settingsSectionYou;

  /// No description provided for @setUpRiderProfile.
  ///
  /// In en, this message translates to:
  /// **'Set up rider profile'**
  String get setUpRiderProfile;

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsSectionLanguage;

  /// No description provided for @languagePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get languagePickerTitle;

  /// No description provided for @languageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get languageSearchHint;

  /// No description provided for @languageSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follows your phone language'**
  String get languageSystemSubtitle;

  /// No description provided for @settingsSectionRidingScreen.
  ///
  /// In en, this message translates to:
  /// **'Riding screen'**
  String get settingsSectionRidingScreen;

  /// No description provided for @ridingDisplaySizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Riding display size'**
  String get ridingDisplaySizeLabel;

  /// No description provided for @ridingDisplaySizeNote.
  ///
  /// In en, this message translates to:
  /// **'Larger turn arrows, directions and distances.'**
  String get ridingDisplaySizeNote;

  /// No description provided for @showMappedSpeedLimit.
  ///
  /// In en, this message translates to:
  /// **'Show mapped speed limit'**
  String get showMappedSpeedLimit;

  /// No description provided for @showMappedSpeedLimitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mapped limits in local road units. Roadside signs always apply.'**
  String get showMappedSpeedLimitSubtitle;

  /// No description provided for @zoomMapWithSpeed.
  ///
  /// In en, this message translates to:
  /// **'Zoom the map with speed'**
  String get zoomMapWithSpeed;

  /// No description provided for @showRouteTimeAndDistance.
  ///
  /// In en, this message translates to:
  /// **'Show route time and distance'**
  String get showRouteTimeAndDistance;

  /// No description provided for @showGroupMiniMap.
  ///
  /// In en, this message translates to:
  /// **'Show the group mini-map'**
  String get showGroupMiniMap;

  /// No description provided for @useRoleDefault.
  ///
  /// In en, this message translates to:
  /// **'Use the default for my role'**
  String get useRoleDefault;

  /// No description provided for @settingsSectionSpokenGuidance.
  ///
  /// In en, this message translates to:
  /// **'Spoken guidance'**
  String get settingsSectionSpokenGuidance;

  /// No description provided for @speakTurnInstructions.
  ///
  /// In en, this message translates to:
  /// **'Speak turn instructions'**
  String get speakTurnInstructions;

  /// No description provided for @settingsSectionHelmetHandlebar.
  ///
  /// In en, this message translates to:
  /// **'Helmet & handlebar'**
  String get settingsSectionHelmetHandlebar;

  /// No description provided for @handlebarControllerLabel.
  ///
  /// In en, this message translates to:
  /// **'Handlebar controller'**
  String get handlebarControllerLabel;

  /// No description provided for @duckBackgroundMusic.
  ///
  /// In en, this message translates to:
  /// **'Duck background music during prompts'**
  String get duckBackgroundMusic;

  /// No description provided for @headsetWakeTone.
  ///
  /// In en, this message translates to:
  /// **'Headset wake tone (Sena / Cardo)'**
  String get headsetWakeTone;

  /// No description provided for @useCallAudioForPrompts.
  ///
  /// In en, this message translates to:
  /// **'Use call audio for prompts'**
  String get useCallAudioForPrompts;

  /// No description provided for @testHelmetAudio.
  ///
  /// In en, this message translates to:
  /// **'Test helmet audio'**
  String get testHelmetAudio;

  /// No description provided for @playingHelmetAudioCheck.
  ///
  /// In en, this message translates to:
  /// **'Playing helmet audio check…'**
  String get playingHelmetAudioCheck;

  /// No description provided for @settingsSectionSafetyRecording.
  ///
  /// In en, this message translates to:
  /// **'Safety & automatic recording'**
  String get settingsSectionSafetyRecording;

  /// No description provided for @crashDetectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Crash & tip-over detection'**
  String get crashDetectionTitle;

  /// No description provided for @autoRecordRidesOver.
  ///
  /// In en, this message translates to:
  /// **'Auto-record rides over {distance}'**
  String autoRecordRidesOver(String distance);

  /// No description provided for @settingsSectionOfflineMaps.
  ///
  /// In en, this message translates to:
  /// **'Offline touring maps'**
  String get settingsSectionOfflineMaps;

  /// No description provided for @regionalOfflinePacks.
  ///
  /// In en, this message translates to:
  /// **'Regional offline packs'**
  String get regionalOfflinePacks;

  /// No description provided for @regionalOfflinePacksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the touring regions you want at launch.'**
  String get regionalOfflinePacksSubtitle;

  /// No description provided for @settingsSectionMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get settingsSectionMap;

  /// No description provided for @mapAppearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get mapAppearanceLabel;

  /// No description provided for @daytimeMapLabel.
  ///
  /// In en, this message translates to:
  /// **'Daytime map'**
  String get daytimeMapLabel;

  /// No description provided for @mapLayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Map layers'**
  String get mapLayersTitle;

  /// No description provided for @mapLayersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which optional layers appear on the map'**
  String get mapLayersSubtitle;

  /// No description provided for @settingsSectionDistanceUnits.
  ///
  /// In en, this message translates to:
  /// **'Distance units'**
  String get settingsSectionDistanceUnits;

  /// No description provided for @useAutomaticUnits.
  ///
  /// In en, this message translates to:
  /// **'Use automatic units'**
  String get useAutomaticUnits;

  /// No description provided for @settingsSectionHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Global rides heatmap'**
  String get settingsSectionHeatmap;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @privacyPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyLabel;

  /// No description provided for @termsOfUseLabel.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUseLabel;

  /// No description provided for @betaSupportLabel.
  ///
  /// In en, this message translates to:
  /// **'Beta support'**
  String get betaSupportLabel;

  /// No description provided for @bikeFuelRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Bike fuel range'**
  String get bikeFuelRangeTitle;

  /// No description provided for @customTypicalRange.
  ///
  /// In en, this message translates to:
  /// **'Custom typical range ({unit})'**
  String customTypicalRange(String unit);

  /// No description provided for @reserveWarningThreshold.
  ///
  /// In en, this message translates to:
  /// **'Reserve warning threshold ({unit})'**
  String reserveWarningThreshold(String unit);

  /// No description provided for @clearTankRange.
  ///
  /// In en, this message translates to:
  /// **'Clear tank range'**
  String get clearTankRange;

  /// No description provided for @roadQualityPreference.
  ///
  /// In en, this message translates to:
  /// **'Road quality preference'**
  String get roadQualityPreference;

  /// No description provided for @stayOnMainUrbanRoads.
  ///
  /// In en, this message translates to:
  /// **'Stay on main roads in cities'**
  String get stayOnMainUrbanRoads;

  /// No description provided for @stayOnMainUrbanRoadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Avoid narrow residential shortcuts and alleys'**
  String get stayOnMainUrbanRoadsSubtitle;

  /// No description provided for @roadRulesForCountry.
  ///
  /// In en, this message translates to:
  /// **'Road rules · {country}'**
  String roadRulesForCountry(String country);

  /// No description provided for @borderCrossingsCount.
  ///
  /// In en, this message translates to:
  /// **'Border crossings · {count} countries'**
  String borderCrossingsCount(String count);

  /// No description provided for @driveOnLeft.
  ///
  /// In en, this message translates to:
  /// **'Drive on left'**
  String get driveOnLeft;

  /// No description provided for @driveOnRight.
  ///
  /// In en, this message translates to:
  /// **'Drive on right'**
  String get driveOnRight;

  /// No description provided for @camerasProhibited.
  ///
  /// In en, this message translates to:
  /// **'Cameras & alerts prohibited'**
  String get camerasProhibited;

  /// No description provided for @fixedCamerasOnly.
  ///
  /// In en, this message translates to:
  /// **'Fixed cameras only'**
  String get fixedCamerasOnly;

  /// No description provided for @cameraAlertsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Alerts allowed'**
  String get cameraAlertsAllowed;

  /// No description provided for @noGeneralToll.
  ///
  /// In en, this message translates to:
  /// **'No general toll'**
  String get noGeneralToll;

  /// No description provided for @checkLocalTolls.
  ///
  /// In en, this message translates to:
  /// **'Check local tolls'**
  String get checkLocalTolls;

  /// No description provided for @checkLocalFuelGrade.
  ///
  /// In en, this message translates to:
  /// **'Check local fuel grade'**
  String get checkLocalFuelGrade;

  /// No description provided for @tecProTitle.
  ///
  /// In en, this message translates to:
  /// **'Tail End Charlie Pro'**
  String get tecProTitle;

  /// No description provided for @tecProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional extras for riders who want more planning tools. The group ride itself stays free.'**
  String get tecProSubtitle;

  /// No description provided for @tecProAlwaysFree.
  ///
  /// In en, this message translates to:
  /// **'Always free for every rider & group. Joining a ride, safety alerts, marker drop-offs, solo navigation and public POI edits never require Pro.'**
  String get tecProAlwaysFree;

  /// No description provided for @tecProOpenBeta.
  ///
  /// In en, this message translates to:
  /// **'All features are unlocked during open beta. Pro plans will activate via the App Store / Google Play at public launch.'**
  String get tecProOpenBeta;

  /// No description provided for @tecProFreeAndPro.
  ///
  /// In en, this message translates to:
  /// **'Free and Pro'**
  String get tecProFreeAndPro;

  /// No description provided for @tecProPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get tecProPlans;

  /// No description provided for @tecProAvailableAtLaunch.
  ///
  /// In en, this message translates to:
  /// **'Available at public launch'**
  String get tecProAvailableAtLaunch;

  /// No description provided for @tecProRestorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get tecProRestorePurchases;

  /// No description provided for @tecProRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get tecProRestoring;

  /// No description provided for @tecProContinueWith.
  ///
  /// In en, this message translates to:
  /// **'Continue with {plan}'**
  String tecProContinueWith(String plan);

  /// No description provided for @routeStyleDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get routeStyleDirect;

  /// No description provided for @routeStyleFlowing.
  ///
  /// In en, this message translates to:
  /// **'Flowing'**
  String get routeStyleFlowing;

  /// No description provided for @routeStyleTwisty.
  ///
  /// In en, this message translates to:
  /// **'Twisty'**
  String get routeStyleTwisty;

  /// No description provided for @routeStyleVeryTwisty.
  ///
  /// In en, this message translates to:
  /// **'Very twisty'**
  String get routeStyleVeryTwisty;

  /// No description provided for @navigateOrExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Navigate or export'**
  String get navigateOrExportTitle;

  /// No description provided for @plannedFuelStopsTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned fuel stops'**
  String get plannedFuelStopsTitle;

  /// No description provided for @addFuelStopsToRoute.
  ///
  /// In en, this message translates to:
  /// **'Add fuel stops to route'**
  String get addFuelStopsToRoute;

  /// No description provided for @contingencyBackupLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup stop'**
  String get contingencyBackupLabel;

  /// No description provided for @saveOnFuelStrategy.
  ///
  /// In en, this message translates to:
  /// **'Save on fuel'**
  String get saveOnFuelStrategy;

  /// No description provided for @balancedFuelStrategy.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get balancedFuelStrategy;

  /// No description provided for @minDetourStrategy.
  ///
  /// In en, this message translates to:
  /// **'Min detour'**
  String get minDetourStrategy;

  /// No description provided for @navTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn left'**
  String get navTurnLeft;

  /// No description provided for @navTurnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn right'**
  String get navTurnRight;

  /// No description provided for @navSlightLeft.
  ///
  /// In en, this message translates to:
  /// **'Bear left'**
  String get navSlightLeft;

  /// No description provided for @navSlightRight.
  ///
  /// In en, this message translates to:
  /// **'Bear right'**
  String get navSlightRight;

  /// No description provided for @navSharpLeft.
  ///
  /// In en, this message translates to:
  /// **'Sharp left'**
  String get navSharpLeft;

  /// No description provided for @navSharpRight.
  ///
  /// In en, this message translates to:
  /// **'Sharp right'**
  String get navSharpRight;

  /// No description provided for @navMakeUTurn.
  ///
  /// In en, this message translates to:
  /// **'Make a U-turn'**
  String get navMakeUTurn;

  /// No description provided for @navContinueStraight.
  ///
  /// In en, this message translates to:
  /// **'Continue straight'**
  String get navContinueStraight;

  /// No description provided for @navKeepLeft.
  ///
  /// In en, this message translates to:
  /// **'Keep left'**
  String get navKeepLeft;

  /// No description provided for @navKeepRight.
  ///
  /// In en, this message translates to:
  /// **'Keep right'**
  String get navKeepRight;

  /// No description provided for @navArriveDestination.
  ///
  /// In en, this message translates to:
  /// **'Arrive at the destination'**
  String get navArriveDestination;

  /// No description provided for @navRoundaboutExit.
  ///
  /// In en, this message translates to:
  /// **'At the roundabout, take exit {exit}'**
  String navRoundaboutExit(String exit);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'bg',
    'bs',
    'ca',
    'cs',
    'da',
    'de',
    'el',
    'en',
    'es',
    'et',
    'fi',
    'fr',
    'hi',
    'hr',
    'hu',
    'id',
    'is',
    'it',
    'ja',
    'ko',
    'lt',
    'lv',
    'mk',
    'ms',
    'nb',
    'nl',
    'pl',
    'pt',
    'ro',
    'sk',
    'sl',
    'sq',
    'sr',
    'sv',
    'th',
    'tr',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return AppLocalizationsEnGb();
          case 'US':
            return AppLocalizationsEnUs();
        }
        break;
      }
    case 'es':
      {
        switch (locale.countryCode) {
          case '419':
            return AppLocalizationsEs419();
        }
        break;
      }
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bg':
      return AppLocalizationsBg();
    case 'bs':
      return AppLocalizationsBs();
    case 'ca':
      return AppLocalizationsCa();
    case 'cs':
      return AppLocalizationsCs();
    case 'da':
      return AppLocalizationsDa();
    case 'de':
      return AppLocalizationsDe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'et':
      return AppLocalizationsEt();
    case 'fi':
      return AppLocalizationsFi();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'hr':
      return AppLocalizationsHr();
    case 'hu':
      return AppLocalizationsHu();
    case 'id':
      return AppLocalizationsId();
    case 'is':
      return AppLocalizationsIs();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'lt':
      return AppLocalizationsLt();
    case 'lv':
      return AppLocalizationsLv();
    case 'mk':
      return AppLocalizationsMk();
    case 'ms':
      return AppLocalizationsMs();
    case 'nb':
      return AppLocalizationsNb();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ro':
      return AppLocalizationsRo();
    case 'sk':
      return AppLocalizationsSk();
    case 'sl':
      return AppLocalizationsSl();
    case 'sq':
      return AppLocalizationsSq();
    case 'sr':
      return AppLocalizationsSr();
    case 'sv':
      return AppLocalizationsSv();
    case 'th':
      return AppLocalizationsTh();
    case 'tr':
      return AppLocalizationsTr();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
