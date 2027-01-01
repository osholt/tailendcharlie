// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menú';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get doneLabel => 'Hecho';

  @override
  String get cancelLabel => 'Cancelar';

  @override
  String get saveLabel => 'Guardar';

  @override
  String get backLabel => 'Atrás';

  @override
  String get openLabel => 'Abrir';

  @override
  String get loadLabel => 'Cargar';

  @override
  String get retryLabel => 'Reintentar';

  @override
  String get dismissLabel => 'Cerrar';

  @override
  String get offLabel => 'Desactivado';

  @override
  String get systemDefaultLabel => 'Idioma del sistema';

  @override
  String get groupLabel => 'Grupo';

  @override
  String get rideWithOthersLabel => 'Rodar en grupo';

  @override
  String get joinWithCodeLabel => 'Unirse con código';

  @override
  String get startGroupRideLabel => 'Crear ruta en grupo';

  @override
  String get joinRideLabel => 'Unirse a la ruta';

  @override
  String get editRouteLabel => 'Editar ruta';

  @override
  String get recordRouteLabel => 'Grabar ruta';

  @override
  String get trySimulatedRideLabel => 'Probar ruta simulada';

  @override
  String rejoinRideLabel(String code) {
    return 'Volver a la ruta $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Recuperar ruta planificada';

  @override
  String get viewRideAndExportsLabel => 'Ver ruta y exportar';

  @override
  String get shareRideDiagnosticsLabel => 'Compartir diagnóstico';

  @override
  String get retryRestoreLabel => 'Reintentar restauración';

  @override
  String get keepCodeForNextTime => 'Recordar este código para la próxima vez';

  @override
  String get forgetSavedCode => 'Olvidar código guardado';

  @override
  String get updateAppLabel => 'Actualizar Tail End Charlie';

  @override
  String get tryAgainLabel => 'Intentar de nuevo';

  @override
  String get scanInvitationTooltip => 'Escanear código de invitación';

  @override
  String get pasteRideCodeTooltip => 'Pegar código de ruta';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Avisar';

  @override
  String get tellGroupLabel => 'Al grupo';

  @override
  String get leaveLabel => 'Salir';

  @override
  String get rainLockLabel => 'Bloqueo lluvia';

  @override
  String get followMeLabel => 'Centrar';

  @override
  String get settingsSectionYou => 'Tú';

  @override
  String get setUpRiderProfile => 'Configurar perfil de motorista';

  @override
  String get settingsSectionLanguage => 'Idioma';

  @override
  String get languagePickerTitle => 'Idioma de la app';

  @override
  String get languageSearchHint => 'Buscar idiomas';

  @override
  String get languageSystemSubtitle => 'Usa el idioma del teléfono';

  @override
  String get settingsSectionRidingScreen => 'Pantalla en marcha';

  @override
  String get ridingDisplaySizeLabel => 'Tamaño en marcha';

  @override
  String get ridingDisplaySizeNote =>
      'Flechas de giro, indicaciones y distancias más grandes.';

  @override
  String get showMappedSpeedLimit => 'Mostrar límite de velocidad';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Límites del mapa en unidades locales. Las señales de la vía siempre mandan.';

  @override
  String get zoomMapWithSpeed => 'Ajustar zoom según velocidad';

  @override
  String get showRouteTimeAndDistance => 'Mostrar tiempo y distancia';

  @override
  String get showGroupMiniMap => 'Mostrar minimapa del grupo';

  @override
  String get useRoleDefault => 'Usar el ajuste de mi rol';

  @override
  String get settingsSectionSpokenGuidance => 'Indicaciones por voz';

  @override
  String get speakTurnInstructions => 'Leer indicaciones de giro';

  @override
  String get settingsSectionHelmetHandlebar => 'Casco y manillar';

  @override
  String get handlebarControllerLabel => 'Mando de manillar';

  @override
  String get duckBackgroundMusic => 'Bajar música durante los avisos';

  @override
  String get headsetWakeTone => 'Tono de activación (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usar audio de llamada para avisos';

  @override
  String get testHelmetAudio => 'Probar audio del casco';

  @override
  String get playingHelmetAudioCheck => 'Reproduciendo prueba de audio…';

  @override
  String get settingsSectionSafetyRecording =>
      'Seguridad y grabación automática';

  @override
  String get crashDetectionTitle => 'Detección de caídas';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Grabar automáticamente rutas de más de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapas sin conexión';

  @override
  String get regionalOfflinePacks => 'Paquetes regionales sin conexión';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Elige las regiones que querrás en el lanzamiento.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Apariencia';

  @override
  String get daytimeMapLabel => 'Mapa de día';

  @override
  String get mapLayersTitle => 'Capas del mapa';

  @override
  String get mapLayersSubtitle => 'Capas opcionales visibles en el mapa';

  @override
  String get settingsSectionDistanceUnits => 'Unidades de distancia';

  @override
  String get useAutomaticUnits => 'Usar unidades automáticas';

  @override
  String get settingsSectionHeatmap => 'Mapa de calor global';

  @override
  String get settingsSectionAbout => 'Acerca de';

  @override
  String get privacyPolicyLabel => 'Política de privacidad';

  @override
  String get termsOfUseLabel => 'Condiciones de uso';

  @override
  String get betaSupportLabel => 'Soporte de la beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomía de la moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomía habitual ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Aviso de reserva ($unit)';
  }

  @override
  String get clearTankRange => 'Borrar autonomía';

  @override
  String get roadQualityPreference => 'Tipo de carreteras';

  @override
  String get stayOnMainUrbanRoads => 'Usar vías principales en ciudad';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evitar callejones y atajos residenciales estrechos';

  @override
  String roadRulesForCountry(String country) {
    return 'Normas viales · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Cruces fronterizos · $count países';
  }

  @override
  String get driveOnLeft => 'Circulación por la izquierda';

  @override
  String get driveOnRight => 'Circulación por la derecha';

  @override
  String get camerasProhibited => 'Radares y avisos prohibidos';

  @override
  String get fixedCamerasOnly => 'Solo radares fijos';

  @override
  String get cameraAlertsAllowed => 'Avisos permitidos';

  @override
  String get noGeneralToll => 'Sin peaje general';

  @override
  String get checkLocalTolls => 'Comprobar peajes locales';

  @override
  String get checkLocalFuelGrade => 'Comprobar combustible local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Herramientas extra de planificación. Rodar en grupo siempre será gratis.';

  @override
  String get tecProAlwaysFree =>
      'Siempre gratis para cada motorista y grupo. Unirse, alertas de seguridad, relevos en cruces, navegación individual y lugares públicos nunca requieren Pro.';

  @override
  String get tecProOpenBeta =>
      'Todas las funciones están abiertas durante la beta pública. Los planes Pro llegarán en el lanzamiento oficial.';

  @override
  String get tecProFreeAndPro => 'Gratis y Pro';

  @override
  String get tecProPlans => 'Planes';

  @override
  String get tecProAvailableAtLaunch => 'Disponible en el lanzamiento';

  @override
  String get tecProRestorePurchases => 'Restaurar compras';

  @override
  String get tecProRestoring => 'Restaurando…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuar con $plan';
  }

  @override
  String get routeStyleDirect => 'Directa';

  @override
  String get routeStyleFlowing => 'Fluida';

  @override
  String get routeStyleTwisty => 'Curvas';

  @override
  String get routeStyleVeryTwisty => 'Muy revirada';

  @override
  String get navigateOrExportTitle => 'Navegar o exportar';

  @override
  String get plannedFuelStopsTitle => 'Paradas de repostaje';

  @override
  String get addFuelStopsToRoute => 'Añadir gasolineras a la ruta';

  @override
  String get contingencyBackupLabel => 'Parada de reserva';

  @override
  String get saveOnFuelStrategy => 'Ahorrar combustible';

  @override
  String get balancedFuelStrategy => 'Equilibrada';

  @override
  String get minDetourStrategy => 'Mínimo desvío';

  @override
  String get navTurnLeft => 'Gira a la izquierda';

  @override
  String get navTurnRight => 'Gira a la derecha';

  @override
  String get navSlightLeft => 'Mantente ligeramente a la izquierda';

  @override
  String get navSlightRight => 'Mantente ligeramente a la derecha';

  @override
  String get navSharpLeft => 'Giro cerrado a la izquierda';

  @override
  String get navSharpRight => 'Giro cerrado a la derecha';

  @override
  String get navMakeUTurn => 'Haz un cambio de sentido';

  @override
  String get navContinueStraight => 'Sigue recto';

  @override
  String get navKeepLeft => 'Mantente a la izquierda';

  @override
  String get navKeepRight => 'Mantente a la derecha';

  @override
  String get navArriveDestination => 'Has llegado al destino';

  @override
  String navRoundaboutExit(String exit) {
    return 'En la rotonda, toma la salida $exit';
  }
}

