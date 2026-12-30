// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menu';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get doneLabel => 'Xong';

  @override
  String get cancelLabel => 'Hủy';

  @override
  String get saveLabel => 'Lưu';

  @override
  String get backLabel => 'Quay lại';

  @override
  String get openLabel => 'Mở';

  @override
  String get loadLabel => 'Tải';

  @override
  String get retryLabel => 'Thử lại';

  @override
  String get dismissLabel => 'Đóng';

  @override
  String get offLabel => 'Tắt';

  @override
  String get systemDefaultLabel => 'Ngôn ngữ hệ thống';

  @override
  String get groupLabel => 'Đoàn';

  @override
  String get rideWithOthersLabel => 'Đi theo đoàn';

  @override
  String get joinWithCodeLabel => 'Tham gia bằng mã';

  @override
  String get startGroupRideLabel => 'Tạo chuyến đi theo đoàn';

  @override
  String get joinRideLabel => 'Tham gia chuyến đi';

  @override
  String get editRouteLabel => 'Sửa lộ trình';

  @override
  String get recordRouteLabel => 'Ghi lại lộ trình';

  @override
  String get trySimulatedRideLabel => 'Thử chuyến đi mô phỏng';

  @override
  String rejoinRideLabel(String code) {
    return 'Quay lại chuyến đi $code';
  }

  @override
  String get recallPlannedRouteTitle => 'Mở lộ trình đã lập';

  @override
  String get viewRideAndExportsLabel => 'Xem chuyến đi & xuất tệp';

  @override
  String get shareRideDiagnosticsLabel => 'Chia sẻ chẩn đoán';

  @override
  String get retryRestoreLabel => 'Thử khôi phục lại';

  @override
  String get keepCodeForNextTime => 'Lưu mã này cho lần sau';

  @override
  String get forgetSavedCode => 'Xóa mã đã lưu';

  @override
  String get updateAppLabel => 'Cập nhật Tail End Charlie';

  @override
  String get tryAgainLabel => 'Thử lại';

  @override
  String get scanInvitationTooltip => 'Quét mã mời';

  @override
  String get pasteRideCodeTooltip => 'Dán mã chuyến đi';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Báo cáo';

  @override
  String get tellGroupLabel => 'Báo đoàn';

  @override
  String get leaveLabel => 'Rời đi';

  @override
  String get rainLockLabel => 'Khóa mưa';

  @override
  String get followMeLabel => 'Về vị trí';

  @override
  String get settingsSectionYou => 'Hồ sơ';

  @override
  String get setUpRiderProfile => 'Thiết lập hồ sơ biker';

  @override
  String get settingsSectionLanguage => 'Ngôn ngữ';

  @override
  String get languagePickerTitle => 'Ngôn ngữ ứng dụng';

  @override
  String get languageSearchHint => 'Tìm ngôn ngữ';

  @override
  String get languageSystemSubtitle => 'Theo ngôn ngữ điện thoại';

  @override
  String get settingsSectionRidingScreen => 'Màn hình khi chạy';

  @override
  String get ridingDisplaySizeLabel => 'Cỡ hiển thị khi chạy xe';

  @override
  String get ridingDisplaySizeNote =>
      'Mũi tên rẽ, chỉ dẫn và khoảng cách lớn hơn.';

  @override
  String get showMappedSpeedLimit => 'Hiện giới hạn tốc độ';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Giới hạn trên bản đồ theo đơn vị địa phương. Biển báo thực tế luôn ưu tiên.';

  @override
  String get zoomMapWithSpeed => 'Tự thu phóng theo tốc độ';

  @override
  String get showRouteTimeAndDistance =>
      'Hiện thời gian và quãng đường còn lại';

  @override
  String get showGroupMiniMap => 'Hiện bản đồ thu nhỏ của đoàn';

  @override
  String get useRoleDefault => 'Dùng mặc định cho vai trò của tôi';

  @override
  String get settingsSectionSpokenGuidance => 'Dẫn đường bằng giọng nói';

  @override
  String get speakTurnInstructions => 'Đọc chỉ dẫn rẽ';

  @override
  String get settingsSectionHelmetHandlebar => 'Mũ bảo hiểm & ghi đông';

  @override
  String get handlebarControllerLabel => 'Bộ điều khiển trên ghi đông';

  @override
  String get duckBackgroundMusic => 'Giảm nhạc nền khi có chỉ dẫn';

  @override
  String get headsetWakeTone => 'Âm đánh thức tai nghe (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Dùng kênh cuộc gọi cho chỉ dẫn';

  @override
  String get testHelmetAudio => 'Thử âm thanh mũ bảo hiểm';

  @override
  String get playingHelmetAudioCheck => 'Đang phát kiểm tra âm thanh…';

  @override
  String get settingsSectionSafetyRecording =>
      'An toàn & tự động ghi hành trình';

  @override
  String get crashDetectionTitle => 'Phát hiện té ngã';

  @override
  String autoRecordRidesOver(String distance) {
    return 'Tự động ghi chuyến đi trên $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'Bản đồ ngoại tuyến';

  @override
  String get regionalOfflinePacks => 'Gói bản đồ ngoại tuyến theo vùng';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Chọn khu vực bạn muốn khi ra mắt.';

  @override
  String get settingsSectionMap => 'Bản đồ';

  @override
  String get mapAppearanceLabel => 'Giao diện';

  @override
  String get daytimeMapLabel => 'Bản đồ ban ngày';

  @override
  String get mapLayersTitle => 'Lớp bản đồ';

  @override
  String get mapLayersSubtitle => 'Các lớp tùy chọn hiển thị trên bản đồ';

  @override
  String get settingsSectionDistanceUnits => 'Đơn vị khoảng cách';

  @override
  String get useAutomaticUnits => 'Dùng đơn vị tự động';

  @override
  String get settingsSectionHeatmap => 'Bản đồ nhiệt toàn cầu';

  @override
  String get settingsSectionAbout => 'Giới thiệu';

  @override
  String get privacyPolicyLabel => 'Chính sách quyền riêng tư';

  @override
  String get termsOfUseLabel => 'Điều khoản sử dụng';

  @override
  String get betaSupportLabel => 'Hỗ trợ bản beta';

  @override
  String get bikeFuelRangeTitle => 'Tầm hoạt động bình xăng';

  @override
  String customTypicalRange(String unit) {
    return 'Quãng đường mỗi bình ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Cảnh báo xăng dự phòng ($unit)';
  }

  @override
  String get clearTankRange => 'Xóa tầm hoạt động';

  @override
  String get roadQualityPreference => 'Loại đường ưu tiên';

  @override
  String get stayOnMainUrbanRoads => 'Đi đường trục chính trong thành phố';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Tránh hẻm nhỏ và đường tắt khu dân cư';

  @override
  String roadRulesForCountry(String country) {
    return 'Luật giao thông · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Qua biên giới · $count quốc gia';
  }

  @override
  String get driveOnLeft => 'Đi bên trái';

  @override
  String get driveOnRight => 'Đi bên phải';

  @override
  String get camerasProhibited => 'Cấm cảnh báo camera tốc độ';

  @override
  String get fixedCamerasOnly => 'Chỉ camera cố định';

  @override
  String get cameraAlertsAllowed => 'Cho phép cảnh báo';

  @override
  String get noGeneralToll => 'Không có phí cầu đường chung';

  @override
  String get checkLocalTolls => 'Kiểm tra phí địa phương';

  @override
  String get checkLocalFuelGrade => 'Kiểm tra loại xăng địa phương';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'Công cụ lập kế hoạch mở rộng. Chạy theo đoàn luôn miễn phí.';

  @override
  String get tecProAlwaysFree =>
      'Luôn miễn phí cho mọi biker và đoàn xe. Tham gia, cảnh báo an toàn, chốt ngã rẽ, dẫn đường cá nhân và điểm dừng công cộng không bao giờ cần Pro.';

  @override
  String get tecProOpenBeta =>
      'Tất cả tính năng đều mở trong bản thử nghiệm. Gói Pro sẽ ra mắt khi phát hành chính thức.';

  @override
  String get tecProFreeAndPro => 'Miễn phí & Pro';

  @override
  String get tecProPlans => 'Các gói';

  @override
  String get tecProAvailableAtLaunch => 'Có sẵn khi ra mắt';

  @override
  String get tecProRestorePurchases => 'Khôi phục giao dịch';

  @override
  String get tecProRestoring => 'Đang khôi phục…';

  @override
  String tecProContinueWith(String plan) {
    return 'Tiếp tục với $plan';
  }

  @override
  String get routeStyleDirect => 'Ngắn nhất';

  @override
  String get routeStyleFlowing => 'Êm ái';

  @override
  String get routeStyleTwisty => 'Đường đèo cua';

  @override
  String get routeStyleVeryTwisty => 'Nhiều cua gắt';

  @override
  String get navigateOrExportTitle => 'Dẫn đường hoặc xuất tệp';

  @override
  String get plannedFuelStopsTitle => 'Trạm xăng đã lên kế hoạch';

  @override
  String get addFuelStopsToRoute => 'Thêm trạm xăng vào lộ trình';

  @override
  String get contingencyBackupLabel => 'Trạm dự phòng';

  @override
  String get saveOnFuelStrategy => 'Tiết kiệm xăng';

  @override
  String get balancedFuelStrategy => 'Cân bằng';

  @override
  String get minDetourStrategy => 'Ít vòng nhất';

  @override
  String get navTurnLeft => 'Rẽ trái';

  @override
  String get navTurnRight => 'Rẽ phải';

  @override
  String get navSlightLeft => 'Chếch sang trái';

  @override
  String get navSlightRight => 'Chếch sang phải';

  @override
  String get navSharpLeft => 'Rẽ ngoặt sang trái';

  @override
  String get navSharpRight => 'Rẽ ngoặt sang phải';

  @override
  String get navMakeUTurn => 'Quay đầu xe';

  @override
  String get navContinueStraight => 'Đi thẳng';

  @override
  String get navKeepLeft => 'Đi làn bên trái';

  @override
  String get navKeepRight => 'Đi làn bên phải';

  @override
  String get navArriveDestination => 'Đã đến điểm đích';

  @override
  String navRoundaboutExit(String exit) {
    return 'Tại vòng xuyến, ra lối thứ $exit';
  }
}
