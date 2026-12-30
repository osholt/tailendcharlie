// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Catalan Valencian (`ca`).
class AppLocalizationsCa extends AppLocalizations {
  AppLocalizationsCa([String locale = 'ca']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menú';

  @override
  String get settingsTitle => 'Configuració';

  @override
  String get doneLabel => 'Fet';

  @override
  String get cancelLabel => 'Cancel·lar';

  @override
  String get saveLabel => 'Desar';

  @override
  String get backLabel => 'Enrere';

  @override
  String get openLabel => 'Obrir';

  @override
  String get loadLabel => 'Carregar';

  @override
  String get retryLabel => 'Tornar-ho a provar';

  @override
  String get dismissLabel => 'Tancar';

  @override
  String get offLabel => 'Desactivat';

  @override
  String get systemDefaultLabel => 'Idioma del sistema';

  @override
  String get groupLabel => 'Grup';

  @override
  String get rideWithOthersLabel => 'Sortir en grup';

  @override
  String get joinWithCodeLabel => 'Unir-se amb codi';

  @override
  String get startGroupRideLabel => 'Iniciar ruta en grup';

  @override
  String get joinRideLabel => 'Unir-se a la ruta';

  @override
  String get editRouteLabel => 'Editar ruta';

  @override
  String get recordRouteLabel => 'Enregistrar ruta';

  @override
  String get trySimulatedRideLabel => 'Provar ruta simulada';

  @override
  String rejoinRideLabel(String code) {
    return 'Tornar a la ruta $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Recuperar ruta planificada';

  @override
  String get viewRideAndExportsLabel => 'Veure ruta i exportar';

  @override
  String get shareRideDiagnosticsLabel => 'Compartir diagnòstic';

  @override
  String get retryRestoreLabel => 'Reintentar restauració';

  @override
  String get keepCodeForNextTime => 'Desar aquest codi per a la propera vegada';

  @override
  String get forgetSavedCode => 'Oblidar el codi desat';

  @override
  String get updateAppLabel => 'Actualitzar Tail End Charlie';

  @override
  String get tryAgainLabel => 'Tornar-ho a provar';

  @override
  String get scanInvitationTooltip => 'Escanejar codi d\'invitació';

  @override
  String get pasteRideCodeTooltip => 'Enganxar codi de ruta';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Avisar';

  @override
  String get tellGroupLabel => 'Al grup';

  @override
  String get leaveLabel => 'Sortir';

  @override
  String get rainLockLabel => 'Bloqueig pluja';

  @override
  String get followMeLabel => 'Centrar';

  @override
  String get settingsSectionYou => 'Tu';

  @override
  String get setUpRiderProfile => 'Configurar perfil de motorista';

  @override
  String get settingsSectionLanguage => 'Idioma';

  @override
  String get languagePickerTitle => 'Idioma de l\'app';

  @override
  String get languageSearchHint => 'Cercar idiomes';

  @override
  String get languageSystemSubtitle => 'Segueix l\'idioma del telèfon';

  @override
  String get settingsSectionRidingScreen => 'Pantalla en marxa';

  @override
  String get ridingDisplaySizeLabel => 'Mida en conducció';

  @override
  String get ridingDisplaySizeNote =>
      'Fletxes, indicacions i distàncies més grans.';

  @override
  String get showMappedSpeedLimit => 'Mostrar límit de velocitat';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Límits del mapa en unitats locals. Els senyals de la via sempre prevalen.';

  @override
  String get zoomMapWithSpeed => 'Ajustar el zoom segons la velocitat';

  @override
  String get showRouteTimeAndDistance => 'Mostrar temps i distància';

  @override
  String get showGroupMiniMap => 'Mostrar minimapa del grup';

  @override
  String get useRoleDefault => 'Usar valor del meu rol';

  @override
  String get settingsSectionSpokenGuidance => 'Guia per veu';

  @override
  String get speakTurnInstructions => 'Llegir indicacions de gir';

  @override
  String get settingsSectionHelmetHandlebar => 'Casc i manillar';

  @override
  String get handlebarControllerLabel => 'Comandament de manillar';

  @override
  String get duckBackgroundMusic => 'Abaixar la música durant els avisos';

  @override
  String get headsetWakeTone => 'To d\'activació (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usar àudio de trucada per als avisos';

  @override
  String get testHelmetAudio => 'Provar àudio del casc';

  @override
  String get playingHelmetAudioCheck => 'Reproduint prova d\'àudio…';

  @override
  String get settingsSectionSafetyRecording =>
      'Seguretat i enregistrament automàtic';

  @override
  String get crashDetectionTitle => 'Detecció de caigudes';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Enregistrar automàticament rutes de més de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapes fora de línia';

  @override
  String get regionalOfflinePacks => 'Paquets regionals fora de línia';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Tria les regions que voldràs al llançament.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Aparença';

  @override
  String get daytimeMapLabel => 'Mapa de dia';

  @override
  String get mapLayersTitle => 'Capes del mapa';

  @override
  String get mapLayersSubtitle => 'Capes opcionals visibles al mapa';

  @override
  String get settingsSectionDistanceUnits => 'Unitats de distància';

  @override
  String get useAutomaticUnits => 'Usar unitats automàtiques';

  @override
  String get settingsSectionHeatmap => 'Mapa de calor global';

  @override
  String get settingsSectionAbout => 'Quant a';

  @override
  String get privacyPolicyLabel => 'Política de privadesa';

  @override
  String get termsOfUseLabel => 'Condicions d\'ús';

  @override
  String get betaSupportLabel => 'Suport de la beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomia de la moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomia habitual ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Avís de reserva ($unit)';
  }

  @override
  String get clearTankRange => 'Esborrar autonomia';

  @override
  String get roadQualityPreference => 'Tipus de carreteres';

  @override
  String get stayOnMainUrbanRoads => 'Seguir vies principals a ciutat';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evitar carrerons i dreceres residencials estretes';

  @override
  String roadRulesForCountry(String country) {
    return 'Normes viàries · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Passos fronterers · $count països';
  }

  @override
  String get driveOnLeft => 'Circulació per l\'esquerra';

  @override
  String get driveOnRight => 'Circulació per la dreta';

  @override
  String get camerasProhibited => 'Radars i avisos prohibits';

  @override
  String get fixedCamerasOnly => 'Només radars fixos';

  @override
  String get cameraAlertsAllowed => 'Avisos permesos';

  @override
  String get noGeneralToll => 'Sense peatge general';

  @override
  String get checkLocalTolls => 'Comprovar peatges locals';

  @override
  String get checkLocalFuelGrade => 'Comprovar combustible local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Eines extra de planificació. La sortida en grup continua sent gratuïta.';

  @override
  String get tecProAlwaysFree =>
      'Sempre gratuït per a cada motorista i grup. Unir-se, alertes de seguretat, relleus en cruïlles, navegació individual i llocs públics mai requereixen Pro.';

  @override
  String get tecProOpenBeta =>
      'Totes les funcions estan obertes durant la beta pública. Els plans Pro s\'activaran al llançament.';

  @override
  String get tecProFreeAndPro => 'Gratuït i Pro';

  @override
  String get tecProPlans => 'Plans';

  @override
  String get tecProAvailableAtLaunch => 'Disponible al llançament';

  @override
  String get tecProRestorePurchases => 'Restaurar compres';

  @override
  String get tecProRestoring => 'Restaurant…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuar amb $plan';
  }

