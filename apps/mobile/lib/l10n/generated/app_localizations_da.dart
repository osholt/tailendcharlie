// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class AppLocalizationsDa extends AppLocalizations {
  AppLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Indstillinger';

  @override
  String get doneLabel => 'Færdig';

  @override
  String get cancelLabel => 'Annuller';

  @override
  String get saveLabel => 'Gem';

  @override
  String get backLabel => 'Tilbage';

  @override
  String get openLabel => 'Åbn';

  @override
  String get loadLabel => 'Indlæs';

  @override
  String get retryLabel => 'Prøv igen';

  @override
  String get dismissLabel => 'Luk';

  @override
  String get offLabel => 'Fra';

  @override
  String get systemDefaultLabel => 'Systemsprog';

  @override
  String get groupLabel => 'Gruppe';

  @override
  String get rideWithOthersLabel => 'Kør med andre';

  @override
  String get joinWithCodeLabel => 'Deltag med kode';

  @override
  String get startGroupRideLabel => 'Start gruppetur';

  @override
  String get joinRideLabel => 'Deltag i tur';

  @override
  String get editRouteLabel => 'Rediger rute';

  @override
  String get recordRouteLabel => 'Optag rute';

  @override
  String get trySimulatedRideLabel => 'Prøv simuleret tur';

  @override
  String rejoinRideLabel(String code) {
    return 'Tilbage til tur $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Hent planlagt rute';

  @override
  String get viewRideAndExportsLabel => 'Se tur og eksport';

  @override
  String get shareRideDiagnosticsLabel => 'Del turdiagnostik';

  @override
  String get retryRestoreLabel => 'Prøv gendannelse igen';

  @override
  String get keepCodeForNextTime => 'Gem denne kode til næste gang';

  @override
  String get forgetSavedCode => 'Glem gemt kode';

  @override
  String get updateAppLabel => 'Opdater Tail End Charlie';

  @override
  String get tryAgainLabel => 'Prøv igen';

  @override
  String get scanInvitationTooltip => 'Scan invitationskode';

  @override
  String get pasteRideCodeTooltip => 'Indsæt turkode';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Rapportér';

  @override
  String get tellGroupLabel => 'Til gruppen';

  @override
  String get leaveLabel => 'Forlad';

  @override
  String get rainLockLabel => 'Regnlås';

  @override
  String get followMeLabel => 'Følg mig';

  @override
  String get settingsSectionYou => 'Dig';

  @override
  String get setUpRiderProfile => 'Opsæt kørerprofil';

  @override
  String get settingsSectionLanguage => 'Sprog';

  @override
  String get languagePickerTitle => 'App-sprog';

  @override
  String get languageSearchHint => 'Søg sprog';

  @override
  String get languageSystemSubtitle => 'Følger telefonens sprog';

  @override
  String get settingsSectionRidingScreen => 'Køreskærm';

  @override
  String get ridingDisplaySizeLabel => 'Visningsstørrelse under kørsel';

  @override
  String get ridingDisplaySizeNote =>
      'Større svingpile, anvisninger og afstande.';

  @override
  String get showMappedSpeedLimit => 'Vis fartgrænse fra kort';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kortdata i lokale enheder. Vejskilte gælder altid.';

  @override
  String get zoomMapWithSpeed => 'Tilpas kortzoom efter hastighed';

  @override
  String get showRouteTimeAndDistance => 'Vis resterende tid og afstand';

  @override
  String get showGroupMiniMap => 'Vis gruppens minikort';

  @override
  String get useRoleDefault => 'Brug standard for min rolle';

  @override
  String get settingsSectionSpokenGuidance => 'Stemmeguide';

  @override
  String get speakTurnInstructions => 'Læs svinganvisninger op';

  @override
  String get settingsSectionHelmetHandlebar => 'Hjelm & styr';

  @override
  String get handlebarControllerLabel => 'Styrbetjening';

  @override
  String get duckBackgroundMusic => 'Dæmp musik under meldinger';

  @override
  String get headsetWakeTone => 'Vækketone til headset (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Brug opkaldslyd til meldinger';

  @override
  String get testHelmetAudio => 'Test hjelmlyd';

  @override
  String get playingHelmetAudioCheck => 'Afspiller lydtest i hjelm…';

  @override
  String get settingsSectionSafetyRecording =>
      'Sikkerhed & automatisk optagelse';

  @override
  String get crashDetectionTitle => 'Styrt- og væltedetektion';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Optag automatisk ture over $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline turkort';

  @override
  String get regionalOfflinePacks => 'Regionale offlinepakker';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Vælg de regioner, du vil have ved lancering.';

  @override
  String get settingsSectionMap => 'Kort';

  @override
  String get mapAppearanceLabel => 'Udseende';

  @override
  String get daytimeMapLabel => 'Dagkort';

  @override
  String get mapLayersTitle => 'Kortlag';

  @override
  String get mapLayersSubtitle => 'Valgfrie lag vist på kortet';

  @override
  String get settingsSectionDistanceUnits => 'Afstandsenheder';

  @override
  String get useAutomaticUnits => 'Brug automatiske enheder';

  @override
  String get settingsSectionHeatmap => 'Globalt varmekort';

  @override
  String get settingsSectionAbout => 'Om';

  @override
  String get privacyPolicyLabel => 'Privatlivspolitik';

  @override
  String get termsOfUseLabel => 'Brugervilkår';

  @override
  String get betaSupportLabel => 'Beta-support';

  @override
  String get bikeFuelRangeTitle => 'Tankrækkevidde';

  @override
  String customTypicalRange(String unit) {
    return 'Egen rækkevidde ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reserveadvarsel ($unit)';
  }

  @override
  String get clearTankRange => 'Ryd rækkevidde';

  @override
  String get roadQualityPreference => 'Vejpræference';

  @override
  String get stayOnMainUrbanRoads => 'Bliv på hovedveje i byer';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Undgå smalle boligveje og smutveje';

  @override
  String roadRulesForCountry(String country) {
    return 'Færdselsregler · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Grænseovergange · $count lande';
  }

  @override
  String get driveOnLeft => 'Venstrekørsel';

  @override
  String get driveOnRight => 'Højrekørsel';

  @override
  String get camerasProhibited => 'Fotovogn- og kameraadvarsler forbudt';

  @override
  String get fixedCamerasOnly => 'Kun faste fotofælder';

  @override
  String get cameraAlertsAllowed => 'Advarsler tilladt';

  @override
  String get noGeneralToll => 'Ingen generel vejafgift';

  @override
  String get checkLocalTolls => 'Tjek lokale vejafgifter';

  @override
  String get checkLocalFuelGrade => 'Tjek lokal brændstoftype';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Valgfrie planlægningsværktøjer. Selve gruppeturen forbliver gratis.';

  @override
  String get tecProAlwaysFree =>
      'Altid gratis for enhver kører og gruppe. Deltagelse, sikkerhedsadvarsler, drop-off-system, solonavigation og offentlige steder kræver aldrig Pro.';

  @override
  String get tecProOpenBeta =>
      'Alle funktioner er åbne i den åbne beta. Pro-planer aktiveres ved offentlig lancering.';

  @override
  String get tecProFreeAndPro => 'Gratis og Pro';

  @override
  String get tecProPlans => 'Planer';

  @override
  String get tecProAvailableAtLaunch => 'Tilgængelig ved lancering';

  @override
  String get tecProRestorePurchases => 'Gendan køb';

  @override
  String get tecProRestoring => 'Gendanner…';

  @override
  String tecProContinueWith(String plan) {
    return 'Fortsæt med $plan';
  }

  @override
  String get routeStyleDirect => 'Direkte';

  @override
  String get routeStyleFlowing => 'Flydende';

  @override
  String get routeStyleTwisty => 'Snoet';

  @override
  String get routeStyleVeryTwisty => 'Ekstra snoet';

  @override
  String get navigateOrExportTitle => 'Naviger eller eksporter';

  @override
  String get plannedFuelStopsTitle => 'Planlagte tankstop';

  @override
  String get addFuelStopsToRoute => 'Tilføj tankstop til ruten';

  @override
  String get contingencyBackupLabel => 'Reservestop';

  @override
  String get saveOnFuelStrategy => 'Spar på brændstof';

  @override
  String get balancedFuelStrategy => 'Balanceret';

  @override
  String get minDetourStrategy => 'Mindst omvej';

  @override
  String get navTurnLeft => 'Drej til venstre';

  @override
  String get navTurnRight => 'Drej til højre';

  @override
  String get navSlightLeft => 'Hold svagt til venstre';

  @override
  String get navSlightRight => 'Hold svagt til højre';

  @override
  String get navSharpLeft => 'Skarpt sving til venstre';

  @override
  String get navSharpRight => 'Skarpt sving til højre';

  @override
  String get navMakeUTurn => 'Lav en U-vending';

  @override
  String get navContinueStraight => 'Kør lige ud';

  @override
  String get navKeepLeft => 'Hold til venstre';

  @override
  String get navKeepRight => 'Hold til højre';

  @override
  String get navArriveDestination => 'Ankommet til destinationen';

  @override
  String navRoundaboutExit(String exit) {
    return 'Tag afkørsel $exit i rundkørslen';
  }
}
