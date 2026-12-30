// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Nastavení';

  @override
  String get doneLabel => 'Hotovo';

  @override
  String get cancelLabel => 'Zrušit';

  @override
  String get saveLabel => 'Uložit';

  @override
  String get backLabel => 'Zpět';

  @override
  String get openLabel => 'Otevřít';

  @override
  String get loadLabel => 'Načíst';

  @override
  String get retryLabel => 'Zkusit znovu';

  @override
  String get dismissLabel => 'Zavřít';

  @override
  String get offLabel => 'Vypnuto';

  @override
  String get systemDefaultLabel => 'Jazyk systému';

  @override
  String get groupLabel => 'Skupina';

  @override
  String get rideWithOthersLabel => 'Jízda ve skupině';

  @override
  String get joinWithCodeLabel => 'Připojit se kódem';

  @override
  String get startGroupRideLabel => 'Zahájit skupinovou jízdu';

  @override
  String get joinRideLabel => 'Připojit se k jízdě';

  @override
  String get editRouteLabel => 'Upravit trasu';

  @override
  String get recordRouteLabel => 'Zaznamenat trasu';

  @override
  String get trySimulatedRideLabel => 'Vyzkoušet simulovanou jízdu';

  @override
  String rejoinRideLabel(String code) {
    return 'Vrátit se do jízdy $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Načíst naplánovanou trasu';

  @override
  String get viewRideAndExportsLabel => 'Zobrazit jízdu a exporty';

  @override
  String get shareRideDiagnosticsLabel => 'Sdílet diagnostiku';

  @override
  String get retryRestoreLabel => 'Opakovat obnovení';

  @override
  String get keepCodeForNextTime => 'Zapamatovat kód pro příště';

  @override
  String get forgetSavedCode => 'Zapomenout uložený kód';

  @override
  String get updateAppLabel => 'Aktualizovat Tail End Charlie';

  @override
  String get tryAgainLabel => 'Zkusit znovu';

  @override
  String get scanInvitationTooltip => 'Naskenovat pozvánku';

  @override
  String get pasteRideCodeTooltip => 'Vložit kód jízdy';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Nahlásit';

  @override
  String get tellGroupLabel => 'Skupině';

  @override
  String get leaveLabel => 'Opustit';

  @override
  String get rainLockLabel => 'Zámek deště';

  @override
  String get followMeLabel => 'Sledovat';

  @override
  String get settingsSectionYou => 'Vy';

  @override
  String get setUpRiderProfile => 'Nastavit profil jezdce';

  @override
  String get settingsSectionLanguage => 'Jazyk';

  @override
  String get languagePickerTitle => 'Jazyk aplikace';

  @override
  String get languageSearchHint => 'Hledat jazyk';

  @override
  String get languageSystemSubtitle => 'Podle jazyka telefonu';

  @override
  String get settingsSectionRidingScreen => 'Obrazovka jízdy';

  @override
  String get ridingDisplaySizeLabel => 'Velikost zobrazení při jízdě';

  @override
  String get ridingDisplaySizeNote =>
      'Větší šipky odbočení, pokyny a vzdálenosti.';

  @override
  String get showMappedSpeedLimit => 'Zobrazit rychlostní limit';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limity z mapy v místních jednotkách. Dopravní značky platí vždy.';

  @override
  String get zoomMapWithSpeed => 'Měnit přiblížení podle rychlosti';

  @override
  String get showRouteTimeAndDistance => 'Zobrazit zbývající čas a vzdálenost';

  @override
  String get showGroupMiniMap => 'Zobrazit minimapu skupiny';

  @override
  String get useRoleDefault => 'Použít výchozí pro mou roli';

  @override
  String get settingsSectionSpokenGuidance => 'Hlasová navigace';

  @override
  String get speakTurnInstructions => 'Číst pokyny k odbočení';

  @override
  String get settingsSectionHelmetHandlebar => 'Helma a řídítka';

  @override
  String get handlebarControllerLabel => 'Ovladač na řídítka';

  @override
  String get duckBackgroundMusic => 'Ztlumit hudbu při hlášeních';

  @override
  String get headsetWakeTone => 'Probouzecí tón interkomu (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Použít zvuk hovoru pro hlášení';

  @override
  String get testHelmetAudio => 'Otestovat zvuk v helmě';

  @override
  String get playingHelmetAudioCheck => 'Přehrává se test zvuku…';

  @override
  String get settingsSectionSafetyRecording =>
      'Bezpečnost a automatický záznam';

  @override
  String get crashDetectionTitle => 'Detekce pádu';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automaticky zaznamenávat jízdy nad $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline cestovní mapy';

  @override
  String get regionalOfflinePacks => 'Regionální offline balíčky';

  @override
  String get regionalOfflinePacksSubtitle => 'Vyberte oblasti pro spuštění.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Vzhled';

  @override
  String get daytimeMapLabel => 'Denní mapa';

  @override
  String get mapLayersTitle => 'Vrstvy mapy';

  @override
  String get mapLayersSubtitle => 'Volitelné vrstvy zobrazené na mapě';

  @override
  String get settingsSectionDistanceUnits => 'Jednotky vzdálenosti';

  @override
  String get useAutomaticUnits => 'Použít automatické jednotky';

  @override
  String get settingsSectionHeatmap => 'Globální tepelná mapa';

  @override
  String get settingsSectionAbout => 'O aplikaci';

  @override
  String get privacyPolicyLabel => 'Zásady ochrany soukromí';

  @override
  String get termsOfUseLabel => 'Podmínky použití';

  @override
  String get betaSupportLabel => 'Podpora bety';

  @override
  String get bikeFuelRangeTitle => 'Dojezd na nádrž';

  @override
  String customTypicalRange(String unit) {
    return 'Vlastní dojezd ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Upozornění na rezervu ($unit)';
  }

  @override
  String get clearTankRange => 'Vymazat dojezd';

  @override
  String get roadQualityPreference => 'Preference silnic';

  @override
  String get stayOnMainUrbanRoads => 'Ve městech zůstat na hlavních silnicích';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Vyhnout se úzkým uličkám a obytným zkratkám';

  @override
  String roadRulesForCountry(String country) {
    return 'Pravidla provozu · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Hraniční přechody · $count zemí';
  }

  @override
  String get driveOnLeft => 'Jízda vlevo';

  @override
  String get driveOnRight => 'Jízda vpravo';

  @override
  String get camerasProhibited => 'Radary a upozornění zakázány';

  @override
  String get fixedCamerasOnly => 'Pouze pevné radary';

  @override
  String get cameraAlertsAllowed => 'Upozornění povolena';

  @override
  String get noGeneralToll => 'Bez obecného mýtného';

  @override
  String get checkLocalTolls => 'Zkontrolovat místní mýtné';

  @override
  String get checkLocalFuelGrade => 'Zkontrolovat místní palivo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Volitelné plánovací nástroje. Skupinová jízda zůstává zdarma.';

  @override
  String get tecProAlwaysFree =>
      'Vždy zdarma pro každého jezdce i skupinu. Připojení, bezpečnostní hlášení, systém hlídačů, sólo navigace a veřejná místa nevyžadují Pro.';

  @override
  String get tecProOpenBeta =>
      'V otevřené betě jsou všechny funkce odemčeny. Plány Pro se spustí při veřejném vydání.';

  @override
  String get tecProFreeAndPro => 'Zdarma a Pro';

  @override
  String get tecProPlans => 'Tarify';

  @override
  String get tecProAvailableAtLaunch => 'Dostupné při spuštění';

  @override
  String get tecProRestorePurchases => 'Obnovit nákupy';

  @override
  String get tecProRestoring => 'Obnovování…';

  @override
  String tecProContinueWith(String plan) {
    return 'Pokračovat s $plan';
  }

  @override
  String get routeStyleDirect => 'Přímá';

  @override
  String get routeStyleFlowing => 'Plynulá';

  @override
  String get routeStyleTwisty => 'Zatáčky';

  @override
  String get routeStyleVeryTwisty => 'Extra klikatá';

  @override
  String get navigateOrExportTitle => 'Navigovat nebo exportovat';

  @override
  String get plannedFuelStopsTitle => 'Plánované zastávky na tankování';

  @override
  String get addFuelStopsToRoute => 'Přidat čerpací stanice do trasy';

  @override
  String get contingencyBackupLabel => 'Záložní stanice';

  @override
  String get saveOnFuelStrategy => 'Ušetřit za palivo';

  @override
  String get balancedFuelStrategy => 'Vyvážená';

  @override
  String get minDetourStrategy => 'Minimální zajížďka';

  @override
  String get navTurnLeft => 'Odbočte vlevo';

  @override
  String get navTurnRight => 'Odbočte vpravo';

  @override
  String get navSlightLeft => 'Mírně vlevo';

  @override
  String get navSlightRight => 'Mírně vpravo';

  @override
  String get navSharpLeft => 'Ostře vlevo';

  @override
  String get navSharpRight => 'Ostře vpravo';

  @override
  String get navMakeUTurn => 'Otočte se do protisměru';

  @override
  String get navContinueStraight => 'Pokračujte rovně';

  @override
  String get navKeepLeft => 'Držte se vlevo';

  @override
  String get navKeepRight => 'Držte se vpravo';

  @override
  String get navArriveDestination => 'Dojeli jste do cíle';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na kruhovém objezdu vyjeďte výjezdem $exit';
  }
}