/// The translations for Spanish Castilian, as used in Latin America and the Caribbean (`es_419`).
class AppLocalizationsEs419 extends AppLocalizationsEs {
  AppLocalizationsEs419() : super('es_419');

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menú';

  @override
  String get settingsTitle => 'Configuración';

  @override
  String get doneLabel => 'Listo';

  @override
  String get cancelLabel => 'Cancelar';

  @override
  String get saveLabel => 'Guardar';

  @override
  String get backLabel => 'Volver';

  @override
  String get openLabel => 'Abrir';

  @override
  String get loadLabel => 'Cargar';

  @override
  String get retryLabel => 'Reintentar';

  @override
  String get dismissLabel => 'Cerrar';

  @override
  String get offLabel => 'Desactivado';

  @override
  String get systemDefaultLabel => 'Idioma del sistema';

  @override
  String get groupLabel => 'Grupo';

  @override
  String get rideWithOthersLabel => 'Rodar en grupo';

  @override
  String get joinWithCodeLabel => 'Unirse con código';

  @override
  String get startGroupRideLabel => 'Iniciar rodada en grupo';

  @override
  String get joinRideLabel => 'Unirse a la rodada';

  @override
  String get editRouteLabel => 'Editar ruta';

  @override
  String get recordRouteLabel => 'Grabar ruta';

