import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_weekday_line.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/pill_sheet.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/user.dart';

import '../../../helper/mock.mocks.dart';
import '../../../helper/pill_sheet_page_fixture.dart';

void main() {
  group("#HistoricalPillsheetGroupPagePillSheet", () {
    setUp(setUpPillSheetPageTest);

    for (final (label, restDurationBeginDate) in [
      ("前日", DateTime(2022, 3, 7)),
      ("同じ日", DateTime(2022, 3, 8)),
    ]) {
      testWidgets("境界値テスト：ピルシートの開始日の$labelに始まったお休みがある時、曜日の行は開始日からのお休みの日数だけずれた木曜日から始まる",
          (tester) async {
        final pillSheet = PillSheet.v1(
          id: "pill_sheet_id",
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          // 火曜日
          beginDate: DateTime(2022, 3, 8),
          lastTakenDate: null,
          createdAt: DateTime(2022, 3, 8),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: restDurationBeginDate,
              endDate: DateTime(2022, 3, 10),
              createdDate: restDurationBeginDate,
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
              userProvider.overrideWith((ref) => Stream.value(premiumUser)),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: HistoricalPillsheetGroupPagePillSheet(
                    pillSheetGroup: PillSheetGroup(
                      id: "group_id",
                      pillSheetIDs: ["pill_sheet_id"],
                      pillSheets: [pillSheet],
                      createdAt: DateTime(2022, 3, 8),
                    ),
                    pillSheet: pillSheet,
                    setting: settingWithoutReminder,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          tester
              .widget<PillSheetViewWeekdayLine>(
                  find.byType(PillSheetViewWeekdayLine))
              .firstWeekday,
          Weekday.Thursday,
        );
      });
    }
  });
}
