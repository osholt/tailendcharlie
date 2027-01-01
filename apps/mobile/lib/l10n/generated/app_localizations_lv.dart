// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Latvian (`lv`).
class AppLocalizationsLv extends AppLocalizations {
  AppLocalizationsLv([String locale = 'lv']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Izvēlne';

  @override
  String get settingsTitle => 'Iestatījumi';

  @override
  String get doneLabel => 'Gatavs';

  @override
  String get cancelLabel => 'Atcelt';

  @override
  String get saveLabel => 'Saglabāt';

  @override
  String get backLabel => 'Atpakaļ';

  @override
  String get openLabel => 'Atvērt';

  @override
  String get loadLabel => 'Ielādēt';

  @override
  String get retryLabel => 'Mēģināt vēlreiz';

  @override
  String get dismissLabel => 'Aizvērt';

  @override
  String get offLabel => 'Izslēgts';

  @override
  String get systemDefaultLabel => 'Sistēmas valoda';

  @override
  String get groupLabel => 'Grupa';

  @override
  String get rideWithOthersLabel => 'Braukt grupā';

  @override
  String get joinWithCodeLabel => 'Pievienoties ar kodu';

  @override
  String get startGroupRideLabel => 'Sākt grupas braucienu';

  @override
  String get joinRideLabel => 'Pievienoties braucienam';

  @override
  String get editRouteLabel => 'Rediģēt maršrutu';

  @override
  String get recordRouteLabel => 'Ierakstīt maršrutu';

  @override
  String get trySimulatedRideLabel => 'Izmēģināt simulāciju';

  @override
  String rejoinRideLabel(String code) {
    return 'Atgriezties braucienā $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Ielādēt plānoto maršrutu';

  @override
  String get viewRideAndExportsLabel => 'Skatīt braucienu un eksportu';

  @override
  String get shareRideDiagnosticsLabel => 'Kopīgot diagnostiku';

  @override
  String get retryRestoreLabel => 'Atkārtot atjaunošanu';

  @override
  String get keepCodeForNextTime => 'Saglabāt šo kodu nākamajai reizei';

  @override
  String get forgetSavedCode => 'Aizmirst saglabāto kodu';

  @override
  String get updateAppLabel => 'Atjaunināt Tail End Charlie';

  @override
  String get tryAgainLabel => 'Mēģināt vēlreiz';

  @override
  String get scanInvitationTooltip => 'Skenēt ielūguma kodu';

  @override
  String get pasteRideCodeTooltip => 'Ielīmēt brauciena kodu';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Ziņot';

  @override
  String get tellGroupLabel => 'Grupai';

  @override
  String get leaveLabel => 'Iziet';

  @override
  String get rainLockLabel => 'Lietus bloķēšana';

  @override
  String get followMeLabel => 'Centrēt';

  @override
  String get settingsSectionYou => 'Profils';

  @override
  String get setUpRiderProfile => 'Iestatīt braucēja profilu';

  @override
  String get settingsSectionLanguage => 'Valoda';

  @override
  String get languagePickerTitle => 'Lietotnes valoda';

  @override
  String get languageSearchHint => 'Meklēt valodas';

  @override
  String get languageSystemSubtitle => 'Seko tālruņa valodai';

  @override
  String get settingsSectionRidingScreen => 'Braukšanas ekrāns';

  @override
  String get ridingDisplaySizeLabel => 'Attēlojuma izmērs braucot';

  @override
  String get ridingDisplaySizeNote =>
      'Lielākas pagrieziena bultas, norādes un attālumi.';

  @override
  String get showMappedSpeedLimit => 'Rādīt ātruma ierobežojumu';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kartes limiti vietējās vienībās. Ceļa zīmes vienmēr ir noteicošās.';

  @override
  String get zoomMapWithSpeed => 'Pielāgot kartes tālummaiņu ātrumam';

  @override
  String get showRouteTimeAndDistance => 'Rādīt atlikušo laiku un attālumu';

  @override
  String get showGroupMiniMap => 'Rādīt grupas minikarti';

  @override
  String get useRoleDefault => 'Lietot manas lomas noklusējumu';

  @override
  String get settingsSectionSpokenGuidance => 'Balss norādes';

  @override
  String get speakTurnInstructions => 'Izrunāt pagrieziena norādes';

  @override
  String get settingsSectionHelmetHandlebar => 'Ķivere un stūre';

  @override
  String get handlebarControllerLabel => 'Stūres kontrolieris';

  @override
  String get duckBackgroundMusic => 'Klusināt mūziku norāžu laikā';

  @override
  String get headsetWakeTone => 'Modināšanas signāls (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Lietot zvana kanālu norādēm';

  @override
  String get testHelmetAudio => 'Testēt ķiveres skaņu';

  @override
  String get playingHelmetAudioCheck => 'Atskaņo ķiveres skaņas testu…';

  @override
  String get settingsSectionSafetyRecording =>
      'Drošība un automātiskā ierakstīšana';

  @override
  String get crashDetectionTitle => 'Kritiena noteikšana';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automātiski ierakstīt braucienus virs $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Bezsaistes ceļojumu kartes';

  @override
  String get regionalOfflinePacks => 'Reģionālās bezsaistes pakotnes';

  @override
  String get regionalOfflinePacksSubtitle => 'Izvēlies reģionus publicēšanai.';

  @override
  String get settingsSectionMap => 'Karte';

  @override
  String get mapAppearanceLabel => 'Izskats';

  @override
  String get daytimeMapLabel => 'Dienas karte';

  @override
  String get mapLayersTitle => 'Kartes slāņi';

  @override
  String get mapLayersSubtitle => 'Papildu slāņi uz kartes';

  @override
  String get settingsSectionDistanceUnits => 'Attāluma vienības';

  @override
  String get useAutomaticUnits => 'Lietot automātiskās vienības';

  @override
  String get settingsSectionHeatmap => 'Globālā siltumkarte';

  @override
  String get settingsSectionAbout => 'Par lietotni';

  @override
  String get privacyPolicyLabel => 'Privātuma politika';

  @override
  String get termsOfUseLabel => 'Lietošanas noteikumi';

  @override
  String get betaSupportLabel => 'Beta atbalsts';

  @override
  String get bikeFuelRangeTitle => 'Tvertnes nobraukums';

  @override
  String customTypicalRange(String unit) {
    return 'Parastais nobraukums ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Rezerves brīdinājums ($unit)';
  }

  @override
  String get clearTankRange => 'Notīrīt nobraukumu';

  @override
  String get roadQualityPreference => 'Ceļu izvēle';

  @override
  String get stayOnMainUrbanRoads => 'Pilsētās palikt uz galvenajiem ceļiem';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Izvairīties no šaurām ieliņām un īsceļiem';

  @override
  String roadRulesForCountry(String country) {
    return 'Ceļu satiksmes noteikumi · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Robežšķērsošanas · $count valstis';
  }

  @override
  String get driveOnLeft => 'Kreisās puses satiksme';

  @override
  String get driveOnRight => 'Labās puses satiksme';

  @override
  String get camerasProhibited => 'Radaru brīdinājumi aizliegti';

  @override
  String get fixedCamerasOnly => 'Tikai stacionārie radari';

  @override
  String get cameraAlertsAllowed => 'Brīdinājumi atļauti';

  @override
  String get noGeneralToll => 'Nav vispārējas ceļa maksas';

  @override
  String get checkLocalTolls => 'Pārbaudīt vietējās nodevas';

  @override
  String get checkLocalFuelGrade => 'Pārbaudīt vietējo degvielu';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Papildu plānošanas rīki. Pats grupas brauciens paliek bez maksas.';

  @override
  String get tecProAlwaysFree =>
      'Vienmēr bez maksas katram braucējam un grupai. Pievienošanās, drošības brīdinājumi, krustojumu marķēšana, solo navigācija un publiskās vietas neprasa Pro.';

  @override
  String get tecProOpenBeta =>
      'Atvērtajā betā visas funkcijas ir pieejamas. Pro plāni tiks aktivizēti publiskajā izlaidumā.';

  @override
  String get tecProFreeAndPro => 'Bezmaksas un Pro';

  @override
  String get tecProPlans => 'Plāni';

  @override
  String get tecProAvailableAtLaunch => 'Pieejams izlaidumā';

  @override
  String get tecProRestorePurchases => 'Atjaunot pirkumus';

  @override
  String get tecProRestoring => 'Atjauno…';

  @override
  String tecProContinueWith(String plan) {
    return 'Turpināt ar $plan';
  }

  @override
  String get routeStyleDirect => 'Tiešākais';

  @override
  String get routeStyleFlowing => 'Plūstošs';

  @override
  String get routeStyleTwisty => 'Līkumots';

  @override
  String get routeStyleVeryTwisty => 'Ļoti līkumots';

  @override
  String get navigateOrExportTitle => 'Navigēt vai eksportēt';

  @override
  String get plannedFuelStopsTitle => 'Plānotās degvielas pieturas';

  @override
  String get addFuelStopsToRoute => 'Pievienot degvielas stacijas maršrutam';

  @override
  String get contingencyBackupLabel => 'Rezerves stacija';

  @override
  String get saveOnFuelStrategy => 'Ietaupīt uz degvielu';

  @override
  String get balancedFuelStrategy => 'Līdzsvarots';

  @override
  String get minDetourStrategy => 'Minimāls apkārtceļš';

  @override
  String get navTurnLeft => 'Pagriezieties pa kreisi';

  @override
  String get navTurnRight => 'Pagriezieties pa labi';

  @override
  String get navSlightLeft => 'Nedaudz pa kreisi';

  @override
  String get navSlightRight => 'Nedaudz pa labi';

  @override
  String get navSharpLeft => 'Strauji pa kreisi';

  @override
  String get navSharpRight => 'Strauji pa labi';

  @override
  String get navMakeUTurn => 'Apgriezieties braukšanai pretējā virzienā';

  @override
  String get navContinueStraight => 'Turpiniet taisni';

  @override
  String get navKeepLeft => 'Turieties pa kreisi';

  @override
  String get navKeepRight => 'Turieties pa labi';

  @override
  String get navArriveDestination => 'Esat sasniedzis galamērķi';

  @override
  String navRoundaboutExit(String exit) {
    return 'Apļveida krustojumā izbrauciet $exit. nobrauktuvē';
  }
}
