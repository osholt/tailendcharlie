// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class AppLocalizationsSv extends AppLocalizations {
  AppLocalizationsSv([String locale = 'sv']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Meny';

  @override
  String get settingsTitle => 'Inställningar';

  @override
  String get doneLabel => 'Klar';

  @override
  String get cancelLabel => 'Avbryt';

  @override
  String get saveLabel => 'Spara';

  @override
  String get backLabel => 'Tillbaka';

  @override
  String get openLabel => 'Öppna';

  @override
  String get loadLabel => 'Ladda';

  @override
  String get retryLabel => 'Försök igen';

  @override
  String get dismissLabel => 'Stäng';

  @override
  String get offLabel => 'Av';

  @override
  String get systemDefaultLabel => 'Systemspråk';

  @override
  String get groupLabel => 'Grupp';

  @override
  String get rideWithOthersLabel => 'Kör med andra';

  @override
  String get joinWithCodeLabel => 'Gå med med kod';

  @override
  String get startGroupRideLabel => 'Starta gruppkörning';

  @override
  String get joinRideLabel => 'Gå med i körning';

  @override
  String get editRouteLabel => 'Redigera rutt';

  @override
  String get recordRouteLabel => 'Spela in rutt';

  @override
  String get trySimulatedRideLabel => 'Testa simulerad körning';

  @override
  String rejoinRideLabel(String code) {
    return 'Återanslut till körning $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Hämta planerad rutt';

  @override
  String get viewRideAndExportsLabel => 'Visa körning och export';

  @override
  String get shareRideDiagnosticsLabel => 'Dela kördiagnostik';

  @override
  String get retryRestoreLabel => 'Försök återställa igen';

  @override
  String get keepCodeForNextTime => 'Spara den här koden till nästa gång';

  @override
  String get forgetSavedCode => 'Glöm sparad kod';

  @override
  String get updateAppLabel => 'Uppdatera Tail End Charlie';

  @override
  String get tryAgainLabel => 'Försök igen';

  @override
  String get scanInvitationTooltip => 'Skanna inbjudningskod';

  @override
  String get pasteRideCodeTooltip => 'Klistra in körkod';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Rapportera';

  @override
  String get tellGroupLabel => 'Till gruppen';

  @override
  String get leaveLabel => 'Lämna';

  @override
  String get rainLockLabel => 'Regnlås';

  @override
  String get followMeLabel => 'Följ mig';

  @override
  String get settingsSectionYou => 'Du';

  @override
  String get setUpRiderProfile => 'Ställ in förarprofil';

  @override
  String get settingsSectionLanguage => 'Språk';

  @override
  String get languagePickerTitle => 'Appspråk';

  @override
  String get languageSearchHint => 'Sök språk';

  @override
  String get languageSystemSubtitle => 'Följer telefonens språk';

  @override
  String get settingsSectionRidingScreen => 'Körskärm';

  @override
  String get ridingDisplaySizeLabel => 'Visningsstorlek vid körning';

  @override
  String get ridingDisplaySizeNote =>
      'Större svängpilar, anvisningar och avstånd.';

  @override
  String get showMappedSpeedLimit => 'Visa hastighetsgräns från kartan';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kartgränser i lokala enheter. Vägskyltar gäller alltid.';

  @override
  String get zoomMapWithSpeed => 'Anpassa kartzoom efter hastighet';

  @override
  String get showRouteTimeAndDistance => 'Visa återstående tid och sträcka';

  @override
  String get showGroupMiniMap => 'Visa gruppens minikarta';

  @override
  String get useRoleDefault => 'Använd standard för min roll';

  @override
  String get settingsSectionSpokenGuidance => 'Röstguidning';

  @override
  String get speakTurnInstructions => 'Läs upp svänganvisningar';

  @override
  String get settingsSectionHelmetHandlebar => 'Hjälm & styre';

  @override
  String get handlebarControllerLabel => 'Styrkontroll';

  @override
  String get duckBackgroundMusic => 'Sänk musiken vid röstmeddelanden';

  @override
  String get headsetWakeTone => 'Väckningston för intercom (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Använd samtalsljud för meddelanden';

  @override
  String get testHelmetAudio => 'Testa hjälmljud';

  @override
  String get playingHelmetAudioCheck => 'Spelar upp ljudtest i hjälm…';

  @override
  String get settingsSectionSafetyRecording =>
      'Säkerhet & automatisk inspelning';

  @override
  String get crashDetectionTitle => 'Krasch- och vältdetektering';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Spela in turer över $distance automatiskt';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offlinekartor för touring';

  @override
  String get regionalOfflinePacks => 'Regionala offlinepaket';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Välj touringregionerna du vill ha vid lansering.';

  @override
  String get settingsSectionMap => 'Karta';

  @override
  String get mapAppearanceLabel => 'Utseende';

  @override
  String get daytimeMapLabel => 'Dagkarta';

  @override
  String get mapLayersTitle => 'Kartlager';

  @override
  String get mapLayersSubtitle => 'Valfria lager som visas på kartan';

  @override
  String get settingsSectionDistanceUnits => 'Avståndsenheter';

  @override
  String get useAutomaticUnits => 'Använd automatiska enheter';

  @override
  String get settingsSectionHeatmap => 'Global värmekarta';

  @override
  String get settingsSectionAbout => 'Om';

  @override
  String get privacyPolicyLabel => 'Integritetspolicy';

  @override
  String get termsOfUseLabel => 'Användarvillkor';

  @override
  String get betaSupportLabel => 'Betasupport';

  @override
  String get bikeFuelRangeTitle => 'Tankräckvidd';

  @override
  String customTypicalRange(String unit) {
    return 'Egen räckvidd ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reservvarning ($unit)';
  }

  @override
  String get clearTankRange => 'Rensa räckvidd';

  @override
  String get roadQualityPreference => 'Vägpreferens';

  @override
  String get stayOnMainUrbanRoads => 'Håll dig på huvudvägar i städer';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Undvik smala bostadsgator och genvägar';

  @override
  String roadRulesForCountry(String country) {
    return 'Trafikregler · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Gränspassager · $count länder';
  }

  @override
  String get driveOnLeft => 'Vänstertrafik';

  @override
  String get driveOnRight => 'Högertrafik';

  @override
  String get camerasProhibited => 'Kameravarningar förbjudna';

  @override
  String get fixedCamerasOnly => 'Endast fasta kameror';

  @override
  String get cameraAlertsAllowed => 'Varningar tillåtna';

  @override
  String get noGeneralToll => 'Ingen allmän vägavgift';

  @override
  String get checkLocalTolls => 'Kontrollera lokala vägtullar';

  @override
  String get checkLocalFuelGrade => 'Kontrollera lokal bränslekvalitet';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Valfria planeringsverktyg. Själva gruppkörningen förblir gratis.';

  @override
  String get tecProAlwaysFree =>
      'Alltid gratis för varje förare och grupp. Gå med, säkerhetsvarningar, drop-off-systemet, solonavigering och offentliga platser kräver aldrig Pro.';

  @override
  String get tecProOpenBeta =>
      'Alla funktioner är upplåsta under öppen beta. Pro-planer aktiveras vid publik lansering.';

  @override
  String get tecProFreeAndPro => 'Gratis och Pro';

  @override
  String get tecProPlans => 'Planer';

  @override
  String get tecProAvailableAtLaunch => 'Tillgängligt vid lansering';

  @override
  String get tecProRestorePurchases => 'Återställ köp';

  @override
  String get tecProRestoring => 'Återställer…';

  @override
  String tecProContinueWith(String plan) {
    return 'Fortsätt med $plan';
  }

  @override
  String get routeStyleDirect => 'Direkt';

  @override
  String get routeStyleFlowing => 'Följsam';

  @override
  String get routeStyleTwisty => 'Kurvig';

  @override
  String get routeStyleVeryTwisty => 'Extra kurvig';

  @override
  String get navigateOrExportTitle => 'Navigera eller exportera';

  @override
  String get plannedFuelStopsTitle => 'Planerade tankstopp';

  @override
  String get addFuelStopsToRoute => 'Lägg till tankstopp i rutten';

  @override
  String get contingencyBackupLabel => 'Reservstopp';

  @override
  String get saveOnFuelStrategy => 'Spara bränsle';

  @override
  String get balancedFuelStrategy => 'Balanserad';

  @override
  String get minDetourStrategy => 'Minsta omväg';

  @override
  String get navTurnLeft => 'Sväng vänster';

  @override
  String get navTurnRight => 'Sväng höger';

  @override
  String get navSlightLeft => 'Håll svagt vänster';

  @override
  String get navSlightRight => 'Håll svagt höger';

  @override
  String get navSharpLeft => 'Skarp vänstersväng';

  @override
  String get navSharpRight => 'Skarp högersväng';

  @override
  String get navMakeUTurn => 'Gör en U-sväng';

  @override
  String get navContinueStraight => 'Fortsätt rakt fram';

  @override
  String get navKeepLeft => 'Håll vänster';

  @override
  String get navKeepRight => 'Håll höger';

  @override
  String get navArriveDestination => 'Framme vid destinationen';

  @override
  String navRoundaboutExit(String exit) {
    return 'Ta avfart $exit i rondellen';
  }
}
