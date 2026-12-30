// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menü';

  @override
  String get settingsTitle => 'Beállítások';

  @override
  String get doneLabel => 'Kész';

  @override
  String get cancelLabel => 'Mégse';

  @override
  String get saveLabel => 'Mentés';

  @override
  String get backLabel => 'Vissza';

  @override
  String get openLabel => 'Megnyitás';

  @override
  String get loadLabel => 'Betöltés';

  @override
  String get retryLabel => 'Újra';

  @override
  String get dismissLabel => 'Bezárás';

  @override
  String get offLabel => 'Ki';

  @override
  String get systemDefaultLabel => 'Rendszernyelv';

  @override
  String get groupLabel => 'Csoport';

  @override
  String get rideWithOthersLabel => 'Csoportos motorozás';

  @override
  String get joinWithCodeLabel => 'Csatlakozás kóddal';

  @override
  String get startGroupRideLabel => 'Csoportos túra indítása';

  @override
  String get joinRideLabel => 'Csatlakozás';

  @override
  String get editRouteLabel => 'Útvonal szerkesztése';

  @override
  String get recordRouteLabel => 'Útvonal rögzítése';

  @override
  String get trySimulatedRideLabel => 'Szimulált túra kipróbálása';

  @override
  String rejoinRideLabel(String code) {
    return 'Visszatérés a(z) $code túrához';
  }

  @override
  String get recallPlannedRouteTitle => 'Tervezett útvonal betöltése';

  @override
  String get viewRideAndExportsLabel => 'Túra megtekintése és export';

  @override
  String get shareRideDiagnosticsLabel => 'Diagnosztika megosztása';

  @override
  String get retryRestoreLabel => 'Visszaállítás újra';

  @override
  String get keepCodeForNextTime => 'Kód megjegyzése legközelebbre';

  @override
  String get forgetSavedCode => 'Mentett kód törlése';

  @override
  String get updateAppLabel => 'Tail End Charlie frissítése';

  @override
  String get tryAgainLabel => 'Próbáld újra';

  @override
  String get scanInvitationTooltip => 'Meghívókód beolvasása';

  @override
  String get pasteRideCodeTooltip => 'Túrakód beillesztése';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Jelentés';

  @override
  String get tellGroupLabel => 'Csoportnak';

  @override
  String get leaveLabel => 'Kilépés';

  @override
  String get rainLockLabel => 'Esőzár';

  @override
  String get followMeLabel => 'Középre';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Motoros profil beállítása';

  @override
  String get settingsSectionLanguage => 'Nyelv';

  @override
  String get languagePickerTitle => 'Alkalmazás nyelve';

  @override
  String get languageSearchHint => 'Nyelvek keresése';

  @override
  String get languageSystemSubtitle => 'A telefon nyelvét követi';

  @override
  String get settingsSectionRidingScreen => 'Menet közbeni képernyő';

  @override
  String get ridingDisplaySizeLabel => 'Kijelző mérete motorozás közben';

  @override
  String get ridingDisplaySizeNote =>
      'Nagyobb kanyarodási nyilak, utasítások és távolságok.';

  @override
  String get showMappedSpeedLimit => 'Térképes sebességhatár mutatása';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Helyi mértékegységekben. A közúti táblák mindig elsőbbséget élveznek.';

  @override
  String get zoomMapWithSpeed => 'Térkép nagyítása sebesség szerint';

  @override
  String get showRouteTimeAndDistance => 'Hátralévő idő és távolság mutatása';

  @override
  String get showGroupMiniMap => 'Csoportos minitérkép mutatása';

  @override
  String get useRoleDefault => 'Szerepkör alapértelmezése';

  @override
  String get settingsSectionSpokenGuidance => 'Hangos navigáció';

  @override
  String get speakTurnInstructions => 'Kanyarodási utasítások felolvasása';

  @override
  String get settingsSectionHelmetHandlebar => 'Sisak és kormány';

  @override
  String get handlebarControllerLabel => 'Kormányvezérlő';

  @override
  String get duckBackgroundMusic => 'Zene halkítása utasítások alatt';

  @override
  String get headsetWakeTone => 'Interkom ébresztőhang (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Híváshang használata utasításokhoz';

  @override
  String get testHelmetAudio => 'Sisakhang tesztelése';

  @override
  String get playingHelmetAudioCheck => 'Sisakhang teszt lejátszása…';

  @override
  String get settingsSectionSafetyRecording =>
      'Biztonság és automatikus rögzítés';

  @override
  String get crashDetectionTitle => 'Esésérzékelés';

  @override
  String autoRecordRidesOver(String distance) {
    return '$distance feletti utak automatikus rögzítése';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline túratérképek';

  @override
  String get regionalOfflinePacks => 'Regionális offline csomagok';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Válaszd ki az induláshoz kívánt régiókat.';

  @override
  String get settingsSectionMap => 'Térkép';

  @override
  String get mapAppearanceLabel => 'Megjelenés';

  @override
  String get daytimeMapLabel => 'Nappali térkép';

  @override
  String get mapLayersTitle => 'Térképrétegek';

  @override
  String get mapLayersSubtitle => 'Választható rétegek a térképen';

  @override
  String get settingsSectionDistanceUnits => 'Távolságegységek';

  @override
  String get useAutomaticUnits => 'Automatikus egységek használata';

  @override
  String get settingsSectionHeatmap => 'Globális hőtérkép';

  @override
  String get settingsSectionAbout => 'Névjegy';

  @override
  String get privacyPolicyLabel => 'Adatvédelmi irányelvek';

  @override
  String get termsOfUseLabel => 'Felhasználási feltételek';

  @override
  String get betaSupportLabel => 'Béta támogatás';

  @override
  String get bikeFuelRangeTitle => 'Tank hatótáv';

  @override
  String customTypicalRange(String unit) {
    return 'Egyéni hatótáv ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Tartalék figyelmeztetés ($unit)';
  }

  @override
  String get clearTankRange => 'Hatótáv törlése';

  @override
  String get roadQualityPreference => 'Útpreferencia';

  @override
  String get stayOnMainUrbanRoads => 'Városban maradj a főutakon';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Szűk lakóutcák és átkötések kerülése';

  @override
  String roadRulesForCountry(String country) {
    return 'Közlekedési szabályok · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Határátlépések · $count ország';
  }

  @override
  String get driveOnLeft => 'Bal oldali közlekedés';

  @override
  String get driveOnRight => 'Jobb oldali közlekedés';

  @override
  String get camerasProhibited => 'Traffipax-jelzés tilos';

  @override
  String get fixedCamerasOnly => 'Csak fix kamerák';

  @override
  String get cameraAlertsAllowed => 'Jelzések engedélyezve';

  @override
  String get noGeneralToll => 'Nincs általános útdíj';

  @override
  String get checkLocalTolls => 'Ellenőrizd a helyi útdíjakat';

  @override
  String get checkLocalFuelGrade => 'Ellenőrizd a helyi üzemanyagot';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Opcionális tervezőeszközök. Maga a csoportos motorozás ingyenes marad.';

  @override
  String get tecProAlwaysFree =>
      'Mindig ingyenes minden motorosnak és csoportnak. A csatlakozás, biztonsági riasztások, kereszteződés-jelölés, egyéni navigáció és nyilvános helyek sosem igényelnek Prót.';

  @override
  String get tecProOpenBeta =>
      'A nyílt béta alatt minden funkció elérhető. A Pro csomagok a nyilvános megjelenéskor indulnak.';

  @override
  String get tecProFreeAndPro => 'Ingyenes és Pro';

  @override
  String get tecProPlans => 'Csomagok';

  @override
  String get tecProAvailableAtLaunch => 'Induláskor elérhető';

  @override
  String get tecProRestorePurchases => 'Vásárlások visszaállítása';

  @override
  String get tecProRestoring => 'Visszaállítás…';

  @override
  String tecProContinueWith(String plan) {
    return 'Folytatás: $plan';
  }

  @override
  String get routeStyleDirect => 'Közvetlen';

  @override
  String get routeStyleFlowing => 'Lendületes';

  @override
  String get routeStyleTwisty => 'Kanyargós';

  @override
  String get routeStyleVeryTwisty => 'Extra kanyargós';

  @override
  String get navigateOrExportTitle => 'Navigálás vagy exportálás';

  @override
  String get plannedFuelStopsTitle => 'Tervezett tankolások';

  @override
  String get addFuelStopsToRoute => 'Tankolások hozzáadása az útvonalhoz';

  @override
  String get contingencyBackupLabel => 'Tartalék kút';

  @override
  String get saveOnFuelStrategy => 'Olcsóbb tankolás';

  @override
  String get balancedFuelStrategy => 'Kiegyensúlyozott';

  @override
  String get minDetourStrategy => 'Minimális kitérő';

  @override
  String get navTurnLeft => 'Fordulj balra';

  @override
  String get navTurnRight => 'Fordulj jobbra';

  @override
  String get navSlightLeft => 'Tarts enyhén balra';

  @override
  String get navSlightRight => 'Tarts enyhén jobbra';

  @override
  String get navSharpLeft => 'Fordulj élesen balra';

  @override
  String get navSharpRight => 'Fordulj élesen jobbra';

  @override
  String get navMakeUTurn => 'Fordulj vissza';

  @override
  String get navContinueStraight => 'Haladj egyenesen';

  @override
  String get navKeepLeft => 'Tarts balra';

  @override
  String get navKeepRight => 'Tarts jobbra';

  @override
  String get navArriveDestination => 'Megérkeztél a célhoz';

  @override
  String navRoundaboutExit(String exit) {
    return 'A körforgalomban hajts ki a(z) $exit. kijáraton';
  }
}
