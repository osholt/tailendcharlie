// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class AppLocalizationsSr extends AppLocalizations {
  AppLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Мени';

  @override
  String get settingsTitle => 'Подешавања';

  @override
  String get doneLabel => 'Готово';

  @override
  String get cancelLabel => 'Откажи';

  @override
  String get saveLabel => 'Сачувај';

  @override
  String get backLabel => 'Назад';

  @override
  String get openLabel => 'Отвори';

  @override
  String get loadLabel => 'Учитај';

  @override
  String get retryLabel => 'Покушај поново';

  @override
  String get dismissLabel => 'Затвори';

  @override
  String get offLabel => 'Искључено';

  @override
  String get systemDefaultLabel => 'Системски језик';

  @override
  String get groupLabel => 'Група';

  @override
  String get rideWithOthersLabel => 'Вожња у групи';

  @override
  String get joinWithCodeLabel => 'Придружи се кодом';

  @override
  String get startGroupRideLabel => 'Покрени групну вожњу';

  @override
  String get joinRideLabel => 'Придружи се вожњи';

  @override
  String get editRouteLabel => 'Уреди руту';

  @override
  String get recordRouteLabel => 'Сними руту';

  @override
  String get trySimulatedRideLabel => 'Пробај симулацију';

  @override
  String rejoinRideLabel(String code) {
    return 'Врати се у вожњу $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Учитај планирану руту';

  @override
  String get viewRideAndExportsLabel => 'Преглед и извоз';

  @override
  String get shareRideDiagnosticsLabel => 'Подели дијагностику';

  @override
  String get retryRestoreLabel => 'Понови враћање';

  @override
  String get keepCodeForNextTime => 'Сачувај овај код за следећи пут';

  @override
  String get forgetSavedCode => 'Заборави сачувани код';

  @override
  String get updateAppLabel => 'Ажурирај Tail End Charlie';

  @override
  String get tryAgainLabel => 'Покушај поново';

  @override
  String get scanInvitationTooltip => 'Скенирај код позивнице';

  @override
  String get pasteRideCodeTooltip => 'Налепи код вожње';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Пријави';

  @override
  String get tellGroupLabel => 'Групи';

  @override
  String get leaveLabel => 'Напусти';

  @override
  String get rainLockLabel => 'Заштита од кише';

  @override
  String get followMeLabel => 'Прати ме';

  @override
  String get settingsSectionYou => 'Профил';

  @override
  String get setUpRiderProfile => 'Подеси профил возача';

  @override
  String get settingsSectionLanguage => 'Језик';

  @override
  String get languagePickerTitle => 'Језик апликације';

  @override
  String get languageSearchHint => 'Претражи језике';

  @override
  String get languageSystemSubtitle => 'Прати језик телефона';

  @override
  String get settingsSectionRidingScreen => 'Екран у вожњи';

  @override
  String get ridingDisplaySizeLabel => 'Величина приказа у вожњи';

  @override
  String get ridingDisplaySizeNote =>
      'Веће стрелице скретања, упутства и удаљености.';

  @override
  String get showMappedSpeedLimit => 'Прикажи ограничење брзине';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Ограничења са мапе у локалним јединицама. Саобраћајни знаци увек важе.';

  @override
  String get zoomMapWithSpeed => 'Прилагоди зум брзини';

  @override
  String get showRouteTimeAndDistance => 'Прикажи преостало време и удаљеност';

  @override
  String get showGroupMiniMap => 'Прикажи мини-мапу групе';

  @override
  String get useRoleDefault => 'Користи подразумевано за моју улогу';

  @override
  String get settingsSectionSpokenGuidance => 'Гласовна навигација';

  @override
  String get speakTurnInstructions => 'Изговарај упутства скретања';

  @override
  String get settingsSectionHelmetHandlebar => 'Кацига и управљач';

  @override
  String get handlebarControllerLabel => 'Контролер на управљачу';

  @override
  String get duckBackgroundMusic => 'Стишај музику током упутстава';

  @override
  String get headsetWakeTone => 'Тон буђења интеркома (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Користи звук позива за упутства';

  @override
  String get testHelmetAudio => 'Тестирај звук у кациги';

  @override
  String get playingHelmetAudioCheck => 'Репродукција теста звука…';

  @override
  String get settingsSectionSafetyRecording => 'Безбедност и ауто-снимање';

  @override
  String get crashDetectionTitle => 'Детекција пада';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Аутоматски снимај вожње преко $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Офлајн мапе';

  @override
  String get regionalOfflinePacks => 'Регионални офлајн пакети';

  @override
  String get regionalOfflinePacksSubtitle => 'Изабери регионе за лансирање.';

  @override
  String get settingsSectionMap => 'Мапа';

  @override
  String get mapAppearanceLabel => 'Изглед';

  @override
  String get daytimeMapLabel => 'Дневна мапа';

  @override
  String get mapLayersTitle => 'Слојеви мапе';

  @override
  String get mapLayersSubtitle => 'Додатни слојеви на мапи';

  @override
  String get settingsSectionDistanceUnits => 'Јединице удаљености';

  @override
  String get useAutomaticUnits => 'Користи аутоматске јединице';

  @override
  String get settingsSectionHeatmap => 'Глобална топлотна мапа';

  @override
  String get settingsSectionAbout => 'О апликацији';

  @override
  String get privacyPolicyLabel => 'Политика приватности';

  @override
  String get termsOfUseLabel => 'Услови коришћења';

  @override
  String get betaSupportLabel => 'Бета подршка';

  @override
  String get bikeFuelRangeTitle => 'Домет резервоара';

  @override
  String customTypicalRange(String unit) {
    return 'Уобичајени домет ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Упозорење резерве ($unit)';
  }

  @override
  String get clearTankRange => 'Обриши домет';

  @override
  String get roadQualityPreference => 'Врста путева';

  @override
  String get stayOnMainUrbanRoads => 'Остани на главним путевима у граду';

  @override
  String get stayOnMainUrbanRoadsSubtitle => 'Избегавај уске уличице и пречице';

  @override
  String roadRulesForCountry(String country) {
    return 'Саобраћајна правила · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Гранични прелази · $count земаља';
  }

  @override
  String get driveOnLeft => 'Вожња левом страном';

  @override
  String get driveOnRight => 'Вожња десном страном';

  @override
  String get camerasProhibited => 'Упозорења за камере забрањена';

  @override
  String get fixedCamerasOnly => 'Само фиксне камере';

  @override
  String get cameraAlertsAllowed => 'Упозорења дозвољена';

  @override
  String get noGeneralToll => 'Без опште путарине';

  @override
  String get checkLocalTolls => 'Провери локалне путарине';

  @override
  String get checkLocalFuelGrade => 'Провери локално гориво';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Додатни алати за планирање. Групна вожња остаје бесплатна.';

  @override
  String get tecProAlwaysFree =>
      'Увек бесплатно за сваког возача и групу. Придруживање, сигурносна упозорења, обележавање раскрсница, соло навигација и јавна места не захтевају Pro.';

  @override
  String get tecProOpenBeta =>
      'Све функције су откључане током отворене бете. Pro планови стижу на јавном лансирању.';

  @override
  String get tecProFreeAndPro => 'Бесплатно и Pro';

  @override
  String get tecProPlans => 'Планови';

  @override
  String get tecProAvailableAtLaunch => 'Доступно на лансирању';

  @override
  String get tecProRestorePurchases => 'Врати куповине';

  @override
  String get tecProRestoring => 'Враћање…';

  @override
  String tecProContinueWith(String plan) {
    return 'Настави са $plan';
  }

  @override
  String get routeStyleDirect => 'Директна';

  @override
  String get routeStyleFlowing => 'Течна';

  @override
  String get routeStyleTwisty => 'Кривинаста';

  @override
  String get routeStyleVeryTwisty => 'Врло кривинаста';

  @override
  String get navigateOrExportTitle => 'Навигација или извоз';

  @override
  String get plannedFuelStopsTitle => 'Планирана точења горива';

  @override
  String get addFuelStopsToRoute => 'Додај пумпе на руту';

  @override
  String get contingencyBackupLabel => 'Резервна пумпа';

  @override
  String get saveOnFuelStrategy => 'Уштеди на гориву';

  @override
  String get balancedFuelStrategy => 'Уравнотежено';

  @override
  String get minDetourStrategy => 'Минимално скретање';

  @override
  String get navTurnLeft => 'Скрените лево';

  @override
  String get navTurnRight => 'Скрените десно';

  @override
  String get navSlightLeft => 'Благо лево';

  @override
  String get navSlightRight => 'Благо десно';

  @override
  String get navSharpLeft => 'Оштро лево';

  @override
  String get navSharpRight => 'Оштро десно';

  @override
  String get navMakeUTurn => 'Полукружно се окрените';

  @override
  String get navContinueStraight => 'Наставите право';

  @override
  String get navKeepLeft => 'Држите се лево';

  @override
  String get navKeepRight => 'Држите се десно';

  @override
  String get navArriveDestination => 'Стигли сте на одредиште';

  @override
  String navRoundaboutExit(String exit) {
    return 'На кружном току изађите на излаз $exit';
  }
}
