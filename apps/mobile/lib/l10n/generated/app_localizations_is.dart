// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Icelandic (`is`).
class AppLocalizationsIs extends AppLocalizations {
  AppLocalizationsIs([String locale = 'is']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Valmynd';

  @override
  String get settingsTitle => 'Stillingar';

  @override
  String get doneLabel => 'Lokið';

  @override
  String get cancelLabel => 'Hætta við';

  @override
  String get saveLabel => 'Vista';

  @override
  String get backLabel => 'Til baka';

  @override
  String get openLabel => 'Opna';

  @override
  String get loadLabel => 'Hlaða';

  @override
  String get retryLabel => 'Reyna aftur';

  @override
  String get dismissLabel => 'Loka';

  @override
  String get offLabel => 'Af';

  @override
  String get systemDefaultLabel => 'Kerfistungumál';

  @override
  String get groupLabel => 'Hópur';

  @override
  String get rideWithOthersLabel => 'Hjóla í hóp';

  @override
  String get joinWithCodeLabel => 'Tengjast með kóða';

  @override
  String get startGroupRideLabel => 'Hefja hópakstur';

  @override
  String get joinRideLabel => 'Taka þátt';

  @override
  String get editRouteLabel => 'Breyta leið';

  @override
  String get recordRouteLabel => 'Skrá leið';

  @override
  String get trySimulatedRideLabel => 'Prófa hermda ferð';

  @override
  String rejoinRideLabel(String code) {
    return 'Tengjast ferð $code aftur';
  }

  @override
  String get recallPlannedRouteTitle => 'Sækja skipulagða leið';

  @override
  String get viewRideAndExportsLabel => 'Skoða ferð og útflutning';

  @override
  String get shareRideDiagnosticsLabel => 'Deila ferðagreiningu';

  @override
  String get retryRestoreLabel => 'Reyna endurheimt aftur';

  @override
  String get keepCodeForNextTime => 'Geyma þennan kóða næst';

  @override
  String get forgetSavedCode => 'Gleyma vistuðum kóða';

  @override
  String get updateAppLabel => 'Uppfæra Tail End Charlie';

  @override
  String get tryAgainLabel => 'Reyna aftur';

  @override
  String get scanInvitationTooltip => 'Skanna boðskóða';

  @override
  String get pasteRideCodeTooltip => 'Líma ferðakóða';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Tilkynna';

  @override
  String get tellGroupLabel => 'Til hóps';

  @override
  String get leaveLabel => 'Yfirgefa';

  @override
  String get rainLockLabel => 'Regnlás';

  @override
  String get followMeLabel => 'Miðja';

  @override
  String get settingsSectionYou => 'Þú';

  @override
  String get setUpRiderProfile => 'Setja upp ökumanna­prófíl';

  @override
  String get settingsSectionLanguage => 'Tungumál';

  @override
  String get languagePickerTitle => 'Tungumál appsins';

  @override
  String get languageSearchHint => 'Leita að tungumáli';

  @override
  String get languageSystemSubtitle => 'Fylgir tungumáli símans';

  @override
  String get settingsSectionRidingScreen => 'Akstursskjár';

  @override
  String get ridingDisplaySizeLabel => 'Stærð skjás í akstri';

  @override
  String get ridingDisplaySizeNote =>
      'Stærri beygjuörvar, leiðbeiningar og vegalengdir.';

  @override
  String get showMappedSpeedLimit => 'Sýna hámarkshraða á korti';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kortagögn í staðbundnum einingum. Umferðarskilti gilda alltaf.';

  @override
  String get zoomMapWithSpeed => 'Aðlaga kortaaðdrátt að hraða';

  @override
  String get showRouteTimeAndDistance => 'Sýna tíma og vegalengd';

  @override
  String get showGroupMiniMap => 'Sýna smákort hópsins';

  @override
  String get useRoleDefault => 'Nota sjálfgefið fyrir mitt hlutverk';

  @override
  String get settingsSectionSpokenGuidance => 'Talleiðsögn';

  @override
  String get speakTurnInstructions => 'Lesa beygjuleiðbeiningar';

  @override
  String get settingsSectionHelmetHandlebar => 'Hjálmur og stýri';

  @override
  String get handlebarControllerLabel => 'Stýrisrofi';

  @override
  String get duckBackgroundMusic => 'Lækka tónlist við tilkynningar';

  @override
  String get headsetWakeTone => 'Vekjaratónn fyrir hjálm (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Nota símtalsrás fyrir tilkynningar';

  @override
  String get testHelmetAudio => 'Prófa hjálmhljóð';

  @override
  String get playingHelmetAudioCheck => 'Spila hljóðpróf í hjálm…';

  @override
  String get settingsSectionSafetyRecording => 'Öryggi og sjálfvirk skráning';

  @override
  String get crashDetectionTitle => 'Fall- og árekstrarskynjun';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Skrá sjálfkrafa ferðir yfir $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Kort án nettengingar';

  @override
  String get regionalOfflinePacks => 'Svæðisbundnir kortapakkar';

  @override
  String get regionalOfflinePacksSubtitle => 'Veldu ferðasvæði fyrir útgáfu.';

  @override
  String get settingsSectionMap => 'Kort';

  @override
  String get mapAppearanceLabel => 'Útlit';

  @override
  String get daytimeMapLabel => 'Dagkort';

  @override
  String get mapLayersTitle => 'Kortalög';

  @override
  String get mapLayersSubtitle => 'Valfrjáls lög sem birtast á kortinu';

  @override
  String get settingsSectionDistanceUnits => 'Vegalengdareiningar';

  @override
  String get useAutomaticUnits => 'Nota sjálfvirkar einingar';

  @override
  String get settingsSectionHeatmap => 'Alþjóðlegt hitakort';

  @override
  String get settingsSectionAbout => 'Um appið';

  @override
  String get privacyPolicyLabel => 'Persónuverndarstefna';

  @override
  String get termsOfUseLabel => 'Notkunarskilmálar';

  @override
  String get betaSupportLabel => 'Beta-aðstoð';

  @override
  String get bikeFuelRangeTitle => 'Drægni hjólsins';

  @override
  String customTypicalRange(String unit) {
    return 'Sérsniðin drægni ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Varatanks-viðvörun ($unit)';
  }

  @override
  String get clearTankRange => 'Hreinsa drægni';

  @override
  String get roadQualityPreference => 'Vegaval';

  @override
  String get stayOnMainUrbanRoads => 'Halda sig á stofnbrautum í bæjum';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Forðast þröngar íbúðagötur og styttingar';

  @override
  String roadRulesForCountry(String country) {
    return 'Umferðarreglur · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Landamæri · $count lönd';
  }

  @override
  String get driveOnLeft => 'Vinstri umferð';

  @override
  String get driveOnRight => 'Hægri umferð';

  @override
  String get camerasProhibited => 'Myndavélaviðvaranir bannaðar';

  @override
  String get fixedCamerasOnly => 'Aðeins fastar myndavélar';

  @override
  String get cameraAlertsAllowed => 'Viðvaranir leyfðar';

  @override
  String get noGeneralToll => 'Engir almennir vegtollar';

  @override
  String get checkLocalTolls => 'Athuga staðbundna vegtolla';

  @override
  String get checkLocalFuelGrade => 'Athuga staðbundið eldsneyti';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Viðbótarverkfæri til skipulagningar. Hópaksturinn sjálfur er ókeypis.';

  @override
  String get tecProAlwaysFree =>
      'Alltaf ókeypis fyrir alla ökumenn og hópa. Þátttaka, öryggisviðvaranir, gatnamótamerkingar, einstaklingsleiðsögn og opinberir staðir krefjast aldrei Pro.';

  @override
  String get tecProOpenBeta =>
      'Allir eiginleikar eru opnir í opinni beta. Pro-áskriftir hefjast við opinbera útgáfu.';

  @override
  String get tecProFreeAndPro => 'Ókeypis og Pro';

  @override
  String get tecProPlans => 'Áskriftir';

  @override
  String get tecProAvailableAtLaunch => 'Í boði við útgáfu';

  @override
  String get tecProRestorePurchases => 'Endurheimta kaup';

  @override
  String get tecProRestoring => 'Endurheimti…';

  @override
  String tecProContinueWith(String plan) {
    return 'Halda áfram með $plan';
  }

  @override
  String get routeStyleDirect => 'Beinust';

  @override
  String get routeStyleFlowing => 'Flæðandi';

  @override
  String get routeStyleTwisty => 'Bugðótt';

  @override
  String get routeStyleVeryTwisty => 'Mjög bugðótt';

  @override
  String get navigateOrExportTitle => 'Leiðsögn eða útflutningur';

  @override
  String get plannedFuelStopsTitle => 'Skipulögð eldsneytisstopp';

  @override
  String get addFuelStopsToRoute => 'Bæta bensínstöðvum á leiðina';

  @override
  String get contingencyBackupLabel => 'Varastopp';

  @override
  String get saveOnFuelStrategy => 'Spara eldsneyti';

  @override
  String get balancedFuelStrategy => 'Jafnvægi';

  @override
  String get minDetourStrategy => 'Minnsti krókur';

  @override
  String get navTurnLeft => 'Beygðu til vinstri';

  @override
  String get navTurnRight => 'Beygðu til hægri';

  @override
  String get navSlightLeft => 'Haltu létt til vinstri';

  @override
  String get navSlightRight => 'Haltu létt til hægri';

  @override
  String get navSharpLeft => 'Skörp vinstri beygja';

  @override
  String get navSharpRight => 'Skörp hægri beygja';

  @override
  String get navMakeUTurn => 'Snúðu við';

  @override
  String get navContinueStraight => 'Haltu beint áfram';

  @override
  String get navKeepLeft => 'Haltu vinstri akrein';

  @override
  String get navKeepRight => 'Haltu hægri akrein';

  @override
  String get navArriveDestination => 'Kominn á áfangastað';

  @override
  String navRoundaboutExit(String exit) {
    return 'Taktu útkeyrslu $exit í hringtorginu';
  }
}
