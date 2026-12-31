@Tags(['snapshot'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/initial_setting/premium_trial/page.dart';
import 'package:pilll/features/initial_setting/reminder_times/page.dart';
import 'package:pilll/features/premium_introduction/components/purchase_buttons.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/features/settings/components/rows/critical_alert.dart';
import 'package:pilll/features/settings/components/rows/reminder_notification_customize_word.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helper/fake.dart';
import 'snapshot_harness.dart';

/// 訳文の長い言語で文字が枠に収まらなくなりやすい部分の見た目を、ja と並べて基準画像 (goldens/) と比べる。
///
/// 取得しているフォントに字形がある言語だけを撮る (te 等は字形が無く四角になるため、はみ出しを widget test で確かめる)。
void main() {
  setUpAll(() async {
    await setUpSnapshotEnvironment();
    for (final lang in ['ru', 'kk', 'hu']) {
      await initializeDateFormatting(lang);
    }
  });

  group('#InitialSettingReminderTimesPage', () {
    for (final lang in ['ja', 'ru', 'kk']) {
      testWidgets('表示言語が $lang の場合の、初期設定の通知時間の画面', (tester) async {
        await expectSnapshot(
          tester,
          goldenName: 'initial_setting_reminder_times_$lang',
          widget: snapshotApp(lang: lang, overrides: await _overrides(), child: const InitialSettingReminderTimesPage()),
        );
      });
    }
  });

  group('#IntiialSettingPremiumTrialStartPage', () {
    for (final lang in ['ja', 'en', 'ru', 'kk']) {
      testWidgets('表示言語が $lang の場合の、初期設定の開始画面', (tester) async {
        // 日本語の画面には GIF が、それ以外の画面にはアプリのアイコンの付いた見本が出る
        await (lang == 'ja' ? _loadQuickRecordImage(tester) : loadAppIcon(tester));
        await expectSnapshot(
          tester,
          goldenName: 'initial_setting_premium_trial_$lang',
          widget: snapshotApp(
            lang: lang,
            overrides: await _overrides(),
            // 画面は user の取得後にだけ表示される前提で userProvider の値を読む
            child: Consumer(
              builder: (context, ref, _) => ref.watch(userProvider).hasValue ? const IntiialSettingPremiumTrialStartPage() : const SizedBox(),
            ),
          ),
        );
      });
    }
  });

  group('#RecordPagePillSheet', () {
    for (final lang in ['ja', 'hu']) {
      testWidgets('表示言語が $lang の場合の、日付表示のピルシート', (tester) async {
        final pillSheet = PillSheet.create(
          PillSheetType.pillsheet_28_7,
          beginDate: snapshotToday.subtract(const Duration(days: 10)),
          lastTakenDate: snapshotToday.subtract(const Duration(days: 1)),
          pillTakenCount: 1,
        );
        await expectSnapshot(
          tester,
          goldenName: 'pill_sheet_date_$lang',
          widget: snapshotApp(
            lang: lang,
            overrides: await _overrides(),
            child: Scaffold(
              body: Center(
                child: RecordPagePillSheet(
                  pillSheetGroup: PillSheetGroup(
                    pillSheetIDs: [pillSheet.id!],
                    pillSheets: [pillSheet],
                    createdAt: pillSheet.beginDate,
                    pillSheetAppearanceMode: PillSheetAppearanceMode.date,
                  ),
                  pillSheet: pillSheet,
                  setting: _setting,
                  user: _user,
                ),
              ),
            ),
          ),
        );
      });
    }
  });

  group('#CriticalAlert', () {
    for (final lang in ['ja', 'de', 'ru']) {
      testWidgets('表示言語が $lang で無料ユーザーの場合の、マナーモードでも通知設定の行', (tester) async {
        await expectSnapshot(
          tester,
          goldenName: 'settings_critical_alert_row_$lang',
          widget: snapshotApp(
            lang: lang,
            overrides: await _overrides(),
            child: const Scaffold(
              body: Center(
                child: CriticalAlert(setting: _setting, isTrial: false, isPremium: false),
              ),
            ),
          ),
        );
      });
    }
  });

  group('#ReminderNotificationCustomizeWord', () {
    for (final lang in ['ja', 'hu']) {
      testWidgets('表示言語が $lang で無料ユーザーの場合の、服用通知のカスタマイズの行', (tester) async {
        await expectSnapshot(
          tester,
          goldenName: 'settings_reminder_notification_customize_word_row_$lang',
          widget: snapshotApp(
            lang: lang,
            overrides: await _overrides(),
            child: const Scaffold(
              body: Center(
                child: ReminderNotificationCustomizeWord(setting: _setting, isTrial: false, isPremium: false, trialDeadlineDate: null),
              ),
            ),
          ),
        );
      });
    }
  });

  group('#PurchaseButtons', () {
    for (final (lang, offeringType, width) in [
      ('ja', OfferingType.premium, snapshotLogicalSize.width),
      ('ja', OfferingType.discount, snapshotLogicalSize.width),
      // 320 は iPhone で最も狭い画面の幅
      ('ja', OfferingType.premium, 320.0),
      ('kk', OfferingType.premium, snapshotLogicalSize.width),
      ('kk', OfferingType.discount, snapshotLogicalSize.width),
      // 割引の札が、ボタンの行より長い言語
      ('ky', OfferingType.discount, snapshotLogicalSize.width),
    ]) {
      testWidgets('表示言語が $lang で offeringType が ${offeringType.name} で幅が $width の場合の、月額と年額の購入ボタン', (tester) async {
        final isLoading = ValueNotifier(false);
        addTearDown(isLoading.dispose);
        await expectSnapshot(
          tester,
          goldenName: 'purchase_buttons_${offeringType.name}_$lang${width == snapshotLogicalSize.width ? '' : '_width_${width.toInt()}'}',
          widget: snapshotApp(
            lang: lang,
            overrides: await _overrides(),
            child: Scaffold(
              // 割引の札はボタンの上へはみ出すため、札の全体が画像に入る余白を上に取る
              body: Container(
                width: width,
                padding: const EdgeInsets.only(top: 40),
                child: PurchaseButtons(
                  source: PaywallSource.appLaunch,
                  offeringType: offeringType,
                  monthlyPackage: FakeRevenueCatPackage(fakeStoreProduct: FakeStoreProduct(fakePrice: 480, fakePriceString: '¥480')),
                  annualPackage: FakeRevenueCatPackage(fakeStoreProduct: FakeStoreProduct(fakePrice: 3600, fakePriceString: '¥3,600')),
                  lifetimePackage: null,
                  monthlyPremiumPackage: FakeRevenueCatPackage(fakeStoreProduct: FakeStoreProduct(fakePrice: 600, fakePriceString: '¥600')),
                  isLoading: isLoading,
                  lifetimeDiscountRate: null,
                  lifetimePremiumPackage: null,
                ),
              ),
            ),
          ),
        );
      });
    }
  });
}

/// 生理の予定のピルがシートに並ぶ設定
const _setting = Setting(
  pillNumberForFromMenstruation: 24,
  durationMenstruation: 4,
  isOnReminder: true,
  timezoneDatabaseName: 'Asia/Tokyo',
);

/// 日付表示を使えるプレミアムのユーザー
final _user = User(isPremium: true, beginTrialDate: DateTime(2025, 1, 1), trialDeadlineDate: DateTime(2025, 1, 31));

/// 撮る部分が読む provider を、Firestore を使わない固定のデータに差し替える
Future<List<Override>> _overrides() async {
  SharedPreferences.setMockInitialValues({});
  // overrideWith の引数は同期の関数で await できないため、先に取得しておく
  final sharedPreferences = await SharedPreferences.getInstance();
  return [
    databaseProvider.overrideWith((ref) => DatabaseConnection('user_id')),
    sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
    remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
    userProvider.overrideWith((ref) => Stream.value(_user)),
  ];
}

/// 日本語の開始画面の紹介画像 (GIF) を画像のキャッシュに載せる。載せずに撮ると、最初のテストでは読み込みが撮影に間に合わず、高さ 0 で撮れる。
///
/// GIF の最初のコマは pump した時に渡されるため、precacheImage を runAsync の中で待つと終わらない。読み込みと pump を交互に行う
Future<void> _loadQuickRecordImage(WidgetTester tester) async {
  await tester.pumpWidget(Image.asset(Platform.isIOS ? 'images/ios-quick-record.gif' : 'images/android-quick-record.gif'));
  // 100 回 (実時間で 5 秒) は、読み込めない時にテストを止めないための上限。expectSnapshot が画像を待つ 100ms より十分に長い
  for (var i = 0; i < 100 && tester.widget<RawImage>(find.byType(RawImage)).image == null; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
  expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
}
