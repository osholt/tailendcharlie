// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menü';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get doneLabel => 'Fertig';

  @override
  String get cancelLabel => 'Abbrechen';

  @override
  String get saveLabel => 'Speichern';

  @override
  String get backLabel => 'Zurück';

  @override
  String get openLabel => 'Öffnen';

  @override
  String get loadLabel => 'Laden';

  @override
  String get retryLabel => 'Wiederholen';

  @override
  String get dismissLabel => 'Schließen';

  @override
  String get offLabel => 'Aus';

  @override
  String get systemDefaultLabel => 'Systemsprache';

  @override
  String get groupLabel => 'Gruppe';

  @override
  String get rideWithOthersLabel => 'In der Gruppe fahren';

  @override
  String get joinWithCodeLabel => 'Mit Code beitreten';

  @override
  String get startGroupRideLabel => 'Gruppenfahrt starten';

  @override
  String get joinRideLabel => 'Fahrt beitreten';

  @override
  String get editRouteLabel => 'Route bearbeiten';

  @override
  String get recordRouteLabel => 'Route aufzeichnen';

  @override
  String get trySimulatedRideLabel => 'Simulierte Fahrt testen';

  @override
  String rejoinRideLabel(String code) {
    return 'Fahrt $code wieder beitreten';
  }

  @override
  String get recallPlannedRouteTitle => 'Geplante Route laden';

  @override
  String get viewRideAndExportsLabel => 'Fahrt ansehen & exportieren';

  @override
  String get shareRideDiagnosticsLabel => 'Fahrtdiagnose teilen';

  @override
  String get retryRestoreLabel => 'Wiederherstellung wiederholen';

  @override
  String get keepCodeForNextTime => 'Code für das nächste Mal merken';

  @override
  String get forgetSavedCode => 'Gespeicherten Code löschen';

  @override
  String get updateAppLabel => 'Tail End Charlie aktualisieren';

  @override
  String get tryAgainLabel => 'Erneut versuchen';

  @override
  String get scanInvitationTooltip => 'Einladungscode scannen';

  @override
  String get pasteRideCodeTooltip => 'Fahrtcode einfügen';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Melden';

  @override
  String get tellGroupLabel => 'An Gruppe';

  @override
  String get leaveLabel => 'Verlassen';

  @override
  String get rainLockLabel => 'Regensperre';

  @override
  String get followMeLabel => 'Zentrieren';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Fahrerprofil einrichten';

  @override
  String get settingsSectionLanguage => 'Sprache';

  @override
  String get languagePickerTitle => 'App-Sprache';

  @override
  String get languageSearchHint => 'Sprachen suchen';

  @override
  String get languageSystemSubtitle => 'Folgt der Systemsprache';

  @override
  String get settingsSectionRidingScreen => 'Fahrmodus-Anzeige';

  @override
  String get ridingDisplaySizeLabel => 'Anzeigegröße beim Fahren';

  @override
  String get ridingDisplaySizeNote =>
      'Größere Abbiegepfeile, Hinweise und Entfernungen.';

  @override
  String get showMappedSpeedLimit => 'Tempolimit aus Karte anzeigen';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Kartendaten in lokalen Einheiten. Straßenschilder gelten immer.';

  @override
  String get zoomMapWithSpeed => 'Kartenzoom an Tempo anpassen';

  @override
  String get showRouteTimeAndDistance => 'Restzeit und Strecke anzeigen';

  @override
  String get showGroupMiniMap => 'Gruppen-Minikarte anzeigen';

  @override
  String get useRoleDefault => 'Standard für meine Rolle nutzen';

  @override
  String get settingsSectionSpokenGuidance => 'Sprachansagen';

  @override
  String get speakTurnInstructions => 'Abbiegehinweise vorlesen';

  @override
  String get settingsSectionHelmetHandlebar => 'Helm & Lenker';

  @override
  String get handlebarControllerLabel => 'Lenkerfernbedienung';

  @override
  String get duckBackgroundMusic => 'Musik bei Ansagen absenken';

  @override
  String get headsetWakeTone => 'Weckton für Intercom (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Anrufkanal für Ansagen nutzen';

  @override
  String get testHelmetAudio => 'Helmaudio testen';

  @override
  String get playingHelmetAudioCheck => 'Helmaudio-Test läuft…';

  @override
  String get settingsSectionSafetyRecording => 'Sicherheit & Auto-Aufzeichnung';

  @override
  String get crashDetectionTitle => 'Sturzerkennung';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Fahrten ab $distance automatisch aufzeichnen';
  }

  @override
  String get settingsSectionOfflineMaps => 'Offline-Tourenkarten';

  @override
  String get regionalOfflinePacks => 'Regionale Offline-Pakete';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Wähle deine Tourenregionen für den Start.';

  @override
  String get settingsSectionMap => 'Karte';

  @override
  String get mapAppearanceLabel => 'Darstellung';

  @override
  String get daytimeMapLabel => 'Tageskarte';

  @override
  String get mapLayersTitle => 'Kartenebenen';

  @override
  String get mapLayersSubtitle => 'Optionale Ebenen auf der Karte';

  @override
  String get settingsSectionDistanceUnits => 'Entfernungseinheiten';

  @override
  String get useAutomaticUnits => 'Automatische Einheiten nutzen';

  @override
  String get settingsSectionHeatmap => 'Globale Fahrten-Heatmap';

  @override
  String get settingsSectionAbout => 'Info';

  @override
  String get privacyPolicyLabel => 'Datenschutz';

  @override
  String get termsOfUseLabel => 'Nutzungsbedingungen';

  @override
  String get betaSupportLabel => 'Beta-Support';

  @override
  String get bikeFuelRangeTitle => 'Tankreichweite';

  @override
  String customTypicalRange(String unit) {
    return 'Eigene Reichweite ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Reservewarnung ($unit)';
  }

  @override
  String get clearTankRange => 'Reichweite löschen';

  @override
  String get roadQualityPreference => 'Straßenprofil';

  @override
  String get stayOnMainUrbanRoads => 'Innerorts auf Hauptstraßen bleiben';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Enge Nebenstraßen und Wohngebiets-Abkürzungen meiden';

  @override
  String roadRulesForCountry(String country) {
    return 'Verkehrsregeln · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Grenzübertritte · $count Länder';
  }

  @override
  String get driveOnLeft => 'Linksverkehr';

  @override
  String get driveOnRight => 'Rechtsverkehr';

  @override
  String get camerasProhibited => 'Blitzerwarnungen verboten';

  @override
  String get fixedCamerasOnly => 'Nur feste Blitzer';

  @override
  String get cameraAlertsAllowed => 'Warnungen erlaubt';

  @override
  String get noGeneralToll => 'Keine generelle Maut';

  @override
  String get checkLocalTolls => 'Lokale Maut prüfen';

  @override
  String get checkLocalFuelGrade => 'Lokalen Kraftstoff prüfen';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Optionale Planungsfunktionen für Tourenfahrer. Die Gruppenfahrt bleibt kostenlos.';

  @override
  String get tecProAlwaysFree =>
      'Immer kostenlos für Fahrer und Gruppen. Beitreten, Sicherheitswarnungen, Belgischer Kreisel, Solo-Navigation und öffentliche Orte bleiben gratis.';

  @override
  String get tecProOpenBeta =>
      'Alle Funktionen sind in der offenen Beta freigeschaltet. Pro-Tarife starten zum öffentlichen Release.';

  @override
  String get tecProFreeAndPro => 'Gratis & Pro';

  @override
  String get tecProPlans => 'Tarife';

  @override
  String get tecProAvailableAtLaunch => 'Zum Start verfügbar';

  @override
  String get tecProRestorePurchases => 'Käufe wiederherstellen';

  @override
  String get tecProRestoring => 'Wird wiederhergestellt…';

  @override
  String tecProContinueWith(String plan) {
    return 'Weiter mit $plan';
  }

  @override
  String get routeStyleDirect => 'Direkt';

  @override
  String get routeStyleFlowing => 'Flüssig';

  @override
  String get routeStyleTwisty => 'Kurvenreich';

  @override
  String get routeStyleVeryTwisty => 'Extra kurvig';

  @override
  String get navigateOrExportTitle => 'Navigieren oder exportieren';

  @override
  String get plannedFuelStopsTitle => 'Geplante Tankstopps';

  @override
  String get addFuelStopsToRoute => 'Tankstopps zur Route hinzufügen';

  @override
  String get contingencyBackupLabel => 'Ausweich-Tankstelle';

  @override
  String get saveOnFuelStrategy => 'Günstig tanken';

  @override
  String get balancedFuelStrategy => 'Ausgewogen';

  @override
  String get minDetourStrategy => 'Minimaler Umweg';

  @override
  String get navTurnLeft => 'Links abbiegen';

  @override
  String get navTurnRight => 'Rechts abbiegen';

  @override
  String get navSlightLeft => 'Halblinks abbiegen';

  @override
  String get navSlightRight => 'Halbrechts abbiegen';

  @override
  String get navSharpLeft => 'Scharf links abbiegen';

  @override
  String get navSharpRight => 'Scharf rechts abbiegen';

  @override
  String get navMakeUTurn => 'Bitte wenden';

  @override
  String get navContinueStraight => 'Geradeaus weiterfahren';

  @override
  String get navKeepLeft => 'Links halten';

  @override
  String get navKeepRight => 'Rechts halten';

  @override
  String get navArriveDestination => 'Ziel erreicht';

  @override
  String navRoundaboutExit(String exit) {
    return 'Im Kreisverkehr die Ausfahrt $exit nehmen';
  }
}
