// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Albanian (`sq`).
class AppLocalizationsSq extends AppLocalizations {
  AppLocalizationsSq([String locale = 'sq']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menyja';

  @override
  String get settingsTitle => 'Cilësimet';

  @override
  String get doneLabel => 'Gati';

  @override
  String get cancelLabel => 'Anulo';

  @override
  String get saveLabel => 'Ruaj';

  @override
  String get backLabel => 'Prapa';

  @override
  String get openLabel => 'Hap';

  @override
  String get loadLabel => 'Ngarko';

  @override
  String get retryLabel => 'Provo përsëri';

  @override
  String get dismissLabel => 'Mbyll';

  @override
  String get offLabel => 'Joaktiv';

  @override
  String get systemDefaultLabel => 'Gjuha e sistemit';

  @override
  String get groupLabel => 'Grupi';

  @override
  String get rideWithOthersLabel => 'Udhëto me grup';

  @override
  String get joinWithCodeLabel => 'Bashkohu me kod';

  @override
  String get startGroupRideLabel => 'Fillo udhëtim në grup';

  @override
  String get joinRideLabel => 'Bashkohu';

  @override
  String get editRouteLabel => 'Ndrysho itinerarin';

  @override
  String get recordRouteLabel => 'Regjistro itinerarin';

  @override
  String get trySimulatedRideLabel => 'Provo udhëtim të simuluar';

  @override
  String rejoinRideLabel(String code) {
    return 'Kthehu në udhëtimin $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Ngarko itinerar të planifikuar';

  @override
  String get viewRideAndExportsLabel => 'Shiko dhe eksporto';

  @override
  String get shareRideDiagnosticsLabel => 'Ndaj diagnostikën';

  @override
  String get retryRestoreLabel => 'Provo rikthimin përsëri';

  @override
  String get keepCodeForNextTime => 'Ruaj këtë kod për herën tjetër';

  @override
  String get forgetSavedCode => 'Harro kodin e ruajtur';

  @override
  String get updateAppLabel => 'Përditëso Tail End Charlie';

  @override
  String get tryAgainLabel => 'Provo përsëri';

  @override
  String get scanInvitationTooltip => 'Skano kodin e ftesës';

  @override
  String get pasteRideCodeTooltip => 'Ngjit kodin e udhëtimit';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Raporto';

  @override
  String get tellGroupLabel => 'Grupit';

  @override
  String get leaveLabel => 'Largohu';

  @override
  String get rainLockLabel => 'Bllokim shiu';

  @override
  String get followMeLabel => 'Qendro';

  @override
  String get settingsSectionYou => 'Profili';

  @override
  String get setUpRiderProfile => 'Vendos profilin e motoçiklistit';

  @override
  String get settingsSectionLanguage => 'Gjuha';

  @override
  String get languagePickerTitle => 'Gjuha e aplikacionit';

  @override
  String get languageSearchHint => 'Kërko gjuhë';

  @override
  String get languageSystemSubtitle => 'Ndjek gjuhën e telefonit';

  @override
  String get settingsSectionRidingScreen => 'Ekrani i udhëtimit';

  @override
  String get ridingDisplaySizeLabel => 'Madhësia gjatë drejtimit';

  @override
  String get ridingDisplaySizeNote =>
      'Shigjeta kthese, udhëzime dhe distanca më të mëdha.';

  @override
  String get showMappedSpeedLimit => 'Shfaq kufirin e shpejtësisë';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kufijtë e hartës në njësi lokale. Tabelat rrugore vlejnë gjithmonë.';

  @override
  String get zoomMapWithSpeed => 'Përshtat zmadhimin me shpejtësinë';

  @override
  String get showRouteTimeAndDistance => 'Shfaq kohën dhe distancën e mbetur';

  @override
  String get showGroupMiniMap => 'Shfaq mini-hartën e grupit';

  @override
  String get useRoleDefault => 'Përdor parazgjedhjen e rolit tim';

  @override
  String get settingsSectionSpokenGuidance => 'Udhëzime me zë';

  @override
  String get speakTurnInstructions => 'Lexo udhëzimet e kthesës';

  @override
  String get settingsSectionHelmetHandlebar => 'Helmeta dhe timoni';

  @override
  String get handlebarControllerLabel => 'Kontrolluesi në timon';

  @override
  String get duckBackgroundMusic => 'Ul muzikën gjatë udhëzimeve';

  @override
  String get headsetWakeTone => 'Ton zgjimi për interkom (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Përdor audion e thirrjes për udhëzime';

  @override
  String get testHelmetAudio => 'Testo audion e helmetës';

  @override
  String get playingHelmetAudioCheck => 'Po luhet testi i audios…';

  @override
  String get settingsSectionSafetyRecording =>
      'Siguria dhe regjistrimi automatik';

  @override
  String get crashDetectionTitle => 'Zbulimi i rrëzimit';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Regjistro automatikisht udhëtimet mbi $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Harta jashtë linje';

  @override
  String get regionalOfflinePacks => 'Paketat rajonale jashtë linje';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Zgjidh rajonet që dëshiron në publikim.';

  @override
  String get settingsSectionMap => 'Harta';

  @override
  String get mapAppearanceLabel => 'Pamja';

  @override
  String get daytimeMapLabel => 'Harta e ditës';

  @override
  String get mapLayersTitle => 'Shtresat e hartës';

  @override
  String get mapLayersSubtitle => 'Shtresa opsionale në hartë';

  @override
  String get settingsSectionDistanceUnits => 'Njësitë e distancës';

  @override
  String get useAutomaticUnits => 'Përdor njësi automatike';

  @override
  String get settingsSectionHeatmap => 'Harta globale e nxehtësisë';

  @override
  String get settingsSectionAbout => 'Rreth aplikacionit';

  @override
  String get privacyPolicyLabel => 'Politika e privatësisë';

  @override
  String get termsOfUseLabel => 'Kushtet e përdorimit';

  @override
  String get betaSupportLabel => 'Mbështetja beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomia e motorit';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomia tipike ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Paralajmërimi i rezervës ($unit)';
  }

  @override
  String get clearTankRange => 'Pastro autonominë';

  @override
  String get roadQualityPreference => 'Preferenca e rrugëve';

  @override
  String get stayOnMainUrbanRoads => 'Qëndro në rrugët kryesore në qytete';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Shmang rrugicat e ngushta të lagjeve';

  @override
  String roadRulesForCountry(String country) {
    return 'Rregullat rrugore · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Kalimet kufitare · $count shtete';
  }

  @override
  String get driveOnLeft => 'Qarkullimi majtas';

  @override
  String get driveOnRight => 'Qarkullimi djathtas';

  @override
  String get camerasProhibited => 'Sinjalizimet e radarëve të ndaluara';

  @override
  String get fixedCamerasOnly => 'Vetëm kamera fikse';

  @override
  String get cameraAlertsAllowed => 'Sinjalizimet lejohen';

  @override
  String get noGeneralToll => 'Pa taksë të përgjithshme rrugore';

  @override
  String get checkLocalTolls => 'Kontrollo taksat lokale';

  @override
  String get checkLocalFuelGrade => 'Kontrollo karburantin lokal';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Mjete shtesë planifikimi. Udhëtimi në grup mbetet falas.';

  @override
  String get tecProAlwaysFree =>
      'Gjithmonë falas për çdo motoçiklist dhe grup. Bashkimi, alarmet e sigurisë, shënjimi i kryqëzimeve, navigimi individual dhe vendet publike nuk kërkojnë Pro.';

  @override
  String get tecProOpenBeta =>
      'Të gjitha veçoritë janë të hapura gjatë betës. Planet Pro aktivizohen në publikimin zyrtar.';

  @override
  String get tecProFreeAndPro => 'Falas dhe Pro';

  @override
  String get tecProPlans => 'Planet';

  @override
  String get tecProAvailableAtLaunch => 'Disponueshëm në publikim';

  @override
  String get tecProRestorePurchases => 'Rikthe blerjet';

  @override
  String get tecProRestoring => 'Duke rikthyer…';

  @override
  String tecProContinueWith(String plan) {
    return 'Vazhdo me $plan';
  }

  @override
  String get routeStyleDirect => 'Direkte';

  @override
  String get routeStyleFlowing => 'E rrjedhshme';

  @override
  String get routeStyleTwisty => 'Me kthesa';

  @override
  String get routeStyleVeryTwisty => 'Shumë kthesa';

  @override
  String get navigateOrExportTitle => 'Navigo ose eksporto';

  @override
  String get plannedFuelStopsTitle => 'Ndalesat e karburantit';

  @override
  String get addFuelStopsToRoute => 'Shto pikat e karburantit në itinerar';

  @override
  String get contingencyBackupLabel => 'Ndalesë rezervë';

  @override
  String get saveOnFuelStrategy => 'Kurse karburant';

  @override
  String get balancedFuelStrategy => 'E balancuar';

  @override
  String get minDetourStrategy => 'Devijim minimal';

  @override
  String get navTurnLeft => 'Kthehu majtas';

  @override
  String get navTurnRight => 'Kthehu djathtas';

  @override
  String get navSlightLeft => 'Mbahu lehtë majtas';

  @override
  String get navSlightRight => 'Mbahu lehtë djathtas';

  @override
  String get navSharpLeft => 'Kthesë e fortë majtas';

  @override
  String get navSharpRight => 'Kthesë e fortë djathtas';

  @override
  String get navMakeUTurn => 'Bëj kthesë U';

  @override
  String get navContinueStraight => 'Vazhdo drejt';

  @override
  String get navKeepLeft => 'Mbahu majtas';

  @override
  String get navKeepRight => 'Mbahu djathtas';

  @override
  String get navArriveDestination => 'Mbërrite në destinacion';

  @override
  String navRoundaboutExit(String exit) {
    return 'Në rrethrrotullim merr daljen $exit';
  }
}
