extension BoolKey on String {
  static const didEndInitialSetting = 'isDidEndInitialSettingKey';
  static const shownPaywallWhenAppFirstLaunch = 'shownPaywallWhenAppFirstLaunch';
  static const isAlreadyShowDemography = 'isAlreadyShowDemography';
  static const isAlreadyDoneDemography = 'isAlreadyDoneDemography';
  static const isAlreadyAnsweredPreStoreReviewModal = 'isAlreadyAnsweredPreStoreReviewModal';
  static const isPreStoreReviewGoodAnswer = 'isPreStoreReviewGoodAnswer';

  /// この端末でストアのレビュー依頼 (InAppReview.requestReview) を呼んだことがあるかどうか。
  /// true の時はレビュー依頼を二度と出さない。
  static const isAlreadyRequestedInAppReview = 'isAlreadyRequestedInAppReview';
  static const migration20240819 = 'migration20240819';
  static const specialOfferingIsClosed = 'specialOfferingIsClosed';
  static const specialOfferingIsClosed2 = 'specialOfferingIsClosed2';
  static const lifetimeSubscriptionWarningIsClosed = 'lifetimeSubscriptionWarningIsClosed';

  /// 買い切りオファーの起動時自動モーダルを表示済みかどうか。
  /// 周期番号（利用開始からの経過年数）を`_0`のように後置したキーで使い、周期ごとに1回のみ表示する。
  /// 実際のキーは lifetimeOfferAutoModalShownKey で組み立てる。
  static const lifetimeOfferAutoModalShown = 'lifetimeOfferAutoModalShown';

  /// Critical Alert (サイレントモードでも通知を配信する有料機能) のアピール Bar を × で閉じたかどうか。
  static const criticalAlertFeatureAppealIsClosed = 'criticalAlertFeatureAppealIsClosed';

  /// 通知メッセージカスタマイズ (有料機能) のアピール Bar を × で閉じたかどうか。
  static const reminderNotificationCustomizeWordFeatureAppealIsClosed = 'reminderNotificationCustomizeWordFeatureAppealIsClosed';

  /// ピルシート外観モード(date) (有料機能) のアピール Bar を × で閉じたかどうか。
  static const appearanceModeDateFeatureAppealIsClosed = 'appearanceModeDateFeatureAppealIsClosed';

  /// ピル記録/服用履歴 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const recordPillFeatureAppealIsClosed = 'recordPillFeatureAppealIsClosed';

  /// 生理記録 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const menstruationFeatureAppealIsClosed = 'menstruationFeatureAppealIsClosed';

  /// カレンダーと日記 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const calendarDiaryFeatureAppealIsClosed = 'calendarDiaryFeatureAppealIsClosed';

  /// 未来の予定 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const futureScheduleFeatureAppealIsClosed = 'futureScheduleFeatureAppealIsClosed';

  /// ヘルスケア連携 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const healthCareIntegrationFeatureAppealIsClosed = 'healthCareIntegrationFeatureAppealIsClosed';

  /// クイックレコード (Premium機能: 通知アクションでの服用記録) のアピール Bar を × で閉じたかどうか。
  static const quickRecordFeatureAppealIsClosed = 'quickRecordFeatureAppealIsClosed';

  /// ピルシートグループ自動追加 (Premium機能) のアピール Bar を × で閉じたかどうか。
  static const creatingNewPillSheetFeatureAppealIsClosed = 'creatingNewPillSheetFeatureAppealIsClosed';

  /// AlarmKit (Premium機能: iOS 26+) のアピール Bar を × で閉じたかどうか。
  static const alarmKitFeatureAppealIsClosed = 'alarmKitFeatureAppealIsClosed';

  /// 今日の服用番号変更 (無料機能) のアピール Bar を × で閉じたかどうか。
  static const todayPillNumberFeatureAppealIsClosed = 'todayPillNumberFeatureAppealIsClosed';

  /// 服用おやすみ (無料機能) のアピール Bar を × で閉じたかどうか。
  static const restDurationFeatureAppealIsClosed = 'restDurationFeatureAppealIsClosed';

  /// 深夜(0:00-2:00)服用記録の注意ダイアログで「二度と表示しない」が押されたかどうか。
  /// trueの場合、以降このダイアログは表示しない。
  static const midnightTakenWarningDialogNeverShowAgain = 'midnightTakenWarningDialogNeverShowAgain';

  /// 設定の「週の始まりを月曜日にする」が ON かどうか。カレンダーと生理タブの週の行の左端に置く曜日を決める。
  static const isFirstWeekdayMonday = 'isFirstWeekdayMonday';

