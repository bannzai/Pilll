import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_twice_daily_screen.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';

void main() {
  group("#mockTwiceDailyPillSheetGroup", () {
    test("今日は 16 番のピルを飲む日になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);

      expect(
        mockTwiceDailyPillSheetGroup(today: today)
            .pillSheets
            .single
            .todayPillNumber,
        16,
      );
    });

    // 基準日を変えても「今日は 16 番」が保たれることで、開始日を基準日から逆算していることを確かめる
    test("基準日が月をまたぐ日でも、今日は 16 番のピルを飲む日になる", () {
      final today = DateTime(2026, 3, 1);
      applyFixedToday(today);

      expect(
        mockTwiceDailyPillSheetGroup(today: today)
            .pillSheets
            .single
            .todayPillNumber,
        16,
      );
    });

    test("すべてのピルが 1日に 2 回服用する設定になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockTwiceDailyPillSheetGroup(today: today);

      expect(pillSheetGroup.pillTakenCount, 2);
      expect(
        (pillSheetGroup.pillSheets.single as PillSheetV2)
            .pills
            .map((pill) => pill.takenCount)
            .toSet(),
        {2},
      );
    });

    test("前日の 15 番までは 2 回とも服用済みで、残りの回数は表示されない", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheet =
          mockTwiceDailyPillSheetGroup(today: today).pillSheets.single;

      expect(pillSheet.lastCompletedOrZeroPillNumber, 15);
      expect(
        remainingPillTakenCountFor(
          pillNumberInPillSheet: 1,
          pillSheet: pillSheet,
        ),
        isNull,
      );
      expect(
        remainingPillTakenCountFor(
          pillNumberInPillSheet: 15,
          pillSheet: pillSheet,
        ),
        isNull,
      );
    });

    test("今日の 16 番は 1 回だけ服用済みで、残りの回数は 1 になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheet = mockTwiceDailyPillSheetGroup(today: today)
          .pillSheets
          .single as PillSheetV2;

      expect(pillSheet.pills[15].pillTakens.length, 1);
      expect(
        remainingPillTakenCountFor(
          pillNumberInPillSheet: 16,
          pillSheet: pillSheet,
        ),
        1,
      );
    });

    // 記録ページのボタンは todayPillAllTaken が false の間「飲んだ」のまま残る
    test("今日の 2 回がそろっていないため、今日のピルは服用完了になっていない", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheet = mockTwiceDailyPillSheetGroup(today: today)
          .pillSheets
          .single as PillSheetV2;

      expect(pillSheet.todayPillAllTaken, isFalse);
      expect(pillSheet.anyTodayPillsAreAlreadyTaken, isTrue);
    });

    test("明日以降の 17 番から 28 番はまだ服用しておらず、残りの回数は 2 になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheet =
          mockTwiceDailyPillSheetGroup(today: today).pillSheets.single;

      expect(
        remainingPillTakenCountFor(
          pillNumberInPillSheet: 17,
          pillSheet: pillSheet,
        ),
        2,
      );
      expect(
        remainingPillTakenCountFor(
          pillNumberInPillSheet: 28,
          pillSheet: pillSheet,
        ),
        2,
      );
    });
  });
}
