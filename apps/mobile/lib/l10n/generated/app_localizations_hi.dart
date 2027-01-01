// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'मेनू';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get doneLabel => 'हो गया';

  @override
  String get cancelLabel => 'रद्द करें';

  @override
  String get saveLabel => 'सहेजें';

  @override
  String get backLabel => 'वापस';

  @override
  String get openLabel => 'खोलें';

  @override
  String get loadLabel => 'लोड करें';

  @override
  String get retryLabel => 'फिर कोशिश करें';

  @override
  String get dismissLabel => 'बंद करें';

  @override
  String get offLabel => 'बंद';

  @override
  String get systemDefaultLabel => 'सिस्टम भाषा';

  @override
  String get groupLabel => 'ग्रुप';

  @override
  String get rideWithOthersLabel => 'ग्रुप राइड';

  @override
  String get joinWithCodeLabel => 'कोड से जुड़ें';

  @override
  String get startGroupRideLabel => 'ग्रुप राइड शुरू करें';

  @override
  String get joinRideLabel => 'राइड में जुड़ें';

  @override
  String get editRouteLabel => 'रूट बदलें';

  @override
  String get recordRouteLabel => 'रूट रिकॉर्ड करें';

  @override
  String get trySimulatedRideLabel => 'सिम्युलेटेड राइड आज़माएँ';

  @override
  String rejoinRideLabel(String code) {
    return 'राइड $code में वापस जुड़ें';
  }

  @override
  String get recallPlannedRouteTitle => 'सेव किया रूट खोलें';

  @override
  String get viewRideAndExportsLabel => 'राइड देखें और एक्सपोर्ट करें';

  @override
  String get shareRideDiagnosticsLabel => 'राइड डायग्नोस्टिक्स साझा करें';

  @override
  String get retryRestoreLabel => 'फिर से रीस्टोर करें';

  @override
  String get keepCodeForNextTime => 'अगली बार के लिए यह कोड रखें';

  @override
  String get forgetSavedCode => 'सहेजा कोड हटाएँ';

  @override
  String get updateAppLabel => 'Tail End Charlie अपडेट करें';

  @override
  String get tryAgainLabel => 'फिर प्रयास करें';

  @override
  String get scanInvitationTooltip => 'निमंत्रण कोड स्कैन करें';

  @override
  String get pasteRideCodeTooltip => 'राइड कोड पेस्ट करें';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'रिपोर्ट';

  @override
  String get tellGroupLabel => 'ग्रुप को';

  @override
  String get leaveLabel => 'छोड़ें';

  @override
  String get rainLockLabel => 'बारिश लॉक';

  @override
  String get followMeLabel => 'केंद्र में';

  @override
  String get settingsSectionYou => 'आप';

  @override
  String get setUpRiderProfile => 'राइडर प्रोफ़ाइल सेट करें';

  @override
  String get settingsSectionLanguage => 'भाषा';

  @override
  String get languagePickerTitle => 'ऐप की भाषा';

  @override
  String get languageSearchHint => 'भाषा खोजें';

  @override
  String get languageSystemSubtitle => 'फ़ोन की भाषा के अनुसार';

  @override
  String get settingsSectionRidingScreen => 'राइडिंग स्क्रीन';

  @override
  String get ridingDisplaySizeLabel => 'राइड के दौरान डिस्प्ले आकार';

  @override
  String get ridingDisplaySizeNote => 'बड़े मोड़ के तीर, निर्देश और दूरियाँ।';

  @override
  String get showMappedSpeedLimit => 'मैप गति सीमा दिखाएँ';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'स्थानीय इकाइयों में मैप सीमा। सड़क के साइनबोर्ड हमेशा मान्य होते हैं।';

  @override
  String get zoomMapWithSpeed => 'गति के अनुसार मैप ज़ूम करें';

  @override
  String get showRouteTimeAndDistance => 'बचा समय और दूरी दिखाएँ';

  @override
  String get showGroupMiniMap => 'ग्रुप मिनी-मैप दिखाएँ';

  @override
  String get useRoleDefault => 'मेरी भूमिका का डिफ़ॉल्ट उपयोग करें';

  @override
  String get settingsSectionSpokenGuidance => 'वॉइस गाइडेंस';

  @override
  String get speakTurnInstructions => 'मोड़ के निर्देश बोलकर सुनाएँ';

  @override
  String get settingsSectionHelmetHandlebar => 'हेलमेट और हैंडलबार';

  @override
  String get handlebarControllerLabel => 'हैंडलबार कंट्रोलर';

  @override
  String get duckBackgroundMusic => 'निर्देशों के समय संगीत धीमा करें';

  @override
  String get headsetWakeTone => 'इंटरकॉम वेक टोन (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'निर्देशों के लिए कॉल ऑडियो चुनें';

  @override
  String get testHelmetAudio => 'हेलमेट ऑडियो जांचें';

  @override
  String get playingHelmetAudioCheck => 'हेलमेट ऑडियो जांच चल रही है…';

  @override
  String get settingsSectionSafetyRecording => 'सुरक्षा और ऑटो-रिकॉर्डिंग';

  @override
  String get crashDetectionTitle => 'गिरने / दुर्घटना का पता';

  @override
  String autoRecordRidesOver(String distance) {
    return '$distance से अधिक राइड अपने-आप रिकॉर्ड करें';
  }

  @override
  String get settingsSectionOfflineMaps => 'ऑफ़लाइन टूरिंग मैप';

  @override
  String get regionalOfflinePacks => 'क्षेत्रीय ऑफ़लाइन पैक';

  @override
  String get regionalOfflinePacksSubtitle => 'लॉन्च के लिए अपने क्षेत्र चुनें।';

  @override
  String get settingsSectionMap => 'मैप';

  @override
  String get mapAppearanceLabel => 'रूप';

  @override
  String get daytimeMapLabel => 'दिन का मैप';

  @override
  String get mapLayersTitle => 'मैप लेयर';

  @override
  String get mapLayersSubtitle => 'मैप पर दिखने वाली वैकल्पिक लेयर';

  @override
  String get settingsSectionDistanceUnits => 'दूरी की इकाइयाँ';

  @override
  String get useAutomaticUnits => 'स्वचालित इकाइयाँ उपयोग करें';

  @override
  String get settingsSectionHeatmap => 'ग्लोबल राइड हीटमैप';

  @override
  String get settingsSectionAbout => 'परिचय';

  @override
  String get privacyPolicyLabel => 'गोपनीयता नीति';

  @override
  String get termsOfUseLabel => 'उपयोग की शर्तें';

  @override
  String get betaSupportLabel => 'बीटा सहायता';

  @override
  String get bikeFuelRangeTitle => 'बाइक ईंधन रेंज';

  @override
  String customTypicalRange(String unit) {
    return 'सामान्य टैंक रेंज ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'रिज़र्व चेतावनी ($unit)';
  }

  @override
  String get clearTankRange => 'टैंक रेंज हटाएँ';

  @override
  String get roadQualityPreference => 'सड़क की प्राथमिकता';

  @override
  String get stayOnMainUrbanRoads => 'शहरों में मुख्य सड़कों पर रहें';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'संकीर्ण गलियों और रिहायशी शॉर्टकट से बचें';

  @override
  String roadRulesForCountry(String country) {
    return 'सड़क नियम · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'सीमा पार · $count देश';
  }

  @override
  String get driveOnLeft => 'बाईं ओर ड्राइव';

  @override
  String get driveOnRight => 'दाईं ओर ड्राइव';

  @override
  String get camerasProhibited => 'कैमरा अलर्ट प्रतिबंधित';

  @override
  String get fixedCamerasOnly => 'केवल स्थिर कैमरे';

  @override
  String get cameraAlertsAllowed => 'अलर्ट की अनुमति';

  @override
  String get noGeneralToll => 'कोई सामान्य टोल नहीं';

  @override
  String get checkLocalTolls => 'स्थानीय टोल जांचें';

  @override
  String get checkLocalFuelGrade => 'स्थानीय ईंधन ग्रेड जांचें';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'अतिरिक्त प्लानिंग टूल वैकल्पिक हैं। ग्रुप राइड हमेशा निःशुल्क रहेगी।';

  @override
  String get tecProAlwaysFree =>
      'हर राइडर और ग्रुप के लिए हमेशा निःशुल्क। जुड़ना, सुरक्षा अलर्ट, जंक्शन मार्कर, सोलो नेविगेशन और सार्वजनिक स्थान कभी Pro नहीं मांगते।';

  @override
  String get tecProOpenBeta =>
      'ओपन बीटा के दौरान सभी सुविधाएँ खुली हैं। Pro प्लान सार्वजनिक लॉन्च पर सक्रिय होंगे।';

  @override
  String get tecProFreeAndPro => 'निःशुल्क और Pro';

  @override
  String get tecProPlans => 'प्लान';

  @override
  String get tecProAvailableAtLaunch => 'सार्वजनिक लॉन्च पर उपलब्ध';

  @override
  String get tecProRestorePurchases => 'खरीदारी रीस्टोर करें';

  @override
  String get tecProRestoring => 'रीस्टोर हो रहा है…';

  @override
  String tecProContinueWith(String plan) {
    return '$plan के साथ जारी रखें';
  }

  @override
  String get routeStyleDirect => 'सीधा';

  @override
  String get routeStyleFlowing => 'सुगम';

  @override
  String get routeStyleTwisty => 'घुमावदार';

  @override
  String get routeStyleVeryTwisty => 'अधिक घुमावदार';

  @override
  String get navigateOrExportTitle => 'नेविगेट या एक्सपोर्ट करें';

  @override
  String get plannedFuelStopsTitle => 'योजनाबद्ध ईंधन स्टॉप';

  @override
  String get addFuelStopsToRoute => 'रूट में पेट्रोल पंप जोड़ें';

  @override
  String get contingencyBackupLabel => 'बैकअप पंप';

  @override
  String get saveOnFuelStrategy => 'ईंधन पर बचत';

  @override
  String get balancedFuelStrategy => 'संतुलित';

  @override
  String get minDetourStrategy => 'न्यूनतम चक्कर';

  @override
  String get navTurnLeft => 'बाएँ मुड़ें';

  @override
  String get navTurnRight => 'दाएँ मुड़ें';

  @override
  String get navSlightLeft => 'हल्का बाएँ मुड़ें';

  @override
  String get navSlightRight => 'हल्का दाएँ मुड़ें';

  @override
  String get navSharpLeft => 'तीखा बाएँ मुड़ें';

  @override
  String get navSharpRight => 'तीखा दाएँ मुड़ें';

  @override
  String get navMakeUTurn => 'यू-टर्न लें';

  @override
  String get navContinueStraight => 'सीधे आगे बढ़ें';

  @override
  String get navKeepLeft => 'बाएँ रहें';

  @override
  String get navKeepRight => 'दाएँ रहें';

  @override
  String get navArriveDestination => 'आप गंतव्य पर पहुँच गए हैं';

  @override
  String navRoundaboutExit(String exit) {
    return 'गोलचक्कर से $exitवाँ निकास लें';
  }
}
