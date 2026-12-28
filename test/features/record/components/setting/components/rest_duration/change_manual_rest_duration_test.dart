import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/change_manual_rest_duration.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../../../helper/fake.dart';
import '../../../../../../helper/mock.mocks.dart';

void main() {
  group("#ChangeManualRestDuration", () {
    /// 2026-12-14 を今日とし、12/1 に始めて 12/13 まで服用した 28 錠のシートに [restDuration] だけがある状態で、
    /// ChangeManualRestDuration の行を表示する
    Future<void> pumpChangeManualRestDuration(
      WidgetTester tester, {
      required RestDuration restDuration,
    }) async {
      await initializeDateFormatting('ja');
      final originalDefaultLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalDefaultLocale);
      Intl.defaultLocale = 'ja';
      analytics = FakeAnalytics();
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-14"));
      const sheetType = PillSheetType.pillsheet_28_0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firstWeekdayProvider.overrideWithValue(Weekday.Sunday),
            changeRestDurationBeginDateProvider.overrideWith(
              (ref) => ChangeRestDuration(
                actionType:
                    PillSheetModifiedActionType.changedRestDurationBeginDate,
                batchFactory: MockBatchFactory(),
                batchSetPillSheetGroup: MockBatchSetPillSheetGroup(),
                batchSetPillSheetModifiedHistory:
                    MockBatchSetPillSheetModifiedHistory(),
              ),
            ),
            changeRestDurationProvider.overrideWith(
              (ref) => ChangeRestDuration(
                actionType: PillSheetModifiedActionType.changedRestDuration,
                batchFactory: MockBatchFactory(),
                batchSetPillSheetGroup: MockBatchSetPillSheetGroup(),
                batchSetPillSheetModifiedHistory:
                    MockBatchSetPillSheetModifiedHistory(),
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ChangeManualRestDuration(
                restDuration: restDuration,
                pillSheetGroup: PillSheetGroup(
                  pillSheetIDs: ["pill_sheet_id"],
                  pillSheets: [
                    PillSheet.v1(
                      id: "pill_sheet_id",
                      groupIndex: 0,
                      beginDate: DateTime.parse("2026-12-01"),
                      lastTakenDate: DateTime.parse("2026-12-13"),
                      createdAt: DateTime.parse("2026-12-01"),
                      typeInfo: PillSheetTypeInfo(
                        dosingPeriod: sheetType.dosingPeriod,
                        name: sheetType.fullName,
                        totalCount: sheetType.totalCount,
                        pillSheetTypeReferencePath: sheetType.rawPath,
                      ),
                      restDurations: [restDuration],
                    ),
                  ],
                  createdAt: DateTime.parse("2026-12-01"),
                  pillSheetAppearanceMode: PillSheetAppearanceMode.number,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets("終了済みの期間は、開始日と服用お休み最終日 (服用再開日の前日) を表示する", (tester) async {
      await pumpChangeManualRestDuration(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"),
          createdDate: DateTime.parse("2026-12-07"),
        ),
      );

      expect(find.text("12/7(月) - 12/10(木)"), findsOneWidget);
    });

    testWidgets("1日だけの期間 (服用再開日が開始日の翌日) は、開始日と最終日に同じ日を表示する", (tester) async {
      await pumpChangeManualRestDuration(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-08"),
          createdDate: DateTime.parse("2026-12-07"),
        ),
      );

      expect(find.text("12/7(月) - 12/7(月)"), findsOneWidget);
    });

    testWidgets("保存済みの0日の期間 (開始日と服用再開日が同じ日) は、最終日に開始日を表示し、範囲を逆転させない", (tester) async {
      await pumpChangeManualRestDuration(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-07"),
          createdDate: DateTime.parse("2026-12-07"),
        ),
      );

      expect(find.text("12/7(月) - 12/7(月)"), findsOneWidget);
      expect(find.textContaining("12/6(日)"), findsNothing);
    });

    testWidgets("月をまたぐ期間 (服用再開日が月初) は、最終日に前月の末日を表示する", (tester) async {
      await pumpChangeManualRestDuration(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-11-28"),
          endDate: DateTime.parse("2026-12-01"),
          createdDate: DateTime.parse("2026-11-28"),
        ),
      );

      expect(find.text("11/28(土) - 11/30(月)"), findsOneWidget);
    });

    testWidgets("服用お休み中 (服用再開日が無い) の期間は、開始日だけを表示する", (tester) async {
      await pumpChangeManualRestDuration(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-14"),
          endDate: null,
          createdDate: DateTime.parse("2026-12-14"),
        ),
      );

      expect(find.text("12/14(月)"), findsOneWidget);
    });

    testWidgets("終了済みの期間の行の onTap は、その期間と今のピルシートグループを、今日の番号の変わり方を求める値に持つシートを開く", (tester) async {
      final restDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2026-12-07"),
        endDate: DateTime.parse("2026-12-11"),
        createdDate: DateTime.parse("2026-12-07"),
      );
      await pumpChangeManualRestDuration(tester, restDuration: restDuration);

      tester.widget<ListTile>(find.byType(ListTile)).onTap!();
      await tester.pumpAndSettle();

      final sheet = tester.widget<RestDurationRangeEditSheet>(find.byType(RestDurationRangeEditSheet));
      expect(sheet.restDurationID, "rest_duration_id");
      expect(sheet.todayPillNumberRestDuration, restDuration);
      expect(sheet.todayPillNumberPillSheetGroup,
          tester.widget<ChangeManualRestDuration>(find.byType(ChangeManualRestDuration, skipOffstage: false)).pillSheetGroup);
    });
  });
}
