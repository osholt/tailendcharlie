// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get doneLabel => 'Terminé';

  @override
  String get cancelLabel => 'Annuler';

  @override
  String get saveLabel => 'Enregistrer';

  @override
  String get backLabel => 'Retour';

  @override
  String get openLabel => 'Ouvrir';

  @override
  String get loadLabel => 'Charger';

  @override
  String get retryLabel => 'Réessayer';

  @override
  String get dismissLabel => 'Fermer';

  @override
  String get offLabel => 'Désactivé';

  @override
  String get systemDefaultLabel => 'Langue du système';

  @override
  String get groupLabel => 'Groupe';

  @override
  String get rideWithOthersLabel => 'Rouler en groupe';

  @override
  String get joinWithCodeLabel => 'Rejoindre avec un code';

  @override
  String get startGroupRideLabel => 'Créer une balade en groupe';

  @override
  String get joinRideLabel => 'Rejoindre la balade';

  @override
  String get editRouteLabel => 'Modifier l\'itinéraire';

  @override
  String get recordRouteLabel => 'Enregistrer une trace';

  @override
  String get trySimulatedRideLabel => 'Essayer une balade simulée';

  @override
  String rejoinRideLabel(String code) {
    return 'Rejoindre la balade $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Rappeler un itinéraire';

  @override
  String get viewRideAndExportsLabel => 'Voir la balade et exporter';

  @override
  String get shareRideDiagnosticsLabel => 'Partager le diagnostic';

  @override
  String get retryRestoreLabel => 'Réessayer la restauration';

  @override
  String get keepCodeForNextTime => 'Conserver ce code pour la prochaine fois';

  @override
  String get forgetSavedCode => 'Oublier le code enregistré';

  @override
  String get updateAppLabel => 'Mettre à jour Tail End Charlie';

  @override
  String get tryAgainLabel => 'Réessayer';

  @override
  String get scanInvitationTooltip => 'Scanner un code d\'invitation';

  @override
  String get pasteRideCodeTooltip => 'Coller le code de balade';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Signaler';

  @override
  String get tellGroupLabel => 'Au groupe';

  @override
  String get leaveLabel => 'Quitter';

  @override
  String get rainLockLabel => 'Verrou pluie';

  @override
  String get followMeLabel => 'Recentrer';

  @override
  String get settingsSectionYou => 'Vous';

  @override
  String get setUpRiderProfile => 'Configurer le profil motard';

  @override
  String get settingsSectionLanguage => 'Langue';

  @override
  String get languagePickerTitle => 'Langue de l\'application';

  @override
  String get languageSearchHint => 'Rechercher une langue';

  @override
  String get languageSystemSubtitle => 'Suit la langue du téléphone';

  @override
  String get settingsSectionRidingScreen => 'Écran en roulant';

  @override
  String get ridingDisplaySizeLabel => 'Taille d\'affichage en route';

  @override
  String get ridingDisplaySizeNote =>
      'Flèches, instructions et distances plus grandes.';

  @override
  String get showMappedSpeedLimit => 'Afficher la limitation de vitesse';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limites cartographiées en unités locales. La signalisation routière prime toujours.';

  @override
  String get zoomMapWithSpeed => 'Adapter le zoom à la vitesse';

  @override
  String get showRouteTimeAndDistance => 'Afficher temps et distance';

  @override
  String get showGroupMiniMap => 'Afficher la mini-carte du groupe';

  @override
  String get useRoleDefault => 'Utiliser le réglage par défaut de mon rôle';

  @override
  String get settingsSectionSpokenGuidance => 'Guidage vocal';

  @override
  String get speakTurnInstructions => 'Annoncer les changements de direction';

  @override
  String get settingsSectionHelmetHandlebar => 'Casque et guidon';

  @override
  String get handlebarControllerLabel => 'Commande au guidon';

  @override
  String get duckBackgroundMusic => 'Baisser la musique pendant les annonces';

  @override
  String get headsetWakeTone => 'Tonalité de réveil intercom (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts =>
      'Utiliser le canal appel pour les annonces';

  @override
  String get testHelmetAudio => 'Tester l\'audio du casque';

  @override
  String get playingHelmetAudioCheck => 'Test audio du casque en cours…';

  @override
  String get settingsSectionSafetyRecording =>
      'Sécurité et enregistrement auto';

  @override
  String get crashDetectionTitle => 'Détection de chute';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Enregistrer automatiquement au-delà de $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Cartes hors ligne';

  @override
  String get regionalOfflinePacks => 'Packs régionaux hors ligne';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Choisissez les régions souhaitées au lancement.';

  @override
  String get settingsSectionMap => 'Carte';

  @override
  String get mapAppearanceLabel => 'Apparence';

  @override
  String get daytimeMapLabel => 'Carte de jour';

  @override
  String get mapLayersTitle => 'Calques de la carte';

  @override
  String get mapLayersSubtitle => 'Calques optionnels affichés sur la carte';

  @override
  String get settingsSectionDistanceUnits => 'Unités de distance';

  @override
  String get useAutomaticUnits => 'Utiliser les unités automatiques';

  @override
  String get settingsSectionHeatmap => 'Carte de chaleur globale';

  @override
  String get settingsSectionAbout => 'À propos';

  @override
  String get privacyPolicyLabel => 'Politique de confidentialité';

  @override
  String get termsOfUseLabel => 'Conditions d\'utilisation';

  @override
  String get betaSupportLabel => 'Support bêta';

  @override
  String get bikeFuelRangeTitle => 'Autonomie de la moto';

  @override
  String customTypicalRange(String unit) {
    return 'Autonomie habituelle ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Seuil de réserve ($unit)';
  }

  @override
  String get clearTankRange => 'Effacer l\'autonomie';

  @override
  String get roadQualityPreference => 'Qualité des routes';

  @override
  String get stayOnMainUrbanRoads => 'Rester sur les axes principaux en ville';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Éviter les ruelles et raccourcis résidentiels étroits';

  @override
  String roadRulesForCountry(String country) {
    return 'Code de la route · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Passages frontaliers · $count pays';
  }

  @override
  String get driveOnLeft => 'Conduite à gauche';

  @override
  String get driveOnRight => 'Conduite à droite';

  @override
  String get camerasProhibited => 'Radars et alertes interdits';

  @override
  String get fixedCamerasOnly => 'Radars fixes uniquement';

  @override
  String get cameraAlertsAllowed => 'Alertes autorisées';

  @override
  String get noGeneralToll => 'Pas de péage général';

  @override
  String get checkLocalTolls => 'Vérifier les péages locaux';

  @override
  String get checkLocalFuelGrade => 'Vérifier le carburant local';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Outils de planification avancés en option. La balade en groupe reste gratuite.';

  @override
  String get tecProAlwaysFree =>
      'Toujours gratuit pour chaque motard et groupe. Rejoindre, alertes de sécurité, système tiroir, navigation solo et lieux publics ne nécessitent jamais Pro.';

  @override
  String get tecProOpenBeta =>
      'Toutes les fonctions sont débloquées pendant la bêta ouverte. Les offres Pro arriveront au lancement public.';

  @override
  String get tecProFreeAndPro => 'Gratuit et Pro';

  @override
  String get tecProPlans => 'Offres';

  @override
  String get tecProAvailableAtLaunch => 'Disponible au lancement public';

  @override
  String get tecProRestorePurchases => 'Restaurer les achats';

  @override
  String get tecProRestoring => 'Restauration…';

  @override
  String tecProContinueWith(String plan) {
    return 'Continuer avec $plan';
  }

  @override
  String get routeStyleDirect => 'Direct';

  @override
  String get routeStyleFlowing => 'Roulant';

  @override
  String get routeStyleTwisty => 'Sinueux';

  @override
  String get routeStyleVeryTwisty => 'Très sinueux';

  @override
  String get navigateOrExportTitle => 'Naviguer ou exporter';

  @override
  String get plannedFuelStopsTitle => 'Arrêts carburant planifiés';

  @override
  String get addFuelStopsToRoute => 'Ajouter les stations à l\'itinéraire';

  @override
  String get contingencyBackupLabel => 'Station de secours';

  @override
  String get saveOnFuelStrategy => 'Économiser le carburant';

  @override
  String get balancedFuelStrategy => 'Équilibré';

  @override
  String get minDetourStrategy => 'Détour minimal';

  @override
  String get navTurnLeft => 'Tournez à gauche';

  @override
  String get navTurnRight => 'Tournez à droite';

  @override
  String get navSlightLeft => 'Serrez légèrement à gauche';

  @override
  String get navSlightRight => 'Serrez légèrement à droite';

  @override
  String get navSharpLeft => 'Tournez fortement à gauche';

  @override
  String get navSharpRight => 'Tournez fortement à droite';

  @override
  String get navMakeUTurn => 'Faites demi-tour';

  @override
  String get navContinueStraight => 'Continuez tout droit';

  @override
  String get navKeepLeft => 'Restez à gauche';

  @override
  String get navKeepRight => 'Restez à droite';

  @override
  String get navArriveDestination => 'Vous êtes arrivé à destination';

  @override
  String navRoundaboutExit(String exit) {
    return 'Au rond-point, prenez la sortie $exit';
  }
}
