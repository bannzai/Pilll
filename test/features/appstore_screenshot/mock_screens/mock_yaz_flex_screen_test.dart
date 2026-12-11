import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_yaz_flex_screen.dart';

void main() {
  group("#mockYazFlexPillSheetGroup", () {
    test("28 錠のピルシートが 5 枚続くグループになる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      expect(pillSheetGroup.pillSheets.length, 5);
      expect(
        pillSheetGroup.pillSheets
            .map((pillSheet) => pillSheet.typeInfo.totalCount)
            .toSet(),
        {28},
      );
      expect(
        pillSheetGroup.pillSheets.map((pillSheet) => pillSheet.groupIndex),
        [0, 1, 2, 3, 4],
      );
      expect(
        pillSheetGroup.pillSheetIDs,
        pillSheetGroup.pillSheets.map((pillSheet) => pillSheet.id),
      );
    });

    test("休薬をはさまないため、各シートの開始日は前のシートの開始日の 28 日後になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheets = mockYazFlexPillSheetGroup(today: today).pillSheets;

      for (var index = 1; index < pillSheets.length; index++) {
        expect(
          pillSheets[index].beginDate,
          pillSheets[index - 1].beginDate.add(const Duration(days: 28)),
        );
      }
    });

    test("今日服用するのは 2 枚目のピルシートの 17 番になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      expect(
        pillSheetGroup.activePillSheet,
        pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
      );
      expect(pillSheetGroup.activePillSheet?.groupIndex, 1);
      expect(pillSheetGroup.activePillSheet?.todayPillNumber, 17);
    });

    // ヘッダーとピルマークの上の番号は、休薬明けからの通し番号 (1 枚目の 28 錠 + 2 枚目の 17 番) になる
    test("休薬明けからの通し番号で今日は 45 日目になる", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheetGroup = mockYazFlexPillSheetGroup(today: today);

      expect(
        pillSheetGroup.pillSheetAppearanceMode,
        PillSheetAppearanceMode.cyclicSequential,
      );
      expect(pillSheetGroup.sequentialTodayPillNumber, 45);
    });

    test("基準日が月をまたぐ日でも、休薬明けからの通し番号で今日は 45 日目になる", () {
      final today = DateTime(2026, 3, 1);
      applyFixedToday(today);

      expect(
        mockYazFlexPillSheetGroup(today: today).sequentialTodayPillNumber,
        45,
      );
    });

    test("1 枚目は最後の 28 番まで、2 枚目は前日の 16 番まで服用済みで、今日のピルはまだ服用していない", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);
      final pillSheets = mockYazFlexPillSheetGroup(today: today).pillSheets;

      expect(pillSheets[0].lastTakenOrZeroPillNumber, 28);
      expect(pillSheets[1].lastTakenOrZeroPillNumber, 16);
      expect(pillSheets[1].todayPillIsAlreadyTaken, isFalse);
    });

    test("3 枚目以降はまだ服用していない", () {
      final today = DateTime(2026, 7, 18);
      applyFixedToday(today);

      expect(
          mockYazFlexPillSheetGroup(today: today)
              .pillSheets
              .skip(2)
              .map((pillSheet) => pillSheet.lastTakenOrZeroPillNumber),
          [0, 0, 0]);
    });
  });
}