  @override
  String get routeStyleDirect => 'Directa';

  @override
  String get routeStyleFlowing => 'Fluida';

  @override
  String get routeStyleTwisty => 'Corbes';

  @override
  String get routeStyleVeryTwisty => 'Molt revirada';

  @override
  String get navigateOrExportTitle => 'Navegar o exportar';

  @override
  String get plannedFuelStopsTitle => 'Parades de combustible';

  @override
  String get addFuelStopsToRoute => 'Afegir benzineres a la ruta';

  @override
  String get contingencyBackupLabel => 'Parada de reserva';

  @override
  String get saveOnFuelStrategy => 'Estalviar combustible';

  @override
  String get balancedFuelStrategy => 'Equilibrada';

  @override
  String get minDetourStrategy => 'Desviament mínim';

  @override
  String get navTurnLeft => 'Gira a l\'esquerra';

  @override
  String get navTurnRight => 'Gira a la dreta';

  @override
  String get navSlightLeft => 'Mantén-te lleugerament a l\'esquerra';

  @override
  String get navSlightRight => 'Mantén-te lleugerament a la dreta';

  @override
  String get navSharpLeft => 'Gir tancat a l\'esquerra';

  @override
  String get navSharpRight => 'Gir tancat a la dreta';

  @override
  String get navMakeUTurn => 'Fes un canvi de sentit';

  @override
  String get navContinueStraight => 'Segueix recte';

  @override
  String get navKeepLeft => 'Mantén-te a l\'esquerra';

  @override
  String get navKeepRight => 'Mantén-te a la dreta';

  @override
  String get navArriveDestination => 'Has arribat a la destinació';

  @override
  String navRoundaboutExit(String exit) {
    return 'A la rotonda, agafa la sortida $exit';
  }
}
