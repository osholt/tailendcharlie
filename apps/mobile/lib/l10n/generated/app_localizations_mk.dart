// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Macedonian (`mk`).
class AppLocalizationsMk extends AppLocalizations {
  AppLocalizationsMk([String locale = 'mk']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Мени';

  @override
  String get settingsTitle => 'Поставки';

  @override
  String get doneLabel => 'Готово';

  @override
  String get cancelLabel => 'Откажи';

  @override
  String get saveLabel => 'Зачувај';

  @override
  String get backLabel => 'Назад';

  @override
  String get openLabel => 'Отвори';

  @override
  String get loadLabel => 'Вчитај';

  @override
  String get retryLabel => 'Обиди се пак';

  @override
  String get dismissLabel => 'Затвори';

  @override
  String get offLabel => 'Исклучено';

  @override
  String get systemDefaultLabel => 'Системски јазик';

  @override
  String get groupLabel => 'Група';

  @override
  String get rideWithOthersLabel => 'Возење во група';

  @override
  String get joinWithCodeLabel => 'Придружи се со код';

  @override
  String get startGroupRideLabel => 'Започни групно возење';

  @override
  String get joinRideLabel => 'Придружи се';

  @override
  String get editRouteLabel => 'Уреди рута';

  @override
  String get recordRouteLabel => 'Сними рута';

  @override
  String get trySimulatedRideLabel => 'Пробај симулација';

  @override
  String rejoinRideLabel(String code) {
    return 'Врати се на возење $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Вчитај планирана рута';

  @override
  String get viewRideAndExportsLabel => 'Преглед и извоз';

  @override
  String get shareRideDiagnosticsLabel => 'Сподели дијагностика';

  @override
  String get retryRestoreLabel => 'Повтори враќање';

  @override
  String get keepCodeForNextTime => 'Зачувај го кодот за следниот пат';

  @override
  String get forgetSavedCode => 'Заборави зачуван код';

  @override
  String get updateAppLabel => 'Ажурирај Tail End Charlie';

  @override
  String get tryAgainLabel => 'Обиди се повторно';

  @override
  String get scanInvitationTooltip => 'Скенирај код за покана';

  @override
  String get pasteRideCodeTooltip => 'Залепи код за возење';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Пријави';

  @override
  String get tellGroupLabel => 'До групата';

  @override
  String get leaveLabel => 'Напушти';

  @override
  String get rainLockLabel => 'Заклучување за дожд';

  @override
  String get followMeLabel => 'Следи ме';

  @override
  String get settingsSectionYou => 'Профил';

  @override
  String get setUpRiderProfile => 'Постави профил на возач';

  @override
  String get settingsSectionLanguage => 'Јазик';

  @override
  String get languagePickerTitle => 'Јазик на апликацијата';

  @override
  String get languageSearchHint => 'Пребарај јазици';

  @override
  String get languageSystemSubtitle => 'Го следи јазикот на телефонот';

  @override
  String get settingsSectionRidingScreen => 'Екран при возење';

  @override
  String get ridingDisplaySizeLabel => 'Големина на приказ при возење';

  @override
  String get ridingDisplaySizeNote => 'Поголеми стрелки, насоки и растојанија.';

  @override
  String get showMappedSpeedLimit => 'Прикажи ограничување на брзина';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Ограничувања од карта во локални единици. Сообраќајните знаци секогаш важат.';

  @override
  String get zoomMapWithSpeed => 'Приспособи зум со брзината';

  @override
  String get showRouteTimeAndDistance =>
      'Прикажи преостанато време и растојание';

  @override
  String get showGroupMiniMap => 'Прикажи мини-карта на групата';

  @override
  String get useRoleDefault => 'Користи стандардно за мојата улога';

  @override
  String get settingsSectionSpokenGuidance => 'Гласовна навигација';

  @override
  String get speakTurnInstructions => 'Изговарај насоки за вртење';

  @override
  String get settingsSectionHelmetHandlebar => 'Кацига и волан';

  @override
  String get handlebarControllerLabel => 'Контролер на волан';

  @override
  String get duckBackgroundMusic => 'Намали музика при насоки';

  @override
  String get headsetWakeTone => 'Тон за будење интерком (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Користи звук на повик за насоки';

  @override
  String get testHelmetAudio => 'Тестирај звук во кацига';

  @override
  String get playingHelmetAudioCheck => 'Се пушта аудио тест…';

  @override
  String get settingsSectionSafetyRecording => 'Безбедност и авто-снимање';

  @override
  String get crashDetectionTitle => 'Откривање пад';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Автоматски снимај возења над $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Офлајн карти';

  @override
  String get regionalOfflinePacks => 'Регионални офлајн пакети';

  @override
  String get regionalOfflinePacksSubtitle => 'Избери региони за објавувањето.';

  @override
  String get settingsSectionMap => 'Карта';

  @override
  String get mapAppearanceLabel => 'Изглед';

  @override
  String get daytimeMapLabel => 'Дневна карта';

  @override
  String get mapLayersTitle => 'Слоеви на карта';

  @override
  String get mapLayersSubtitle => 'Дополнителни слоеви на картата';

  @override
  String get settingsSectionDistanceUnits => 'Единици за растојание';

  @override
  String get useAutomaticUnits => 'Користи автоматски единици';

  @override
  String get settingsSectionHeatmap => 'Глобална топлинска карта';

  @override
  String get settingsSectionAbout => 'За апликацијата';

  @override
  String get privacyPolicyLabel => 'Политика за приватност';

  @override
  String get termsOfUseLabel => 'Услови за користење';

  @override
  String get betaSupportLabel => 'Бета поддршка';

  @override
  String get bikeFuelRangeTitle => 'Домет на резервоарот';

  @override
  String customTypicalRange(String unit) {
    return 'Вообичаен домет ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Предупредување за резерва ($unit)';
  }

  @override
  String get clearTankRange => 'Избриши домет';

  @override
  String get roadQualityPreference => 'Избор на патишта';

  @override
  String get stayOnMainUrbanRoads => 'Остани на главни патишта во град';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Избегнувај тесни улички и кратенки';

  @override
  String roadRulesForCountry(String country) {
    return 'Сообраќајни правила · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Гранични премини · $count земји';
  }

  @override
  String get driveOnLeft => 'Возење лево';

  @override
  String get driveOnRight => 'Возење десно';

  @override
  String get camerasProhibited => 'Предупредувањата за камери се забранети';

  @override
  String get fixedCamerasOnly => 'Само фиксни камери';

  @override
  String get cameraAlertsAllowed => 'Предупредувањата се дозволени';

  @override
  String get noGeneralToll => 'Без општа патарина';

  @override
  String get checkLocalTolls => 'Провери локални патарини';

  @override
  String get checkLocalFuelGrade => 'Провери локално гориво';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Дополнителни алатки за планирање. Групното возење останува бесплатно.';

  @override
  String get tecProAlwaysFree =>
      'Секогаш бесплатно за секој возач и група. Приклучување, безбедносни предупредувања, означување крстосници, соло навигација и јавни места не бараат Pro.';

  @override
  String get tecProOpenBeta =>
      'Сите функции се отклучени во отворената бета. Pro плановите ќе се активираат при јавното објавување.';

  @override
  String get tecProFreeAndPro => 'Бесплатно и Pro';

  @override
  String get tecProPlans => 'Планови';

  @override
  String get tecProAvailableAtLaunch => 'Достапно при објавување';

  @override
  String get tecProRestorePurchases => 'Врати купувања';

  @override
  String get tecProRestoring => 'Враќање…';

  @override
  String tecProContinueWith(String plan) {
    return 'Продолжи со $plan';
  }

  @override
  String get routeStyleDirect => 'Директна';

  @override
  String get routeStyleFlowing => 'Течна';

  @override
  String get routeStyleTwisty => 'Со свиоци';

  @override
  String get routeStyleVeryTwisty => 'Многу свиоци';

  @override
  String get navigateOrExportTitle => 'Навигирај или извези';

  @override
  String get plannedFuelStopsTitle => 'Планирани станици за гориво';

  @override
  String get addFuelStopsToRoute => 'Додај бензински на рутата';

  @override
  String get contingencyBackupLabel => 'Резервна станица';

  @override
  String get saveOnFuelStrategy => 'Заштеди на гориво';

  @override
  String get balancedFuelStrategy => 'Балансирано';

  @override
  String get minDetourStrategy => 'Најмало скршнување';

  @override
  String get navTurnLeft => 'Свртете лево';

  @override
  String get navTurnRight => 'Свртете десно';

  @override
  String get navSlightLeft => 'Благо лево';

  @override
  String get navSlightRight => 'Благо десно';

  @override
  String get navSharpLeft => 'Остро лево';

  @override
  String get navSharpRight => 'Остро десно';

  @override
  String get navMakeUTurn => 'Направете полукружно вртење';

  @override
  String get navContinueStraight => 'Продолжете право';

  @override
  String get navKeepLeft => 'Држете лево';

  @override
  String get navKeepRight => 'Држете десно';

  @override
  String get navArriveDestination => 'Пристигнавте на целта';

  @override
  String navRoundaboutExit(String exit) {
    return 'На кружниот тек излезете на излез $exit';
  }
}
