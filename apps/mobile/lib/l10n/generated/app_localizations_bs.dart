// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bosnian (`bs`).
class AppLocalizationsBs extends AppLocalizations {
  AppLocalizationsBs([String locale = 'bs']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Meni';

  @override
  String get settingsTitle => 'Postavke';

  @override
  String get doneLabel => 'Gotovo';

  @override
  String get cancelLabel => 'Otkaži';

  @override
  String get saveLabel => 'Sačuvaj';

  @override
  String get backLabel => 'Nazad';

  @override
  String get openLabel => 'Otvori';

  @override
  String get loadLabel => 'Učitaj';

  @override
  String get retryLabel => 'Pokušaj ponovo';

  @override
  String get dismissLabel => 'Zatvori';

  @override
  String get offLabel => 'Isključeno';

  @override
  String get systemDefaultLabel => 'Jezik sistema';

  @override
  String get groupLabel => 'Grupa';

  @override
  String get rideWithOthersLabel => 'Vožnja u grupi';

  @override
  String get joinWithCodeLabel => 'Pridruži se kodom';

  @override
  String get startGroupRideLabel => 'Pokreni grupnu vožnju';

  @override
  String get joinRideLabel => 'Pridruži se vožnji';

  @override
  String get editRouteLabel => 'Uredi rutu';

  @override
  String get recordRouteLabel => 'Snimi rutu';

  @override
  String get trySimulatedRideLabel => 'Isprobaj simuliranu vožnju';

  @override
  String rejoinRideLabel(String code) {
    return 'Vrati se u vožnju $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Učitaj planiranu rutu';

  @override
  String get viewRideAndExportsLabel => 'Pregled vožnje i izvoz';

  @override
  String get shareRideDiagnosticsLabel => 'Podijeli dijagnostiku';

  @override
  String get retryRestoreLabel => 'Ponovi vraćanje';

  @override
  String get keepCodeForNextTime => 'Zapamti ovaj kod za sljedeći put';

  @override
  String get forgetSavedCode => 'Zaboravi sačuvani kod';

  @override
  String get updateAppLabel => 'Ažuriraj Tail End Charlie';

  @override
  String get tryAgainLabel => 'Pokušaj ponovo';

  @override
  String get scanInvitationTooltip => 'Skeniraj kod pozivnice';

  @override
  String get pasteRideCodeTooltip => 'Zalijepi kod vožnje';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Prijavi';

  @override
  String get tellGroupLabel => 'Grupi';

  @override
  String get leaveLabel => 'Napusti';

  @override
  String get rainLockLabel => 'Zaštita od kiše';

  @override
  String get followMeLabel => 'Prati me';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Postavi profil vozača';

  @override
  String get settingsSectionLanguage => 'Jezik';

  @override
  String get languagePickerTitle => 'Jezik aplikacije';

  @override
  String get languageSearchHint => 'Pretraži jezike';

  @override
  String get languageSystemSubtitle => 'Prati jezik telefona';

  @override
  String get settingsSectionRidingScreen => 'Ekran u vožnji';

  @override
  String get ridingDisplaySizeLabel => 'Veličina prikaza u vožnji';

  @override
  String get ridingDisplaySizeNote =>
      'Veće strelice skretanja, upute i udaljenosti.';

  @override
  String get showMappedSpeedLimit => 'Prikaži ograničenje brzine';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Ograničenja s karte u lokalnim jedinicama. Saobraćajni znakovi uvijek važe.';

  @override
  String get zoomMapWithSpeed => 'Prilagodi zum brzini';

  @override
  String get showRouteTimeAndDistance =>
      'Prikaži preostalo vrijeme i udaljenost';

  @override
  String get showGroupMiniMap => 'Prikaži mini-kartu grupe';

  @override
  String get useRoleDefault => 'Koristi zadano za moju ulogu';

  @override
  String get settingsSectionSpokenGuidance => 'Glasovno navođenje';

  @override
  String get speakTurnInstructions => 'Izgovaraj upute skretanja';

  @override
  String get settingsSectionHelmetHandlebar => 'Kaciga i volan';

  @override
  String get handlebarControllerLabel => 'Kontroler na volanu';

  @override
  String get duckBackgroundMusic => 'Stišaj muziku tokom uputa';

  @override
  String get headsetWakeTone => 'Ton buđenja komunikatora (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Koristi zvuk poziva za upute';

  @override
  String get testHelmetAudio => 'Testiraj zvuk u kacigi';

  @override
  String get playingHelmetAudioCheck => 'Reprodukcija testa zvuka…';

  @override
  String get settingsSectionSafetyRecording =>
      'Sigurnost i automatsko snimanje';

  @override
  String get crashDetectionTitle => 'Detekcija pada';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automatski snimaj vožnje preko $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline karte';

  @override
  String get regionalOfflinePacks => 'Regionalni offline paketi';

  @override
  String get regionalOfflinePacksSubtitle => 'Odaberi regije za pokretanje.';

  @override
  String get settingsSectionMap => 'Karta';

  @override
  String get mapAppearanceLabel => 'Izgled';

  @override
  String get daytimeMapLabel => 'Dnevna karta';

  @override
  String get mapLayersTitle => 'Slojevi karte';

  @override
  String get mapLayersSubtitle => 'Dodatni slojevi na karti';

  @override
  String get settingsSectionDistanceUnits => 'Jedinice udaljenosti';

  @override
  String get useAutomaticUnits => 'Koristi automatske jedinice';

  @override
  String get settingsSectionHeatmap => 'Globalna toplotna karta';

  @override
  String get settingsSectionAbout => 'O aplikaciji';

  @override
  String get privacyPolicyLabel => 'Pravila privatnosti';

  @override
  String get termsOfUseLabel => 'Uslovi korištenja';

  @override
  String get betaSupportLabel => 'Beta podrška';

  @override
  String get bikeFuelRangeTitle => 'Domet rezervoara';

  @override
  String customTypicalRange(String unit) {
    return 'Vlastiti domet ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Upozorenje rezerve ($unit)';
  }

  @override
  String get clearTankRange => 'Obriši domet';

  @override
  String get roadQualityPreference => 'Vrsta puteva';

  @override
  String get stayOnMainUrbanRoads => 'Ostani na glavnim cestama u gradovima';

  @override
  String get stayOnMainUrbanRoadsSubtitle => 'Izbjegavaj uske ulice i prečice';

  @override
  String roadRulesForCountry(String country) {
    return 'Saobraćajna pravila · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Granični prijelazi · $count zemalja';
  }

  @override
  String get driveOnLeft => 'Vožnja lijevom stranom';

  @override
  String get driveOnRight => 'Vožnja desnom stranom';

  @override
  String get camerasProhibited => 'Upozorenja za kamere zabranjena';

  @override
  String get fixedCamerasOnly => 'Samo fiksne kamere';

  @override
  String get cameraAlertsAllowed => 'Upozorenja dozvoljena';

  @override
  String get noGeneralToll => 'Bez opće putarine';

  @override
  String get checkLocalTolls => 'Provjeri lokalne putarine';

  @override
  String get checkLocalFuelGrade => 'Provjeri lokalno gorivo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Dodatni alati za planiranje. Grupna vožnja ostaje besplatna.';

  @override
  String get tecProAlwaysFree =>
      'Uvijek besplatno za svakog vozača i grupu. Pridruživanje, sigurnosna upozorenja, označavanje raskrsnica, solo navigacija i javna mjesta ne zahtijevaju Pro.';

  @override
  String get tecProOpenBeta =>
      'Sve funkcije su otključane u otvorenoj beti. Pro planovi dolaze na javnom pokretanju.';

  @override
  String get tecProFreeAndPro => 'Besplatno i Pro';

  @override
  String get tecProPlans => 'Planovi';

  @override
  String get tecProAvailableAtLaunch => 'Dostupno na pokretanju';

  @override
  String get tecProRestorePurchases => 'Vrati kupovine';

  @override
  String get tecProRestoring => 'Vraćanje…';

  @override
  String tecProContinueWith(String plan) {
    return 'Nastavi s $plan';
  }

  @override
  String get routeStyleDirect => 'Direktna';

  @override
  String get routeStyleFlowing => 'Tečna';

  @override
  String get routeStyleTwisty => 'Krivudava';

  @override
  String get routeStyleVeryTwisty => 'Vrlo krivudava';

  @override
  String get navigateOrExportTitle => 'Navigiraj ili izvezi';

  @override
  String get plannedFuelStopsTitle => 'Planirana točenja goriva';

  @override
  String get addFuelStopsToRoute => 'Dodaj pumpe na rutu';

  @override
  String get contingencyBackupLabel => 'Rezervna pumpa';

  @override
  String get saveOnFuelStrategy => 'Uštedi na gorivu';

  @override
  String get balancedFuelStrategy => 'Uravnoteženo';

  @override
  String get minDetourStrategy => 'Najmanje skretanje';

  @override
  String get navTurnLeft => 'Skrenite lijevo';

  @override
  String get navTurnRight => 'Skrenite desno';

  @override
  String get navSlightLeft => 'Blago lijevo';

  @override
  String get navSlightRight => 'Blago desno';

  @override
  String get navSharpLeft => 'Oštro lijevo';

  @override
  String get navSharpRight => 'Oštro desno';

  @override
  String get navMakeUTurn => 'Polukružno se okrenite';

  @override
  String get navContinueStraight => 'Nastavite pravo';

  @override
  String get navKeepLeft => 'Držite se lijevo';

  @override
  String get navKeepRight => 'Držite se desno';

  @override
  String get navArriveDestination => 'Stigli ste na odredište';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na kružnom toku izađite na izlaz $exit';
  }
}