  /// 設定の「アプリをロックする」が ON かどうか。ON の端末では、開いた時とほかのアプリから戻った時に端末の本人確認を求める。
  static const isAppLockEnabled = 'isAppLockEnabled';

  /// 購入の確認画面で取り消した理由を聞く画面を、この端末で表示済みかどうか。true の時は二度と出さない。
  static const purchaseCancelSurveyShown = 'purchaseCancelSurveyShown';

  /// ピルシート終了ダイアログを当該グループで表示済みかどうか。
  /// pillSheetGroupID をサフィックスに付与し、終了グループごとに1回だけ表示する。
  static String endedPillSheetDialogShown(String pillSheetGroupID) => 'endedPillSheetDialogShown_$pillSheetGroupID';
}

extension DoubleKey on String {
  /// 深夜(0:00-2:00)服用記録の注意ダイアログを「閉じる」で閉じた日時 (millisecondsSinceEpoch)。
  /// 30日に1回まで表示する判定と、2回目以降の表示判定（「二度と表示しない」ボタンの出し分け）に使う。
  static const midnightTakenWarningDialogLastShownDateTime = 'midnightTakenWarningDialogLastShownDateTime';
}

extension StringKey on String {
  static const String beginVersion = 'beginingVersion';
  static const String lastSignInAnonymousUID = 'lastSigninAnonymousUID';

  /// FeatureAppeal の × ボタンが最後に押された日付 (ISO 8601)。当日中は再表示しない判定に使う。
  static const String featureAppealLastDismissedDate = 'featureAppealLastDismissedDate';

  /// 買い切りオファーがその周期で初めて画面に表示された日時 (ISO 8601)。オファーの表示期限の起点になる。
  /// 周期番号（利用開始からの経過年数）を`_0`のように後置したキーで使い、周期が変わると新しい表示期限が始まる。
  /// 実際のキーは lifetimeOfferFirstDisplayedDateTimeKey で組み立てる。
  static const String lifetimeOfferFirstDisplayedDateTime = 'lifetimeOfferFirstDisplayedDateTime';

  /// 開発者オプションの「表示言語」で選んだ arb の言語コード (例: `de`)。debug ビルドの表示言語にだけ使う。
  static const String debugAppLanguageCode = 'debugAppLanguageCode';
}

extension ReleaseNoteKey on String {
  static const String renewal = 'release_notes_shown_renewal';
  static const String version2_4_0 = 'release_notes_shown_2.4.0';
  static const String version3_0_0 = 'release_notes_shown_3.0.0';
  static const String version3_1_0 = 'release_notes_shown_3.1.0';
  static const String version3_2_0 = 'release_notes_shown_3.2.0';
  static const String version3_3_0 = 'release_notes_shown_3.3.0';
  static const String version3_4_0 = 'release_notes_shown_3.4.0';
  static const String version3_5_0 = 'release_notes_shown_3.5.0';
  static const String version3_6_0 = 'release_notes_shown_3.6.0';
  static const String version3_7_0 = 'release_notes_shown_3.7.0';
  static const String version3_8_0 = 'release_notes_shown_3.8.0';
  static const String version3_9_0 = 'release_notes_shown_3.9.0';
  static const String version3_10_0 = 'release_notes_shown_3.10.0';
  static const String version3_11_0 = 'release_notes_shown_3.11.0';
  static const String version3_12_0 = 'release_notes_shown_3.12.0';
  static const String version3_13_0 = 'release_notes_shown_3.13.0';
  static const String version3_14_0 = 'release_notes_shown_3.14.0';
  static const String version3_15_0 = 'release_notes_shown_3.15.0';
  static const String version3_16_0 = 'release_notes_shown_3.16.0';
  static const String version3_18_0 = 'release_notes_shown_3.18.0';
  static const String version20240301 = 'release_notes_shown_202403.01.x';
  static const String version20240823 = 'release_notes_shown_202408.23.x';
  static const String version20250418 = 'release_notes_shown_202504.18.x';
  static const String version20250920 = 'release_notes_shown_202509.20.x';
  static const String version20260804 = 'release_notes_shown_202608.04.x';
}

extension IntKey on String {
  static const String totalCountOfActionForTakenPill = 'totalPillCount';

  /// 自動更新を止めた理由を聞く画面を最後に出した時の、停止を検知した日時 (millisecondsSinceEpoch)。
  /// 再開した後にもう一度止めると停止の日時が変わるため、停止 1 回につき 1 回だけ出す判定に使う。
  static const String unsubscribeSurveyShownUnsubscribeDetectedAt = 'unsubscribeSurveyShownUnsubscribeDetectedAt';
}
