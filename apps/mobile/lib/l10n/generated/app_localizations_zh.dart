// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => '選單';

  @override
  String get settingsTitle => '設定';

  @override
  String get doneLabel => '完成';

  @override
  String get cancelLabel => '取消';

  @override
  String get saveLabel => '儲存';

  @override
  String get backLabel => '返回';

  @override
  String get openLabel => '開啟';

  @override
  String get loadLabel => '載入';

  @override
  String get retryLabel => '重試';

  @override
  String get dismissLabel => '關閉';

  @override
  String get offLabel => '關閉';

  @override
  String get systemDefaultLabel => '系統語言';

  @override
  String get groupLabel => '車隊';

  @override
  String get rideWithOthersLabel => '車隊同行';

  @override
  String get joinWithCodeLabel => '輸入代碼加入';

  @override
  String get startGroupRideLabel => '發起車隊騎行';

  @override
  String get joinRideLabel => '加入車隊';

  @override
  String get editRouteLabel => '編輯路線';

  @override
  String get recordRouteLabel => '記錄路線';

  @override
  String get trySimulatedRideLabel => '試用模擬騎行';

  @override
  String rejoinRideLabel(String code) {
    return '回到車隊 $code';
  }

  @override
  String get recallPlannedRouteTitle => '載入已規劃路線';

  @override
  String get viewRideAndExportsLabel => '檢視騎行與匯出';

  @override
  String get shareRideDiagnosticsLabel => '分享騎行診斷';

  @override
  String get retryRestoreLabel => '重新恢復';

  @override
  String get keepCodeForNextTime => '下次保留此代碼';

  @override
  String get forgetSavedCode => '忘記已儲存代碼';

  @override
  String get updateAppLabel => '更新 Tail End Charlie';

  @override
  String get tryAgainLabel => '再試一次';

  @override
  String get scanInvitationTooltip => '掃描邀請碼';

  @override
  String get pasteRideCodeTooltip => '貼上車隊代碼';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => '回報';

  @override
  String get tellGroupLabel => '通知車隊';

  @override
  String get leaveLabel => '離開';

  @override
  String get rainLockLabel => '防誤觸雨鎖';

  @override
  String get followMeLabel => '回到定位';

  @override
  String get settingsSectionYou => '騎士';

  @override
  String get setUpRiderProfile => '設定騎士資料';

  @override
  String get settingsSectionLanguage => '語言';

  @override
  String get languagePickerTitle => '應用程式語言';

  @override
  String get languageSearchHint => '搜尋語言';

  @override
  String get languageSystemSubtitle => '跟隨手機系統語言';

  @override
  String get settingsSectionRidingScreen => '騎行畫面';

  @override
  String get ridingDisplaySizeLabel => '騎行顯示尺寸';

  @override
  String get ridingDisplaySizeNote => '放大轉彎箭頭、導航指示與距離。';

  @override
  String get showMappedSpeedLimit => '顯示地圖速限';

  @override
  String get showMappedSpeedLimitSubtitle => '以當地單位顯示地圖速限，請一律以道路標誌為準。';

  @override
  String get zoomMapWithSpeed => '依車速自動縮放地圖';

  @override
  String get showRouteTimeAndDistance => '顯示剩餘時間與距離';

  @override
  String get showGroupMiniMap => '顯示車隊小地圖';

  @override
  String get useRoleDefault => '套用我的角色預設值';

  @override
  String get settingsSectionSpokenGuidance => '語音導航';

  @override
  String get speakTurnInstructions => '語音播報轉向指示';

  @override
  String get settingsSectionHelmetHandlebar => '安全帽與手把';

  @override
  String get handlebarControllerLabel => '手把控制器';

  @override
  String get duckBackgroundMusic => '播報時降低背景音樂';

  @override
  String get headsetWakeTone => '藍牙耳機喚醒音 (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => '以通話音訊播報提示';

  @override
  String get testHelmetAudio => '測試安全帽音訊';

  @override
  String get playingHelmetAudioCheck => '正在播放安全帽音訊測試…';

  @override
  String get settingsSectionSafetyRecording => '安全與自動記錄';

  @override
  String get crashDetectionTitle => '倒車與碰撞偵測';

  @override
  String autoRecordRidesOver(String distance) {
    return '超過 $distance 自動開始記錄';
  }

  @override
  String get settingsSectionOfflineMaps => '離線旅遊地圖';

  @override
  String get regionalOfflinePacks => '區域離線地圖包';

  @override
  String get regionalOfflinePacksSubtitle => '選擇正式推出時想要的騎行區域。';

  @override
  String get settingsSectionMap => '地圖';

  @override
  String get mapAppearanceLabel => '外觀';

  @override
  String get daytimeMapLabel => '日間地圖';

  @override
  String get mapLayersTitle => '地圖圖層';

  @override
  String get mapLayersSubtitle => '選擇要在地圖顯示的額外圖層';

  @override
  String get settingsSectionDistanceUnits => '距離單位';

  @override
  String get useAutomaticUnits => '使用自動單位';

  @override
  String get settingsSectionHeatmap => '全球騎行熱力圖';

  @override
  String get settingsSectionAbout => '關於';

  @override
  String get privacyPolicyLabel => '隱私權政策';

  @override
  String get termsOfUseLabel => '使用條款';

  @override
  String get betaSupportLabel => '測試版支援';

  @override
  String get bikeFuelRangeTitle => '愛車續航里程';

  @override
  String customTypicalRange(String unit) {
    return '一般滿油續航 ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return '備用油警示 ($unit)';
  }

  @override
  String get clearTankRange => '清除續航設定';

  @override
  String get roadQualityPreference => '路況偏好';

  @override
  String get stayOnMainUrbanRoads => '市區維持主幹道';

  @override
  String get stayOnMainUrbanRoadsSubtitle => '避開狹窄巷弄與社區捷徑';

  @override
  String roadRulesForCountry(String country) {
    return '交通規則 · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return '跨國路線 · $count 個國家/地區';
  }

  @override
  String get driveOnLeft => '靠左行駛';

  @override
  String get driveOnRight => '靠右行駛';

  @override
  String get camerasProhibited => '禁止測速照相提醒';

  @override
  String get fixedCamerasOnly => '僅限固定測速照相';

  @override
  String get cameraAlertsAllowed => '允許測速提醒';

  @override
  String get noGeneralToll => '無一般通行費';

  @override
  String get checkLocalTolls => '請確認當地通行費';

  @override
  String get checkLocalFuelGrade => '請確認當地油品';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle => '進階路線規劃工具選配，車隊同行本身永久免費。';

  @override
  String get tecProAlwaysFree =>
      '對所有騎士與車隊永久免費。加入車隊、安全通報、路口留守交接、單人導航與公開車友據點編輯永不需付費。';

  @override
  String get tecProOpenBeta => '公開測試期間所有功能皆已開放，Pro 方案將於正式上架時推出。';

  @override
  String get tecProFreeAndPro => '免費與 Pro';

  @override
  String get tecProPlans => '方案';

  @override
  String get tecProAvailableAtLaunch => '正式上架時推出';

  @override
  String get tecProRestorePurchases => '恢復購買';

  @override
  String get tecProRestoring => '恢復中…';

  @override
  String tecProContinueWith(String plan) {
    return '繼續選擇 $plan';
  }

  @override
  String get routeStyleDirect => '直達';

  @override
  String get routeStyleFlowing => '流暢';

  @override
  String get routeStyleTwisty => '彎道';

  @override
  String get routeStyleVeryTwisty => '極致彎道';

  @override
  String get navigateOrExportTitle => '導航或匯出';

  @override
  String get plannedFuelStopsTitle => '規劃加油站';

  @override
  String get addFuelStopsToRoute => '將加油站加入路線';

  @override
  String get contingencyBackupLabel => '備用加油站';

  @override
  String get saveOnFuelStrategy => '省油錢優先';

  @override
  String get balancedFuelStrategy => '均衡';

  @override
  String get minDetourStrategy => '最少繞路';

  @override
  String get navTurnLeft => '請左轉';

  @override
  String get navTurnRight => '請右轉';

  @override
  String get navSlightLeft => '請微靠左行駛';

  @override
  String get navSlightRight => '請微靠右行駛';

  @override
  String get navSharpLeft => '請急左轉';

  @override
  String get navSharpRight => '請急右轉';

  @override
  String get navMakeUTurn => '請迴轉';

  @override
  String get navContinueStraight => '請繼續直行';

  @override
  String get navKeepLeft => '請靠左行駛';

  @override
  String get navKeepRight => '請靠右行駛';

  @override
  String get navArriveDestination => '已抵達目的地';

  @override
  String navRoundaboutExit(String exit) {
    return '進入圓環後，請走第 $exit 個出口';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => '選單';

  @override
  String get settingsTitle => '設定';

  @override
  String get doneLabel => '完成';

  @override
  String get cancelLabel => '取消';

  @override
  String get saveLabel => '儲存';

  @override
  String get backLabel => '返回';

  @override
  String get openLabel => '開啟';

  @override
  String get loadLabel => '載入';

  @override
  String get retryLabel => '重試';

  @override
  String get dismissLabel => '關閉';

  @override
  String get offLabel => '關閉';

  @override
  String get systemDefaultLabel => '系統語言';

  @override
  String get groupLabel => '車隊';

  @override
  String get rideWithOthersLabel => '車隊同行';

  @override
  String get joinWithCodeLabel => '輸入代碼加入';

  @override
  String get startGroupRideLabel => '發起車隊騎行';

  @override
  String get joinRideLabel => '加入車隊';

  @override
  String get editRouteLabel => '編輯路線';

  @override
  String get recordRouteLabel => '記錄路線';

  @override
  String get trySimulatedRideLabel => '試用模擬騎行';

  @override
  String rejoinRideLabel(String code) {
    return '回到車隊 $code';
  }

  @override
  String get recallPlannedRouteTitle => '載入已規劃路線';

  @override
  String get viewRideAndExportsLabel => '檢視騎行與匯出';

  @override
  String get shareRideDiagnosticsLabel => '分享騎行診斷';

  @override
  String get retryRestoreLabel => '重新恢復';

  @override
  String get keepCodeForNextTime => '下次保留此代碼';

  @override
  String get forgetSavedCode => '忘記已儲存代碼';

  @override
  String get updateAppLabel => '更新 Tail End Charlie';

  @override
  String get tryAgainLabel => '再試一次';

  @override
  String get scanInvitationTooltip => '掃描邀請碼';

  @override
  String get pasteRideCodeTooltip => '貼上車隊代碼';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => '回報';

  @override
  String get tellGroupLabel => '通知車隊';

  @override
  String get leaveLabel => '離開';

  @override
  String get rainLockLabel => '防誤觸雨鎖';

  @override
  String get followMeLabel => '回到定位';

  @override
  String get settingsSectionYou => '騎士';

  @override
  String get setUpRiderProfile => '設定騎士資料';

  @override
  String get settingsSectionLanguage => '語言';

  @override
  String get languagePickerTitle => '應用程式語言';

  @override
  String get languageSearchHint => '搜尋語言';

  @override
  String get languageSystemSubtitle => '跟隨手機系統語言';

  @override
  String get settingsSectionRidingScreen => '騎行畫面';

  @override
  String get ridingDisplaySizeLabel => '騎行顯示尺寸';

  @override
  String get ridingDisplaySizeNote => '放大轉彎箭頭、導航指示與距離。';

  @override
  String get showMappedSpeedLimit => '顯示地圖速限';

  @override
  String get showMappedSpeedLimitSubtitle => '以當地單位顯示地圖速限，請一律以道路標誌為準。';

  @override
  String get zoomMapWithSpeed => '依車速自動縮放地圖';

  @override
  String get showRouteTimeAndDistance => '顯示剩餘時間與距離';

  @override
  String get showGroupMiniMap => '顯示車隊小地圖';

  @override
  String get useRoleDefault => '套用我的角色預設值';

  @override
  String get settingsSectionSpokenGuidance => '語音導航';

  @override
  String get speakTurnInstructions => '語音播報轉向指示';

  @override
  String get settingsSectionHelmetHandlebar => '安全帽與手把';

  @override
  String get handlebarControllerLabel => '手把控制器';

  @override
  String get duckBackgroundMusic => '播報時降低背景音樂';

  @override
  String get headsetWakeTone => '藍牙耳機喚醒音 (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => '以通話音訊播報提示';

  @override
  String get testHelmetAudio => '測試安全帽音訊';

  @override
  String get playingHelmetAudioCheck => '正在播放安全帽音訊測試…';

  @override
  String get settingsSectionSafetyRecording => '安全與自動記錄';

  @override
  String get crashDetectionTitle => '倒車與碰撞偵測';

  @override
  String autoRecordRidesOver(String distance) {
    return '超過 $distance 自動開始記錄';
  }

  @override
  String get settingsSectionOfflineMaps => '離線旅遊地圖';

  @override
  String get regionalOfflinePacks => '區域離線地圖包';

  @override
  String get regionalOfflinePacksSubtitle => '選擇正式推出時想要的騎行區域。';

  @override
  String get settingsSectionMap => '地圖';

  @override
  String get mapAppearanceLabel => '外觀';

  @override
  String get daytimeMapLabel => '日間地圖';

  @override
  String get mapLayersTitle => '地圖圖層';

  @override
  String get mapLayersSubtitle => '選擇要在地圖顯示的額外圖層';

  @override
  String get settingsSectionDistanceUnits => '距離單位';

  @override
  String get useAutomaticUnits => '使用自動單位';

  @override
  String get settingsSectionHeatmap => '全球騎行熱力圖';

  @override
  String get settingsSectionAbout => '關於';

  @override
  String get privacyPolicyLabel => '隱私權政策';

  @override
  String get termsOfUseLabel => '使用條款';

  @override
  String get betaSupportLabel => '測試版支援';

  @override
  String get bikeFuelRangeTitle => '愛車續航里程';

  @override
  String customTypicalRange(String unit) {
    return '一般滿油續航 ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return '備用油警示 ($unit)';
  }

  @override
  String get clearTankRange => '清除續航設定';

  @override
  String get roadQualityPreference => '路況偏好';

  @override
  String get stayOnMainUrbanRoads => '市區維持主幹道';

  @override
  String get stayOnMainUrbanRoadsSubtitle => '避開狹窄巷弄與社區捷徑';

  @override
  String roadRulesForCountry(String country) {
    return '交通規則 · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return '跨國路線 · $count 個國家/地區';
  }

  @override
  String get driveOnLeft => '靠左行駛';

  @override
  String get driveOnRight => '靠右行駛';

  @override
  String get camerasProhibited => '禁止測速照相提醒';

  @override
  String get fixedCamerasOnly => '僅限固定測速照相';

  @override
  String get cameraAlertsAllowed => '允許測速提醒';

  @override
  String get noGeneralToll => '無一般通行費';

  @override
  String get checkLocalTolls => '請確認當地通行費';

  @override
  String get checkLocalFuelGrade => '請確認當地油品';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle => '進階路線規劃工具選配，車隊同行本身永久免費。';

  @override
  String get tecProAlwaysFree =>
      '對所有騎士與車隊永久免費。加入車隊、安全通報、路口留守交接、單人導航與公開車友據點編輯永不需付費。';

  @override
  String get tecProOpenBeta => '公開測試期間所有功能皆已開放，Pro 方案將於正式上架時推出。';

  @override
  String get tecProFreeAndPro => '免費與 Pro';

  @override
  String get tecProPlans => '方案';

  @override
  String get tecProAvailableAtLaunch => '正式上架時推出';

  @override
  String get tecProRestorePurchases => '恢復購買';

  @override
  String get tecProRestoring => '恢復中…';

  @override
  String tecProContinueWith(String plan) {
    return '繼續選擇 $plan';
  }

  @override
  String get routeStyleDirect => '直達';

  @override
  String get routeStyleFlowing => '流暢';

  @override
  String get routeStyleTwisty => '彎道';

  @override
  String get routeStyleVeryTwisty => '極致彎道';

  @override
  String get navigateOrExportTitle => '導航或匯出';

  @override
  String get plannedFuelStopsTitle => '規劃加油站';

  @override
  String get addFuelStopsToRoute => '將加油站加入路線';

  @override
  String get contingencyBackupLabel => '備用加油站';

  @override
  String get saveOnFuelStrategy => '省油錢優先';

  @override
  String get balancedFuelStrategy => '均衡';

  @override
  String get minDetourStrategy => '最少繞路';

  @override
  String get navTurnLeft => '請左轉';

  @override
  String get navTurnRight => '請右轉';

  @override
  String get navSlightLeft => '請微靠左行駛';

  @override
  String get navSlightRight => '請微靠右行駛';

  @override
  String get navSharpLeft => '請急左轉';

  @override
  String get navSharpRight => '請急右轉';

  @override
  String get navMakeUTurn => '請迴轉';

  @override
  String get navContinueStraight => '請繼續直行';

  @override
  String get navKeepLeft => '請靠左行駛';

  @override
  String get navKeepRight => '請靠右行駛';

  @override
  String get navArriveDestination => '已抵達目的地';

  @override
  String navRoundaboutExit(String exit) {
    return '進入圓環後，請走第 $exit 個出口';
  }
}