  @override
  String get trySimulatedRideLabel => 'Probar ruta simulada';

  @override
  String rejoinRideLabel(String code) {
    return 'Volver a la rodada $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Cargar ruta planificada';

  @override
  String get viewRideAndExportsLabel => 'Ver ruta y exportar';

  @override
  String get shareRideDiagnosticsLabel => 'Compartir diagnóstico';

  @override
  String get retryRestoreLabel => 'Reintentar restauración';

  @override
  String get keepCodeForNextTime => 'Guardar este código para la próxima';

  @override
  String get forgetSavedCode => 'Olvidar código guardado';

  @override
  String get updateAppLabel => 'Actualizar Tail End Charlie';

  @override
  String get tryAgainLabel => 'Intentar de nuevo';

  @override
  String get scanInvitationTooltip => 'Escanear código de invitación';

  @override
  String get pasteRideCodeTooltip => 'Pegar código de rodada';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Reportar';

  @override
  String get tellGroupLabel => 'Al grupo';

  @override
  String get leaveLabel => 'Salir';

  @override
  String get rainLockLabel => 'Bloqueo lluvia';

  @override
  String get followMeLabel => 'Centrar';

  @override
  String get settingsSectionYou => 'Tú';

  @override
  String get setUpRiderProfile => 'Configurar perfil de piloto';

  @override
  String get settingsSectionLanguage => 'Idioma';

  @override
  String get languagePickerTitle => 'Idioma de la app';

  @override
  String get languageSearchHint => 'Buscar idiomas';

  @override
  String get languageSystemSubtitle => 'Sigue el idioma del teléfono';

  @override
  String get settingsSectionRidingScreen => 'Pantalla en ruta';

  @override
  String get ridingDisplaySizeLabel => 'Tamaño en pantalla';

  @override
  String get ridingDisplaySizeNote =>
      'Flechas, indicaciones y distancias más grandes.';

  @override
  String get showMappedSpeedLimit => 'Mostrar límite de velocidad';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Límites del mapa en unidades locales. Las señales viales siempre aplican.';

  @override
  String get zoomMapWithSpeed => 'Zoom automático según velocidad';

  @override
  String get showRouteTimeAndDistance => 'Mostrar tiempo y distancia';

  @override
  String get showGroupMiniMap => 'Mostrar minimapa del grupo';

  @override
  String get useRoleDefault => 'Usar predeterminado de mi rol';

  @override
  String get settingsSectionSpokenGuidance => 'Guía por voz';

  @override
  String get speakTurnInstructions => 'Leer indicaciones de giro';

  @override
  String get settingsSectionHelmetHandlebar => 'Casco y manubrio';

  @override
  String get handlebarControllerLabel => 'Control de manubrio';

  @override
  String get duckBackgroundMusic => 'Bajar música durante avisos';

  @override
  String get headsetWakeTone => 'Tono de activación (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usar audio de llamada para avisos';

  @override
  String get testHelmetAudio => 'Probar audio del casco';

  @override
  String get playingHelmetAudioCheck => 'Reproduciendo prueba de audio…';

  @override
  String get settingsSectionSafetyRecording =>
      'Seguridad y grabación automática';

  @override
  String get crashDetectionTitle => 'Detección de caídas';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Grabar automáticamente rutas de más de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapas sin conexión';

  @override
  String get regionalOfflinePacks => 'Paquetes regionales sin conexión';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Elige las regiones que querrás al lanzamiento.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Apariencia';

  @override
  String get daytimeMapLabel => 'Mapa de día';

  @override
  String get mapLayersTitle => 'Capas del mapa';

  @override
  String get mapLayersSubtitle => 'Capas opcionales visibles en el mapa';

  @override
  String get settingsSectionDistanceUnits => 'Unidades de distancia';

  @override
  String get useAutomaticUnits => 'Usar unidades automáticas';

  @override
  String get settingsSectionHeatmap => 'Mapa de calor global';

  @override
  String get settingsSectionAbout => 'Acerca de';

  @override
  String get privacyPolicyLabel => 'Política de privacidad';

  @override
  String get termsOfUseLabel => 'Términos de uso';

  @override
  String get betaSupportLabel => 'Soporte de la beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomía de la moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomía habitual ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Aviso de reserva ($unit)';
  }

