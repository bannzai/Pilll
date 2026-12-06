import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_record_page_body.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_twice_daily_screen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_yaz_flex_screen.dart';
import 'package:pilll/features/feature_appeal/menstruation/menstruation_announcement_bar.dart';
import 'package:pilll/features/record/components/button/record_page_button.dart';
import 'package:pilll/features/record/components/header/today_taken_pill_number.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet_list.dart';
import 'package:pilll/features/record/components/setting/button.dart';
import 'package:pilll/utils/environment.dart';

/// [MockRecordPageBody] を Mock の論理サイズ 430×932 で描画する。
///
/// テスト用フォント（Ahem）は字幅が広く、本番部品の固定レイアウトが数 px はみ出す
/// （test/appstore_screenshot/generate_screenshots_test.dart の _loadFonts のコメント参照）。
/// はみ出しの報告だけを無視し、それ以外の例外はそのまま失敗させる。
Future<void> pumpMockRecordPageBody(
  WidgetTester tester, {
  required MockRecordPageBody body,
}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) {
      originalOnError?.call(details);
    }
  };
  try {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: Material(child: body),
      ),
    );
    await tester.pump();
  } finally {
    FlutterError.onError = originalOnError;
  }
}

void main() {
  setUpAll(() {
    // PillMark 等の本番部品がテスト中にアニメーションを回さないようにする。
    Environment.isTest = true;
  });

  group("#MockRecordPageBody", () {
    testWidgets(
        "showsMenstruationAnnouncementBar が true の時は、生理の記録・予測の案内の帯が表示される",
        (tester) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet:
              pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
          showsMenstruationAnnouncementBar: true,
        ),
      );

      expect(find.byType(MenstruationAnnouncementBar), findsOneWidget);
    });

    testWidgets(
        "showsMenstruationAnnouncementBar が false の時は、生理の記録・予測の案内の帯が表示されない",
        (tester) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet:
              pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
          showsMenstruationAnnouncementBar: false,
        ),
      );

      expect(find.byType(MenstruationAnnouncementBar), findsNothing);
    });

    testWidgets("1日2回服用のグループを渡すと、ヘッダー・ピルシート・ボタンの本番部品がそのグループで描画される", (
      tester,
    ) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockTwiceDailyPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets.first,
          showsMenstruationAnnouncementBar: false,
        ),
      );

      expect(
        tester
            .widget<TodayTakenPillNumber>(find.byType(TodayTakenPillNumber))
            .pillSheetGroup,
        pillSheetGroup,
      );
      expect(
        tester
            .widget<RecordPagePillSheetList>(
              find.byType(RecordPagePillSheetList),
            )
            .activePillSheet,
        pillSheetGroup.pillSheets.first,
      );
      expect(
        tester
            .widget<RecordPageButton>(find.byType(RecordPageButton))
            .currentPillSheet,
        pillSheetGroup.pillSheets.first,
      );
      expect(find.byType(RecordPagePillSheetSettingButton), findsOneWidget);
      expect(find.byType(MockStatusBar), findsOneWidget);
      expect(
        tester
            .widget<MockBottomTabBar>(find.byType(MockBottomTabBar))
            .activeIndex,
        0,
      );
    });

    // 今日のピルは 2 回のうち 1 回だけ服用済みなので、ピルマークに残りの回数「1」が出る
    testWidgets("1日2回服用のグループを渡すと、今日のピルのマークに残りの回数 1 が表示される", (tester) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockTwiceDailyPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets.first,
          showsMenstruationAnnouncementBar: false,
        ),
      );

      expect(
        tester
            .widgetList<PillMark>(find.byType(PillMark))
            .where((pillMark) => pillMark.remainingPillTakenCount == 1)
            .length,
        1,
      );
    });

    testWidgets("ヤーズフレックスのグループを渡すと、今日服用する 2 枚目のピルシートがボタンとピルシートに渡される", (
      tester,
    ) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet:
              pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
          showsMenstruationAnnouncementBar: false,
        ),
      );

      expect(
        tester
            .widget<RecordPagePillSheetList>(
              find.byType(RecordPagePillSheetList),
            )
            .activePillSheet
            .groupIndex,
        1,
      );
      expect(
        tester
            .widget<RecordPageButton>(find.byType(RecordPageButton))
            .currentPillSheet
            .groupIndex,
        1,
      );
    });

    // ヘッダーの番号は休薬明けからの通し番号 (1 枚目の 28 錠 + 2 枚目の 17 番 = 45)
    testWidgets("ヤーズフレックスのグループを渡すと、ヘッダーに休薬明けからの通し番号 45 が表示される", (tester) async {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      await pumpMockRecordPageBody(
        tester,
        body: MockRecordPageBody(
          today: today,
          pillSheetGroup: pillSheetGroup,
          activePillSheet:
              pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
          showsMenstruationAnnouncementBar: false,
        ),
      );

      expect(
        find.descendant(
          of: find.byType(TodayTakenPillNumber),
          matching: find.text('45'),
        ),
        findsOneWidget,
      );
    });
  });
}
