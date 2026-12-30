// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Lithuanian (`lt`).
class AppLocalizationsLt extends AppLocalizations {
  AppLocalizationsLt([String locale = 'lt']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Meniu';

  @override
  String get settingsTitle => 'Nustatymai';

  @override
  String get doneLabel => 'Atlikta';

  @override
  String get cancelLabel => 'Atšaukti';

  @override
  String get saveLabel => 'Išsaugoti';

  @override
  String get backLabel => 'Atgal';

  @override
  String get openLabel => 'Atidaryti';

  @override
  String get loadLabel => 'Įkelti';

  @override
  String get retryLabel => 'Bandyti dar kartą';

  @override
  String get dismissLabel => 'Uždaryti';

  @override
  String get offLabel => 'Išjungta';

  @override
  String get systemDefaultLabel => 'Sistemos kalba';

  @override
  String get groupLabel => 'Grupė';

  @override
  String get rideWithOthersLabel => 'Važiuoti grupėje';

  @override
  String get joinWithCodeLabel => 'Prisijungti kodu';

  @override
  String get startGroupRideLabel => 'Pradėti grupinį važiavimą';

  @override
  String get joinRideLabel => 'Prisijungti';

  @override
  String get editRouteLabel => 'Redaguoti maršrutą';

  @override
  String get recordRouteLabel => 'Įrašyti maršrutą';

  @override
  String get trySimulatedRideLabel => 'Išbandyti simuliaciją';

  @override
  String rejoinRideLabel(String code) {
    return 'Grįžti į važiavimą $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Įkelti suplanuotą maršrutą';

  @override
  String get viewRideAndExportsLabel => 'Peržiūrėti ir eksportuoti';

  @override
  String get shareRideDiagnosticsLabel => 'Bendrinti diagnostiką';

  @override
  String get retryRestoreLabel => 'Kartoti atkūrimą';

  @override
  String get keepCodeForNextTime => 'Įsiminti šį kodą kitam kartui';

  @override
  String get forgetSavedCode => 'Pamiršti išsaugotą kodą';

  @override
  String get updateAppLabel => 'Atnaujinti Tail End Charlie';

  @override
  String get tryAgainLabel => 'Bandyti dar kartą';

  @override
  String get scanInvitationTooltip => 'Nuskaityti kvietimo kodą';

  @override
  String get pasteRideCodeTooltip => 'Įklijuoti važiavimo kodą';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Pranešti';

  @override
  String get tellGroupLabel => 'Grupei';

  @override
  String get leaveLabel => 'Palikti';

  @override
  String get rainLockLabel => 'Lietaus užraktas';

  @override
  String get followMeLabel => 'Centruoti';

  @override
  String get settingsSectionYou => 'Profilis';

  @override
  String get setUpRiderProfile => 'Nustatyti motociklininko profilį';

  @override
  String get settingsSectionLanguage => 'Kalba';

  @override
  String get languagePickerTitle => 'Programos kalba';

  @override
  String get languageSearchHint => 'Ieškoti kalbų';

  @override
  String get languageSystemSubtitle => 'Atitinka telefono kalbą';

  @override
  String get settingsSectionRidingScreen => 'Važiavimo ekranas';

  @override
  String get ridingDisplaySizeLabel => 'Rodymo dydis važiuojant';

  @override
  String get ridingDisplaySizeNote =>
      'Didesnės posūkių rodyklės, nurodymai ir atstumai.';

  @override
  String get showMappedSpeedLimit => 'Rodyti greičio ribojimą';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Žemėlapio ribojimai vietiniais vienetais. Kelio ženklai visada svarbiausi.';

  @override
  String get zoomMapWithSpeed => 'Keisti mastelį pagal greitį';

  @override
  String get showRouteTimeAndDistance => 'Rodyti likusį laiką ir atstumą';

  @override
  String get showGroupMiniMap => 'Rodyti grupės mini žemėlapį';

  @override
  String get useRoleDefault => 'Naudoti mano rolės numatytąjį';

  @override
  String get settingsSectionSpokenGuidance => 'Navigacija balsu';

  @override
  String get speakTurnInstructions => 'Skaityti posūkių nurodymus';

  @override
  String get settingsSectionHelmetHandlebar => 'Šalmas ir vairas';

  @override
  String get handlebarControllerLabel => 'Vairo valdiklis';

  @override
  String get duckBackgroundMusic => 'Pritildyti muziką pranešimų metu';

  @override
  String get headsetWakeTone => 'Interkomo pažadinimo tonas (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Naudoti skambučio garsą pranešimams';

  @override
  String get testHelmetAudio => 'Tikrinti šalmo garsą';

  @override
  String get playingHelmetAudioCheck => 'Leidžiamas šalmo garso testas…';

  @override
  String get settingsSectionSafetyRecording =>
      'Saugumas ir automatinis įrašymas';

  @override
  String get crashDetectionTitle => 'Kritimo aptikimas';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automatiškai įrašyti ilgesnius nei $distance važiavimus';
  }

  @override
  String get settingsSectionOfflineMaps => 'Kelionių žemėlapiai be ryšio';

  @override
  String get regionalOfflinePacks => 'Regioniniai paketai be ryšio';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Pasirinkite norimus regionus startui.';

  @override
  String get settingsSectionMap => 'Žemėlapis';

  @override
  String get mapAppearanceLabel => 'Išvaizda';

  @override
  String get daytimeMapLabel => 'Dienos žemėlapis';

  @override
  String get mapLayersTitle => 'Žemėlapio sluoksniai';

  @override
  String get mapLayersSubtitle => 'Pasirenkami sluoksniai žemėlapyje';

  @override
  String get settingsSectionDistanceUnits => 'Atstumo vienetai';

  @override
  String get useAutomaticUnits => 'Naudoti automatinius vienetus';

  @override
  String get settingsSectionHeatmap => 'Pasaulinis šilumos žemėlapis';

  @override
  String get settingsSectionAbout => 'Apie';

  @override
  String get privacyPolicyLabel => 'Privatumo politika';

  @override
  String get termsOfUseLabel => 'Naudojimo sąlygos';

  @override
  String get betaSupportLabel => 'Beta pagalba';

  @override
  String get bikeFuelRangeTitle => 'Bako nuvažiuojamas atstumas';

  @override
  String customTypicalRange(String unit) {
    return 'Įprastas atstumas ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Rezervo įspėjimas ($unit)';
  }

  @override
  String get clearTankRange => 'Išvalyti atstumą';

  @override
  String get roadQualityPreference => 'Kelių pasirinkimas';

  @override
  String get stayOnMainUrbanRoads => 'Miestuose laikytis pagrindinių kelių';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Vengti siaurų gatvelių ir gyvenamųjų rajonų';

  @override
  String roadRulesForCountry(String country) {
    return 'Kelių taisyklės · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Sienų kirtimai · $count šalys';
  }

  @override
  String get driveOnLeft => 'Eismas kaire puse';

  @override
  String get driveOnRight => 'Eismas dešine puse';

  @override
  String get camerasProhibited => 'Įspėjimai apie radarus draudžiami';

  @override
  String get fixedCamerasOnly => 'Tik stacionarūs radarai';

  @override
  String get cameraAlertsAllowed => 'Įspėjimai leidžiami';

  @override
  String get noGeneralToll => 'Bendro kelių mokesčio nėra';

  @override
  String get checkLocalTolls => 'Patikrinkite vietinius mokesčius';

  @override
  String get checkLocalFuelGrade => 'Patikrinkite vietinį kurą';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Papildomi planavimo įrankiai. Grupinis važiavimas išlieka nemokamas.';

  @override
  String get tecProAlwaysFree =>
      'Visada nemokama kiekvienam motociklininkui ir grupei. Prisijungimas, saugos įspėjimai, sankryžų žymėjimas, solo navigacija ir viešos vietos nereikalauja Pro.';

  @override
  String get tecProOpenBeta =>
      'Atviroje beta versijoje atrakintos visos funkcijos. Pro planai prasidės viešo paleidimo metu.';

  @override
  String get tecProFreeAndPro => 'Nemokama ir Pro';

  @override
  String get tecProPlans => 'Planai';

  @override
  String get tecProAvailableAtLaunch => 'Prieinama paleidimo metu';

  @override
  String get tecProRestorePurchases => 'Atkurti pirkinius';

  @override
  String get tecProRestoring => 'Atkuriama…';

  @override
  String tecProContinueWith(String plan) {
    return 'Tęsti su $plan';
  }

  @override
  String get routeStyleDirect => 'Tiesiausias';

  @override
  String get routeStyleFlowing => 'Sklandus';

  @override
  String get routeStyleTwisty => 'Vingiuotas';

  @override
  String get routeStyleVeryTwisty => 'Labai vingiuotas';

  @override
  String get navigateOrExportTitle => 'Naviguoti arba eksportuoti';

  @override
  String get plannedFuelStopsTitle => 'Suplanuotos degalų stotelės';

  @override
  String get addFuelStopsToRoute => 'Pridėti degalines į maršrutą';

  @override
  String get contingencyBackupLabel => 'Atsarginė degalinė';

  @override
  String get saveOnFuelStrategy => 'Taupyti degalus';

  @override
  String get balancedFuelStrategy => 'Subalansuotas';

  @override
  String get minDetourStrategy => 'Mažiausias aplinkkelis';

  @override
  String get navTurnLeft => 'Sukite į kairę';

  @override
  String get navTurnRight => 'Sukite į dešinę';

  @override
  String get navSlightLeft => 'Laikykitės šiek tiek kairiau';

  @override
  String get navSlightRight => 'Laikykitės šiek tiek dešiniau';

  @override
  String get navSharpLeft => 'Staigus posūkis į kairę';

  @override
  String get navSharpRight => 'Staigus posūkis į dešinę';

  @override
  String get navMakeUTurn => 'Apsisukite';

  @override
  String get navContinueStraight => 'Važiuokite tiesiai';

  @override
  String get navKeepLeft => 'Laikykitės kairės';

  @override
  String get navKeepRight => 'Laikykitės dešinės';

  @override
  String get navArriveDestination => 'Pasiekėte kelionės tikslą';

  @override
  String navRoundaboutExit(String exit) {
    return 'Žiedinėje sankryžoje išvažiuokite $exit-uoju išvažiavimu';
  }
}
