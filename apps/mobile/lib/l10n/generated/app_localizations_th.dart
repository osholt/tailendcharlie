// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'เมนู';

  @override
  String get settingsTitle => 'การตั้งค่า';

  @override
  String get doneLabel => 'เสร็จสิ้น';

  @override
  String get cancelLabel => 'ยกเลิก';

  @override
  String get saveLabel => 'บันทึก';

  @override
  String get backLabel => 'ย้อนกลับ';

  @override
  String get openLabel => 'เปิด';

  @override
  String get loadLabel => 'โหลด';

  @override
  String get retryLabel => 'ลองอีกครั้ง';

  @override
  String get dismissLabel => 'ปิด';

  @override
  String get offLabel => 'ปิด';

  @override
  String get systemDefaultLabel => 'ภาษาของระบบ';

  @override
  String get groupLabel => 'กลุ่ม';

  @override
  String get rideWithOthersLabel => 'ออกทริปเป็นกลุ่ม';

  @override
  String get joinWithCodeLabel => 'เข้าร่วมด้วยรหัส';

  @override
  String get startGroupRideLabel => 'เริ่มทริปกลุ่ม';

  @override
  String get joinRideLabel => 'เข้าร่วมทริป';

  @override
  String get editRouteLabel => 'แก้ไขเส้นทาง';

  @override
  String get recordRouteLabel => 'บันทึกเส้นทาง';

  @override
  String get trySimulatedRideLabel => 'ลองขับขี่จำลอง';

  @override
  String rejoinRideLabel(String code) {
    return 'กลับเข้าสู่ทริป $code';
  }

  @override
  String get recallPlannedRouteTitle => 'เรียกเส้นทางที่วางแผนไว้';

  @override
  String get viewRideAndExportsLabel => 'ดูทริปและส่งออก';

  @override
  String get shareRideDiagnosticsLabel => 'แชร์ข้อมูลวินิจฉัย';

  @override
  String get retryRestoreLabel => 'ลองกู้คืนอีกครั้ง';

  @override
  String get keepCodeForNextTime => 'จำรหัสนี้ไว้สำหรับครั้งถัดไป';

  @override
  String get forgetSavedCode => 'ลบรหัสที่บันทึกไว้';

  @override
  String get updateAppLabel => 'อัปเดต Tail End Charlie';

  @override
  String get tryAgainLabel => 'ลองอีกครั้ง';

  @override
  String get scanInvitationTooltip => 'สแกนรหัสคำเชิญ';

  @override
  String get pasteRideCodeTooltip => 'วางรหัสทริป';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'แจ้งเหตุ';

  @override
  String get tellGroupLabel => 'แจ้งกลุ่ม';

  @override
  String get leaveLabel => 'ออก';

  @override
  String get rainLockLabel => 'ล็อกกันฝน';

  @override
  String get followMeLabel => 'กึ่งกลาง';

  @override
  String get settingsSectionYou => 'โปรไฟล์';

  @override
  String get setUpRiderProfile => 'ตั้งค่าโปรไฟล์ผู้ขับขี่';

  @override
  String get settingsSectionLanguage => 'ภาษา';

  @override
  String get languagePickerTitle => 'ภาษาของแอป';

  @override
  String get languageSearchHint => 'ค้นหาภาษา';

  @override
  String get languageSystemSubtitle => 'ใช้ตามภาษาของโทรศัพท์';

  @override
  String get settingsSectionRidingScreen => 'หน้าจอขณะขี่';

  @override
  String get ridingDisplaySizeLabel => 'ขนาดการแสดงผลขณะขี่';

  @override
  String get ridingDisplaySizeNote =>
      'ลูกศรเลี้ยว คำแนะนำ และระยะทางขนาดใหญ่ขึ้น';

  @override
  String get showMappedSpeedLimit => 'แสดงจำกัดความเร็วจากแผนที่';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'แสดงตามหน่วยท้องถิ่น ป้ายจราจรริมถนนมีผลบังคับใช้เสมอ';

  @override
  String get zoomMapWithSpeed => 'ปรับซูมแผนที่ตามความเร็ว';

  @override
  String get showRouteTimeAndDistance => 'แสดงเวลาและระยะทางที่เหลือ';

  @override
  String get showGroupMiniMap => 'แสดงแผนที่ย่อของกลุ่ม';

  @override
  String get useRoleDefault => 'ใช้ค่าเริ่มต้นตามบทบาทของฉัน';

  @override
  String get settingsSectionSpokenGuidance => 'การนำทางด้วยเสียง';

  @override
  String get speakTurnInstructions => 'อ่านคำแนะนำการเลี้ยว';

  @override
  String get settingsSectionHelmetHandlebar => 'หมวกกันน็อกและแฮนด์';

  @override
  String get handlebarControllerLabel => 'ปุ่มควบคุมบนแฮนด์';

  @override
  String get duckBackgroundMusic => 'ลดเสียงเพลงระหว่างคำแนะนำ';

  @override
  String get headsetWakeTone => 'เสียงปลุกอินเตอร์คอม (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'ใช้ช่องเสียงโทรศัพท์สำหรับคำแนะนำ';

  @override
  String get testHelmetAudio => 'ทดสอบเสียงในหมวก';

  @override
  String get playingHelmetAudioCheck => 'กำลังเล่นเสียงทดสอบ…';

  @override
  String get settingsSectionSafetyRecording =>
      'ความปลอดภัยและการบันทึกอัตโนมัติ';

  @override
  String get crashDetectionTitle => 'ตรวจจับการล้มและอุบัติเหตุ';

  @override
  String autoRecordRidesOver(String distance) {
    return 'บันทึกอัตโนมัติเมื่อขี่เกิน $distance';
  }

  @override
  String get settingsSectionOfflineMaps => 'แผนที่ทัวร์ริ่งออฟไลน์';

  @override
  String get regionalOfflinePacks => 'ชุดแผนที่ออฟไลน์รายภูมิภาค';

  @override
  String get regionalOfflinePacksSubtitle =>
      'เลือกภูมิภาคที่ต้องการเมื่อเปิดใช้งานจริง';

  @override
  String get settingsSectionMap => 'แผนที่';

  @override
  String get mapAppearanceLabel => 'รูปแบบสี';

  @override
  String get daytimeMapLabel => 'แผนที่กลางวัน';

  @override
  String get mapLayersTitle => 'ชั้นข้อมูลแผนที่';

  @override
  String get mapLayersSubtitle => 'เลือกชั้นข้อมูลเสริมบนแผนที่';

  @override
  String get settingsSectionDistanceUnits => 'หน่วยระยะทาง';

  @override
  String get useAutomaticUnits => 'ใช้หน่วยอัตโนมัติ';

  @override
  String get settingsSectionHeatmap => 'แผนที่ความนิยมเส้นทางทั่วโลก';

  @override
  String get settingsSectionAbout => 'เกี่ยวกับ';

  @override
  String get privacyPolicyLabel => 'นโยบายความเป็นส่วนตัว';

  @override
  String get termsOfUseLabel => 'ข้อกำหนดการใช้งาน';

  @override
  String get betaSupportLabel => 'ฝ่ายสนับสนุนรุ่นเบตา';

  @override
  String get bikeFuelRangeTitle => 'ระยะทางต่อถังน้ำมัน';

  @override
  String customTypicalRange(String unit) {
    return 'ระยะทางปกติ ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'เตือนน้ำมันสำรอง ($unit)';
  }

  @override
  String get clearTankRange => 'ล้างระยะทางน้ำมัน';

  @override
  String get roadQualityPreference => 'ประเภทถนนที่ต้องการ';

  @override
  String get stayOnMainUrbanRoads => 'ใช้ถนนสายหลักในเมือง';

  @override
  String get stayOnMainUrbanRoadsSubtitle => 'หลีกเลี่ยงซอยแคบและทางลัดในชุมชน';

  @override
  String roadRulesForCountry(String country) {
    return 'กฎจราจร · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'ผ่านแดน · $count ประเทศ';
  }

  @override
  String get driveOnLeft => 'ขับชิดซ้าย';

  @override
  String get driveOnRight => 'ขับชิดขวา';

  @override
  String get camerasProhibited => 'ห้ามแจ้งเตือนกล้องตรวจจับความเร็ว';

  @override
  String get fixedCamerasOnly => 'เฉพาะกล้องถาวรเท่านั้น';

  @override
  String get cameraAlertsAllowed => 'อนุญาตการแจ้งเตือน';

  @override
  String get noGeneralToll => 'ไม่มีค่าผ่านทางทั่วไป';

  @override
  String get checkLocalTolls => 'ตรวจสอบค่าผ่านทางท้องถิ่น';

  @override
  String get checkLocalFuelGrade => 'ตรวจสอบชนิดน้ำมันท้องถิ่น';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'เครื่องมือวางแผนเพิ่มเติม การออกทริปกลุ่มยังคงใช้งานฟรี';

  @override
  String get tecProAlwaysFree =>
      'ฟรีตลอดไปสำหรับผู้ขับขี่และทุกกลุ่ม การเข้าร่วม แจ้งเตือนความปลอดภัย ระบบปล่อยมาร์กเกอร์ นำทางเดี่ยว และจุดแวะสาธารณะไม่ต้องใช้ Pro';

  @override
  String get tecProOpenBeta =>
      'เปิดใช้ทุกฟีเจอร์ในช่วงโอเพนเบตา แพ็กเกจ Pro จะเปิดใช้งานเมื่อเปิดตัวสาธารณะ';

  @override
  String get tecProFreeAndPro => 'ฟรีและ Pro';

  @override
  String get tecProPlans => 'แพ็กเกจ';

  @override
  String get tecProAvailableAtLaunch => 'พร้อมใช้งานเมื่อเปิดตัว';

  @override
  String get tecProRestorePurchases => 'กู้คืนการซื้อ';

  @override
  String get tecProRestoring => 'กำลังกู้คืน…';

  @override
  String tecProContinueWith(String plan) {
    return 'ดำเนินการต่อด้วย $plan';
  }

  @override
  String get routeStyleDirect => 'ทางตรง';

  @override
  String get routeStyleFlowing => 'ลื่นไหล';

  @override
  String get routeStyleTwisty => 'ทางโค้ง';

  @override
  String get routeStyleVeryTwisty => 'โค้งเยอะพิเศษ';

  @override
  String get navigateOrExportTitle => 'นำทางหรือส่งออก';

  @override
  String get plannedFuelStopsTitle => 'จุดแวะเติมน้ำมันที่วางแผนไว้';

  @override
  String get addFuelStopsToRoute => 'เพิ่มปั๊มน้ำมันลงในเส้นทาง';

  @override
  String get contingencyBackupLabel => 'จุดสำรอง';

  @override
  String get saveOnFuelStrategy => 'ประหยัดค่าน้ำมัน';

  @override
  String get balancedFuelStrategy => 'สมดุล';

  @override
  String get minDetourStrategy => 'อ้อมน้อยที่สุด';

  @override
  String get navTurnLeft => 'เลี้ยวซ้าย';

  @override
  String get navTurnRight => 'เลี้ยวขวา';

  @override
  String get navSlightLeft => 'เบี่ยงซ้ายเล็กน้อย';

  @override
  String get navSlightRight => 'เบี่ยงขวาเล็กน้อย';

  @override
  String get navSharpLeft => 'หักศอกซ้าย';

  @override
  String get navSharpRight => 'หักศอกขวา';

  @override
  String get navMakeUTurn => 'กลับรถ';

  @override
  String get navContinueStraight => 'ตรงไป';

  @override
  String get navKeepLeft => 'ชิดซ้าย';

  @override
  String get navKeepRight => 'ชิดขวา';

  @override
  String get navArriveDestination => 'ถึงจุดหมายแล้ว';

  @override
  String navRoundaboutExit(String exit) {
    return 'ที่วงเวียน ออกทางออกที่ $exit';
  }
}
