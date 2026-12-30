// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Norwegian Bokmål (`nb`).
class AppLocalizationsNb extends AppLocalizations {
  AppLocalizationsNb([String locale = 'nb']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Meny';

  @override
  String get settingsTitle => 'Innstillinger';

  @override
  String get doneLabel => 'Ferdig';

  @override
  String get cancelLabel => 'Avbryt';

  @override
  String get saveLabel => 'Lagre';

  @override
  String get backLabel => 'Tilbake';

  @override
  String get openLabel => 'Åpne';

  @override
  String get loadLabel => 'Last inn';

  @override
  String get retryLabel => 'Prøv igjen';

  @override
  String get dismissLabel => 'Lukk';

  @override
  String get offLabel => 'Av';

  @override
  String get systemDefaultLabel => 'Systemspråk';

  @override
  String get groupLabel => 'Gruppe';

  @override
  String get rideWithOthersLabel => 'Kjør med andre';

  @override
  String get joinWithCodeLabel => 'Bli med med kode';

  @override
  String get startGroupRideLabel => 'Start gruppetur';

  @override
  String get joinRideLabel => 'Bli med på tur';

  @override
  String get editRouteLabel => 'Rediger rute';

  @override
  String get recordRouteLabel => 'Ta opp rute';

  @override
  String get trySimulatedRideLabel => 'Prøv simulert tur';

  @override
  String rejoinRideLabel(String code) {
    return 'Tilbake til tur $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Hent planlagt rute';

  @override
  String get viewRideAndExportsLabel => 'Vis tur og eksport';

  @override
  String get shareRideDiagnosticsLabel => 'Del turdiagnostikk';

  @override
  String get retryRestoreLabel => 'Prøv gjenoppretting igjen';

  @override
  String get keepCodeForNextTime => 'Husk denne koden til neste gang';

  @override
  String get forgetSavedCode => 'Glem lagret kode';

  @override
  String get updateAppLabel => 'Oppdater Tail End Charlie';

  @override
  String get tryAgainLabel => 'Prøv igjen';

  @override
  String get scanInvitationTooltip => 'Skann invitasjonskode';

  @override
  String get pasteRideCodeTooltip => 'Lim inn turkode';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Varsle';

  @override
  String get tellGroupLabel => 'Til gruppen';

  @override
  String get leaveLabel => 'Forlat';

  @override
  String get rainLockLabel => 'Regnlås';

  @override
  String get followMeLabel => 'Følg meg';

  @override
  String get settingsSectionYou => 'Deg';

  @override
  String get setUpRiderProfile => 'Sett opp førerprofil';

  @override
  String get settingsSectionLanguage => 'Språk';

  @override
  String get languagePickerTitle => 'App-språk';

  @override
  String get languageSearchHint => 'Søk språk';

  @override
  String get languageSystemSubtitle => 'Følger telefonspråket';

  @override
  String get settingsSectionRidingScreen => 'Kjøreskjerm';

  @override
  String get ridingDisplaySizeLabel => 'Visningsstørrelse under kjøring';

  @override
  String get ridingDisplaySizeNote =>
      'Større svingpiler, anvisninger og avstander.';

  @override
  String get showMappedSpeedLimit => 'Vis kartlagt fartsgrense';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kartdata i lokale enheter. Veiskilt gjelder alltid.';

  @override
  String get zoomMapWithSpeed => 'Tilpass kartzoom etter fart';

  @override
  String get showRouteTimeAndDistance => 'Vis gjenstående tid og distanse';

  @override
  String get showGroupMiniMap => 'Vis gruppens minikart';

  @override
  String get useRoleDefault => 'Bruk standard for min rolle';

  @override
  String get settingsSectionSpokenGuidance => 'Talestyring';

  @override
  String get speakTurnInstructions => 'Les opp svinganvisninger';

  @override
  String get settingsSectionHelmetHandlebar => 'Hjelm og styre';

  @override
  String get handlebarControllerLabel => 'Styrekontroller';

  @override
  String get duckBackgroundMusic => 'Demp musikk under meldinger';

  @override
  String get headsetWakeTone => 'Vekketone for intercom (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Bruk samtalekanal for meldinger';

  @override
  String get testHelmetAudio => 'Test hjelmlyd';

  @override
  String get playingHelmetAudioCheck => 'Spiller av lydtest i hjelm…';

  @override
  String get settingsSectionSafetyRecording => 'Sikkerhet og automatisk opptak';

  @override
  String get crashDetectionTitle => 'Velt- og ulykkesvarsling';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Ta opp turer over $distance automatisk';
  }

  @override
  String get settingsSectionOfflineMaps => 'Frakoblede turkart';

  @override
  String get regionalOfflinePacks => 'Regionale kartpakker';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Velg turregionene du vil ha ved lansering.';

  @override
  String get settingsSectionMap => 'Kart';

  @override
  String get mapAppearanceLabel => 'Utseende';

  @override
  String get daytimeMapLabel => 'Dagkart';

  @override
  String get mapLayersTitle => 'Kartlag';

  @override
  String get mapLayersSubtitle => 'Valgfrie lag som vises på kartet';

  @override
  String get settingsSectionDistanceUnits => 'Avstandsenheter';

  @override
  String get useAutomaticUnits => 'Bruk automatiske enheter';

  @override
  String get settingsSectionHeatmap => 'Globalt varmekart';

  @override
  String get settingsSectionAbout => 'Om';

  @override
  String get privacyPolicyLabel => 'Personvern';

  @override
  String get termsOfUseLabel => 'Bruksvilkår';

  @override
  String get betaSupportLabel => 'Beta-støtte';

  @override
  String get bikeFuelRangeTitle => 'Tankrekkevidde';

  @override
  String customTypicalRange(String unit) {
    return 'Egen rekkevidde ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reservevarsel ($unit)';
  }

  @override
  String get clearTankRange => 'Tøm rekkevidde';

  @override
  String get roadQualityPreference => 'Veipreferanse';

  @override
  String get stayOnMainUrbanRoads => 'Hold deg på hovedveier i byer';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Unngå trange boliggater og snarveier';

  @override
  String roadRulesForCountry(String country) {
    return 'Trafikkregler · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Grenseoverganger · $count land';
  }

  @override
  String get driveOnLeft => 'Venstrekjøring';

  @override
  String get driveOnRight => 'Høyrekjøring';

  @override
  String get camerasProhibited => 'Fotoboksvarsling forbudt';

  @override
  String get fixedCamerasOnly => 'Kun faste fotobokser';

  @override
  String get cameraAlertsAllowed => 'Varsler tillatt';

  @override
  String get noGeneralToll => 'Ingen generell bomavgift';

  @override
  String get checkLocalTolls => 'Sjekk lokale bompenger';

  @override
  String get checkLocalFuelGrade => 'Sjekk lokal drivstofftype';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Valgfrie planleggingsverktøy. Selve gruppeturen forblir gratis.';

  @override
  String get tecProAlwaysFree =>
      'Alltid gratis for alle førere og grupper. Bli med, sikkerhetsvarsler, drop-off-systemet, solonavigasjon og offentlige steder krever aldri Pro.';

  @override
  String get tecProOpenBeta =>
      'Alle funksjoner er åpne i betaen. Pro-abonnement lanseres ved offentlig utgivelse.';

  @override
  String get tecProFreeAndPro => 'Gratis og Pro';

  @override
  String get tecProPlans => 'Abonnementer';

  @override
  String get tecProAvailableAtLaunch => 'Tilgjengelig ved lansering';

  @override
  String get tecProRestorePurchases => 'Gjenopprett kjøp';

  @override
  String get tecProRestoring => 'Gjenoppretter…';

  @override
  String tecProContinueWith(String plan) {
    return 'Fortsett med $plan';
  }

  @override
  String get routeStyleDirect => 'Direkte';

  @override
  String get routeStyleFlowing => 'Flytende';

  @override
  String get routeStyleTwisty => 'Svingete';

  @override
  String get routeStyleVeryTwisty => 'Ekstra svingete';

  @override
  String get navigateOrExportTitle => 'Naviger eller eksporter';

  @override
  String get plannedFuelStopsTitle => 'Planlagte drivstoffstopp';

  @override
  String get addFuelStopsToRoute => 'Legg til bensinstasjoner i ruten';

  @override
  String get contingencyBackupLabel => 'Reservestopp';

  @override
  String get saveOnFuelStrategy => 'Spar drivstoff';

  @override
  String get balancedFuelStrategy => 'Balansert';

  @override
  String get minDetourStrategy => 'Minst omvei';

  @override
  String get navTurnLeft => 'Ta til venstre';

  @override
  String get navTurnRight => 'Ta til høyre';

  @override
  String get navSlightLeft => 'Hold svakt til venstre';

  @override
  String get navSlightRight => 'Hold svakt til høyre';

  @override
  String get navSharpLeft => 'Skarp venstresving';

  @override
  String get navSharpRight => 'Skarp høyresving';

  @override
  String get navMakeUTurn => 'Ta en U-sving';

  @override
  String get navContinueStraight => 'Kjør rett frem';

  @override
  String get navKeepLeft => 'Hold til venstre';

  @override
  String get navKeepRight => 'Hold til høyre';

  @override
  String get navArriveDestination => 'Fremme ved målet';

  @override
  String navRoundaboutExit(String exit) {
    return 'Ta avkjøring $exit i rundkjøringen';
  }
}
