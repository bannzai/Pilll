import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/record/components/header/today_taken_pill_number.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../helper/mock.mocks.dart';

void main() {
  /// 2026-12-14 を今日とし、[beginDate] に始めたピルシート 1 枚のピルシートグループを返す
  PillSheetGroup pillSheetGroupFixture({
    required PillSheetType pillSheetType,
    required DateTime beginDate,
    required PillSheetAppearanceMode pillSheetAppearanceMode,
    List<RestDuration> restDurations = const [],
    DateTime? deletedAt,
  }) {
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-14"));
    return PillSheetGroup(
      pillSheetIDs: ["pill_sheet_id"],
      pillSheets: [
        PillSheet.v1(
          id: "pill_sheet_id",
          groupIndex: 0,
          beginDate: beginDate,
          lastTakenDate: null,
          createdAt: beginDate,
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: pillSheetType.dosingPeriod,
            name: pillSheetType.fullName,
            totalCount: pillSheetType.totalCount,
            pillSheetTypeReferencePath: pillSheetType.rawPath,
          ),
          restDurations: restDurations,
        ),
      ],
      createdAt: beginDate,
      deletedAt: deletedAt,
      pillSheetAppearanceMode: pillSheetAppearanceMode,
    );
  }

  group("#todayPillNumberPillSheet", () {
    test("ピルシートグループが無い時は null を返す", () {
      expect(todayPillNumberPillSheet(pillSheetGroup: null), isNull);
    });

    test("今日に当たるピルシートがある時は、そのピルシートを返す", () {
      final pillSheetGroup = pillSheetGroupFixture(
        pillSheetType: PillSheetType.pillsheet_28_0,
        beginDate: DateTime.parse("2026-12-01"),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      expect(todayPillNumberPillSheet(pillSheetGroup: pillSheetGroup),
          pillSheetGroup.pillSheets.first);
    });

    test("今日がピルシートの最後の日 (28 日目) なら返し、その翌日 (29 日目) なら null を返す", () {
      expect(
        todayPillNumberPillSheet(
          pillSheetGroup: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_0,
            beginDate: DateTime.parse("2026-11-17"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        isNotNull,
      );
      expect(
        todayPillNumberPillSheet(
          pillSheetGroup: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_0,
            beginDate: DateTime.parse("2026-11-16"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        isNull,
      );
    });

    test("服用お休み中 (終了日が無い服用お休みがある) の時は null を返す", () {
      expect(
        todayPillNumberPillSheet(
          pillSheetGroup: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_0,
            beginDate: DateTime.parse("2026-12-01"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2026-12-12"),
                endDate: null,
                createdDate: DateTime.parse("2026-12-12"),
              ),
            ],
          ),
        ),
        isNull,
      );
    });

    test("ピルシートグループが破棄されている時は null を返す", () {
      expect(
        todayPillNumberPillSheet(
          pillSheetGroup: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_0,
            beginDate: DateTime.parse("2026-12-01"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            deletedAt: DateTime.parse("2026-12-13"),
          ),
        ),
        isNull,
      );
    });
  });

  group("#todayNotTakenDayLabel", () {
    test("21 錠を 11/23 に始めると、12/14 は 22 日目で休薬 1 日目", () {
      expect(
        todayNotTakenDayLabel(
          pillSheet: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_21,
            beginDate: DateTime.parse("2026-11-23"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ).pillSheets.first,
        ),
        "休薬1日目",
      );
    });

    test("24 錠 + 偽薬 4 錠を 11/17 に始めると、12/14 は 28 日目で偽薬 4 日目", () {
      expect(
        todayNotTakenDayLabel(
          pillSheet: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_4,
            beginDate: DateTime.parse("2026-11-17"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ).pillSheets.first,
        ),
        "偽薬4日目",
      );
    });
  });

  group("#TodayTakenPillNumber", () {
    /// 記録画面の上部に出る番号の行を、見出しを除いてつなげた文字列で返す
    Future<String> pumpAndReadContent(WidgetTester tester,
        {required PillSheetGroup pillSheetGroup}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
              body: TodayTakenPillNumber(
                  pillSheetGroup: pillSheetGroup, onPressed: () {})),
        ),
      );
      return tester
          .widgetList<RichText>(find.byType(RichText))
          .skip(1)
          .map((richText) => richText.text.toPlainText())
          .join();
    }

    // 服用お休み期間の編集シートは、保存後にこの Widget が出す番号を前もって見せるため、食い違うと誤った番号を案内する
    for (final pillSheetAppearanceMode in PillSheetAppearanceMode.values) {
      testWidgets("$pillSheetAppearanceMode の時、服用お休み期間の編集シートが出す今日の番号と同じ文字を出す",
          (tester) async {
        final pillSheetGroup = pillSheetGroupFixture(
          pillSheetType: PillSheetType.pillsheet_28_0,
          beginDate: DateTime.parse("2026-12-01"),
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(
          await pumpAndReadContent(tester, pillSheetGroup: pillSheetGroup),
          restDurationRangeEditSheetTodayPillNumberLabel(
              pillSheetGroup: pillSheetGroup),
        );
      });
    }

    testWidgets("番号を出すピルシートが無い時は「-」を出す", (tester) async {
      expect(
        await pumpAndReadContent(
          tester,
          pillSheetGroup: pillSheetGroupFixture(
            pillSheetType: PillSheetType.pillsheet_28_0,
            beginDate: DateTime.parse("2026-11-16"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        "-",
      );
    });
  });
}
