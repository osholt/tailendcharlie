// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'القائمة';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get doneLabel => 'تم';

  @override
  String get cancelLabel => 'إلغاء';

  @override
  String get saveLabel => 'حفظ';

  @override
  String get backLabel => 'رجوع';

  @override
  String get openLabel => 'فتح';

  @override
  String get loadLabel => 'تحميل';

  @override
  String get retryLabel => 'إعادة المحاولة';

  @override
  String get dismissLabel => 'إغلاق';

  @override
  String get offLabel => 'متوقف';

  @override
  String get systemDefaultLabel => 'لغة النظام';

  @override
  String get groupLabel => 'المجموعة';

  @override
  String get rideWithOthersLabel => 'القيادة ضمن مجموعة';

  @override
  String get joinWithCodeLabel => 'الانضمام برمز';

  @override
  String get startGroupRideLabel => 'بدء جولة جماعية';

  @override
  String get joinRideLabel => 'انضم للجولة';

  @override
  String get editRouteLabel => 'تعديل المسار';

  @override
  String get recordRouteLabel => 'تسجيل مسار';

  @override
  String get trySimulatedRideLabel => 'تجربة جولة محاكاة';

  @override
  String rejoinRideLabel(String code) {
    return 'العودة إلى الجولة $code';
  }

  @override
  String get recallPlannedRouteTitle => 'استرجاع مسار مخطط';

  @override
  String get viewRideAndExportsLabel => 'عرض الجولة والتصدير';

  @override
  String get shareRideDiagnosticsLabel => 'مشاركة تشخيص الجولة';

  @override
  String get retryRestoreLabel => 'إعادة محاولة الاستعادة';

  @override
  String get keepCodeForNextTime => 'الاحتفاظ بهذا الرمز للمرة القادمة';

  @override
  String get forgetSavedCode => 'نسيان الرمز المحفوظ';

  @override
  String get updateAppLabel => 'تحديث Tail End Charlie';

  @override
  String get tryAgainLabel => 'حاول مجدداً';

  @override
  String get scanInvitationTooltip => 'مسح رمز الدعوة';

  @override
  String get pasteRideCodeTooltip => 'لصق رمز الجولة';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'بلاغ';

  @override
  String get tellGroupLabel => 'للمجموعة';

  @override
  String get leaveLabel => 'مغادرة';

  @override
  String get rainLockLabel => 'قفل المطر';

  @override
  String get followMeLabel => 'توسيط';

  @override
  String get settingsSectionYou => 'ملفك';

  @override
  String get setUpRiderProfile => 'إعداد ملف الدراج';

  @override
  String get settingsSectionLanguage => 'اللغة';

  @override
  String get languagePickerTitle => 'لغة التطبيق';

  @override
  String get languageSearchHint => 'البحث عن لغة';

  @override
  String get languageSystemSubtitle => 'يتبع لغة الهاتف';

  @override
  String get settingsSectionRidingScreen => 'شاشة القيادة';

  @override
  String get ridingDisplaySizeLabel => 'حجم العرض أثناء القيادة';

  @override
  String get ridingDisplaySizeNote => 'أسهم انعطاف وإرشادات ومسافات أكبر.';

  @override
  String get showMappedSpeedLimit => 'إظهار حد السرعة على الخريطة';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'حدود الخريطة بالوحدات المحلية. الأولوية دائماً للوحات الطريق.';

  @override
  String get zoomMapWithSpeed => 'تكبير الخريطة حسب السرعة';

  @override
  String get showRouteTimeAndDistance => 'إظهار الوقت والمسافة المتبقيين';

  @override
  String get showGroupMiniMap => 'إظهار الخريطة المصغرة للمجموعة';

  @override
  String get useRoleDefault => 'استخدام الافتراضي لدوري';

  @override
  String get settingsSectionSpokenGuidance => 'التوجيه الصوتي';

  @override
  String get speakTurnInstructions => 'نطق إرشادات الانعطاف';

  @override
  String get settingsSectionHelmetHandlebar => 'الخوذة والمقود';

  @override
  String get handlebarControllerLabel => 'وحدة تحكم المقود';

  @override
  String get duckBackgroundMusic => 'خفض الموسيقى أثناء الإرشادات';

  @override
  String get headsetWakeTone => 'نغمة تنبيه السماعة (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'استخدام صوت المكالمات للإرشادات';

  @override
  String get testHelmetAudio => 'اختبار صوت الخوذة';

  @override
  String get playingHelmetAudioCheck => 'جارٍ تشغيل اختبار صوت الخوذة…';

  @override
  String get settingsSectionSafetyRecording => 'السلامة والتسجيل التلقائي';

  @override
  String get crashDetectionTitle => 'اكتشاف السقوط';

  @override
  String autoRecordRidesOver(String distance) {
    return 'تسجيل الجولات الأطول من $distance تلقائياً';
  }

  @override
  String get settingsSectionOfflineMaps => 'خرائط الرحلات دون إنترنت';

  @override
  String get regionalOfflinePacks => 'حزم الخرائط الإقليمية';

  @override
  String get regionalOfflinePacksSubtitle =>
      'اختر المناطق التي تريدها عند الإطلاق.';

  @override
  String get settingsSectionMap => 'الخريطة';

  @override
  String get mapAppearanceLabel => 'المظهر';

  @override
  String get daytimeMapLabel => 'خريطة النهار';

  @override
  String get mapLayersTitle => 'طبقات الخريطة';

  @override
  String get mapLayersSubtitle => 'الطبقات الاختيارية الظاهرة على الخريطة';

  @override
  String get settingsSectionDistanceUnits => 'وحدات المسافة';

  @override
  String get useAutomaticUnits => 'استخدام الوحدات التلقائية';

  @override
  String get settingsSectionHeatmap => 'خريطة الكثافة العالمية';

  @override
  String get settingsSectionAbout => 'حول التطبيق';

  @override
  String get privacyPolicyLabel => 'سياسة الخصوصية';

  @override
  String get termsOfUseLabel => 'شروط الاستخدام';

  @override
  String get betaSupportLabel => 'دعم النسخة التجريبية';

  @override
  String get bikeFuelRangeTitle => 'مدى خزان الوقود';

  @override
  String customTypicalRange(String unit) {
    return 'المدى المعتاد ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'تنبيه الاحتياطي ($unit)';
  }

  @override
  String get clearTankRange => 'مسح مدى الخزان';

  @override
  String get roadQualityPreference => 'تفضيل الطرق';

  @override
  String get stayOnMainUrbanRoads => 'البقاء على الطرق الرئيسية في المدن';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'تجنب الأزقة والطرق السكنية الضيقة';

  @override
  String roadRulesForCountry(String country) {
    return 'قواعد الطريق · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'معابر حدودية · $count دول';
  }

  @override
  String get driveOnLeft => 'القيادة على اليسار';

  @override
  String get driveOnRight => 'القيادة على اليمين';

  @override
  String get camerasProhibited => 'تنبيهات الكاميرات محظورة';

  @override
  String get fixedCamerasOnly => 'الكاميرات الثابتة فقط';

  @override
  String get cameraAlertsAllowed => 'التنبيهات مسموح بها';

  @override
  String get noGeneralToll => 'لا رسوم طريق عامة';

  @override
  String get checkLocalTolls => 'تحقق من الرسوم المحلية';

  @override
  String get checkLocalFuelGrade => 'تحقق من نوع الوقود المحلي';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'أدوات تخطيط إضافية اختيارية. القيادة الجماعية تبقى مجانية دائماً.';

  @override
  String get tecProAlwaysFree =>
      'مجاني دائماً لكل دراج ومجموعة. الانضمام وتنبيهات السلامة ونظام تأشير التقاطعات والملاحة الفردية والأماكن العامة لا تتطلب Pro أبداً.';

  @override
  String get tecProOpenBeta =>
      'جميع الميزات مفتوحة خلال النسخة التجريبية. ستُفعّل خطط Pro عند الإطلاق الرسمي.';

  @override
  String get tecProFreeAndPro => 'المجاني و Pro';

  @override
  String get tecProPlans => 'الخطط';

  @override
  String get tecProAvailableAtLaunch => 'متاح عند الإطلاق الرسمي';

  @override
  String get tecProRestorePurchases => 'استعادة المشتريات';

  @override
  String get tecProRestoring => 'جارٍ الاستعادة…';

  @override
  String tecProContinueWith(String plan) {
    return 'المتابعة مع $plan';
  }

  @override
  String get routeStyleDirect => 'مباشر';

  @override
  String get routeStyleFlowing => 'سلس';

  @override
  String get routeStyleTwisty => 'متعرج';

  @override
  String get routeStyleVeryTwisty => 'شديد التعرج';

  @override
  String get navigateOrExportTitle => 'الملاحة أو التصدير';

  @override
  String get plannedFuelStopsTitle => 'محطات الوقود المخططة';

  @override
  String get addFuelStopsToRoute => 'إضافة محطات الوقود للمسار';

  @override
  String get contingencyBackupLabel => 'محطة احتياطية';

  @override
  String get saveOnFuelStrategy => 'توفير الوقود';

  @override
  String get balancedFuelStrategy => 'متوازن';

  @override
  String get minDetourStrategy => 'أقل التفاف';

  @override
  String get navTurnLeft => 'انعطف يساراً';

  @override
  String get navTurnRight => 'انعطف يميناً';

  @override
  String get navSlightLeft => 'انحرف قليلاً لليسار';

  @override
  String get navSlightRight => 'انحرف قليلاً لليمين';

  @override
  String get navSharpLeft => 'انعطف بحدة لليسار';

  @override
  String get navSharpRight => 'انعطف بحدة لليمين';

  @override
  String get navMakeUTurn => 'استدر للخلف';

  @override
  String get navContinueStraight => 'واصل السير للأمام';

  @override
  String get navKeepLeft => 'الزم اليسار';

  @override
  String get navKeepRight => 'الزم اليمين';

  @override
  String get navArriveDestination => 'وصلت إلى وجهتك';

  @override
  String navRoundaboutExit(String exit) {
    return 'عند الدوار، اسلك المخرج $exit';
  }
}
