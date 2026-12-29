import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/rest_duration/provider.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/rest_duration/rest_duration_section.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../helper/fake.dart';
import '../../../../helper/mock.mocks.dart';

void main() {
  /// 2026-11-20 に始めて 12/7 まで服用した 28 錠のシート 1 枚に [restDurations] がある、前回のピルシートグループを返す
  PillSheetGroup beforePillSheetGroupOf(
      {required List<RestDuration> restDurations}) {
    const sheetType = PillSheetType.pillsheet_28_0;
    return PillSheetGroup(
      id: "group_id",
      pillSheetIDs: ["pill_sheet_id"],
      pillSheets: [
        PillSheet.v1(
          id: "pill_sheet_id",
          groupIndex: 0,
          beginDate: DateTime.parse("2026-11-20"),
          lastTakenDate: DateTime.parse("2026-12-07"),
          createdAt: DateTime.parse("2026-11-20"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: restDurations,
        ),
      ],
      createdAt: DateTime.parse("2026-11-20"),
      pillSheetAppearanceMode: PillSheetAppearanceMode.number,
    );
  }

  /// 今日を [today] に固定する
  void fixToday(DateTime today) {
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(today);
  }

  group("#BeforePillSheetGroupRestDurationSection", () {
    /// 2026-12-18 を今日とし、[restDuration] だけがある前回のピルシートグループの服用お休み期間の一覧を表示する
    Future<void> pumpSection(WidgetTester tester,
        {required RestDuration restDuration}) async {
      await initializeDateFormatting('ja');
      final originalDefaultLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalDefaultLocale);
      Intl.defaultLocale = 'ja';
      analytics = FakeAnalytics();
      fixToday(DateTime.parse("2026-12-18"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firstWeekdayProvider.overrideWithValue(Weekday.Sunday),
            changeRestDurationProvider.overrideWith(
              (ref) => ChangeRestDuration(
                actionType: PillSheetModifiedActionType.changedRestDuration,
                batchFactory: MockBatchFactory(),
                batchSetPillSheetGroup: MockBatchSetPillSheetGroup(),
                batchSetPillSheetModifiedHistory:
                    MockBatchSetPillSheetModifiedHistory(),
              ),
            ),
            addCompletedRestDurationProvider.overrideWith(
              (ref) => AddCompletedRestDuration(
                batchFactory: MockBatchFactory(),
                batchSetPillSheetGroup: MockBatchSetPillSheetGroup(),
                batchSetPillSheetModifiedHistory:
                    MockBatchSetPillSheetModifiedHistory(),
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: BeforePillSheetGroupRestDurationSection(
                pillSheetGroup:
                    beforePillSheetGroupOf(restDurations: [restDuration]),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
        "終了済みの期間は、終わりの日に服用再開日 (endDate) ではなく最後に休んだ日 (endDate の前日) を表示する",
        (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: DateTime.parse("2026-12-12"),
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      expect(find.text("12/8(火) - 12/11(金)"), findsOneWidget);
      expect(find.textContaining("12/12(土)"), findsNothing);
    });

    testWidgets("1日だけの期間 (服用再開日が開始日の翌日) は、開始日と最後に休んだ日に同じ日を表示する",
        (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: DateTime.parse("2026-12-09"),
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      expect(find.text("12/8(火) - 12/8(火)"), findsOneWidget);
    });

    testWidgets("保存済みの0日の期間 (開始日と服用再開日が同じ日) は、終わりの日に開始日を表示し、範囲を逆転させない", (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: DateTime.parse("2026-12-08"),
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      expect(find.text("12/8(火) - 12/8(火)"), findsOneWidget);
      expect(find.textContaining("12/7(月)"), findsNothing);
    });

    testWidgets("月をまたぐ期間 (服用再開日が月初め) は、最後に休んだ日に前の月の末日を表示する", (tester) async {
      await pumpSection(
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

    testWidgets("服用お休み中 (服用再開日が無い) の期間は、終わりの側に服用お休み中の文言を表示する", (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: null,
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      expect(find.text("12/8(火) - 服用お休み中"), findsOneWidget);
    });

    testWidgets("期間を変更する行の onTap は、その期間を編集する、今日の番号の変わり方を出さないシートを開く", (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: DateTime.parse("2026-12-12"),
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      tester.widget<ListTile>(find.widgetWithIcon(ListTile, Icons.date_range_outlined)).onTap!();
      await tester.pumpAndSettle();

      final sheet = tester.widget<RestDurationRangeEditSheet>(find.byType(RestDurationRangeEditSheet));
      expect(sheet.restDurationID, "rest_duration_id");
      expect(sheet.initialBeginDate, DateTime.parse("2026-12-08"));
      expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-11"));
      expect(sheet.todayPillNumberPillSheetGroup, isNull);
      expect(sheet.todayPillNumberRestDuration, isNull);
    });

    testWidgets("期間を追加する行の onTap は、既にある期間を引き継がず、お休み開始日の側を編集するシートを開く", (tester) async {
      await pumpSection(
        tester,
        restDuration: RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2026-12-08"),
          endDate: DateTime.parse("2026-12-12"),
          createdDate: DateTime.parse("2026-12-08"),
        ),
      );

      tester.widget<ListTile>(find.widgetWithIcon(ListTile, Icons.dark_mode_outlined)).onTap!();
      await tester.pumpAndSettle();

      final sheet = tester.widget<RestDurationRangeEditSheet>(find.byType(RestDurationRangeEditSheet));
      expect(sheet.restDurationID, isNull);
      expect(sheet.isEditingLastPauseDateInitially, isFalse);
      expect(sheet.todayPillNumberPillSheetGroup, isNull);
      expect(sheet.todayPillNumberRestDuration, isNull);
    });
  });

  group("#beforePillSheetGroupRestDurationRangeEditSheet", () {
    setUp(() {
      fixToday(DateTime.parse("2026-12-18"));
    });

    group("終了済みの期間を変更する時", () {
      final restDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2026-12-08"),
        endDate: DateTime.parse("2026-12-12"),
        createdDate: DateTime.parse("2026-12-08"),
      );

      test("開いた時は、お休み開始日と最後に休んだ日 (endDate の前日) を選んだ状態で、最後に休む日の側を編集する", () {
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: [restDuration]),
          restDuration: restDuration,
        );
        expect(sheet.restDurationID, "rest_duration_id");
        expect(sheet.initialBeginDate, DateTime.parse("2026-12-08"));
        expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-11"));
        expect(sheet.isEditingLastPauseDateInitially, isTrue);
      });

      test("お休み開始日は、ピルシートグループの開始日から最後の服用日の翌日まで選べる", () {
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: [restDuration]),
          restDuration: restDuration,
        );
        expect(sheet.firstDate, DateTime.parse("2026-11-20"));
        expect(sheet.beginDateLimit, DateTime.parse("2026-12-08"));
      });

      test("服用再開日は今日まで選べるため、最後に休む日は昨日まで選べて、上限の理由に昨日までと出す", () {
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: [restDuration]),
          restDuration: restDuration,
        );
        expect(sheet.lastPauseDateLimit, DateTime.parse("2026-12-17"));
        expect(sheet.lastPauseDateLimitText, L.pauseLastDateLimitIsYesterday);
      });

      test("開始日がピルシートグループの開始日より前の期間は、その開始日から選べる", () {
        final earlierRestDuration =
            restDuration.copyWith(beginDate: DateTime.parse("2026-11-18"));
        expect(
          beforePillSheetGroupRestDurationRangeEditSheet(
            pillSheetGroup:
                beforePillSheetGroupOf(restDurations: [earlierRestDuration]),
            restDuration: earlierRestDuration,
          ).firstDate,
          DateTime.parse("2026-11-18"),
        );
      });

      test("服用再開日が今日より後の期間は、最後に休む日の上限を服用再開日の前日まで広げ、昨日までの理由は出さない", () {
        final futureEndRestDuration =
            restDuration.copyWith(endDate: DateTime.parse("2026-12-21"));
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup:
              beforePillSheetGroupOf(restDurations: [futureEndRestDuration]),
          restDuration: futureEndRestDuration,
        );
        expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-20"));
        expect(sheet.lastPauseDateLimit, DateTime.parse("2026-12-20"));
        expect(sheet.lastPauseDateLimitText, isNull);
      });
    });

    group("保存済みの0日の期間 (開始日と服用再開日が同じ日) を変更する時", () {
      // 開始日をグループの開始日 (11/20) にし、最後に休んだ日 (服用再開日の前日) が選べる最初の日より前になる組み合わせにする
      final zeroDayRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2026-11-20"),
        endDate: DateTime.parse("2026-11-20"),
        createdDate: DateTime.parse("2026-11-20"),
      );

      test("最後に休む日の初期値は服用再開日の前日のままにし、今のピルシートのシートと同じく保存できない状態で開く", () {
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: [zeroDayRestDuration]),
          restDuration: zeroDayRestDuration,
        );
        expect(sheet.initialBeginDate, DateTime.parse("2026-11-20"));
        expect(sheet.initialLastPauseDate, DateTime.parse("2026-11-19"));
        expect(sheet.firstDate, DateTime.parse("2026-11-20"));
      });

      testWidgets("最後に休む日の初期値が選べる最初の日より前でも、例外を出さずに描画し、保存ボタンは押せない", (tester) async {
        analytics = FakeAnalytics();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
            child: MaterialApp(
              home: Scaffold(
                body: beforePillSheetGroupRestDurationRangeEditSheet(
                  pillSheetGroup: beforePillSheetGroupOf(restDurations: [zeroDayRestDuration]),
                  restDuration: zeroDayRestDuration,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
      });
    });

    test("服用お休み中 (服用再開日が無い) の期間を変更する時は、今日を服用再開日として最後に休む日を昨日にする", () {
      final restDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2026-12-08"),
        endDate: null,
        createdDate: DateTime.parse("2026-12-08"),
      );
      final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
        pillSheetGroup: beforePillSheetGroupOf(restDurations: [restDuration]),
        restDuration: restDuration,
      );
      expect(sheet.initialBeginDate, DateTime.parse("2026-12-08"));
      expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-17"));
      expect(sheet.lastPauseDateLimit, DateTime.parse("2026-12-17"));
    });

    group("期間を追加する時", () {
      test("選べる最後のお休み開始日からの1日のお休みを選んだ状態で、お休み開始日の側を編集する", () {
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: []),
          restDuration: null,
        );
        expect(sheet.restDurationID, isNull);
        expect(sheet.initialBeginDate, DateTime.parse("2026-12-08"));
        expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-08"));
        expect(sheet.isEditingLastPauseDateInitially, isFalse);
        expect(sheet.firstDate, DateTime.parse("2026-11-20"));
        expect(sheet.lastPauseDateLimit, DateTime.parse("2026-12-17"));
      });

      test("選べる最後のお休み開始日が今日以降なら、昨日 (最後に休む日の上限) からの1日のお休みを初期値にする", () {
        // 最後の服用日の翌日 (12/8) が今日と同じ日になる
        fixToday(DateTime.parse("2026-12-08"));
        final sheet = beforePillSheetGroupRestDurationRangeEditSheet(
          pillSheetGroup: beforePillSheetGroupOf(restDurations: []),
          restDuration: null,
        );
        expect(sheet.initialBeginDate, DateTime.parse("2026-12-07"));
        expect(sheet.initialLastPauseDate, DateTime.parse("2026-12-07"));
        expect(sheet.lastPauseDateLimit, DateTime.parse("2026-12-07"));
      });
    });
  });
}
