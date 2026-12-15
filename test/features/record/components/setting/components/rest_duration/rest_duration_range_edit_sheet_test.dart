import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/molecules/diagonal_striped_line.dart';
import 'package:pilll/utils/datetime/date_range.dart';
import 'package:pilll/components/organisms/calendar/week/utility.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../../../helper/fake.dart';
import '../../../../../../helper/mock.mocks.dart';

void main() {
  group("#restDurationRangeEditSheetDayState", () {
    test("お休み開始日は休む日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-07"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        RestDurationRangeEditSheetDayState.rest,
      );
    });

    test("お休み開始日の前日は期間の外になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-06"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        RestDurationRangeEditSheetDayState.outside,
      );
    });

    test("服用再開日の前日は休む日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-10"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        RestDurationRangeEditSheetDayState.rest,
      );
    });

    test("服用再開日は休む日ではなく服用再開日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-11"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        RestDurationRangeEditSheetDayState.resume,
      );
    });

    test("服用再開日の翌日は期間の外になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-12"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        RestDurationRangeEditSheetDayState.outside,
      );
    });

    test("お休み開始日と服用再開日が同じ日 (0日のお休み) は、その日が服用再開日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-07"),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-07"),
        ),
        RestDurationRangeEditSheetDayState.resume,
      );
    });

    test("月をまたぐ期間で、前の月の末日と次の月の初日はどちらも休む日になる", () {
      for (final date in [
        DateTime.parse("2026-11-30"),
        DateTime.parse("2026-12-01")
      ]) {
        expect(
          restDurationRangeEditSheetDayState(
            date: date,
            beginDate: DateTime.parse("2026-11-29"),
            resumeDate: DateTime.parse("2026-12-02"),
          ),
          RestDurationRangeEditSheetDayState.rest,
          reason: date.toIso8601String(),
        );
      }
    });

    test("年をまたぐ期間で、12/31 は休む日、服用再開日の 1/1 は服用再開日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2026-12-31"),
          beginDate: DateTime.parse("2026-12-30"),
          resumeDate: DateTime.parse("2027-01-01"),
        ),
        RestDurationRangeEditSheetDayState.rest,
      );
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2027-01-01"),
          beginDate: DateTime.parse("2026-12-30"),
          resumeDate: DateTime.parse("2027-01-01"),
        ),
        RestDurationRangeEditSheetDayState.resume,
      );
    });

    test("うるう年の 2/29 は、3/1 に服用再開する期間の休む日になる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime.parse("2028-02-29"),
          beginDate: DateTime.parse("2028-02-27"),
          resumeDate: DateTime.parse("2028-03-01"),
        ),
        RestDurationRangeEditSheetDayState.rest,
      );
    });

    test("時刻を含む日付でも、日付だけで比べる", () {
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime(2026, 12, 7),
          beginDate: DateTime(2026, 12, 7, 23, 59),
          resumeDate: DateTime(2026, 12, 11, 8, 30),
        ),
        RestDurationRangeEditSheetDayState.rest,
      );
      expect(
        restDurationRangeEditSheetDayState(
          date: DateTime(2026, 12, 11),
          beginDate: DateTime(2026, 12, 7, 23, 59),
          resumeDate: DateTime(2026, 12, 11, 8, 30),
        ),
        RestDurationRangeEditSheetDayState.resume,
      );
    });
  });

  group("#restDurationRangeEditSheetErrorText", () {
    // 上限の日付に付く曜日は端末の言語で決まるため、日本語の曜日で比べる
    setUp(() async {
      await initializeDateFormatting('ja');
      final originalDefaultLocale = Intl.defaultLocale;
      addTearDown(() => Intl.defaultLocale = originalDefaultLocale);
      Intl.defaultLocale = 'ja';
    });

    test("お休み開始日が上限と同じ日で、服用再開日がそれより後なら保存できる", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
          beginDateLimit: DateTime.parse("2026-12-07"),
        ),
        isNull,
      );
    });

    test("お休み開始日が上限の翌日なら、上限の日付を含むエラーを返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-08"),
          resumeDate: DateTime.parse("2026-12-11"),
          beginDateLimit: DateTime.parse("2026-12-07"),
        ),
        L.pauseStartDateMustBeOnOrBefore("12/7(月)"),
      );
    });

    test("上限に時刻が含まれていても、日付だけで比べる", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
          beginDateLimit: DateTime(2026, 12, 7, 0, 0, 1),
        ),
        isNull,
      );
    });

    test("服用再開日がお休み開始日と同じ日 (0日のお休み) なら保存できる", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-07"),
          beginDateLimit: DateTime.parse("2026-12-10"),
        ),
        isNull,
      );
    });

    test("服用再開日がお休み開始日の前日なら、服用再開日のエラーを返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-06"),
          beginDateLimit: DateTime.parse("2026-12-10"),
        ),
        L.restDurationRangeEditSheetResumeDateBeforeBeginDate,
      );
    });

    test("お休み開始日が上限を超え、服用再開日もお休み開始日より前の時は、お休み開始日のエラーを先に返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
          beginDate: DateTime.parse("2026-12-12"),
          resumeDate: DateTime.parse("2026-12-11"),
          beginDateLimit: DateTime.parse("2026-12-07"),
        ),
        L.pauseStartDateMustBeOnOrBefore("12/7(月)"),
      );
    });
  });

  group("#restDurationRangeEditSheetIsSelectable", () {
    // お休み開始日 12/7、選べる最初の日 12/1、お休み開始日の上限 12/13、服用再開日の上限 12/14
    bool isSelectable(
            {required DateTime date, required bool isEditingResumeDate}) =>
        restDurationRangeEditSheetIsSelectable(
          date: date,
          isEditingResumeDate: isEditingResumeDate,
          beginDate: DateTime.parse("2026-12-07"),
          firstDate: DateTime.parse("2026-12-01"),
          beginDateLimit: DateTime.parse("2026-12-13"),
          lastDate: DateTime.parse("2026-12-14"),
        );

    group("服用再開日を選んでいる時", () {
      test("お休み開始日の前日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-06"), isEditingResumeDate: true),
            isFalse);
      });
      test("お休み開始日と同じ日 (0日のお休み) は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-07"), isEditingResumeDate: true),
            isTrue);
      });
      test("服用再開日の上限の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-14"), isEditingResumeDate: true),
            isTrue);
      });
      test("服用再開日の上限の翌日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-15"), isEditingResumeDate: true),
            isFalse);
      });
      test("時刻が含まれていても日付で判定する", () {
        expect(
            isSelectable(
                date: DateTime(2026, 12, 14, 23, 59),
                isEditingResumeDate: true),
            isTrue);
      });
    });

    group("お休み開始日を選んでいる時", () {
      test("選べる最初の日の前日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-11-30"), isEditingResumeDate: false),
            isFalse);
      });
      test("選べる最初の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-01"), isEditingResumeDate: false),
            isTrue);
      });
      test("お休み開始日の上限の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-13"), isEditingResumeDate: false),
            isTrue);
      });
      test("お休み開始日の上限の翌日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-14"), isEditingResumeDate: false),
            isFalse);
      });
      group("後に次の服用お休みがあり、お休み開始日の上限が服用再開日の上限より後になる時", () {
        // 次の服用お休みが 12/15 から始まり服用再開日の上限は 12/15、お休み開始日の上限は 12/21
        bool isSelectableWithNextRestDuration({required DateTime date}) =>
            restDurationRangeEditSheetIsSelectable(
              date: date,
              isEditingResumeDate: false,
              beginDate: DateTime.parse("2026-12-07"),
              firstDate: DateTime.parse("2026-12-01"),
              beginDateLimit: DateTime.parse("2026-12-21"),
              lastDate: DateTime.parse("2026-12-15"),
            );

        test("服用再開日の上限の日は、0日のお休みにできるため選べる", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-15")),
              isTrue);
        });
        test("服用再開日の上限の翌日は、選べる服用再開日が無くなるため選べない", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-16")),
              isFalse);
        });
        test("お休み開始日の上限の日でも、服用再開日の上限より後なら選べない", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-21")),
              isFalse);
        });
      });
      test("服用再開日より後の日も、上限までなら選べる (選んだ後に保存できない理由を出す)", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-12"), isEditingResumeDate: false),
            isTrue);
      });
    });
  });

  group("#restDurationRangeEditSheetRestBandColumns", () {
    // 2026年12月は火曜日に始まる。日曜始まりの1行目は 11/29〜12/5、2行目は 12/6〜12/12
    DateRange sundayFirstLine(int line) =>
        WeekCalendarDateRangeCalculator(DateTime(2026, 12),
                firstWeekday: Weekday.Sunday)
            .dateRangeOfLine(line);

    test("週の途中で始まり週の途中で終わるお休みは、休む日の列だけに帯を引く", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        (startColumn: 1, columnCount: 4),
      );
    });

    test("服用再開日がある列には帯を引かない (服用再開日が週の最初の日なら、その週には帯が無い)", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-01"),
          resumeDate: DateTime.parse("2026-12-06"),
        ),
        isNull,
      );
    });

    test("週をまたぐお休みは、前の週は週の最後の日まで、次の週は週の最初の日から帯を引く", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(1),
          beginDate: DateTime.parse("2026-12-04"),
          resumeDate: DateTime.parse("2026-12-08"),
        ),
        (startColumn: 5, columnCount: 2),
      );
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-04"),
          resumeDate: DateTime.parse("2026-12-08"),
        ),
        (startColumn: 0, columnCount: 2),
      );
    });

    test("前の月から続くお休みは、前の月の日のマス (空けてあるマス) には帯を引かず、月の1日から引く", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(1),
          beginDate: DateTime.parse("2026-11-29"),
          resumeDate: DateTime.parse("2026-12-03"),
        ),
        (startColumn: 2, columnCount: 2),
      );
    });

    test("前の月だけで終わるお休みは、次の月の1行目に帯を引かない", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(1),
          beginDate: DateTime.parse("2026-11-29"),
          resumeDate: DateTime.parse("2026-12-01"),
        ),
        isNull,
      );
    });

    test("次の月へ続くお休みは、表示している月の末日までに帯を引く", () {
      final lastLine = WeekCalendarDateRangeCalculator(DateTime(2026, 12),
          firstWeekday: Weekday.Sunday);
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: lastLine.dateRangeOfLine(lastLine.weeklineCount()),
          beginDate: DateTime.parse("2026-12-30"),
          resumeDate: DateTime.parse("2027-01-03"),
        ),
        (startColumn: 3, columnCount: 2),
      );
    });

    test("年をまたいで続くお休みは、1月の1行目では1/1から帯を引く", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2027, 1),
          weekDateRange: WeekCalendarDateRangeCalculator(DateTime(2027, 1),
                  firstWeekday: Weekday.Sunday)
              .dateRangeOfLine(1),
          beginDate: DateTime.parse("2026-12-30"),
          resumeDate: DateTime.parse("2027-01-03"),
        ),
        // 2027年1月1日は金曜日
        (startColumn: 5, columnCount: 2),
      );
    });

    test("うるう年の 2/29 まで休み 3/1 に服用再開すると、2月の最後の行は 2/29 まで帯を引く", () {
      final calculator = WeekCalendarDateRangeCalculator(DateTime(2028, 2),
          firstWeekday: Weekday.Sunday);
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2028, 2),
          weekDateRange: calculator.dateRangeOfLine(calculator.weeklineCount()),
          beginDate: DateTime.parse("2028-02-28"),
          resumeDate: DateTime.parse("2028-03-01"),
        ),
        // 2028年2月27日は日曜日なので、最後の行は 2/27〜2/29
        (startColumn: 1, columnCount: 2),
      );
    });

    test("週の初めが月曜日の時は、月曜日を0列目として数える", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          // 月曜始まりの2行目は 12/7〜12/13
          weekDateRange: WeekCalendarDateRangeCalculator(DateTime(2026, 12),
                  firstWeekday: Weekday.Monday)
              .dateRangeOfLine(2),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        (startColumn: 0, columnCount: 4),
      );
    });

    test("0日のお休みには帯を引かない", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-07"),
        ),
        isNull,
      );
    });

    test("時刻が含まれていても日付で数える", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime(2026, 12, 7, 23, 59),
          resumeDate: DateTime(2026, 12, 11, 0, 1),
        ),
        (startColumn: 1, columnCount: 4),
      );
    });
  });

  group("#restDurationRangeEditSheetSummary", () {
    test("休む最後の日は服用再開日の前日になる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-11"),
        ),
        L.restDurationRangeEditSheetSummary("4", "12/7", "12/10"),
      );
    });

    test("1日だけのお休みは、休む最初の日と最後の日が同じ日になる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-08"),
        ),
        L.restDurationRangeEditSheetSummary("1", "12/7", "12/7"),
      );
    });

    test("お休み開始日と服用再開日が同じ日なら、0日のお休みの文を返す", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2026-12-07"),
          resumeDate: DateTime.parse("2026-12-07"),
        ),
        L.restDurationRangeEditSheetSummaryZeroDays,
      );
    });

    test("月をまたぐ時は、休む最後の日が前の月の末日になる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2026-11-28"),
          resumeDate: DateTime.parse("2026-12-01"),
        ),
        L.restDurationRangeEditSheetSummary("3", "11/28", "11/30"),
      );
    });

    test("年をまたぐ時は、休む最後の日が 12/31 になる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2026-12-30"),
          resumeDate: DateTime.parse("2027-01-01"),
        ),
        L.restDurationRangeEditSheetSummary("2", "12/30", "12/31"),
      );
    });

    test("うるう年は、3/1 に服用再開すると休む最後の日が 2/29 になり日数にも含まれる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2028-02-27"),
          resumeDate: DateTime.parse("2028-03-01"),
        ),
        L.restDurationRangeEditSheetSummary("3", "2/27", "2/29"),
      );
    });

    test("うるう年でない年は、3/1 に服用再開すると休む最後の日が 2/28 になる", () {
      expect(
        restDurationRangeEditSheetSummary(
          beginDate: DateTime.parse("2027-02-27"),
          resumeDate: DateTime.parse("2027-03-01"),
        ),
        L.restDurationRangeEditSheetSummary("2", "2/27", "2/28"),
      );
    });
  });

  group("#RestDurationRangeEditSheet", () {
    // iOS 15 (アプリの最小対応) が動く端末で最も狭い論理幅 (iPhone SE 第 1 世代の 320pt)
    const narrowestScreenWidth = 320.0;

    /// 2026-12-14 を今日とし、12/1 に始めて 12/13 まで服用した 28 錠のシートに、[beginDate] に始めて [endDate] に服用再開した
    /// 服用お休みの記録があるピルシートグループを返す。シートを開いた時点の選択はこの期間になる。
    /// 日付は Figma の P0-1 の代表例 (12/7〜12/10 を休み 12/11 から服用再開・今日 12/14) に合わせる
    ({RestDuration restDuration, PillSheetGroup pillSheetGroup})
        finishedRestDurationFixture({
      required DateTime beginDate,
      required DateTime endDate,
    }) {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-14"));
      final restDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: beginDate,
        endDate: endDate,
        createdDate: DateTime.parse("2026-12-07"),
      );
      const sheetType = PillSheetType.pillsheet_28_0;
      return (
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
      );
    }

    setUp(() {
      analytics = FakeAnalytics();
    });

    testWidgets("登録済みの期間を開くと、カレンダーと保存ボタンが表示され、そのまま保存できる", (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );

      expect(find.byType(RestDurationRangeEditSheetCalendar), findsOneWidget);
      expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull);
    });

    testWidgets("服用再開日がお休み開始日より前の期間を開くと、保存ボタンが押せない", (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-12"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );

      expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull);
    });

    testWidgets("週の初めが月曜日の設定でも、レイアウトが溢れずに表示される", (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Monday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );

      expect(find.byType(RestDurationRangeEditSheetCalendar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets("右から左へ書く言語 (ar) でも、休む日の帯は休む日のマスにだけ重なり、服用再開日のマスには重ならない",
        (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"));
      final originalL = L;
      addTearDown(() => L = originalL);
      L = lookupAppLocalizations(const Locale('ar'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );
      await tester.pump();

      final bandRect = tester.getRect(find.byWidgetPredicate((widget) =>
          widget is CustomPaint && widget.painter is DiagonalStripedLine));
      for (final restDay in ['7', '10']) {
        expect(
            bandRect.left < tester.getCenter(find.text(restDay)).dx &&
                tester.getCenter(find.text(restDay)).dx < bandRect.right,
            isTrue,
            reason: '12/$restDay');
      }
      expect(
          bandRect.left < tester.getCenter(find.text('11')).dx &&
              tester.getCenter(find.text('11')).dx < bandRect.right,
          isFalse);
    });

    for (final languageCode in ['ja', 'de', 'ta']) {
      testWidgets("$languageCode 表示で論理幅 320pt の画面でもレイアウトが溢れない", (tester) async {
        final fixture = finishedRestDurationFixture(
            beginDate: DateTime.parse("2026-12-07"),
            endDate: DateTime.parse("2026-12-11"));
        final originalL = L;
        addTearDown(() => L = originalL);
        L = lookupAppLocalizations(Locale(languageCode));
        tester.view.physicalSize = const Size(narrowestScreenWidth, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
            child: MaterialApp(
              locale: Locale(languageCode),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: RestDurationRangeEditSheet(
                    restDuration: fixture.restDuration,
                    pillSheetGroup: fixture.pillSheetGroup),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
      });
    }
  });
}
