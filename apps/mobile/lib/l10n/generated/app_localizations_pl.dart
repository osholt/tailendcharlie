// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String get doneLabel => 'Gotowe';

  @override
  String get cancelLabel => 'Anuluj';

  @override
  String get saveLabel => 'Zapisz';

  @override
  String get backLabel => 'Wstecz';

  @override
  String get openLabel => 'Otwórz';

  @override
  String get loadLabel => 'Wczytaj';

  @override
  String get retryLabel => 'Ponów';

  @override
  String get dismissLabel => 'Zamknij';

  @override
  String get offLabel => 'Wył.';

  @override
  String get systemDefaultLabel => 'Język systemu';

  @override
  String get groupLabel => 'Grupa';

  @override
  String get rideWithOthersLabel => 'Jazda w grupie';

  @override
  String get joinWithCodeLabel => 'Dołącz kodem';

  @override
  String get startGroupRideLabel => 'Rozpocznij jazdę grupową';

  @override
  String get joinRideLabel => 'Dołącz do przejazdu';

  @override
  String get editRouteLabel => 'Edytuj trasę';

  @override
  String get recordRouteLabel => 'Nagraj trasę';

  @override
  String get trySimulatedRideLabel => 'Wypróbuj jazdę próbną';

  @override
  String rejoinRideLabel(String code) {
    return 'Wróć do przejazdu $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Wczytaj zaplanowaną trasę';

  @override
  String get viewRideAndExportsLabel => 'Zobacz trasę i eksport';

  @override
  String get shareRideDiagnosticsLabel => 'Udostępnij diagnostykę';

  @override
  String get retryRestoreLabel => 'Ponów przywracanie';

  @override
  String get keepCodeForNextTime => 'Zapamiętaj ten kod na następny raz';

  @override
  String get forgetSavedCode => 'Zapomnij zapisany kod';

  @override
  String get updateAppLabel => 'Zaktualizuj Tail End Charlie';

  @override
  String get tryAgainLabel => 'Spróbuj ponownie';

  @override
  String get scanInvitationTooltip => 'Zeskanuj kod zaproszenia';

  @override
  String get pasteRideCodeTooltip => 'Wklej kod przejazdu';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Zgłoś';

  @override
  String get tellGroupLabel => 'Do grupy';

  @override
  String get leaveLabel => 'Opuść';

  @override
  String get rainLockLabel => 'Blokada deszczu';

  @override
  String get followMeLabel => 'Wyśrodkuj';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Ustaw profil motocyklisty';

  @override
  String get settingsSectionLanguage => 'Język';

  @override
  String get languagePickerTitle => 'Język aplikacji';

  @override
  String get languageSearchHint => 'Szukaj języków';

  @override
  String get languageSystemSubtitle => 'Zgodny z językiem telefonu';

  @override
  String get settingsSectionRidingScreen => 'Ekran jazdy';

  @override
  String get ridingDisplaySizeLabel => 'Rozmiar widoku podczas jazdy';

  @override
  String get ridingDisplaySizeNote =>
      'Większe strzałki skrętu, wskazówki i odległości.';

  @override
  String get showMappedSpeedLimit => 'Pokaż ograniczenie prędkości';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Limity z mapy w lokalnych jednostkach. Znaki drogowe zawsze mają pierwszeństwo.';

  @override
  String get zoomMapWithSpeed => 'Dostosuj zoom mapy do prędkości';

  @override
  String get showRouteTimeAndDistance => 'Pokaż czas i dystans trasy';

  @override
  String get showGroupMiniMap => 'Pokaż minimapę grupy';

  @override
  String get useRoleDefault => 'Użyj domyślnych ustawień roli';

  @override
  String get settingsSectionSpokenGuidance => 'Komunikaty głosowe';

  @override
  String get speakTurnInstructions => 'Czytaj wskazówki nawigacji';

  @override
  String get settingsSectionHelmetHandlebar => 'Kask i kierownica';

  @override
  String get handlebarControllerLabel => 'Kontroler na kierownicę';

  @override
  String get duckBackgroundMusic => 'Ścisz muzykę podczas komunikatów';

  @override
  String get headsetWakeTone => 'Ton wybudzania interkomu (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Użyj kanału połączeń do komunikatów';

  @override
  String get testHelmetAudio => 'Testuj dźwięk w kasku';

  @override
  String get playingHelmetAudioCheck => 'Odtwarzanie testu dźwięku…';

  @override
  String get settingsSectionSafetyRecording => 'Bezpieczeństwo i autozapis';

  @override
  String get crashDetectionTitle => 'Wykrywanie upadku';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Automatycznie nagrywaj trasy powyżej $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Mapy turystyczne offline';

  @override
  String get regionalOfflinePacks => 'Regionalne pakiety offline';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Wybierz regiony, które chcesz w dniu premiery.';

  @override
  String get settingsSectionMap => 'Mapa';

  @override
  String get mapAppearanceLabel => 'Wygląd';

  @override
  String get daytimeMapLabel => 'Mapa dzienna';

  @override
  String get mapLayersTitle => 'Warstwy mapy';

  @override
  String get mapLayersSubtitle => 'Opcjonalne warstwy wyświetlane na mapie';

  @override
  String get settingsSectionDistanceUnits => 'Jednostki odległości';

  @override
  String get useAutomaticUnits => 'Użyj jednostek automatycznych';

  @override
  String get settingsSectionHeatmap => 'Globalna mapa popularności';

  @override
  String get settingsSectionAbout => 'O aplikacji';

  @override
  String get privacyPolicyLabel => 'Polityka prywatności';

  @override
  String get termsOfUseLabel => 'Warunki użytkowania';

  @override
  String get betaSupportLabel => 'Wsparcie bety';

  @override
  String get bikeFuelRangeTitle => 'Zasięg na zbiorniku';

  @override
  String customTypicalRange(String unit) {
    return 'Własny zasięg ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Próg rezerwy ($unit)';
  }

  @override
  String get clearTankRange => 'Wyczyść zasięg';

  @override
  String get roadQualityPreference => 'Preferencje dróg';

  @override
  String get stayOnMainUrbanRoads => 'Trzymaj się głównych dróg w miastach';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Unikaj wąskich osiedlowych skrótów i zaułków';

  @override
  String roadRulesForCountry(String country) {
    return 'Przepisy drogowe · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Przekroczenia granic · $count kraje';
  }

  @override
  String get driveOnLeft => 'Ruch lewostronny';

  @override
  String get driveOnRight => 'Ruch prawostronny';

  @override
  String get camerasProhibited => 'Ostrzeżenia o fotoradarach zakazane';

  @override
  String get fixedCamerasOnly => 'Tylko fotoradary stacjonarne';

  @override
  String get cameraAlertsAllowed => 'Ostrzeżenia dozwolone';

  @override
  String get noGeneralToll => 'Brak ogólnych opłat';

  @override
  String get checkLocalTolls => 'Sprawdź lokalne opłaty';

  @override
  String get checkLocalFuelGrade => 'Sprawdź lokalne paliwo';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Dodatkowe narzędzia planowania. Jazda w grupie pozostaje bezpłatna.';

  @override
  String get tecProAlwaysFree =>
      'Zawsze za darmo dla każdego motocyklisty i grupy. Dołączanie, alerty bezpieczeństwa, system drop-off, nawigacja solo i miejsca publiczne nigdy nie wymagają Pro.';

  @override
  String get tecProOpenBeta =>
      'Wszystkie funkcje są odblokowane w otwartej becie. Plany Pro pojawią się przy premierze.';

  @override
  String get tecProFreeAndPro => 'Darmowy i Pro';

  @override
  String get tecProPlans => 'Plany';

  @override
  String get tecProAvailableAtLaunch => 'Dostępne w dniu premiery';

  @override
  String get tecProRestorePurchases => 'Przywróć zakupy';

  @override
  String get tecProRestoring => 'Przywracanie…';

  @override
  String tecProContinueWith(String plan) {
    return 'Kontynuuj z $plan';
  }

  @override
  String get routeStyleDirect => 'Najszybsza';

  @override
  String get routeStyleFlowing => 'Płynna';

  @override
  String get routeStyleTwisty => 'Kręta';

  @override
  String get routeStyleVeryTwisty => 'Bardzo kręta';

  @override
  String get navigateOrExportTitle => 'Nawiguj lub eksportuj';

  @override
  String get plannedFuelStopsTitle => 'Planowane tankowania';

  @override
  String get addFuelStopsToRoute => 'Dodaj stacje paliw do trasy';

  @override
  String get contingencyBackupLabel => 'Stacja zapasowa';

  @override
  String get saveOnFuelStrategy => 'Taniej na paliwie';

  @override
  String get balancedFuelStrategy => 'Zbalansowana';

  @override
  String get minDetourStrategy => 'Minimalny objazd';

  @override
  String get navTurnLeft => 'Skręć w lewo';

  @override
  String get navTurnRight => 'Skręć w prawo';

  @override
  String get navSlightLeft => 'Trzymaj się lekko w lewo';

  @override
  String get navSlightRight => 'Trzymaj się lekko w prawo';

  @override
  String get navSharpLeft => 'Ostry skręt w lewo';

  @override
  String get navSharpRight => 'Ostry skręt w prawo';

  @override
  String get navMakeUTurn => 'Zawróć';

  @override
  String get navContinueStraight => 'Jedź prosto';

  @override
  String get navKeepLeft => 'Trzymaj się lewej strony';

  @override
  String get navKeepRight => 'Trzymaj się prawej strony';

  @override
  String get navArriveDestination => 'Dotarłeś do celu';

  @override
  String navRoundaboutExit(String exit) {
    return 'Na rondzie wybierz zjazd $exit';
  }
}
