// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Estonian (`et`).
class AppLocalizationsEt extends AppLocalizations {
  AppLocalizationsEt([String locale = 'et']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menüü';

  @override
  String get settingsTitle => 'Seaded';

  @override
  String get doneLabel => 'Valmis';

  @override
  String get cancelLabel => 'Tühista';

  @override
  String get saveLabel => 'Salvesta';

  @override
  String get backLabel => 'Tagasi';

  @override
  String get openLabel => 'Ava';

  @override
  String get loadLabel => 'Laadi';

  @override
  String get retryLabel => 'Proovi uuesti';

  @override
  String get dismissLabel => 'Sulge';

  @override
  String get offLabel => 'Väljas';

  @override
  String get systemDefaultLabel => 'Süsteemi keel';

  @override
  String get groupLabel => 'Grupp';

  @override
  String get rideWithOthersLabel => 'Sõida grupis';

  @override
  String get joinWithCodeLabel => 'Liitu koodiga';

  @override
  String get startGroupRideLabel => 'Alusta grupisõitu';

  @override
  String get joinRideLabel => 'Liitu sõiduga';

  @override
  String get editRouteLabel => 'Muuda marsruuti';

  @override
  String get recordRouteLabel => 'Salvesta marsruut';

  @override
  String get trySimulatedRideLabel => 'Proovi simuleeritud sõitu';

  @override
  String rejoinRideLabel(String code) {
    return 'Naase sõitu $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Laadi plaanitud marsruut';

  @override
  String get viewRideAndExportsLabel => 'Vaata sõitu ja eksporti';

  @override
  String get shareRideDiagnosticsLabel => 'Jaga diagnostikat';

  @override
  String get retryRestoreLabel => 'Proovi taastamist uuesti';

  @override
  String get keepCodeForNextTime => 'Jäta see kood järgmiseks korraks meelde';

  @override
  String get forgetSavedCode => 'Unusta salvestatud kood';

  @override
  String get updateAppLabel => 'Uuenda Tail End Charlie';

  @override
  String get tryAgainLabel => 'Proovi uuesti';

  @override
  String get scanInvitationTooltip => 'Skanni kutsekood';

  @override
  String get pasteRideCodeTooltip => 'Kleebi sõidukood';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Teata';

  @override
  String get tellGroupLabel => 'Grupile';

  @override
  String get leaveLabel => 'Lahku';

  @override
  String get rainLockLabel => 'Vihmalukk';

  @override
  String get followMeLabel => 'Keskenda';

  @override
  String get settingsSectionYou => 'Profiil';

  @override
  String get setUpRiderProfile => 'Seadista sõitja profiil';

  @override
  String get settingsSectionLanguage => 'Keel';

  @override
  String get languagePickerTitle => 'Rakenduse keel';

  @override
  String get languageSearchHint => 'Otsi keeli';

  @override
  String get languageSystemSubtitle => 'Järgib telefoni keelt';

  @override
  String get settingsSectionRidingScreen => 'Sõiduekraan';

  @override
  String get ridingDisplaySizeLabel => 'Kuva suurus sõidu ajal';

  @override
  String get ridingDisplaySizeNote =>
      'Suuremad pöördenoole, juhised ja vahemaad.';

  @override
  String get showMappedSpeedLimit => 'Näita kaardi kiiruspiirangut';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Piirangud kohalikes ühikutes. Liiklusmärgid kehtivad alati.';

  @override
  String get zoomMapWithSpeed => 'Kohanda suumi kiiruse järgi';

  @override
  String get showRouteTimeAndDistance => 'Näita järelejäänud aega ja vahemaad';

  @override
  String get showGroupMiniMap => 'Näita grupi minikaarti';

  @override
  String get useRoleDefault => 'Kasuta minu rolli vaikesätet';

  @override
  String get settingsSectionSpokenGuidance => 'Hääljuhised';

  @override
  String get speakTurnInstructions => 'Loe pöördejuhised ette';

  @override
  String get settingsSectionHelmetHandlebar => 'Kiiver ja juhtraud';

  @override
  String get handlebarControllerLabel => 'Juhtraua kontroller';

  @override
  String get duckBackgroundMusic => 'Vaigista muusika juhiste ajal';

  @override
  String get headsetWakeTone => 'Äratustoon kiivrisidele (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Kasuta juhisteks kõneheli';

  @override
  String get testHelmetAudio => 'Testi kiivri heli';

  @override
  String get playingHelmetAudioCheck => 'Kiivri helitesti esitamine…';

  @override
  String get settingsSectionSafetyRecording => 'Ohutus ja automaatne salvestus';

  @override
  String get crashDetectionTitle => 'Kukkumise tuvastus';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Salvesta automaatselt üle $distance sõidud';
  }

  @override
  String get settingsSectionOfflineMaps => 'Võrguühenduseta matkakaardid';

  @override
  String get regionalOfflinePacks => 'Piirkondlikud võrguühenduseta paketid';

  @override
  String get regionalOfflinePacksSubtitle => 'Vali piirkonnad avaldamiseks.';

  @override
  String get settingsSectionMap => 'Kaart';

  @override
  String get mapAppearanceLabel => 'Välimus';

  @override
  String get daytimeMapLabel => 'Päevakaart';

  @override
  String get mapLayersTitle => 'Kaardikihid';

  @override
  String get mapLayersSubtitle => 'Kaardil kuvatavad valikulised kihid';

  @override
  String get settingsSectionDistanceUnits => 'Vahemaa ühikud';

  @override
  String get useAutomaticUnits => 'Kasuta automaatseid ühikuid';

  @override
  String get settingsSectionHeatmap => 'Ülemaailmne soojuskaart';

  @override
  String get settingsSectionAbout => 'Teave';

  @override
  String get privacyPolicyLabel => 'Privaatsuspoliitika';

  @override
  String get termsOfUseLabel => 'Kasutustingimused';

  @override
  String get betaSupportLabel => 'Beetatugi';

  @override
  String get bikeFuelRangeTitle => 'Paagi sõiduulatus';

  @override
  String customTypicalRange(String unit) {
    return 'Tavapärane sõiduulatus ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reservi hoiatus ($unit)';
  }

  @override
  String get clearTankRange => 'Tühjenda sõiduulatus';

  @override
  String get roadQualityPreference => 'Teede eelistus';

  @override
  String get stayOnMainUrbanRoads => 'Püsi linnades põhiteedel';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Väldi kitsaid kõrvaltänavaid ja otseteid';

  @override
  String roadRulesForCountry(String country) {
    return 'Liiklusreeglid · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Piiriületused · $count riiki';
  }

  @override
  String get driveOnLeft => 'Vasakpoolne liiklus';

  @override
  String get driveOnRight => 'Parempoolne liiklus';

  @override
  String get camerasProhibited => 'Kaamerahoiatused keelatud';

  @override
  String get fixedCamerasOnly => 'Ainult statsionaarsed kaamerad';

  @override
  String get cameraAlertsAllowed => 'Hoiatused lubatud';

  @override
  String get noGeneralToll => 'Üldine teemaks puudub';

  @override
  String get checkLocalTolls => 'Kontrolli kohalikke teemakse';

  @override
  String get checkLocalFuelGrade => 'Kontrolli kohalikku kütust';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Lisaplaneerimise tööriistad. Grupisõit ise jääb tasuta.';

  @override
  String get tecProAlwaysFree =>
      'Alati tasuta igale sõitjale ja grupile. Liitumine, ohuteated, ristmike märkimine, üksiksõidu navigeerimine ja avalikud kohad ei vaja Pro-d.';

  @override
  String get tecProOpenBeta =>
      'Avatud beetaversioonis on kõik funktsioonid avatud. Pro paketid lisanduvad avalikul käivitamisel.';

  @override
  String get tecProFreeAndPro => 'Tasuta ja Pro';

  @override
  String get tecProPlans => 'Paketid';

  @override
  String get tecProAvailableAtLaunch => 'Saadaval avaldamisel';

  @override
  String get tecProRestorePurchases => 'Taasta ostud';

  @override
  String get tecProRestoring => 'Taastamine…';

  @override
  String tecProContinueWith(String plan) {
    return 'Jätka paketiga $plan';
  }

  @override
  String get routeStyleDirect => 'Otseim';

  @override
  String get routeStyleFlowing => 'Sujuv';

  @override
  String get routeStyleTwisty => 'Kurviline';

  @override
  String get routeStyleVeryTwisty => 'Väga kurviline';

  @override
  String get navigateOrExportTitle => 'Navigeeri või ekspordi';

  @override
  String get plannedFuelStopsTitle => 'Plaanitud tankimispeatused';

  @override
  String get addFuelStopsToRoute => 'Lisa tanklad marsruudile';

  @override
  String get contingencyBackupLabel => 'Varutankla';

  @override
  String get saveOnFuelStrategy => 'Säästa kütuselt';

  @override
  String get balancedFuelStrategy => 'Tasakaalus';

  @override
  String get minDetourStrategy => 'Väikseim ümbersõit';

  @override
  String get navTurnLeft => 'Pööra vasakule';

  @override
  String get navTurnRight => 'Pööra paremale';

  @override
  String get navSlightLeft => 'Hoia kergelt vasakule';

  @override
  String get navSlightRight => 'Hoia kergelt paremale';

  @override
  String get navSharpLeft => 'Järsk pööre vasakule';

  @override
  String get navSharpRight => 'Järsk pööre paremale';

  @override
  String get navMakeUTurn => 'Tee tagasipööre';

  @override
  String get navContinueStraight => 'Sõida otse edasi';

  @override
  String get navKeepLeft => 'Hoia vasakule';

  @override
  String get navKeepRight => 'Hoia paremale';

  @override
  String get navArriveDestination => 'Jõudsid sihtkohta';

  @override
  String navRoundaboutExit(String exit) {
    return 'Välju ringristmikult $exit. mahasõidust';
  }
}