  @override
  String get clearTankRange => 'Borrar autonomía';

  @override
  String get roadQualityPreference => 'Preferencia de caminos';

  @override
  String get stayOnMainUrbanRoads => 'Usar avenidas principales en ciudad';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evitar callejones y atajos residenciales angostos';

  @override
  String roadRulesForCountry(String country) {
    return 'Reglas viales · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Cruces de frontera · $count países';
  }

  @override
  String get driveOnLeft => 'Conducción por la izquierda';

  @override
  String get driveOnRight => 'Conducción por la derecha';

  @override
  String get camerasProhibited => 'Radares y alertas prohibidos';

  @override
  String get fixedCamerasOnly => 'Solo radares fijos';

  @override
  String get cameraAlertsAllowed => 'Alertas permitidas';

  @override
  String get noGeneralToll => 'Sin peaje general';

  @override
  String get checkLocalTolls => 'Revisar peajes locales';

  @override
  String get checkLocalFuelGrade => 'Revisar combustible local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Herramientas extra de planificación. Rodar en grupo siempre es gratis.';

  @override
  String get tecProAlwaysFree =>
      'Siempre gratis para cada motociclista y grupo. Unirse, alertas de seguridad, relevos, navegación individual y lugares públicos nunca requieren Pro.';

  @override
  String get tecProOpenBeta =>
      'Todas las funciones están abiertas en la beta pública. Los planes Pro se activarán en el lanzamiento oficial.';

  @override
  String get tecProFreeAndPro => 'Gratis y Pro';

  @override
  String get tecProPlans => 'Planes';

  @override
  String get tecProAvailableAtLaunch => 'Disponible en el lanzamiento';

  @override
  String get tecProRestorePurchases => 'Restaurar compras';

  @override
  String get tecProRestoring => 'Restaurando…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuar con $plan';
  }

  @override
  String get routeStyleDirect => 'Directa';

  @override
  String get routeStyleFlowing => 'Fluida';

  @override
  String get routeStyleTwisty => 'Curvas';

  @override
  String get routeStyleVeryTwisty => 'Muy sinuosa';

  @override
  String get navigateOrExportTitle => 'Navegar o exportar';

  @override
  String get plannedFuelStopsTitle => 'Paradas de combustible';

  @override
  String get addFuelStopsToRoute => 'Agregar paradas de combustible';

  @override
  String get contingencyBackupLabel => 'Parada de respaldo';

  @override
  String get saveOnFuelStrategy => 'Ahorrar combustible';

  @override
  String get balancedFuelStrategy => 'Equilibrada';

  @override
  String get minDetourStrategy => 'Mínimo desvío';

  @override
  String get navTurnLeft => 'Gira a la izquierda';

  @override
  String get navTurnRight => 'Gira a la derecha';

  @override
  String get navSlightLeft => 'Gira leve a la izquierda';

  @override
  String get navSlightRight => 'Gira leve a la derecha';

  @override
  String get navSharpLeft => 'Giro cerrado a la izquierda';

  @override
  String get navSharpRight => 'Giro cerrado a la derecha';

  @override
  String get navMakeUTurn => 'Da vuelta en U';

  @override
  String get navContinueStraight => 'Sigue derecho';

  @override
  String get navKeepLeft => 'Mantente a la izquierda';

  @override
  String get navKeepRight => 'Mantente a la derecha';

  @override
  String get navArriveDestination => 'Llegaste al destino';

  @override
  String navRoundaboutExit(String exit) {
    return 'En la glorieta, toma la salida $exit';
  }
}
