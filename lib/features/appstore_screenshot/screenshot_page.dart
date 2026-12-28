import 'package:flutter/material.dart';
import 'package:pilll/features/appstore_screenshot/frame_layout.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_calendar_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_lock_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_lock_screen_widget_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_medication_history_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_menstruation_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_multiple_reminder_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_record_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_social_proof_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_twice_daily_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_yaz_flex_screen.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_background.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_text.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_variant.dart';

/// 縦長のスクリーンショット（[screenshotVariants] の各バリアント）に並べるページ数。カタログアプリ・撮影フロー・変換スクリプトが参照する SSOT。
/// 日本語の横長だけに並べるロック画面のウィジェットのページ（[lockScreenWidgetPage]）は含まない。
const int allScreenshotPageCount = 9;

/// スクリーンショット 1 ページ分（背景・コピー・Mock 画面）を合成した Widget を返す。
///
/// 言語コード（arb）とページ番号から、そのページの背景・キャッチコピー・
/// Mock 画面を組み合わせて [AppStoreScreenshotFrameLayout] を構築する。
///
/// ページ構成は競合調査（tmp/research/report.md 5-A）の 5 枚 + 機能訴求 2 枚 + 服用の仕方が違う利用者への対応 2 枚:
/// 1 社会的証明 / 2 ピルシート UI / 3 伏せた通知 / 4 複数回リマインド / 5 生理管理 /
/// 6 カレンダー（生理予定日・次シート開始）/ 7 服用履歴 / 8 1日2回服用 / 9 ヤーズフレックス（連続服用）。
/// 日本語の横長だけに 10 ロック画面のウィジェットを並べる（[lockScreenWidgetPage]）。
Widget screenshotPage({
  required String lang,
  required int page,
  required ScreenshotDevice device,
}) {
  final copy = ScreenshotCopy.of(lang: lang, page: page);
  return AppStoreScreenshotFrameLayout(
    device: device,
    background: device == ScreenshotDevice.iPhone65Landscape
        ? const ScreenshotLandscapeBackground()
        : ScreenshotGradientBackground(background: ScreenshotBackground.of(page: page)),
    title: copy.title,
    subtitle: copy.subtitle,
    titleAccentWord: copy.titleAccentWord,
    // 以前の掲載画像の 1 枚目と同じく、横長の複数回リマインドは通知バナーを端末の外へはみ出させる。
    popOut: device == ScreenshotDevice.iPhone65Landscape && page == 4 ? const MockReminderBannersPopOut() : null,
    child: _mockScreen(lang: lang, page: page, device: device),
  );
}

/// ページ番号に対応する Mock 画面を返す。[device] は、写る範囲に合わせて配置を変える Mock（伏せた通知・複数回リマインド）に渡す。
Widget _mockScreen({required String lang, required int page, required ScreenshotDevice device}) {
  switch (page) {
    case 1:
      return MockSocialProofScreen(lang: lang);
    case 2:
      return MockRecordScreen(lang: lang);
    case 3:
      return MockLockScreen(lang: lang, device: device);
    case 4:
      return MockMultipleReminderScreen(lang: lang, device: device);
    case 5:
      return MockMenstruationScreen(lang: lang);
    case 6:
      return MockCalendarScreen(lang: lang);
    case 7:
      return MockMedicationHistoryScreen(lang: lang);
    case 8:
      return const MockTwiceDailyScreen();
    case 9:
      return const MockYazFlexScreen();
    case lockScreenWidgetPage:
      return const MockLockScreenWidgetScreen();
    default:
      return MockRecordScreen(lang: lang);
  }
}
