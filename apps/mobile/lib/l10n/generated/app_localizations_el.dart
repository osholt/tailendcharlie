// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class AppLocalizationsEl extends AppLocalizations {
  AppLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Μενού';

  @override
  String get settingsTitle => 'Ρυθμίσεις';

  @override
  String get doneLabel => 'Τέλος';

  @override
  String get cancelLabel => 'Ακύρωση';

  @override
  String get saveLabel => 'Αποθήκευση';

  @override
  String get backLabel => 'Πίσω';

  @override
  String get openLabel => 'Άνοιγμα';

  @override
  String get loadLabel => 'Φόρτωση';

  @override
  String get retryLabel => 'Επανάληψη';

  @override
  String get dismissLabel => 'Κλείσιμο';

  @override
  String get offLabel => 'Ανενεργό';

  @override
  String get systemDefaultLabel => 'Γλώσσα συστήματος';

  @override
  String get groupLabel => 'Ομάδα';

  @override
  String get rideWithOthersLabel => 'Ομαδική βόλτα';

  @override
  String get joinWithCodeLabel => 'Συμμετοχή με κωδικό';

  @override
  String get startGroupRideLabel => 'Έναρξη ομαδικής βόλτας';

  @override
  String get joinRideLabel => 'Συμμετοχή';

  @override
  String get editRouteLabel => 'Επεξεργασία διαδρομής';

  @override
  String get recordRouteLabel => 'Καταγραφή διαδρομής';

  @override
  String get trySimulatedRideLabel => 'Δοκιμή προσομοίωσης';

  @override
  String rejoinRideLabel(String code) {
    return 'Επιστροφή στη βόλτα $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Φόρτωση σχεδιασμένης διαδρομής';

  @override
  String get viewRideAndExportsLabel => 'Προβολή και εξαγωγή';

  @override
  String get shareRideDiagnosticsLabel => 'Κοινοποίηση διαγνωστικών';

  @override
  String get retryRestoreLabel => 'Επανάληψη επαναφοράς';

  @override
  String get keepCodeForNextTime => 'Διατήρηση κωδικού για την επόμενη φορά';

  @override
  String get forgetSavedCode => 'Διαγραφή αποθηκευμένου κωδικού';

  @override
  String get updateAppLabel => 'Ενημέρωση Tail End Charlie';

  @override
  String get tryAgainLabel => 'Δοκιμάστε ξανά';

  @override
  String get scanInvitationTooltip => 'Σάρωση κωδικού πρόσκλησης';

  @override
  String get pasteRideCodeTooltip => 'Επικόλληση κωδικού';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Αναφορά';

  @override
  String get tellGroupLabel => 'Στην ομάδα';

  @override
  String get leaveLabel => 'Έξοδος';

  @override
  String get rainLockLabel => 'Κλείδωμα βροχής';

  @override
  String get followMeLabel => 'Κεντράρισμα';

  @override
  String get settingsSectionYou => 'Προφίλ';

  @override
  String get setUpRiderProfile => 'Ρύθμιση προφίλ αναβάτη';

  @override
  String get settingsSectionLanguage => 'Γλώσσα';

  @override
  String get languagePickerTitle => 'Γλώσσα εφαρμογής';

  @override
  String get languageSearchHint => 'Αναζήτηση γλωσσών';

  @override
  String get languageSystemSubtitle => 'Ακολουθεί τη γλώσσα του τηλεφώνου';

  @override
  String get settingsSectionRidingScreen => 'Οθόνη οδήγησης';

  @override
  String get ridingDisplaySizeLabel => 'Μέγεθος προβολής οδήγησης';

  @override
  String get ridingDisplaySizeNote =>
      'Μεγαλύτερα βέλη στροφών, οδηγίες και αποστάσεις.';

  @override
  String get showMappedSpeedLimit => 'Εμφάνιση ορίου ταχύτητας';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Όρια χάρτη σε τοπικές μονάδες. Οι πινακίδες ισχύουν πάντα.';

  @override
  String get zoomMapWithSpeed => 'Ζουμ χάρτη ανάλογα με την ταχύτητα';

  @override
  String get showRouteTimeAndDistance => 'Εμφάνιση χρόνου και απόστασης';

  @override
  String get showGroupMiniMap => 'Εμφάνιση μίνι χάρτη ομάδας';

  @override
  String get useRoleDefault => 'Προεπιλογή για τον ρόλο μου';

  @override
  String get settingsSectionSpokenGuidance => 'Φωνητική καθοδήγηση';

  @override
  String get speakTurnInstructions => 'Εκφώνηση οδηγιών στροφής';

  @override
  String get settingsSectionHelmetHandlebar => 'Κράνος & τιμόνι';

  @override
  String get handlebarControllerLabel => 'Χειριστήριο τιμονιού';

  @override
  String get duckBackgroundMusic => 'Χαμήλωμα μουσικής κατά τις οδηγίες';

  @override
  String get headsetWakeTone =>
      'Τόνος αφύπνισης ενδοεπικοινωνίας (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Χρήση ήχου κλήσης για οδηγίες';

  @override
  String get testHelmetAudio => 'Δοκιμή ήχου κράνους';

  @override
  String get playingHelmetAudioCheck => 'Αναπαραγωγή δοκιμής ήχου…';

  @override
  String get settingsSectionSafetyRecording => 'Ασφάλεια & αυτόματη καταγραφή';

  @override
  String get crashDetectionTitle => 'Ανίχνευση πτώσης';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Αυτόματη καταγραφή άνω των $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Χάρτες εκτός σύνδεσης';

  @override
  String get regionalOfflinePacks => 'Περιφερειακά πακέτα χαρτών';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Επιλέξτε τις περιοχές που θέλετε στην κυκλοφορία.';

  @override
  String get settingsSectionMap => 'Χάρτης';

  @override
  String get mapAppearanceLabel => 'Εμφάνιση';

  @override
  String get daytimeMapLabel => 'Χάρτης ημέρας';

  @override
  String get mapLayersTitle => 'Επίπεδα χάρτη';

  @override
  String get mapLayersSubtitle => 'Προαιρετικά επίπεδα στον χάρτη';

  @override
  String get settingsSectionDistanceUnits => 'Μονάδες απόστασης';

  @override
  String get useAutomaticUnits => 'Χρήση αυτόματων μονάδων';

  @override
  String get settingsSectionHeatmap => 'Παγκόσμιος χάρτης δημοτικότητας';

  @override
  String get settingsSectionAbout => 'Σχετικά';

  @override
  String get privacyPolicyLabel => 'Πολιτική απορρήτου';

  @override
  String get termsOfUseLabel => 'Όροι χρήσης';

  @override
  String get betaSupportLabel => 'Υποστήριξη beta';

  @override
  String get bikeFuelRangeTitle => 'Αυτονομία μοτοσικλέτας';

  @override
  String customTypicalRange(String unit) {
    return 'Τυπική αυτονομία ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Όριο ρεζέρβας ($unit)';
  }

  @override
  String get clearTankRange => 'Εκκαθάριση αυτονομίας';

  @override
  String get roadQualityPreference => 'Προτίμηση δρόμων';

  @override
  String get stayOnMainUrbanRoads => 'Παραμονή σε κύριους δρόμους στις πόλεις';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Αποφυγή στενών δρόμων και παραδρόμων';

  @override
  String roadRulesForCountry(String country) {
    return 'Κανόνες κυκλοφορίας · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Σύνορα · $count χώρες';
  }

  @override
  String get driveOnLeft => 'Οδήγηση αριστερά';

  @override
  String get driveOnRight => 'Οδήγηση δεξιά';

  @override
  String get camerasProhibited => 'Απαγορεύονται ειδοποιήσεις καμερών';

  @override
  String get fixedCamerasOnly => 'Μόνο σταθερές κάμερες';

  @override
  String get cameraAlertsAllowed => 'Επιτρέπονται ειδοποιήσεις';

  @override
  String get noGeneralToll => 'Χωρίς γενικά διόδια';

  @override
  String get checkLocalTolls => 'Ελέγξτε τα τοπικά διόδια';

  @override
  String get checkLocalFuelGrade => 'Ελέγξτε το τοπικό καύσιμο';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Προαιρετικά εργαλεία σχεδιασμού. Η ομαδική βόλτα παραμένει δωρεάν.';

  @override
  String get tecProAlwaysFree =>
      'Πάντα δωρεάν για κάθε αναβάτη και ομάδα. Συμμετοχή, ειδοποιήσεις ασφαλείας, σήμανση διασταυρώσεων, ατομική πλοήγηση και δημόσια σημεία δεν απαιτούν ποτέ Pro.';

  @override
  String get tecProOpenBeta =>
      'Όλες οι λειτουργίες είναι ανοιχτές στην beta. Τα πακέτα Pro θα ενεργοποιηθούν στη δημόσια κυκλοφορία.';

  @override
  String get tecProFreeAndPro => 'Δωρεάν και Pro';

  @override
  String get tecProPlans => 'Πακέτα';

  @override
  String get tecProAvailableAtLaunch => 'Διαθέσιμο στην κυκλοφορία';

  @override
  String get tecProRestorePurchases => 'Επαναφορά αγορών';

  @override
  String get tecProRestoring => 'Επαναφορά…';

  @override
  String tecProContinueWith(String plan) {
    return 'Συνέχεια με $plan';
  }

  @override
  String get routeStyleDirect => 'Απευθείας';

  @override
  String get routeStyleFlowing => 'Ομαλή';

  @override
  String get routeStyleTwisty => 'Στροφές';

  @override
  String get routeStyleVeryTwisty => 'Πολλές στροφές';

  @override
  String get navigateOrExportTitle => 'Πλοήγηση ή εξαγωγή';

  @override
  String get plannedFuelStopsTitle => 'Σχεδιασμένες στάσεις καυσίμου';

  @override
  String get addFuelStopsToRoute => 'Προσθήκη πρατηρίων στη διαδρομή';

  @override
  String get contingencyBackupLabel => 'Εφεδρική στάση';

  @override
  String get saveOnFuelStrategy => 'Εξοικονόμηση καυσίμου';

  @override
  String get balancedFuelStrategy => 'Ισορροπημένη';

  @override
  String get minDetourStrategy => 'Ελάχιστη παράκαμψη';

  @override
  String get navTurnLeft => 'Στρίψτε αριστερά';

  @override
  String get navTurnRight => 'Στρίψτε δεξιά';

  @override
  String get navSlightLeft => 'Μείνετε ελαφρώς αριστερά';

  @override
  String get navSlightRight => 'Μείνετε ελαφρώς δεξιά';

  @override
  String get navSharpLeft => 'Κλειστή στροφή αριστερά';

  @override
  String get navSharpRight => 'Κλειστή στροφή δεξιά';

  @override
  String get navMakeUTurn => 'Κάντε αναστροφή';

  @override
  String get navContinueStraight => 'Συνεχίστε ευθεία';

  @override
  String get navKeepLeft => 'Μείνετε αριστερά';

  @override
  String get navKeepRight => 'Μείνετε δεξιά';

  @override
  String get navArriveDestination => 'Φτάσατε στον προορισμό';

  @override
  String navRoundaboutExit(String exit) {
    return 'Στον κυκλικό κόμβο πάρτε την έξοδο $exit';
  }
}
