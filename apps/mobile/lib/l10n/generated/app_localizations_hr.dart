// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Croatian (`hr`).
class AppLocalizationsHr extends AppLocalizations {
  AppLocalizationsHr([String locale = 'hr']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Izbornik';

  @override
  String get settingsTitle => 'Postavke';

  @override
  String get doneLabel => 'Gotovo';

  @override
  String get cancelLabel => 'Odustani';

  @override
  String get saveLabel => 'Spremi';

  @override
  String get backLabel => 'Natrag';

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
  String get systemDefaultLabel => 'Jezik sustava';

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
  String get forgetSavedCode => 'Zaboravi spremljeni kod';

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
  String get settingsSectionRidingScreen => 'Zaslon u vožnji';

  @override
  String get ridingDisplaySizeLabel => 'Veličina prikaza u vožnji';

  @override
  String get ridingDisplaySizeNote =>
      'Veće strelice skretanja, upute i udaljenosti.';

  @override
  String get showMappedSpeedLimit => 'Prikaži ograničenje brzine';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Ograničenja s karte u lokalnim jedinicama. Prometni znakovi uvijek vrijede.';

  @override
  String get zoomMapWithSpeed => 'Prilagodi zumiranje brzini';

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
  String get settingsSectionHelmetHandlebar => 'Kaciga i upravljač';

  @override
  String get handlebarControllerLabel => 'Kontroler na upravljaču';

  @override
  String get duckBackgroundMusic => 'Stišaj glazbu tijekom uputa';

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
    return 'Automatski snimaj vožnje dulje od $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline karte za putovanja';

  @override
  String get regionalOfflinePacks => 'Regionalni offline paketi';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Odaberi regije koje želiš na lansiranju.';

  @override
  String get settingsSectionMap => 'Karta';

  @override
  String get mapAppearanceLabel => 'Izgled';

  @override
  String get daytimeMapLabel => 'Dnevna karta';

  @override
  String get mapLayersTitle => 'Slojevi karte';

  @override
  String get mapLayersSubtitle => 'Dodatni slojevi prikazani na karti';

  @override
  String get settingsSectionDistanceUnits => 'Jedinice udaljenosti';

  @override
  String get useAutomaticUnits => 'Koristi automatske jedinice';

  @override
  String get settingsSectionHeatmap => 'Globalna toplinska karta';

  @override
  String get settingsSectionAbout => 'O aplikaciji';

  @override
  String get privacyPolicyLabel => 'Pravila privatnosti';

  @override
  String get termsOfUseLabel => 'Uvjeti korištenja';

  @override
  String get betaSupportLabel => 'Beta podrška';

  @override
  String get bikeFuelRangeTitle => 'Doseg spremnika';

  @override
  String customTypicalRange(String unit) {
    return 'Vlastiti doseg ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Upozorenje rezerve ($unit)';
  }

  @override
  String get clearTankRange => 'Obriši doseg';

  @override
  String get roadQualityPreference => 'Vrsta cesta';

  @override
  String get stayOnMainUrbanRoads => 'Ostani na glavnim cestama u gradovima';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Izbjegavaj uske uličice i stambene prečace';

  @override
  String roadRulesForCountry(String country) {
    return 'Prometna pravila · $country';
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
  String get cameraAlertsAllowed => 'Upozorenja dopuštena';

  @override
  String get noGeneralToll => 'Bez opće cestarine';

  @override
  String get checkLocalTolls => 'Provjeri lokalne cestarine';

  @override
  String get checkLocalFuelGrade => 'Provjeri lokalno gorivo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Dodatni alati za planiranje. Grupna vožnja ostaje besplatna.';

  @override
  String get tecProAlwaysFree =>
      'Uvijek besplatno za svakog vozača i grupu. Pridruživanje, sigurnosna upozorenja, označavanje raskrižja, solo navigacija i javna mjesta nikad ne zahtijevaju Pro.';

  @override
  String get tecProOpenBeta =>
      'Sve značajke su otključane tijekom otvorene bete. Pro planovi stižu na javnom lansiranju.';

  @override
  String get tecProFreeAndPro => 'Besplatno i Pro';

  @override
  String get tecProPlans => 'Planovi';

  @override
  String get tecProAvailableAtLaunch => 'Dostupno pri lansiranju';

  @override
  String get tecProRestorePurchases => 'Vrati kupnje';

  @override
  String get tecProRestoring => 'Vraćanje…';

  @override
  String tecProContinueWith(String plan) {
    return 'Nastavi s $plan';
  }

  @override
  String get routeStyleDirect => 'Izravna';

  @override
  String get routeStyleFlowing => 'Tečna';

  @override
  String get routeStyleTwisty => 'Zavojita';

  @override
  String get routeStyleVeryTwisty => 'Vrlo zavojita';

  @override
  String get navigateOrExportTitle => 'Navigiraj ili izvezi';

  @override
  String get plannedFuelStopsTitle => 'Planirana točenja goriva';

  @override
  String get addFuelStopsToRoute => 'Dodaj benzinske na rutu';

  @override
  String get contingencyBackupLabel => 'Rezervna postaja';

  @override
  String get saveOnFuelStrategy => 'Uštedi na gorivu';

  @override
  String get balancedFuelStrategy => 'Uravnoteženo';

  @override
  String get minDetourStrategy => 'Najmanji obilazak';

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
  String get navContinueStraight => 'Nastavite ravno';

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
