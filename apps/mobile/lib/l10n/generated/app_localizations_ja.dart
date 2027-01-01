// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Tail End Charlie';

  @override
  String get menuLabel => 'メニュー';

  @override
  String get settingsTitle => '設定';

  @override
  String get doneLabel => '完了';

  @override
  String get cancelLabel => 'キャンセル';

  @override
  String get saveLabel => '保存';

  @override
  String get backLabel => '戻る';

  @override
  String get openLabel => '開く';

  @override
  String get loadLabel => '読み込む';

  @override
  String get retryLabel => '再試行';

  @override
  String get dismissLabel => '閉じる';

  @override
  String get offLabel => 'オフ';

  @override
  String get systemDefaultLabel => '端末の言語';

  @override
  String get groupLabel => 'グループ';

  @override
  String get rideWithOthersLabel => 'マスツーリング';

  @override
  String get joinWithCodeLabel => 'コードで参加';

  @override
  String get startGroupRideLabel => 'グループライドを作成';

  @override
  String get joinRideLabel => 'ライドに参加';

  @override
  String get editRouteLabel => 'ルートを編集';

  @override
  String get recordRouteLabel => 'ルートを記録';

  @override
  String get trySimulatedRideLabel => 'デモ走行を試す';

  @override
  String rejoinRideLabel(String code) {
    return 'ライド $code に戻る';
  }

  @override
  String get recallPlannedRouteTitle => '計画済みルートを呼び出す';

  @override
  String get viewRideAndExportsLabel => '走行履歴と書き出し';

  @override
  String get shareRideDiagnosticsLabel => '診断ログを共有';

  @override
  String get retryRestoreLabel => '復元を再試行';

  @override
  String get keepCodeForNextTime => '次回もこのコードを保持する';

  @override
  String get forgetSavedCode => '保存済みコードを削除';

  @override
  String get updateAppLabel => 'Tail End Charlie を更新';

  @override
  String get tryAgainLabel => 'もう一度試す';

  @override
  String get scanInvitationTooltip => '招待コードをスキャン';

  @override
  String get pasteRideCodeTooltip => 'ライドコードを貼り付け';

  @override
  String get sosLabel => 'SOS';

  @override
  String get reportLabel => '報告';

  @override
  String get tellGroupLabel => '仲間に連絡';

  @override
  String get leaveLabel => '退出';

  @override
  String get rainLockLabel => 'レインロック';

  @override
  String get followMeLabel => '現在地';

  @override
  String get settingsSectionYou => 'ライダー';

  @override
  String get setUpRiderProfile => 'ライダープロフィールを設定';

  @override
  String get settingsSectionLanguage => '言語';

  @override
  String get languagePickerTitle => 'アプリの言語';

  @override
  String get languageSearchHint => '言語を検索';

  @override
  String get languageSystemSubtitle => '端末の言語設定に従います';

  @override
  String get settingsSectionRidingScreen => '走行画面';

  @override
  String get ridingDisplaySizeLabel => '走行中の表示サイズ';

  @override
  String get ridingDisplaySizeNote => '矢印・案内・距離を大きく表示します。';

  @override
  String get showMappedSpeedLimit => '地図の制限速度を表示';

  @override
  String get showMappedSpeedLimitSubtitle => '現地の単位で表示します。常に道路標識に従ってください。';

  @override
  String get zoomMapWithSpeed => '速度に応じた自動ズーム';

  @override
  String get showRouteTimeAndDistance => '残り時間と距離を表示';

  @override
  String get showGroupMiniMap => 'グループミニマップを表示';

  @override
  String get useRoleDefault => '自分の役割の既定値を使う';

  @override
  String get settingsSectionSpokenGuidance => '音声案内';

  @override
  String get speakTurnInstructions => '曲がり角を音声案内';

  @override
  String get settingsSectionHelmetHandlebar => 'インカム・ハンドル操作';

  @override
  String get handlebarControllerLabel => 'ハンドルコントローラー';

  @override
  String get duckBackgroundMusic => '案内中に音楽の音量を下げる';

  @override
  String get headsetWakeTone => 'インカム起動音 (Sena / Cardo)';

  @override
  String get useCallAudioForPrompts => '通話チャンネルで案内を再生';

  @override
  String get testHelmetAudio => 'インカム音声をテスト';

  @override
  String get playingHelmetAudioCheck => 'ヘルメット音声をテスト中…';

  @override
  String get settingsSectionSafetyRecording => '安全・自動記録';

  @override
  String get crashDetectionTitle => '転倒検知';

  @override
  String autoRecordRidesOver(String distance) {
    return '$distance 以上の走行を自動記録';
  }

  @override
  String get settingsSectionOfflineMaps => 'オフラインツーリング地図';

  @override
  String get regionalOfflinePacks => '地域別オフラインパック';

  @override
  String get regionalOfflinePacksSubtitle => '公開時に使いたい地域を選択します。';

  @override
  String get settingsSectionMap => '地図';

  @override
  String get mapAppearanceLabel => '外観';

  @override
  String get daytimeMapLabel => '昼間マップ';

  @override
  String get mapLayersTitle => '地図レイヤー';

  @override
  String get mapLayersSubtitle => '地図に表示する追加レイヤー';

  @override
  String get settingsSectionDistanceUnits => '距離の単位';

  @override
  String get useAutomaticUnits => '自動単位を使う';

  @override
  String get settingsSectionHeatmap => 'グローバル走行ヒートマップ';

  @override
  String get settingsSectionAbout => 'アプリ情報';

  @override
  String get privacyPolicyLabel => 'プライバシーポリシー';

  @override
  String get termsOfUseLabel => '利用規約';

  @override
  String get betaSupportLabel => 'ベータサポート';

  @override
  String get bikeFuelRangeTitle => '航続距離';

  @override
  String customTypicalRange(String unit) {
    return '満タン航続距離 ($unit)';
  }

  @override
  String reserveWarningThreshold(String unit) {
    return 'リザーブ警告 ($unit)';
  }

  @override
  String get clearTankRange => '航続距離をクリア';

  @override
  String get roadQualityPreference => '走行路面の好み';

  @override
  String get stayOnMainUrbanRoads => '市街地では幹線道路を優先';

  @override
  String get stayOnMainUrbanRoadsSubtitle => '狭い生活道路や抜け道を避けます';

  @override
  String roadRulesForCountry(String country) {
    return '交通ルール · $country';
  }

  @override
  String borderCrossingsCount(String count) {
    return '国境通過 · $countか国';
  }

  @override
  String get driveOnLeft => '左側通行';

  @override
  String get driveOnRight => '右側通行';

  @override
  String get camerasProhibited => '取締り通知は禁止';

  @override
  String get fixedCamerasOnly => '固定オービスのみ';

  @override
  String get cameraAlertsAllowed => '通知利用可能';

  @override
  String get noGeneralToll => '一般有料道路なし';

  @override
  String get checkLocalTolls => '現地の通行料を確認';

  @override
  String get checkLocalFuelGrade => '現地の油種を確認';

  @override
  String get tecProTitle => 'Tail End Charlie Pro';

  @override
  String get tecProSubtitle => '計画機能をさらに強化する任意プラン。マスツーリング自体は無料のままです。';

  @override
  String get tecProAlwaysFree =>
      'すべてのライダーとグループに永久無料。参加、安全通知、交差点マーカー引き継ぎ、ソロナビ、公開スポット編集に Pro は不要です。';

  @override
  String get tecProOpenBeta => 'オープンベータ中は全機能を利用できます。Pro プランは正式公開時に開始します。';

  @override
  String get tecProFreeAndPro => '無料と Pro';

  @override
  String get tecProPlans => 'プラン';

  @override
  String get tecProAvailableAtLaunch => '正式公開時に利用可能';

  @override
  String get tecProRestorePurchases => '購入を復元';

  @override
  String get tecProRestoring => '復元中…';

  @override
  String tecProContinueWith(String plan) {
    return '$plan で続行';
  }

  @override
  String get routeStyleDirect => '最短';

  @override
  String get routeStyleFlowing => '快走';

  @override
  String get routeStyleTwisty => 'ワインディング';

  @override
  String get routeStyleVeryTwisty => '超ワインディング';

  @override
  String get navigateOrExportTitle => 'ナビ開始・書き出し';

  @override
  String get plannedFuelStopsTitle => '給油計画';

  @override
  String get addFuelStopsToRoute => '給油ポイントをルートに追加';

  @override
  String get contingencyBackupLabel => '予備スタンド';

  @override
  String get saveOnFuelStrategy => '燃料代重視';

  @override
  String get balancedFuelStrategy => 'バランス';

  @override
  String get minDetourStrategy => '寄り道最小';

  @override
  String get navTurnLeft => '左折してください';

  @override
  String get navTurnRight => '右折してください';

  @override
  String get navSlightLeft => '斜め左へ進んでください';

  @override
  String get navSlightRight => '斜め右へ進んでください';

  @override
  String get navSharpLeft => '大きく左折してください';

  @override
  String get navSharpRight => '大きく右折してください';

  @override
  String get navMakeUTurn => 'Uターンしてください';

  @override
  String get navContinueStraight => '直進してください';

  @override
  String get navKeepLeft => '左車線を走行してください';

  @override
  String get navKeepRight => '右車線を走行してください';

  @override
  String get navArriveDestination => '目的地に到着しました';

  @override
  String navRoundaboutExit(String exit) {
    return 'ラウンドアバウトの $exit 番目の出口へ進んでください';
  }
}
