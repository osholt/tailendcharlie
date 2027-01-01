// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class AppLocalizationsSk extends AppLocalizations {
  AppLocalizationsSk([String locale = 'sk']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Nastavenia';

  @override
  String get doneLabel => 'Hotovo';

  @override
  String get cancelLabel => 'Zrušiť';

  @override
  String get saveLabel => 'Uložiť';

  @override
  String get backLabel => 'Späť';

  @override
  String get openLabel => 'Otvoriť';

  @override
  String get loadLabel => 'Načítať';

  @override
  String get retryLabel => 'Skúsiť znova';

  @override
  String get dismissLabel => 'Zavrieť';

  @override
  String get offLabel => 'Vypnuté';

  @override
  String get systemDefaultLabel => 'Jazyk systému';

  @override
  String get groupLabel => 'Skupina';

  @override
  String get rideWithOthersLabel => 'Jazda v skupine';

  @override
  String get joinWithCodeLabel => 'Pripojiť sa kódom';

  @override
  String get startGroupRideLabel => 'Spustiť skupinovú jazdu';

  @override
  String get joinRideLabel => 'Pripojiť sa k jazde';

  @override
  String get editRouteLabel => 'Upraviť trasu';

  @override
  String get recordRouteLabel => 'Zaznamenať trasu';

  @override
  String get trySimulatedRideLabel => 'Vyskúšať simulovanú jazdu';

  @override
  String rejoinRideLabel(String code) {
    return 'Vrátiť sa do jazdy $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Načítať naplánovanú trasu';

  @override
  String get viewRideAndExportsLabel => 'Zobraziť jazdu a exporty';

  @override
  String get shareRideDiagnosticsLabel => 'Zdieľať diagnostiku';

  @override
  String get retryRestoreLabel => 'Opakovať obnovenie';

  @override
  String get keepCodeForNextTime => 'Zapamätať kód nabudúce';

  @override
  String get forgetSavedCode => 'Zabudnúť uložený kód';

  @override
  String get updateAppLabel => 'Aktualizovať Tail End Charlie';

  @override
  String get tryAgainLabel => 'Skúsiť znova';

  @override
  String get scanInvitationTooltip => 'Naskenovať pozvánku';

  @override
  String get pasteRideCodeTooltip => 'Vložiť kód jazdy';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Nahlásiť';

  @override
  String get tellGroupLabel => 'Skupine';

  @override
  String get leaveLabel => 'Opustiť';

  @override
  String get rainLockLabel => 'Zámok dažďa';

  @override
  String get followMeLabel => 'Sledovať';

  @override
  String get settingsSectionYou => 'Vy';

  @override
  String get setUpRiderProfile => 'Nastaviť profil jazdca';

  @override
  String get settingsSectionLanguage => 'Jazyk';

  @override
  String get languagePickerTitle => 'Jazyk aplikácie';

  @override
  String get languageSearchHint => 'Hľadať jazyk';

  @override
  String get languageSystemSubtitle => 'Podľa jazyka telefónu';

  @override
  String get settingsSectionRidingScreen => 'Obrazovka jazdy';

  @override
  String get ridingDisplaySizeLabel => 'Veľkosť zobrazenia pri jazde';

  @override
  String get ridingDisplaySizeNote =>
      'Väčšie šípky odbočenia, pokyny a vzdialenosti.';

  @override
  String get showMappedSpeedLimit => 'Zobraziť rýchlostný limit';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limity z mapy v miestnych jednotkách. Dopravné značky platia vždy.';

  @override
  String get zoomMapWithSpeed => 'Prispôsobiť priblíženie rýchlosti';

  @override
  String get showRouteTimeAndDistance =>
      'Zobraziť zostávajúci čas a vzdialenosť';

  @override
  String get showGroupMiniMap => 'Zobraziť minimapu skupiny';

  @override
  String get useRoleDefault => 'Použiť predvolené pre moju rolu';

  @override
  String get settingsSectionSpokenGuidance => 'Hlasová navigácia';

  @override
  String get speakTurnInstructions => 'Čítať pokyny k odbočeniu';

  @override
  String get settingsSectionHelmetHandlebar => 'Prilba a riadidlá';

  @override
  String get handlebarControllerLabel => 'Ovládač na riadidlá';

  @override
  String get duckBackgroundMusic => 'Stlmiť hudbu pri hláseniach';

  @override
  String get headsetWakeTone => 'Prebúdzací tón interkomu (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Použiť zvuk hovoru pre hlásenia';

  @override
  String get testHelmetAudio => 'Otestovať zvuk v prilbe';

  @override
  String get playingHelmetAudioCheck => 'Prehráva sa test zvuku…';

  @override
  String get settingsSectionSafetyRecording =>
      'Bezpečnosť a automatický záznam';

  @override
  String get crashDetectionTitle => 'Detekcia pádu';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automaticky nahrávať jazdy nad $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline cestovné mapy';

  @override
  String get regionalOfflinePacks => 'Regionálne offline balíčky';

  @override
  String get regionalOfflinePacksSubtitle => 'Vyberte oblasti pre spustenie.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Vzhľad';

  @override
  String get daytimeMapLabel => 'Denná mapa';

  @override
  String get mapLayersTitle => 'Vrstvy mapy';

  @override
  String get mapLayersSubtitle => 'Voliteľné vrstvy zobrazené na mape';

  @override
  String get settingsSectionDistanceUnits => 'Jednotky vzdialenosti';

  @override
  String get useAutomaticUnits => 'Použiť automatické jednotky';

  @override
  String get settingsSectionHeatmap => 'Globálna tepelná mapa';

  @override
  String get settingsSectionAbout => 'O aplikácii';

  @override
  String get privacyPolicyLabel => 'Ochrana súkromia';

  @override
  String get termsOfUseLabel => 'Podmienky používania';

  @override
  String get betaSupportLabel => 'Podpora bety';

  @override
  String get bikeFuelRangeTitle => 'Dojazd na nádrž';

  @override
  String customTypicalRange(String unit) {
    return 'Vlastný dojazd ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Upozornenie na rezervu ($unit)';
  }

  @override
  String get clearTankRange => 'Vymazať dojazd';

  @override
  String get roadQualityPreference => 'Preferencia ciest';

  @override
  String get stayOnMainUrbanRoads => 'V mestách zostať na hlavných cestách';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Vyhnúť sa úzkym uličkám a obytným skratkám';

  @override
  String roadRulesForCountry(String country) {
    return 'Pravidlá premávky · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Hraničné priechody · $count krajín';
  }

  @override
  String get driveOnLeft => 'Jazda vľavo';

  @override
  String get driveOnRight => 'Jazda vpravo';

  @override
  String get camerasProhibited => 'Radary a upozornenia zakázané';

  @override
  String get fixedCamerasOnly => 'Len pevné radary';

  @override
  String get cameraAlertsAllowed => 'Upozornenia povolené';

  @override
  String get noGeneralToll => 'Bez všeobecného mýta';

  @override
  String get checkLocalTolls => 'Skontrolovať miestne mýto';

  @override
  String get checkLocalFuelGrade => 'Skontrolovať miestne palivo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Voliteľné plánovacie nástroje. Skupinová jazda zostáva zadarmo.';

  @override
  String get tecProAlwaysFree =>
      'Vždy zadarmo pre každého jazdca aj skupinu. Pripojenie, bezpečnostné hlásenia, systém značkárov, sólo navigácia a verejné miesta nevyžadujú Pro.';

  @override
  String get tecProOpenBeta =>
      'V otvorenej bete sú všetky funkcie odomknuté. Plány Pro prídu pri verejnom spustení.';

  @override
  String get tecProFreeAndPro => 'Zadarmo a Pro';

  @override
  String get tecProPlans => 'Plány';

  @override
  String get tecProAvailableAtLaunch => 'Dostupné pri spustení';

  @override
  String get tecProRestorePurchases => 'Obnoviť nákupy';

  @override
  String get tecProRestoring => 'Obnovuje sa…';

  @override
  String tecProContinueWith(String plan) {
    return 'Pokračovať s $plan';
  }

  @override
  String get routeStyleDirect => 'Priama';

  @override
  String get routeStyleFlowing => 'Plynulá';

  @override
  String get routeStyleTwisty => 'Zákruty';

  @override
  String get routeStyleVeryTwisty => 'Extra kľukatá';

  @override
  String get navigateOrExportTitle => 'Navigovať alebo exportovať';

  @override
  String get plannedFuelStopsTitle => 'Plánované zastávky na tankovanie';

  @override
  String get addFuelStopsToRoute => 'Pridať čerpacie stanice do trasy';

  @override
  String get contingencyBackupLabel => 'Záložná stanica';

  @override
  String get saveOnFuelStrategy => 'Ušetriť na palive';

  @override
  String get balancedFuelStrategy => 'Vyvážená';

  @override
  String get minDetourStrategy => 'Minimálna zachádzka';

  @override
  String get navTurnLeft => 'Odbočte vľavo';

  @override
  String get navTurnRight => 'Odbočte vpravo';

  @override
  String get navSlightLeft => 'Mierne vľavo';

  @override
  String get navSlightRight => 'Mierne vpravo';

  @override
  String get navSharpLeft => 'Ostro vľavo';

  @override
  String get navSharpRight => 'Ostro vpravo';

  @override
  String get navMakeUTurn => 'Otočte sa do protismeru';

  @override
  String get navContinueStraight => 'Pokračujte rovno';

  @override
  String get navKeepLeft => 'Držte sa vľavo';

  @override
  String get navKeepRight => 'Držte sa vpravo';

  @override
  String get navArriveDestination => 'Dorazili ste do cieľa';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na kruhovom objazde vyjdite výjazdom $exit';
  }
}
