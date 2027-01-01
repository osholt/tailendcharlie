// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => '메뉴';

  @override
  String get settingsTitle => '설정';

  @override
  String get doneLabel => '완료';

  @override
  String get cancelLabel => '취소';

  @override
  String get saveLabel => '저장';

  @override
  String get backLabel => '뒤로';

  @override
  String get openLabel => '열기';

  @override
  String get loadLabel => '불러오기';

  @override
  String get retryLabel => '다시 시도';

  @override
  String get dismissLabel => '닫기';

  @override
  String get offLabel => '끄기';

  @override
  String get systemDefaultLabel => '시스템 언어';

  @override
  String get groupLabel => '그룹';

  @override
  String get rideWithOthersLabel => '그룹 라이딩';

  @override
  String get joinWithCodeLabel => '코드로 참가';

  @override
  String get startGroupRideLabel => '그룹 라이딩 시작';

  @override
  String get joinRideLabel => '라이딩 참가';

  @override
  String get editRouteLabel => '경로 편집';

  @override
  String get recordRouteLabel => '경로 기록';

  @override
  String get trySimulatedRideLabel => '모의 주행 체험';

  @override
  String rejoinRideLabel(String code) {
    return '라이딩 $code 다시 참가';
  }

  @override
  String get recallPlannedRouteTitle => '계획된 경로 불러오기';

  @override
  String get viewRideAndExportsLabel => '주행 보기 및 내보내기';

  @override
  String get shareRideDiagnosticsLabel => '주행 진단 공유';

  @override
  String get retryRestoreLabel => '복구 다시 시도';

  @override
  String get keepCodeForNextTime => '다음에도 이 코드 유지';

  @override
  String get forgetSavedCode => '저장된 코드 삭제';

  @override
  String get updateAppLabel => 'Tail End Charlie 업데이트';

  @override
  String get tryAgainLabel => '다시 시도';

  @override
  String get scanInvitationTooltip => '초대 코드 스캔';

  @override
  String get pasteRideCodeTooltip => '라이딩 코드 붙여넣기';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => '제보';

  @override
  String get tellGroupLabel => '그룹 알림';

  @override
  String get leaveLabel => '나가기';

  @override
  String get rainLockLabel => '빗물 잠금';

  @override
  String get followMeLabel => '내 위치';

  @override
  String get settingsSectionYou => '라이더';

  @override
  String get setUpRiderProfile => '라이더 프로필 설정';

  @override
  String get settingsSectionLanguage => '언어';

  @override
  String get languagePickerTitle => '앱 언어';

  @override
  String get languageSearchHint => '언어 검색';

  @override
  String get languageSystemSubtitle => '휴대폰 언어 설정을 따름';

  @override
  String get settingsSectionRidingScreen => '주행 화면';

  @override
  String get ridingDisplaySizeLabel => '주행 표시 크기';

  @override
  String get ridingDisplaySizeNote => '더 큰 회전 화살표, 안내 및 거리 표시.';

  @override
  String get showMappedSpeedLimit => '지도 제한속도 표시';

  @override
  String get showMappedSpeedLimitSubtitle =>
      '현지 단위 기준 지도 정보입니다. 실제 도로 표지판이 우선입니다.';

  @override
  String get zoomMapWithSpeed => '속도에 맞춰 지도 확대/축소';

  @override
  String get showRouteTimeAndDistance => '남은 시간과 거리 표시';

  @override
  String get showGroupMiniMap => '그룹 미니맵 표시';

  @override
  String get useRoleDefault => '내 역할 기본값 사용';

  @override
  String get settingsSectionSpokenGuidance => '음성 안내';

  @override
  String get speakTurnInstructions => '회전 안내 음성 출력';

  @override
  String get settingsSectionHelmetHandlebar => '헬멧 및 핸들바';

  @override
  String get handlebarControllerLabel => '핸들바 컨트롤러';

  @override
  String get duckBackgroundMusic => '안내 중 배경 음악 줄이기';

  @override
  String get headsetWakeTone => '인터콤 깨우기 신호음 (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => '안내에 통화 오디오 사용';

  @override
  String get testHelmetAudio => '헬멧 오디오 테스트';

  @override
  String get playingHelmetAudioCheck => '헬멧 오디오 테스트 재생 중…';

  @override
  String get settingsSectionSafetyRecording => '안전 및 자동 기록';

  @override
  String get crashDetectionTitle => '전도·충돌 감지';

  @override
  String autoRecordRidesOver(String distance) {
    return '$distance 이상 주행 자동 기록';
  }

  @override
  String get settingsSectionOfflineMaps => '오프라인 투어링 지도';

  @override
  String get regionalOfflinePacks => '지역 오프라인 팩';

  @override
  String get regionalOfflinePacksSubtitle => '정식 출시 시 원하는 투어링 지역을 선택하세요.';

  @override
  String get settingsSectionMap => '지도';

  @override
  String get mapAppearanceLabel => '화면 테마';

  @override
  String get daytimeMapLabel => '주간 지도';

  @override
  String get mapLayersTitle => '지도 레이어';

  @override
  String get mapLayersSubtitle => '지도에 표시할 선택 레이어';

  @override
  String get settingsSectionDistanceUnits => '거리 단위';

  @override
  String get useAutomaticUnits => '자동 단위 사용';

  @override
  String get settingsSectionHeatmap => '글로벌 주행 히트맵';

  @override
  String get settingsSectionAbout => '정보';

  @override
  String get privacyPolicyLabel => '개인정보 처리방침';

  @override
  String get termsOfUseLabel => '이용약관';

  @override
  String get betaSupportLabel => '베타 지원';

  @override
  String get bikeFuelRangeTitle => '바이크 주행가능거리';

  @override
  String customTypicalRange(String unit) {
    return '평균 주행거리 ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return '예비연료 경고 ($unit)';
  }

  @override
  String get clearTankRange => '주행거리 초기화';

  @override
  String get roadQualityPreference => '도로 성향';

  @override
  String get stayOnMainUrbanRoads => '도심에서는 간선도로 유지';

  @override
  String get stayOnMainUrbanRoadsSubtitle => '좁은 이면도로와 골목길 우회';

  @override
  String roadRulesForCountry(String country) {
    return '도로 규정 · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return '국경 통과 · $count개국';
  }

  @override
  String get driveOnLeft => '좌측 통행';

  @override
  String get driveOnRight => '우측 통행';

  @override
  String get camerasProhibited => '단속 카메라 알림 금지';

  @override
  String get fixedCamerasOnly => '고정식 카메라만 허용';

  @override
  String get cameraAlertsAllowed => '알림 허용';

  @override
  String get noGeneralToll => '일반 통행료 없음';

  @override
  String get checkLocalTolls => '현지 통행료 확인';

  @override
  String get checkLocalFuelGrade => '현지 유종 확인';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle => '더 풍부한 투어링 계획 도구. 그룹 라이딩 자체는 무료로 유지됩니다.';

  @override
  String get tecProAlwaysFree =>
      '모든 라이더와 그룹에 영구 무료입니다. 참가, 안전 알림, 교차로 마커 인계, 단독 내비게이션, 공개 장소 편집에는 Pro가 필요하지 않습니다.';

  @override
  String get tecProOpenBeta =>
      '오픈 베타 기간에는 모든 기능이 열려 있습니다. Pro 플랜은 정식 출시 시 활성화됩니다.';

  @override
  String get tecProFreeAndPro => '무료 및 Pro';

  @override
  String get tecProPlans => '요금제';

  @override
  String get tecProAvailableAtLaunch => '정식 출시 시 제공';

  @override
  String get tecProRestorePurchases => '구매 복원';

  @override
  String get tecProRestoring => '복원 중…';

  @override
  String tecProContinueWith(String plan) {
    return '$plan으로 계속';
  }

  @override
  String get routeStyleDirect => '직통';

  @override
  String get routeStyleFlowing => '여유';

  @override
  String get routeStyleTwisty => '와인딩';

  @override
  String get routeStyleVeryTwisty => '극한 와인딩';

  @override
  String get navigateOrExportTitle => '내비게이션 또는 내보내기';

  @override
  String get plannedFuelStopsTitle => '주유 계획';

  @override
  String get addFuelStopsToRoute => '경로에 주유소 추가';

  @override
  String get contingencyBackupLabel => '예비 주유소';

  @override
  String get saveOnFuelStrategy => '주유비 절약';

  @override
  String get balancedFuelStrategy => '균형';

  @override
  String get minDetourStrategy => '최소 우회';

  @override
  String get navTurnLeft => '좌회전하세요';

  @override
  String get navTurnRight => '우회전하세요';

  @override
  String get navSlightLeft => '왼쪽 완만한 길로 가세요';

  @override
  String get navSlightRight => '오른쪽 완만한 길로 가세요';

  @override
  String get navSharpLeft => '왼쪽 급회전하세요';

  @override
  String get navSharpRight => '오른쪽 급회전하세요';

  @override
  String get navMakeUTurn => '유턴하세요';

  @override
  String get navContinueStraight => '직진하세요';

  @override
  String get navKeepLeft => '왼쪽 차선을 유지하세요';

  @override
  String get navKeepRight => '오른쪽 차선을 유지하세요';

  @override
  String get navArriveDestination => '목적지에 도착했습니다';

  @override
  String navRoundaboutExit(String exit) {
    return '회전교차로에서 $exit번 출구로 나가세요';
  }
}
