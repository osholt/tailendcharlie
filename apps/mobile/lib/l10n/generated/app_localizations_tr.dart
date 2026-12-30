// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'Menü';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get doneLabel => 'Bitti';

  @override
  String get cancelLabel => 'İptal';

  @override
  String get saveLabel => 'Kaydet';

  @override
  String get backLabel => 'Geri';

  @override
  String get openLabel => 'Aç';

  @override
  String get loadLabel => 'Yükle';

  @override
  String get retryLabel => 'Tekrar dene';

  @override
  String get dismissLabel => 'Kapat';

  @override
  String get offLabel => 'Kapalı';

  @override
  String get systemDefaultLabel => 'Sistem dili';

  @override
  String get groupLabel => 'Grup';

  @override
  String get rideWithOthersLabel => 'Grupla sür';

  @override
  String get joinWithCodeLabel => 'Kod ile katıl';

  @override
  String get startGroupRideLabel => 'Grup sürüşü başlat';

  @override
  String get joinRideLabel => 'Sürüşe katıl';

  @override
  String get editRouteLabel => 'Rotayı düzenle';

  @override
  String get recordRouteLabel => 'Rotayı kaydet';

  @override
  String get trySimulatedRideLabel => 'Simülasyon sürüşünü dene';

  @override
  String rejoinRideLabel(String code) {
    return '$code sürüşüne geri dön';
  }

  @override
  String get recallPlannedRouteTitle => 'Planlı rotayı çağır';

  @override
  String get viewRideAndExportsLabel => 'Sürüşü gör ve dışa aktar';

  @override
  String get shareRideDiagnosticsLabel => 'Sürüş tanısını paylaş';

  @override
  String get retryRestoreLabel => 'Geri yüklemeyi yeniden dene';

  @override
  String get keepCodeForNextTime => 'Bu kodu bir dahaki sefere sakla';

  @override
  String get forgetSavedCode => 'Kayıtlı kodu unut';

  @override
  String get updateAppLabel => 'Tail End Charlie\'yi güncelle';

  @override
  String get tryAgainLabel => 'Tekrar dene';

  @override
  String get scanInvitationTooltip => 'Davet kodunu tara';

  @override
  String get pasteRideCodeTooltip => 'Sürüş kodunu yapıştır';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => 'Bildir';

  @override
  String get tellGroupLabel => 'Gruba';

  @override
  String get leaveLabel => 'Ayrıl';

  @override
  String get rainLockLabel => 'Yağmur kilidi';

  @override
  String get followMeLabel => 'Ortala';

  @override
  String get settingsSectionYou => 'Profil';

  @override
  String get setUpRiderProfile => 'Sürücü profilini kur';

  @override
  String get settingsSectionLanguage => 'Dil';

  @override
  String get languagePickerTitle => 'Uygulama dili';

  @override
  String get languageSearchHint => 'Dil ara';

  @override
  String get languageSystemSubtitle => 'Telefon dilini takip eder';

  @override
  String get settingsSectionRidingScreen => 'Sürüş ekranı';

  @override
  String get ridingDisplaySizeLabel => 'Sürüş görünüm boyutu';

  @override
  String get ridingDisplaySizeNote =>
      'Daha büyük dönüş okları, talimatlar ve mesafeler.';

  @override
  String get showMappedSpeedLimit => 'Hız sınırını göster';

  @override
  String get showMappedSpeedLimitSubtitle =>
      'Harita sınırları yerel birimde. Yol tabelaları her zaman geçerlidir.';

  @override
  String get zoomMapWithSpeed => 'Hıza göre haritayı yakınlaştır';

  @override
  String get showRouteTimeAndDistance => 'Kalan süre ve mesafeyi göster';

  @override
  String get showGroupMiniMap => 'Grup mini haritasını göster';

  @override
  String get useRoleDefault => 'Rolüm için varsayılanı kullan';

  @override
  String get settingsSectionSpokenGuidance => 'Sesli yönlendirme';

  @override
  String get speakTurnInstructions => 'Dönüş talimatlarını seslendir';

  @override
  String get settingsSectionHelmetHandlebar => 'Kask ve gidon';

  @override
  String get handlebarControllerLabel => 'Gidon kumandası';

  @override
  String get duckBackgroundMusic => 'Anons sırasında müziği kıs';

  @override
  String get headsetWakeTone => 'İnterkom uyandırma tonu (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => 'Anonslar için arama sesini kullan';

  @override
  String get testHelmetAudio => 'Kask sesini test et';

  @override
  String get playingHelmetAudioCheck => 'Kask ses testi çalınıyor…';

  @override
  String get settingsSectionSafetyRecording => 'Güvenlik ve otomatik kayıt';

  @override
  String get crashDetectionTitle => 'Düşme algılama';

  @override
  String autoRecordRidesOver(String distance) {
    return '$distance üzeri sürüşleri otomatik kaydet';
  }

  @override
  String get settingsSectionOfflineMaps => 'Çevrimdışı tur haritaları';

  @override
  String get regionalOfflinePacks => 'Bölgesel çevrimdışı paketler';

  @override
  String get regionalOfflinePacksSubtitle =>
      'Çıkışta istediğiniz bölgeleri seçin.';

  @override
  String get settingsSectionMap => 'Harita';

  @override
  String get mapAppearanceLabel => 'Görünüm';

  @override
  String get daytimeMapLabel => 'Gündüz haritası';

  @override
  String get mapLayersTitle => 'Harita katmanları';

  @override
  String get mapLayersSubtitle => 'Haritada görünen isteğe bağlı katmanlar';

  @override
  String get settingsSectionDistanceUnits => 'Mesafe birimleri';

  @override
  String get useAutomaticUnits => 'Otomatik birimleri kullan';

  @override
  String get settingsSectionHeatmap => 'Küresel sürüş ısı haritası';

  @override
  String get settingsSectionAbout => 'Hakkında';

  @override
  String get privacyPolicyLabel => 'Gizlilik Politikası';

  @override
  String get termsOfUseLabel => 'Kullanım Koşulları';

  @override
  String get betaSupportLabel => 'Beta desteği';

  @override
  String get bikeFuelRangeTitle => 'Depo menzili';

  @override
  String customTypicalRange(String unit) {
    return 'Normal menzil ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'Yedek depo uyarısı ($unit)';
  }

  @override
  String get clearTankRange => 'Menzili temizle';

  @override
  String get roadQualityPreference => 'Yol tercihi';

  @override
  String get stayOnMainUrbanRoads => 'Şehir içinde ana yollarda kal';

  @override
  String get stayOnMainUrbanRoadsSubtitle =>
      'Dar ara sokak ve kestirmelerden kaçın';

  @override
  String roadRulesForCountry(String country) {
    return 'Trafik kuralları · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return 'Sınır geçişleri · $count ülke';
  }

  @override
  String get driveOnLeft => 'Soldan trafik';

  @override
  String get driveOnRight => 'Sağdan trafik';

  @override
  String get camerasProhibited => 'Radar uyarıları yasak';

  @override
  String get fixedCamerasOnly => 'Yalnızca sabit kameralar';

  @override
  String get cameraAlertsAllowed => 'Uyarılar serbest';

  @override
  String get noGeneralToll => 'Genel geçiş ücreti yok';

  @override
  String get checkLocalTolls => 'Yerel geçiş ücretlerini kontrol et';

  @override
  String get checkLocalFuelGrade => 'Yerel yakıt türünü kontrol et';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle =>
      'İsteğe bağlı planlama araçları. Grup sürüşü her zaman ücretsiz kalır.';

  @override
  String get tecProAlwaysFree =>
      'Her sürücü ve grup için her zaman ücretsiz. Katılım, güvenlik uyarıları, kavşak işaretleme, tekli navigasyon ve halka açık noktalar Pro gerektirmez.';

  @override
  String get tecProOpenBeta =>
      'Açık beta boyunca tüm özellikler açıktır. Pro planları genel sürümle devreye girer.';

  @override
  String get tecProFreeAndPro => 'Ücretsiz ve Pro';

  @override
  String get tecProPlans => 'Planlar';

  @override
  String get tecProAvailableAtLaunch => 'Çıkışta kullanıma sunulacak';

  @override
  String get tecProRestorePurchases => 'Satın alımları geri yükle';

  @override
  String get tecProRestoring => 'Geri yükleniyor…';

  @override
  String tecProContinueWith(String plan) {
    return '$plan ile devam et';
  }

  @override
  String get routeStyleDirect => 'Direkt';

  @override
  String get routeStyleFlowing => 'Akıcı';

  @override
  String get routeStyleTwisty => 'Virajlı';

  @override
  String get routeStyleVeryTwisty => 'Çok virajlı';

  @override
  String get navigateOrExportTitle => 'Navigasyon veya dışa aktar';

  @override
  String get plannedFuelStopsTitle => 'Planlı yakıt durakları';

  @override
  String get addFuelStopsToRoute => 'Yakıt istasyonlarını rotaya ekle';

  @override
  String get contingencyBackupLabel => 'Yedek istasyon';

  @override
  String get saveOnFuelStrategy => 'Yakıtta tasarruf';

  @override
  String get balancedFuelStrategy => 'Dengeli';

  @override
  String get minDetourStrategy => 'En az sapma';

  @override
  String get navTurnLeft => 'Sola dönün';

  @override
  String get navTurnRight => 'Sağa dönün';

  @override
  String get navSlightLeft => 'Hafif sola dönün';

  @override
  String get navSlightRight => 'Hafif sağa dönün';

  @override
  String get navSharpLeft => 'Keskin sola dönün';

  @override
  String get navSharpRight => 'Keskin sağa dönün';

  @override
  String get navMakeUTurn => 'U dönüşü yapın';

  @override
  String get navContinueStraight => 'Düz devam edin';

  @override
  String get navKeepLeft => 'Soldan devam edin';

  @override
  String get navKeepRight => 'Sağdan devam edin';

  @override
  String get navArriveDestination => 'Hedefe ulaştınız';

  @override
  String navRoundaboutExit(String exit) {
    return 'Döner kavşaktan $exit. çıkıştan çıkın';
  }
}
