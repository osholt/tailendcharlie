// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovenian (`sl`).
class AppLocalizationsSl extends AppLocalizations {
  AppLocalizationsSl([String locale = 'sl']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Meni';

  @override
  String get settingsTitle => 'Nastavitve';

  @override
  String get doneLabel => 'Končano';

  @override
  String get cancelLabel => 'Prekliči';

  @override
  String get saveLabel => 'Shrani';

  @override
  String get backLabel => 'Nazaj';

  @override
  String get openLabel => 'Odpri';

  @override
  String get loadLabel => 'Naloži';

  @override
  String get retryLabel => 'Poskusi znova';

  @override
  String get dismissLabel => 'Zapri';

  @override
  String get offLabel => 'Izklop';

  @override
  String get systemDefaultLabel => 'Sistemski jezik';

  @override
  String get groupLabel => 'Skupina';

  @override
  String get rideWithOthersLabel => 'Vožnja v skupini';

  @override
  String get joinWithCodeLabel => 'Pridruži se s kodo';

  @override
  String get startGroupRideLabel => 'Začni skupinsko vožnjo';

  @override
  String get joinRideLabel => 'Pridruži se vožnji';

  @override
  String get editRouteLabel => 'Uredi pot';

  @override
  String get recordRouteLabel => 'Posnemi pot';

  @override
  String get trySimulatedRideLabel => 'Preizkusi simulirano vožnjo';

  @override
  String rejoinRideLabel(String code) {
    return 'Vrni se v vožnjo $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Naloži načrtovano pot';

  @override
  String get viewRideAndExportsLabel => 'Ogled vožnje in izvoz';

  @override
  String get shareRideDiagnosticsLabel => 'Deli diagnostiko';

  @override
  String get retryRestoreLabel => 'Ponovi obnovitev';

  @override
  String get keepCodeForNextTime => 'Shrani to kodo za naslednjič';

  @override
  String get forgetSavedCode => 'Pozabi shranjeno kodo';

  @override
  String get updateAppLabel => 'Posodobi Tail End Charlie';

  @override
  String get tryAgainLabel => 'Poskusi znova';

  @override
  String get scanInvitationTooltip => 'Optično preberi kodo povabila';

  @override
  String get pasteRideCodeTooltip => 'Prilepi kodo vožnje';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Prijavi';

  @override
  String get tellGroupLabel => 'Skupini';

  @override
  String get leaveLabel => 'Zapusti';

  @override
  String get rainLockLabel => 'Dežna zapora';

  @override
  String get followMeLabel => 'Sledi mi';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Nastavi profil motorista';

  @override
  String get settingsSectionLanguage => 'Jezik';

  @override
  String get languagePickerTitle => 'Jezik aplikacije';

  @override
  String get languageSearchHint => 'Išči jezike';

  @override
  String get languageSystemSubtitle => 'Sledi jeziku telefona';

  @override
  String get settingsSectionRidingScreen => 'Zaslon med vožnjo';

  @override
  String get ridingDisplaySizeLabel => 'Velikost prikaza med vožnjo';

  @override
  String get ridingDisplaySizeNote =>
      'Večje puščice za zavijanje, navodila in razdalje.';

  @override
  String get showMappedSpeedLimit => 'Prikaži omejitev hitrosti';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Omejitve z zemljevida v lokalnih enotah. Prometni znaki vedno veljajo.';

  @override
  String get zoomMapWithSpeed => 'Prilagodi povečavo hitrosti';

  @override
  String get showRouteTimeAndDistance => 'Prikaži preostali čas in razdaljo';

  @override
  String get showGroupMiniMap => 'Prikaži mini zemljevid skupine';

  @override
  String get useRoleDefault => 'Uporabi privzeto za mojo vlogo';

  @override
  String get settingsSectionSpokenGuidance => 'Glasovno vodenje';

  @override
  String get speakTurnInstructions => 'Izgovarjaj navodila za zavijanje';

  @override
  String get settingsSectionHelmetHandlebar => 'Čelada in krmilo';

  @override
  String get handlebarControllerLabel => 'Upravljalnik na krmilu';

  @override
  String get duckBackgroundMusic => 'Utišaj glasbo med obvestili';

  @override
  String get headsetWakeTone => 'Ton za prebujanje domofona (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Uporabi zvok klica za obvestila';

  @override
  String get testHelmetAudio => 'Preizkusi zvok v čeladi';

  @override
  String get playingHelmetAudioCheck => 'Predvajanje preizkusa zvoka…';

  @override
  String get settingsSectionSafetyRecording => 'Varnost in samodejno snemanje';

  @override
  String get crashDetectionTitle => 'Zaznavanje padca';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Samodejno snemaj vožnje nad $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Zemljevidi brez povezave';

  @override
  String get regionalOfflinePacks => 'Regionalni paketi brez povezave';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Izberi regije, ki jih želiš ob izdaji.';

  @override
  String get settingsSectionMap => 'Zemljevid';

  @override
  String get mapAppearanceLabel => 'Videz';

  @override
  String get daytimeMapLabel => 'Dnevni zemljevid';

  @override
  String get mapLayersTitle => 'Sloji zemljevida';

  @override
  String get mapLayersSubtitle => 'Izbirni sloji na zemljevidu';

  @override
  String get settingsSectionDistanceUnits => 'Enote razdalje';

  @override
  String get useAutomaticUnits => 'Uporabi samodejne enote';

  @override
  String get settingsSectionHeatmap => 'Globalni toplotni zemljevid';

  @override
  String get settingsSectionAbout => 'O aplikaciji';

  @override
  String get privacyPolicyLabel => 'Politika zasebnosti';

  @override
  String get termsOfUseLabel => 'Pogoji uporabe';

  @override
  String get betaSupportLabel => 'Podpora za beto';

  @override
  String get bikeFuelRangeTitle => 'Doseg z rezervoarjem';

  @override
  String customTypicalRange(String unit) {
    return 'Običajni doseg ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Opozorilo rezerve ($unit)';
  }

  @override
  String get clearTankRange => 'Počisti doseg';

  @override
  String get roadQualityPreference => 'Izbira cest';

  @override
  String get stayOnMainUrbanRoads => 'V mestih ostani na glavnih cestah';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Izogibaj se ozkim uličicam in bližnjicam';

  @override
  String roadRulesForCountry(String country) {
    return 'Prometna pravila · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Mejni prehodi · $count držav';
  }

  @override
  String get driveOnLeft => 'Vožnja po levi';

  @override
  String get driveOnRight => 'Vožnja po desni';

  @override
  String get camerasProhibited => 'Opozorila za radarje prepovedana';

  @override
  String get fixedCamerasOnly => 'Samo fiksni radarji';

  @override
  String get cameraAlertsAllowed => 'Opozorila dovoljena';

  @override
  String get noGeneralToll => 'Brez splošne cestnine';

  @override
  String get checkLocalTolls => 'Preveri lokalne cestnine';

  @override
  String get checkLocalFuelGrade => 'Preveri lokalno gorivo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Dodatna orodja za načrtovanje. Skupinska vožnja ostaja brezplačna.';

  @override
  String get tecProAlwaysFree =>
      'Vedno brezplačno za vsakega motorista in skupino. Pridružitev, varnostna opozorila, označevanje križišč, samostojna navigacija in javne točke ne zahtevajo Pro.';

  @override
  String get tecProOpenBeta =>
      'Med odprto beto so odklenjene vse funkcije. Naročnine Pro se aktivirajo ob javni izdaji.';

  @override
  String get tecProFreeAndPro => 'Brezplačno in Pro';

  @override
  String get tecProPlans => 'Paketi';

  @override
  String get tecProAvailableAtLaunch => 'Na voljo ob izdaji';

  @override
  String get tecProRestorePurchases => 'Obnovi nakupe';

  @override
  String get tecProRestoring => 'Obnavljanje…';

  @override
  String tecProContinueWith(String plan) {
    return 'Nadaljuj s paketom $plan';
  }

  @override
  String get routeStyleDirect => 'Najhitrejša';

  @override
  String get routeStyleFlowing => 'Tekoča';

  @override
  String get routeStyleTwisty => 'Ovinkasta';

  @override
  String get routeStyleVeryTwisty => 'Zelo ovinkasta';

  @override
  String get navigateOrExportTitle => 'Navigacija ali izvoz';

  @override
  String get plannedFuelStopsTitle => 'Načrtovani postanki za gorivo';

  @override
  String get addFuelStopsToRoute => 'Dodaj črpalke na pot';

  @override
  String get contingencyBackupLabel => 'Rezervna črpalka';

  @override
  String get saveOnFuelStrategy => 'Prihrani pri gorivu';

  @override
  String get balancedFuelStrategy => 'Uravnoteženo';

  @override
  String get minDetourStrategy => 'Najmanjši obvoz';

  @override
  String get navTurnLeft => 'Zavijte levo';

  @override
  String get navTurnRight => 'Zavijte desno';

  @override
  String get navSlightLeft => 'Rahlo levo';

  @override
  String get navSlightRight => 'Rahlo desno';

  @override
  String get navSharpLeft => 'Ostro levo';

  @override
  String get navSharpRight => 'Ostro desno';

  @override
  String get navMakeUTurn => 'Obrnite se polkrožno';

  @override
  String get navContinueStraight => 'Nadaljujte naravnost';

  @override
  String get navKeepLeft => 'Držite se levo';

  @override
  String get navKeepRight => 'Držite se desno';

  @override
  String get navArriveDestination => 'Prispeli ste na cilj';

  @override
  String navRoundaboutExit(String exit) {
    return 'V krožišču zapeljite na izvoz $exit';
  }
}
