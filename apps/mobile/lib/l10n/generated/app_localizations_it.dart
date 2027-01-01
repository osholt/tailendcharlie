// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get doneLabel => 'Fine';

  @override
  String get cancelLabel => 'Annulla';

  @override
  String get saveLabel => 'Salva';

  @override
  String get backLabel => 'Indietro';

  @override
  String get openLabel => 'Apri';

  @override
  String get loadLabel => 'Carica';

  @override
  String get retryLabel => 'Riprova';

  @override
  String get dismissLabel => 'Chiudi';

  @override
  String get offLabel => 'Spento';

  @override
  String get systemDefaultLabel => 'Lingua di sistema';

  @override
  String get groupLabel => 'Gruppo';

  @override
  String get rideWithOthersLabel => 'Giro in gruppo';

  @override
  String get joinWithCodeLabel => 'Unisciti con codice';

  @override
  String get startGroupRideLabel => 'Avvia giro di gruppo';

  @override
  String get joinRideLabel => 'Unisciti al giro';

  @override
  String get editRouteLabel => 'Modifica percorso';

  @override
  String get recordRouteLabel => 'Registra percorso';

  @override
  String get trySimulatedRideLabel => 'Prova giro simulato';

  @override
  String rejoinRideLabel(String code) {
    return 'Torna al giro $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Richiama percorso salvato';

  @override
  String get viewRideAndExportsLabel => 'Vedi giro ed esporta';

  @override
  String get shareRideDiagnosticsLabel => 'Condividi diagnostica';

  @override
  String get retryRestoreLabel => 'Riprova ripristino';

  @override
  String get keepCodeForNextTime =>
      'Ricorda questo codice per la prossima volta';

  @override
  String get forgetSavedCode => 'Dimentica codice salvato';

  @override
  String get updateAppLabel => 'Aggiorna Tail End Charlie';

  @override
  String get tryAgainLabel => 'Riprova';

  @override
  String get scanInvitationTooltip => 'Scansiona codice invito';

  @override
  String get pasteRideCodeTooltip => 'Incolla codice giro';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Segnala';

  @override
  String get tellGroupLabel => 'Al gruppo';

  @override
  String get leaveLabel => 'Esci';

  @override
  String get rainLockLabel => 'Blocco pioggia';

  @override
  String get followMeLabel => 'Centra';

  @override
  String get settingsSectionYou => 'Profilo';

  @override
  String get setUpRiderProfile => 'Configura profilo motociclista';

  @override
  String get settingsSectionLanguage => 'Lingua';

  @override
  String get languagePickerTitle => 'Lingua dell\'app';

  @override
  String get languageSearchHint => 'Cerca lingua';

  @override
  String get languageSystemSubtitle => 'Segue la lingua del telefono';

  @override
  String get settingsSectionRidingScreen => 'Schermata di guida';

  @override
  String get ridingDisplaySizeLabel => 'Dimensione in marcia';

  @override
  String get ridingDisplaySizeNote =>
      'Frecce di svolta, indicazioni e distanze più grandi.';

  @override
  String get showMappedSpeedLimit => 'Mostra limite di velocità';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limiti da mappa in unità locali. I cartelli stradali prevalgono sempre.';

  @override
  String get zoomMapWithSpeed => 'Zoom mappa in base alla velocità';

  @override
  String get showRouteTimeAndDistance => 'Mostra tempo e distanza residui';

  @override
  String get showGroupMiniMap => 'Mostra mini-mappa del gruppo';

  @override
  String get useRoleDefault => 'Usa predefinito per il mio ruolo';

  @override
  String get settingsSectionSpokenGuidance => 'Guida vocale';

  @override
  String get speakTurnInstructions => 'Pronuncia indicazioni di svolta';

  @override
  String get settingsSectionHelmetHandlebar => 'Casco e manubrio';

  @override
  String get handlebarControllerLabel => 'Comandi al manubrio';

  @override
  String get duckBackgroundMusic => 'Abbassa la musica durante gli avvisi';

  @override
  String get headsetWakeTone => 'Tono di risveglio interfono (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Usa audio chiamata per gli avvisi';

  @override
  String get testHelmetAudio => 'Testa audio nel casco';

  @override
  String get playingHelmetAudioCheck => 'Test audio del casco in corso…';

  @override
  String get settingsSectionSafetyRecording =>
      'Sicurezza e registrazione automatica';

  @override
  String get crashDetectionTitle => 'Rilevamento caduta';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Registra automaticamente giri oltre $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mappe offline da turismo';

  @override
  String get regionalOfflinePacks => 'Pacchetti regionali offline';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Scegli le regioni che vuoi al lancio.';

  @override
  String get settingsSectionMap => 'Mappa';

  @override
  String get mapAppearanceLabel => 'Aspetto';

  @override
  String get daytimeMapLabel => 'Mappa diurna';

  @override
  String get mapLayersTitle => 'Livelli mappa';

  @override
  String get mapLayersSubtitle => 'Livelli opzionali visibili sulla mappa';

  @override
  String get settingsSectionDistanceUnits => 'Unità di distanza';

  @override
  String get useAutomaticUnits => 'Usa unità automatiche';

  @override
  String get settingsSectionHeatmap => 'Mappa di calore globale';

  @override
  String get settingsSectionAbout => 'Informazioni';

  @override
  String get privacyPolicyLabel => 'Informativa sulla privacy';

  @override
  String get termsOfUseLabel => 'Termini di utilizzo';

  @override
  String get betaSupportLabel => 'Supporto beta';

  @override
  String get bikeFuelRangeTitle => 'Autonomia della moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomia tipica ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Soglia riserva ($unit)';
  }

  @override
  String get clearTankRange => 'Cancella autonomia';

  @override
  String get roadQualityPreference => 'Tipo di strade';

  @override
  String get stayOnMainUrbanRoads => 'Resta sulle strade principali in città';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Evita vicoli e scorciatoie residenziali strette';

  @override
  String roadRulesForCountry(String country) {
    return 'Norme stradali · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Valichi di frontiera · $count paesi';
  }

  @override
  String get driveOnLeft => 'Guida a sinistra';

  @override
  String get driveOnRight => 'Guida a destra';

  @override
  String get camerasProhibited => 'Autovelox e avvisi vietati';

  @override
  String get fixedCamerasOnly => 'Solo autovelox fissi';

  @override
  String get cameraAlertsAllowed => 'Avvisi consentiti';

  @override
  String get noGeneralToll => 'Nessun pedaggio generale';

  @override
  String get checkLocalTolls => 'Controlla i pedaggi locali';

  @override
  String get checkLocalFuelGrade => 'Controlla il carburante locale';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Strumenti extra di pianificazione. Il giro in gruppo resta gratuito.';

  @override
  String get tecProAlwaysFree =>
      'Sempre gratis per ogni motociclista e gruppo. Unirsi, avvisi di sicurezza, staffette agli incroci, navigazione singola e luoghi pubblici non richiedono mai Pro.';

  @override
  String get tecProOpenBeta =>
      'Tutte le funzioni sono sbloccate durante la beta aperta. I piani Pro arriveranno al lancio pubblico.';

  @override
  String get tecProFreeAndPro => 'Gratis e Pro';

  @override
  String get tecProPlans => 'Piani';

  @override
  String get tecProAvailableAtLaunch => 'Disponibile al lancio pubblico';

  @override
  String get tecProRestorePurchases => 'Ripristina acquisti';

  @override
  String get tecProRestoring => 'Ripristino…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continua con $plan';
  }

  @override
  String get routeStyleDirect => 'Diretto';

  @override
  String get routeStyleFlowing => 'Scorrevole';

  @override
  String get routeStyleTwisty => 'Tutte curve';

  @override
  String get routeStyleVeryTwisty => 'Curve estreme';

  @override
  String get navigateOrExportTitle => 'Naviga o esporta';

  @override
  String get plannedFuelStopsTitle => 'Soste rifornimento pianificate';

  @override
  String get addFuelStopsToRoute => 'Aggiungi soste carburante al percorso';

  @override
  String get contingencyBackupLabel => 'Sosta di riserva';

  @override
  String get saveOnFuelStrategy => 'Risparmia carburante';

  @override
  String get balancedFuelStrategy => 'Equilibrata';

  @override
  String get minDetourStrategy => 'Deviazione minima';

  @override
  String get navTurnLeft => 'Svolta a sinistra';

  @override
  String get navTurnRight => 'Svolta a destra';

  @override
  String get navSlightLeft => 'Tieni leggermente la sinistra';

  @override
  String get navSlightRight => 'Tieni leggermente la destra';

  @override
  String get navSharpLeft => 'Svolta stretta a sinistra';

  @override
  String get navSharpRight => 'Svolta stretta a destra';

  @override
  String get navMakeUTurn => 'Fai inversione a U';

  @override
  String get navContinueStraight => 'Prosegui dritto';

  @override
  String get navKeepLeft => 'Mantieni la sinistra';

  @override
  String get navKeepRight => 'Mantieni la destra';

  @override
  String get navArriveDestination => 'Arrivo a destinazione';

  @override
  String navRoundaboutExit(String exit) {
    return 'Alla rotonda, prendi l\'uscita $exit';
  }
}
