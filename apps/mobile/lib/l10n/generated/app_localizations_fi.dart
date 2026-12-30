// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Finnish (`fi`).
class AppLocalizationsFi extends AppLocalizations {
  AppLocalizationsFi([String locale = 'fi']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Valikko';

  @override
  String get settingsTitle => 'Asetukset';

  @override
  String get doneLabel => 'Valmis';

  @override
  String get cancelLabel => 'Peruuta';

  @override
  String get saveLabel => 'Tallenna';

  @override
  String get backLabel => 'Takaisin';

  @override
  String get openLabel => 'Avaa';

  @override
  String get loadLabel => 'Lataa';

  @override
  String get retryLabel => 'Yritä uudelleen';

  @override
  String get dismissLabel => 'Sulje';

  @override
  String get offLabel => 'Pois';

  @override
  String get systemDefaultLabel => 'Järjestelmän kieli';

  @override
  String get groupLabel => 'Ryhmä';

  @override
  String get rideWithOthersLabel => 'Aja ryhmässä';

  @override
  String get joinWithCodeLabel => 'Liity koodilla';

  @override
  String get startGroupRideLabel => 'Aloita ryhmäajo';

  @override
  String get joinRideLabel => 'Liity ajoon';

  @override
  String get editRouteLabel => 'Muokkaa reittiä';

  @override
  String get recordRouteLabel => 'Tallenna reitti';

  @override
  String get trySimulatedRideLabel => 'Kokeile simuloitua ajoa';

  @override
  String rejoinRideLabel(String code) {
    return 'Palaa ajoon $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Hae suunniteltu reitti';

  @override
  String get viewRideAndExportsLabel => 'Näytä ajo ja vienti';

  @override
  String get shareRideDiagnosticsLabel => 'Jaa ajodiagnostiikka';

  @override
  String get retryRestoreLabel => 'Yritä palautusta uudelleen';

  @override
  String get keepCodeForNextTime =>
      'Tallenna tämä koodi seuraavaa kertaa varten';

  @override
  String get forgetSavedCode => 'Unohda tallennettu koodi';

  @override
  String get updateAppLabel => 'Päivitä Tail End Charlie';

  @override
  String get tryAgainLabel => 'Yritä uudelleen';

  @override
  String get scanInvitationTooltip => 'Skannaa kutsukoodi';

  @override
  String get pasteRideCodeTooltip => 'Liitä ajokoodi';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Ilmoita';

  @override
  String get tellGroupLabel => 'Ryhmälle';

  @override
  String get leaveLabel => 'Poistu';

  @override
  String get rainLockLabel => 'Sadelukko';

  @override
  String get followMeLabel => 'Keskitä';

  @override
  String get settingsSectionYou => 'Sinä';

  @override
  String get setUpRiderProfile => 'Määritä ajajaprofiili';

  @override
  String get settingsSectionLanguage => 'Kieli';

  @override
  String get languagePickerTitle => 'Sovelluksen kieli';

  @override
  String get languageSearchHint => 'Hae kieliä';

  @override
  String get languageSystemSubtitle => 'Noudattaa puhelimen kieltä';

  @override
  String get settingsSectionRidingScreen => 'Ajonäkymä';

  @override
  String get ridingDisplaySizeLabel => 'Ajonäkymän koko';

  @override
  String get ridingDisplaySizeNote =>
      'Suuremmat kääntymisnuolet, ohjeet ja etäisyydet.';

  @override
  String get showMappedSpeedLimit => 'Näytä kartan nopeusrajoitus';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Karttatiedot paikallisina yksikköinä. Liikennemerkit ovat aina ensisijaisia.';

  @override
  String get zoomMapWithSpeed => 'Säädä kartan zoomia nopeuden mukaan';

  @override
  String get showRouteTimeAndDistance => 'Näytä jäljellä oleva aika ja matka';

  @override
  String get showGroupMiniMap => 'Näytä ryhmän minikartta';

  @override
  String get useRoleDefault => 'Käytä roolini oletusta';

  @override
  String get settingsSectionSpokenGuidance => 'Puheopastus';

  @override
  String get speakTurnInstructions => 'Lue kääntymisohjeet ääneen';

  @override
  String get settingsSectionHelmetHandlebar => 'Kypärä ja ohjaustanko';

  @override
  String get handlebarControllerLabel => 'Ohjaustankosäädin';

  @override
  String get duckBackgroundMusic => 'Hiljennä musiikkia ohjeiden ajaksi';

  @override
  String get headsetWakeTone => 'Herätysääni kypäräpuhelimelle (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Käytä puhelukanavaa ohjeisiin';

  @override
  String get testHelmetAudio => 'Testaa kypärä-ääni';

  @override
  String get playingHelmetAudioCheck => 'Toistetaan kypärä-äänitestiä…';

  @override
  String get settingsSectionSafetyRecording =>
      'Turvallisuus ja automaattinen tallennus';

  @override
  String get crashDetectionTitle => 'Kaatumisentunnistus';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Tallenna yli $distance ajot automaattisesti';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline-matkakartat';

  @override
  String get regionalOfflinePacks => 'Alueelliset offline-paketit';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Valitse julkaisussa haluamasi alueet.';

  @override
  String get settingsSectionMap => 'Kartta';

  @override
  String get mapAppearanceLabel => 'Ulkoasu';

  @override
  String get daytimeMapLabel => 'Päiväkartta';

  @override
  String get mapLayersTitle => 'Karttatasot';

  @override
  String get mapLayersSubtitle => 'Kartalla näytettävät valinnaiset tasot';

  @override
  String get settingsSectionDistanceUnits => 'Etäisyysyksiköt';

  @override
  String get useAutomaticUnits => 'Käytä automaattisia yksiköitä';

  @override
  String get settingsSectionHeatmap => 'Maailmanlaajuinen lämpökartta';

  @override
  String get settingsSectionAbout => 'Tietoja';

  @override
  String get privacyPolicyLabel => 'Tietosuojakäytäntö';

  @override
  String get termsOfUseLabel => 'Käyttöehdot';

  @override
  String get betaSupportLabel => 'Beta-tuki';

  @override
  String get bikeFuelRangeTitle => 'Pyörän toimintamatka';

  @override
  String customTypicalRange(String unit) {
    return 'Oma toimintamatka ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Varatankkivaroitus ($unit)';
  }

  @override
  String get clearTankRange => 'Tyhjennä toimintamatka';

  @override
  String get roadQualityPreference => 'Tiepreferenssi';

  @override
  String get stayOnMainUrbanRoads => 'Pysy pääteillä kaupungeissa';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Vältä kapeita asuinkatuja ja oikoteitä';

  @override
  String roadRulesForCountry(String country) {
    return 'Liikennesäännöt · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Rajanylitykset · $count maata';
  }

  @override
  String get driveOnLeft => 'Vasemmanpuoleinen liikenne';

  @override
  String get driveOnRight => 'Oikeanpuoleinen liikenne';

  @override
  String get camerasProhibited => 'Kameravaroitukset kielletty';

  @override
  String get fixedCamerasOnly => 'Vain kiinteät kamerat';

  @override
  String get cameraAlertsAllowed => 'Varoitukset sallittu';

  @override
  String get noGeneralToll => 'Ei yleistä tietullia';

  @override
  String get checkLocalTolls => 'Tarkista paikalliset tietullit';

  @override
  String get checkLocalFuelGrade => 'Tarkista paikallinen polttoainelaatu';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Valinnaisia suunnittelutyökaluja. Itse ryhmäajo pysyy maksuttomana.';

  @override
  String get tecProAlwaysFree =>
      'Aina ilmainen jokaiselle ajajalle ja ryhmälle. Liittyminen, turvahälytykset, risteysmerkkaus, yksinajo ja julkiset kohteet eivät vaadi Prota.';

  @override
  String get tecProOpenBeta =>
      'Kaikki ominaisuudet ovat auki avoimessa betassa. Pro-tilaukset tulevat julkisen julkaisun myötä.';

  @override
  String get tecProFreeAndPro => 'Ilmainen ja Pro';

  @override
  String get tecProPlans => 'Tilaukset';

  @override
  String get tecProAvailableAtLaunch => 'Saatavilla julkaisussa';

  @override
  String get tecProRestorePurchases => 'Palauta ostot';

  @override
  String get tecProRestoring => 'Palautetaan…';

  @override
  String tecProContinueWith(String plan) {
    return 'Jatka: $plan';
  }

  @override
  String get routeStyleDirect => 'Suorin';

  @override
  String get routeStyleFlowing => 'Sujuva';

  @override
  String get routeStyleTwisty => 'Mutkainen';

  @override
  String get routeStyleVeryTwisty => 'Erittäin mutkainen';

  @override
  String get navigateOrExportTitle => 'Navigoi tai vie';

  @override
  String get plannedFuelStopsTitle => 'Suunnitellut tankkauspysähdykset';

  @override
  String get addFuelStopsToRoute => 'Lisää tankkaukset reitille';

  @override
  String get contingencyBackupLabel => 'Varapysähdys';

  @override
  String get saveOnFuelStrategy => 'Säästä polttoaineessa';

  @override
  String get balancedFuelStrategy => 'Tasapainoinen';

  @override
  String get minDetourStrategy => 'Lyhin kiertotie';

  @override
  String get navTurnLeft => 'Käänny vasemmalle';

  @override
  String get navTurnRight => 'Käänny oikealle';

  @override
  String get navSlightLeft => 'Kaarra loivasti vasemmalle';

  @override
  String get navSlightRight => 'Kaarra loivasti oikealle';

  @override
  String get navSharpLeft => 'Jyrkkä käännös vasemmalle';

  @override
  String get navSharpRight => 'Jyrkkä käännös oikealle';

  @override
  String get navMakeUTurn => 'Tee U-käännös';

  @override
  String get navContinueStraight => 'Jatka suoraan';

  @override
  String get navKeepLeft => 'Pysy vasemmalla';

  @override
  String get navKeepRight => 'Pysy oikealla';

  @override
  String get navArriveDestination => 'Saavut määränpäähän';

  @override
  String navRoundaboutExit(String exit) {
    return 'Poistu liikenneympyrästä liittymästä $exit';
  }
}
