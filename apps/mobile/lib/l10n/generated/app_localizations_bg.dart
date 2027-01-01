// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class AppLocalizationsBg extends AppLocalizations {
  AppLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Меню';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get doneLabel => 'Готово';

  @override
  String get cancelLabel => 'Отказ';

  @override
  String get saveLabel => 'Запази';

  @override
  String get backLabel => 'Назад';

  @override
  String get openLabel => 'Отвори';

  @override
  String get loadLabel => 'Зареди';

  @override
  String get retryLabel => 'Опитай пак';

  @override
  String get dismissLabel => 'Затвори';

  @override
  String get offLabel => 'Изкл.';

  @override
  String get systemDefaultLabel => 'Системен език';

  @override
  String get groupLabel => 'Група';

  @override
  String get rideWithOthersLabel => 'Каране в група';

  @override
  String get joinWithCodeLabel => 'Присъедини се с код';

  @override
  String get startGroupRideLabel => 'Започни групово каране';

  @override
  String get joinRideLabel => 'Присъедини се';

  @override
  String get editRouteLabel => 'Редактирай маршрута';

  @override
  String get recordRouteLabel => 'Запиши маршрут';

  @override
  String get trySimulatedRideLabel => 'Пробвай симулация';

  @override
  String rejoinRideLabel(String code) {
    return 'Върни се в каране $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Зареди планиран маршрут';

  @override
  String get viewRideAndExportsLabel => 'Преглед и експорт';

  @override
  String get shareRideDiagnosticsLabel => 'Сподели диагностика';

  @override
  String get retryRestoreLabel => 'Повтори възстановяването';

  @override
  String get keepCodeForNextTime => 'Запази този код за следващия път';

  @override
  String get forgetSavedCode => 'Забрави запазения код';

  @override
  String get updateAppLabel => 'Актуализирай Tail End Charlie';

  @override
  String get tryAgainLabel => 'Опитай отново';

  @override
  String get scanInvitationTooltip => 'Сканирай код за покана';

  @override
  String get pasteRideCodeTooltip => 'Постави код за каране';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Сигнал';

  @override
  String get tellGroupLabel => 'Към групата';

  @override
  String get leaveLabel => 'Напусни';

  @override
  String get rainLockLabel => 'Заключване за дъжд';

  @override
  String get followMeLabel => 'Центрирай';

  @override
  String get settingsSectionYou => 'Профил';

  @override
  String get setUpRiderProfile => 'Настрой профил на моторист';

  @override
  String get settingsSectionLanguage => 'Език';

  @override
  String get languagePickerTitle => 'Език на приложението';

  @override
  String get languageSearchHint => 'Търси език';

  @override
  String get languageSystemSubtitle => 'Следва езика на телефона';

  @override
  String get settingsSectionRidingScreen => 'Екран при каране';

  @override
  String get ridingDisplaySizeLabel => 'Размер на екрана в движение';

  @override
  String get ridingDisplaySizeNote =>
      'По-големи стрелки за завой, указания и разстояния.';

  @override
  String get showMappedSpeedLimit => 'Показвай ограничение на скоростта';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Ограничения от картата в местни единици. Пътните знаци винаги имат предимство.';

  @override
  String get zoomMapWithSpeed => 'Мащабиране според скоростта';

  @override
  String get showRouteTimeAndDistance => 'Показвай оставащо време и разстояние';

  @override
  String get showGroupMiniMap => 'Показвай мини-карта на групата';

  @override
  String get useRoleDefault => 'Използвай стандарта за моята роля';

  @override
  String get settingsSectionSpokenGuidance => 'Гласови указания';

  @override
  String get speakTurnInstructions => 'Изговаряй указанията за завой';

  @override
  String get settingsSectionHelmetHandlebar => 'Каска и кормило';

  @override
  String get handlebarControllerLabel => 'Контролер на кормилото';

  @override
  String get duckBackgroundMusic => 'Намалявай музиката при указания';

  @override
  String get headsetWakeTone =>
      'Сигнал за събуждане на интерком (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts =>
      'Използвай разговорния канал за указания';

  @override
  String get testHelmetAudio => 'Тествай звука в каската';

  @override
  String get playingHelmetAudioCheck => 'Възпроизвеждане на аудио тест…';

  @override
  String get settingsSectionSafetyRecording => 'Безопасност и автозапис';

  @override
  String get crashDetectionTitle => 'Засичане на падане';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Автоматично записвай карания над $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Офлайн карти';

  @override
  String get regionalOfflinePacks => 'Регионални офлайн пакети';

  @override
  String get regionalOfflinePacksSubtitle => 'Избери регионите за пускането.';

  @override
  String get settingsSectionMap => 'Карта';

  @override
  String get mapAppearanceLabel => 'Изглед';

  @override
  String get daytimeMapLabel => 'Дневна карта';

  @override
  String get mapLayersTitle => 'Слоеве на картата';

  @override
  String get mapLayersSubtitle => 'Допълнителни слоеве на картата';

  @override
  String get settingsSectionDistanceUnits => 'Единици за разстояние';

  @override
  String get useAutomaticUnits => 'Използвай автоматични единици';

  @override
  String get settingsSectionHeatmap => 'Глобална топлинна карта';

  @override
  String get settingsSectionAbout => 'Относно';

  @override
  String get privacyPolicyLabel => 'Политика за поверителност';

  @override
  String get termsOfUseLabel => 'Условия за ползване';

  @override
  String get betaSupportLabel => 'Поддръжка за бета';

  @override
  String get bikeFuelRangeTitle => 'Пробег с един резервоар';

  @override
  String customTypicalRange(String unit) {
    return 'Обичаен пробег ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Предупреждение за резерва ($unit)';
  }

  @override
  String get clearTankRange => 'Изчисти пробега';

  @override
  String get roadQualityPreference => 'Предпочитание за пътища';

  @override
  String get stayOnMainUrbanRoads => 'Оставай на главните пътища в града';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Избягвай тесни улички и преки пътища';

  @override
  String roadRulesForCountry(String country) {
    return 'Пътни правила · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Гранични преходи · $count държави';
  }

  @override
  String get driveOnLeft => 'Ляво движение';

  @override
  String get driveOnRight => 'Дясно движение';

  @override
  String get camerasProhibited => 'Предупрежденията за камери са забранени';

  @override
  String get fixedCamerasOnly => 'Само стационарни камери';

  @override
  String get cameraAlertsAllowed => 'Предупрежденията са разрешени';

  @override
  String get noGeneralToll => 'Без обща тол такса';

  @override
  String get checkLocalTolls => 'Провери местните такси';

  @override
  String get checkLocalFuelGrade => 'Провери местното гориво';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Допълнителни инструменти за планиране. Груповото каране остава безплатно.';

  @override
  String get tecProAlwaysFree =>
      'Винаги безплатно за всеки моторист и група. Присъединяване, сигнали за безопасност, маркиране на кръстовища, самостоятелна навигация и публични места не изискват Pro.';

  @override
  String get tecProOpenBeta =>
      'Всички функции са отключени по време на бетата. Pro плановете ще се активират при пускането.';

  @override
  String get tecProFreeAndPro => 'Безплатно и Pro';

  @override
  String get tecProPlans => 'Планове';

  @override
  String get tecProAvailableAtLaunch => 'Налично при пускането';

  @override
  String get tecProRestorePurchases => 'Възстанови покупки';

  @override
  String get tecProRestoring => 'Възстановяване…';

  @override
  String tecProContinueWith(String plan) {
    return 'Продължи с $plan';
  }

  @override
  String get routeStyleDirect => 'Директен';

  @override
  String get routeStyleFlowing => 'Плавен';

  @override
  String get routeStyleTwisty => 'Завои';

  @override
  String get routeStyleVeryTwisty => 'Много завои';

  @override
  String get navigateOrExportTitle => 'Навигация или експорт';

  @override
  String get plannedFuelStopsTitle => 'Планирани спирки за гориво';

  @override
  String get addFuelStopsToRoute => 'Добави бензиностанции към маршрута';

  @override
  String get contingencyBackupLabel => 'Резервна спирка';

  @override
  String get saveOnFuelStrategy => 'Спести от гориво';

  @override
  String get balancedFuelStrategy => 'Балансиран';

  @override
  String get minDetourStrategy => 'Минимално отклонение';

  @override
  String get navTurnLeft => 'Завийте наляво';

  @override
  String get navTurnRight => 'Завийте надясно';

  @override
  String get navSlightLeft => 'Леко вляво';

  @override
  String get navSlightRight => 'Леко вдясно';

  @override
  String get navSharpLeft => 'Остър завой наляво';

  @override
  String get navSharpRight => 'Остър завой надясно';

  @override
  String get navMakeUTurn => 'Направете обратен завой';

  @override
  String get navContinueStraight => 'Продължете направо';

  @override
  String get navKeepLeft => 'Дръжте вляво';

  @override
  String get navKeepRight => 'Дръжте вдясно';

  @override
  String get navArriveDestination => 'Пристигнахте на целта';

  @override
  String navRoundaboutExit(String exit) {
    return 'На кръговото вземете изход $exit';
  }
}
