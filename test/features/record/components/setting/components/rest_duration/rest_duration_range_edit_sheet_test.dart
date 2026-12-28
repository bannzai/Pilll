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
import 'package:pilll/entity/pill.codegen.dart';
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
  group("#restDurationRangeEditSheetIsRestDay", () {
    /// 12/7 から 12/10 まで休む期間で、[date] が休む日かどうかを返す
    bool isRestDay({required DateTime date}) =>
        restDurationRangeEditSheetIsRestDay(
          date: date,
          beginDate: DateTime.parse("2026-12-07"),
          lastPauseDate: DateTime.parse("2026-12-10"),
        );

    test("お休み開始日の前日は休む日ではない", () {
      expect(isRestDay(date: DateTime.parse("2026-12-06")), isFalse);
    });
    test("お休み開始日は休む日", () {
      expect(isRestDay(date: DateTime.parse("2026-12-07")), isTrue);
    });
    test("服用お休み最終日は休む日", () {
      expect(isRestDay(date: DateTime.parse("2026-12-10")), isTrue);
    });
    test("服用お休み最終日の翌日 (服用再開日) は休む日ではない", () {
      expect(isRestDay(date: DateTime.parse("2026-12-11")), isFalse);
    });
    test("時刻が含まれていても日付で判定する", () {
      expect(isRestDay(date: DateTime(2026, 12, 10, 23, 59)), isTrue);
    });
    test("お休み開始日と服用お休み最終日が同じ日 (1日のお休み) なら、その日だけが休む日", () {
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-07"),
              beginDate: DateTime.parse("2026-12-07"),
              lastPauseDate: DateTime.parse("2026-12-07")),
          isTrue);
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-08"),
              beginDate: DateTime.parse("2026-12-07"),
              lastPauseDate: DateTime.parse("2026-12-07")),
          isFalse);
    });
    test("最後に休む日がお休み開始日より前 (保存済みの0日のお休み) なら、どの日も休む日ではない", () {
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-07"),
              beginDate: DateTime.parse("2026-12-07"),
              lastPauseDate: DateTime.parse("2026-12-06")),
          isFalse);
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-06"),
              beginDate: DateTime.parse("2026-12-07"),
              lastPauseDate: DateTime.parse("2026-12-06")),
          isFalse);
    });
    test("月をまたぐお休みは、前の月の末日も次の月の1日も休む日", () {
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-11-30"),
              beginDate: DateTime.parse("2026-11-29"),
              lastPauseDate: DateTime.parse("2026-12-02")),
          isTrue);
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-01"),
              beginDate: DateTime.parse("2026-11-29"),
              lastPauseDate: DateTime.parse("2026-12-02")),
          isTrue);
    });
    test("年をまたぐお休みは、12/31 も 1/1 も休む日", () {
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2026-12-31"),
              beginDate: DateTime.parse("2026-12-30"),
              lastPauseDate: DateTime.parse("2027-01-01")),
          isTrue);
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2027-01-01"),
              beginDate: DateTime.parse("2026-12-30"),
              lastPauseDate: DateTime.parse("2027-01-01")),
          isTrue);
    });
    test("うるう年の 2/29 まで休むと、2/29 は休む日で 3/1 は休む日ではない", () {
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2028-02-29"),
              beginDate: DateTime.parse("2028-02-27"),
              lastPauseDate: DateTime.parse("2028-02-29")),
          isTrue);
      expect(
          restDurationRangeEditSheetIsRestDay(
              date: DateTime.parse("2028-03-01"),
              beginDate: DateTime.parse("2028-02-27"),
              lastPauseDate: DateTime.parse("2028-02-29")),
          isFalse);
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

    test("お休み開始日が上限と同じ日で、服用お休み最終日がそれ以降なら保存できる", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-10"),
            beginDateLimit: DateTime.parse("2026-12-07")),
        isNull,
      );
    });

    test("お休み開始日と服用お休み最終日が同じ日 (1日のお休み) なら保存できる", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-07"),
            beginDateLimit: DateTime.parse("2026-12-13")),
        isNull,
      );
    });

    test("服用お休み最終日がお休み開始日の前日 (保存済みの0日のお休み) なら、最終日のエラーを返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-06"),
            beginDateLimit: DateTime.parse("2026-12-13")),
        L.restDurationRangeEditSheetLastPauseDateBeforeBeginDate,
      );
    });

    test("お休み開始日が上限の翌日なら、上限の日付を含むエラーを返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-08"),
            lastPauseDate: DateTime.parse("2026-12-10"),
            beginDateLimit: DateTime.parse("2026-12-07")),
        L.pauseStartDateMustBeOnOrBefore("12/7(月)"),
      );
    });

    test("上限に時刻が含まれていても、日付で比べる", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-10"),
            beginDateLimit: DateTime(2026, 12, 7, 0, 1)),
        isNull,
      );
    });

    test("2つのエラーが重なる時は、お休み開始日の上限のエラーを返す", () {
      expect(
        restDurationRangeEditSheetErrorText(
            beginDate: DateTime.parse("2026-12-09"),
            lastPauseDate: DateTime.parse("2026-12-08"),
            beginDateLimit: DateTime.parse("2026-12-07")),
        L.pauseStartDateMustBeOnOrBefore("12/7(月)"),
      );
    });
  });

  group("#restDurationRangeEditSheetIsSelectable", () {
    /// お休み開始日 12/7、選べる最初の日 12/1、お休み開始日の上限 12/13、服用お休み最終日の上限 12/14 の時に、[date] を選べるかどうかを返す
    bool isSelectable(
            {required DateTime date, required bool isEditingLastPauseDate}) =>
        restDurationRangeEditSheetIsSelectable(
          date: date,
          isEditingLastPauseDate: isEditingLastPauseDate,
          beginDate: DateTime.parse("2026-12-07"),
          firstDate: DateTime.parse("2026-12-01"),
          beginDateLimit: DateTime.parse("2026-12-13"),
          lastPauseDateLimit: DateTime.parse("2026-12-14"),
        );

    group("服用お休み最終日を選んでいる時", () {
      test("お休み開始日の前日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-06"),
                isEditingLastPauseDate: true),
            isFalse);
      });
      test("お休み開始日と同じ日 (1日のお休み) は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-07"),
                isEditingLastPauseDate: true),
            isTrue);
      });
      test("服用お休み最終日の上限の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-14"),
                isEditingLastPauseDate: true),
            isTrue);
      });
      test("服用お休み最終日の上限の翌日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-15"),
                isEditingLastPauseDate: true),
            isFalse);
      });
      test("時刻が含まれていても日付で判定する", () {
        expect(
            isSelectable(
                date: DateTime(2026, 12, 14, 23, 59),
                isEditingLastPauseDate: true),
            isTrue);
      });
    });

    group("お休み開始日を選んでいる時", () {
      test("選べる最初の日の前日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-11-30"),
                isEditingLastPauseDate: false),
            isFalse);
      });
      test("選べる最初の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-01"),
                isEditingLastPauseDate: false),
            isTrue);
      });
      test("お休み開始日の上限の日は選べる", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-13"),
                isEditingLastPauseDate: false),
            isTrue);
      });
      test("お休み開始日の上限の翌日は選べない", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-14"),
                isEditingLastPauseDate: false),
            isFalse);
      });
      test("服用お休み最終日より後の日も、上限までなら選べる (選んだ後に保存できない理由を出す)", () {
        expect(
            isSelectable(
                date: DateTime.parse("2026-12-12"),
                isEditingLastPauseDate: false),
            isTrue);
      });
    });
  });

  group("#restDurationRangeEditSheetRestBandColumns", () {
    /// 日曜始まりの 2026年12月のカレンダーの [line] 行目 (1 から数える) の期間を返す。12月は火曜日に始まるため、1行目は 11/29〜12/5、2行目は 12/6〜12/12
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
          lastPauseDate: DateTime.parse("2026-12-10"),
        ),
        (startColumn: 1, columnCount: 4),
      );
    });

    test("最後に休む日が前の週の最後の日なら、その週には帯が無い", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-01"),
          lastPauseDate: DateTime.parse("2026-12-05"),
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
          lastPauseDate: DateTime.parse("2026-12-07"),
        ),
        (startColumn: 5, columnCount: 2),
      );
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-04"),
          lastPauseDate: DateTime.parse("2026-12-07"),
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
          lastPauseDate: DateTime.parse("2026-12-02"),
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
          lastPauseDate: DateTime.parse("2026-11-30"),
        ),
        isNull,
      );
    });

    test("次の月へ続くお休みは、表示している月の末日までに帯を引く", () {
      final calculator = WeekCalendarDateRangeCalculator(DateTime(2026, 12),
          firstWeekday: Weekday.Sunday);
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: calculator.dateRangeOfLine(calculator.weeklineCount()),
          beginDate: DateTime.parse("2026-12-30"),
          lastPauseDate: DateTime.parse("2027-01-02"),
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
          lastPauseDate: DateTime.parse("2027-01-02"),
        ),
        // 2027年1月1日は金曜日
        (startColumn: 5, columnCount: 2),
      );
    });

    test("うるう年の 2/29 まで休むと、2月の最後の行は 2/29 まで帯を引く", () {
      final calculator = WeekCalendarDateRangeCalculator(DateTime(2028, 2),
          firstWeekday: Weekday.Sunday);
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2028, 2),
          weekDateRange: calculator.dateRangeOfLine(calculator.weeklineCount()),
          beginDate: DateTime.parse("2028-02-28"),
          lastPauseDate: DateTime.parse("2028-02-29"),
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
          lastPauseDate: DateTime.parse("2026-12-10"),
        ),
        (startColumn: 0, columnCount: 4),
      );
    });

    test("最後に休む日がお休み開始日より前 (保存済みの0日のお休み) なら帯を引かない", () {
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: sundayFirstLine(2),
          beginDate: DateTime.parse("2026-12-07"),
          lastPauseDate: DateTime.parse("2026-12-06"),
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
          lastPauseDate: DateTime(2026, 12, 10, 0, 1),
        ),
        (startColumn: 1, columnCount: 4),
      );
    });
  });

  group("#restDurationRangeEditSheetLimitText", () {
    /// お休み開始日の上限が 12/13、服用お休み最終日の上限が 12/13 (昨日) の時に、編集している日付欄に出す上限の文言を返す。出さない時は null
    String? limitText({
      required bool isEditingLastPauseDate,
      required DateTime beginDate,
      required DateTime lastPauseDate,
      String? lastPauseDateLimitText = "服用お休み最終日の上限",
    }) =>
        restDurationRangeEditSheetLimitText(
          isEditingLastPauseDate: isEditingLastPauseDate,
          beginDate: beginDate,
          lastPauseDate: lastPauseDate,
          beginDateLimit: DateTime.parse("2026-12-13"),
          lastPauseDateLimit: DateTime.parse("2026-12-13"),
          lastPauseDateLimitText: lastPauseDateLimitText,
        );

    group("服用お休み最終日を編集している", () {
      test("服用お休み最終日が上限の前日なら、上限は出さない", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime.parse("2026-12-12")),
            isNull);
      });
      test("服用お休み最終日が上限の日なら、上限を出す", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime.parse("2026-12-13")),
            "服用お休み最終日の上限");
      });
      test("服用お休み最終日が上限の日で時刻を含んでいても、上限の日として上限を出す", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime(2026, 12, 13, 23, 59)),
            "服用お休み最終日の上限");
      });
      test("服用お休み最終日が上限より後 (保存できない期間) でも、上限を出す", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime.parse("2026-12-14")),
            "服用お休み最終日の上限");
      });
      test("上限の日でも、止まる理由の文言が無ければ何も出さない", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime.parse("2026-12-13"),
                lastPauseDateLimitText: null),
            isNull);
      });
      test("お休み開始日が上限の日でも、服用お休み最終日を編集している間はお休み開始日の上限を出さない", () {
        expect(
            limitText(
                isEditingLastPauseDate: true,
                beginDate: DateTime.parse("2026-12-13"),
                lastPauseDate: DateTime.parse("2026-12-12"),
                lastPauseDateLimitText: null),
            isNull);
      });
    });

    group("お休み開始日を編集している", () {
      test("お休み開始日が上限の前日なら、上限は出さない", () {
        expect(
            limitText(
                isEditingLastPauseDate: false,
                beginDate: DateTime.parse("2026-12-12"),
                lastPauseDate: DateTime.parse("2026-12-13")),
            isNull);
      });
      test("お休み開始日が上限の日なら、お休み開始日の上限 (上限の日付と曜日) を出す", () async {
        // 上限の日付に付く曜日は端末の言語で決まるため、日本語の曜日で比べる
        await initializeDateFormatting('ja');
        final originalDefaultLocale = Intl.defaultLocale;
        addTearDown(() => Intl.defaultLocale = originalDefaultLocale);
        Intl.defaultLocale = 'ja';

        expect(
            limitText(
                isEditingLastPauseDate: false,
                beginDate: DateTime.parse("2026-12-13"),
                lastPauseDate: DateTime.parse("2026-12-13")),
            L.pauseStartDateLimit("12/13(日)"));
      });
      test("服用お休み最終日が上限の日でも、お休み開始日を編集している間は服用お休み最終日の上限を出さない", () {
        expect(
            limitText(
                isEditingLastPauseDate: false,
                beginDate: DateTime.parse("2026-12-07"),
                lastPauseDate: DateTime.parse("2026-12-13")),
            isNull);
      });
    });

    test("上限が月初めの時、前の月の末日はまだ上限ではない", () {
      expect(
          restDurationRangeEditSheetLimitText(
            isEditingLastPauseDate: true,
            beginDate: DateTime.parse("2026-12-28"),
            lastPauseDate: DateTime.parse("2026-12-31"),
            beginDateLimit: DateTime.parse("2027-01-01"),
            lastPauseDateLimit: DateTime.parse("2027-01-01"),
            lastPauseDateLimitText: "服用お休み最終日の上限",
          ),
          isNull);
    });
  });

  group("#restDurationLastPauseDate", () {
    test("服用再開日の前日を、最後に休んだ日として返す", () {
      expect(restDurationLastPauseDate(beginDate: DateTime.parse("2026-12-08"), endDate: DateTime.parse("2026-12-12")), DateTime.parse("2026-12-11"));
    });

    test("1日のお休み (服用再開日が開始日の翌日) は、開始日と同じ日を返す", () {
      expect(restDurationLastPauseDate(beginDate: DateTime.parse("2026-12-08"), endDate: DateTime.parse("2026-12-09")), DateTime.parse("2026-12-08"));
    });

    test("保存済みの0日のお休み (開始日と服用再開日が同じ日) は、開始日より前の日にせず開始日を返す", () {
      expect(restDurationLastPauseDate(beginDate: DateTime.parse("2026-12-08"), endDate: DateTime.parse("2026-12-08")), DateTime.parse("2026-12-08"));
    });

    test("服用再開日が年の初めなら、前の年の末日を返す", () {
      expect(restDurationLastPauseDate(beginDate: DateTime.parse("2026-12-30"), endDate: DateTime.parse("2027-01-01")), DateTime.parse("2026-12-31"));
    });
  });

  group("#restDurationRangeEditSheetSelectedRange", () {
    test("服用お休み最終日の翌日を服用再開日 (保存する endDate) にする", () {
      expect(
        restDurationRangeEditSheetSelectedRange(
            beginDate: DateTime.parse("2026-12-08"),
            lastPauseDate: DateTime.parse("2026-12-11")),
        DateTimeRange(
            start: DateTime.parse("2026-12-08"),
            end: DateTime.parse("2026-12-12")),
      );
    });

    test("お休み開始日と服用お休み最終日が同じ日 (1日のお休み) なら、翌日を服用再開日にする", () {
      expect(
        restDurationRangeEditSheetSelectedRange(
            beginDate: DateTime.parse("2026-12-08"),
            lastPauseDate: DateTime.parse("2026-12-08")),
        DateTimeRange(
            start: DateTime.parse("2026-12-08"),
            end: DateTime.parse("2026-12-09")),
      );
    });

    test("月末まで休むと、次の月の1日を服用再開日にする", () {
      expect(
        restDurationRangeEditSheetSelectedRange(
                beginDate: DateTime.parse("2026-11-28"),
                lastPauseDate: DateTime.parse("2026-11-30"))
            .end,
        DateTime.parse("2026-12-01"),
      );
    });

    test("12/31 まで休むと、次の年の 1/1 を服用再開日にする", () {
      expect(
        restDurationRangeEditSheetSelectedRange(
                beginDate: DateTime.parse("2026-12-30"),
                lastPauseDate: DateTime.parse("2026-12-31"))
            .end,
        DateTime.parse("2027-01-01"),
      );
    });

    test("時刻が含まれていても、日付だけの期間にする", () {
      expect(
        restDurationRangeEditSheetSelectedRange(
            beginDate: DateTime.parse("2026-12-08 10:30"),
            lastPauseDate: DateTime.parse("2026-12-11 23:59")),
        DateTimeRange(
            start: DateTime.parse("2026-12-08"),
            end: DateTime.parse("2026-12-12")),
      );
    });
  });

  group("#restDurationRangeEditSheetSummary", () {
    test("休む日数はお休み開始日から服用お休み最終日までを数え、服用再開日は最終日の翌日になる", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-10")),
        L.restDurationRangeEditSheetSummary("4", "12/11"),
      );
    });

    test("お休み開始日と服用お休み最終日が同じ日なら、1日のお休みで翌日に服用再開する", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-07")),
        L.restDurationRangeEditSheetSummary("1", "12/8"),
      );
    });

    test("月末まで休むと、次の月の1日に服用再開する", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2026-11-28"),
            lastPauseDate: DateTime.parse("2026-11-30")),
        L.restDurationRangeEditSheetSummary("3", "12/1"),
      );
    });

    test("12/31 まで休むと、1/1 に服用再開する", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2026-12-30"),
            lastPauseDate: DateTime.parse("2026-12-31")),
        L.restDurationRangeEditSheetSummary("2", "1/1"),
      );
    });

    test("うるう年は 2/29 も休む日に数え、3/1 に服用再開する", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2028-02-27"),
            lastPauseDate: DateTime.parse("2028-02-29")),
        L.restDurationRangeEditSheetSummary("3", "3/1"),
      );
    });

    test("うるう年でない年は 2/28 まで休むと 3/1 に服用再開する", () {
      expect(
        restDurationRangeEditSheetSummary(
            beginDate: DateTime.parse("2027-02-27"),
            lastPauseDate: DateTime.parse("2027-02-28")),
        L.restDurationRangeEditSheetSummary("2", "3/1"),
      );
    });
  });

  group("#restDurationRangeEditSheetTodayPillNumberLabel", () {
    /// 28 錠 (実薬のみ) の v1 のピルシートを返す。番号は日付から決まるため服用記録は持たせない
    PillSheet v1PillSheet(
        {required int groupIndex,
        required DateTime beginDate,
        required List<RestDuration> restDurations}) {
      const sheetType = PillSheetType.pillsheet_28_0;
      return PillSheet.v1(
        id: "pill_sheet_id_$groupIndex",
        groupIndex: groupIndex,
        beginDate: beginDate,
        lastTakenDate: null,
        createdAt: beginDate,
        typeInfo: PillSheetTypeInfo(
          dosingPeriod: sheetType.dosingPeriod,
          name: sheetType.fullName,
          totalCount: sheetType.totalCount,
          pillSheetTypeReferencePath: sheetType.rawPath,
        ),
        restDurations: restDurations,
      );
    }

    setUp(() {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-14"));
    });

    test(
        "番号表示では、記録画面と同じく今日のピルシートの中の番号を返す (12/1 に始め 12/7〜12/10 を休むと、12/14 は 10 番)",
        () {
      expect(
        restDurationRangeEditSheetTodayPillNumberLabel(
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id_0"],
            pillSheets: [
              v1PillSheet(
                  groupIndex: 0,
                  beginDate: DateTime.parse("2026-12-01"),
                  restDurations: [
                    RestDuration(
                        id: "r",
                        beginDate: DateTime.parse("2026-12-07"),
                        endDate: DateTime.parse("2026-12-11"),
                        createdDate: DateTime.parse("2026-12-07")),
                  ]),
            ],
            createdAt: DateTime.parse("2026-12-01"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        L.formattedPillNumber('10'),
      );
    });

    test(
        "連番表示では、記録画面と同じく服用日数を返す (2 枚目の 12/1 に始めたピルシートで 12/14 は 28 + 14 = 42 日目)",
        () {
      expect(
        restDurationRangeEditSheetTodayPillNumberLabel(
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id_0", "pill_sheet_id_1"],
            pillSheets: [
              v1PillSheet(
                  groupIndex: 0,
                  beginDate: DateTime.parse("2026-11-03"),
                  restDurations: []),
              v1PillSheet(
                  groupIndex: 1,
                  beginDate: DateTime.parse("2026-12-01"),
                  restDurations: []),
            ],
            createdAt: DateTime.parse("2026-11-03"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          ),
        ),
        '42${L.dayNumber}',
      );
    });

    test("今日に当たるピルシートが無い時は、記録画面が「-」を出すため null を返す", () {
      expect(
        restDurationRangeEditSheetTodayPillNumberLabel(
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id_0"],
            pillSheets: [
              v1PillSheet(
                  groupIndex: 0,
                  beginDate: DateTime.parse("2026-11-01"),
                  restDurations: [])
            ],
            createdAt: DateTime.parse("2026-11-01"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        isNull,
      );
    });
    test(
        "休薬期間の日は、記録画面と同じく「休薬◯日目」の表記を返す (21 錠を 11/20 に始め、12/14 は 25 日目で休薬 4 日目)",
        () {
      const sheetType = PillSheetType.pillsheet_21;
      expect(
        restDurationRangeEditSheetTodayPillNumberLabel(
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["p"],
            pillSheets: [
              PillSheet.v1(
                id: "p",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-11-20"),
                lastTakenDate: null,
                createdAt: DateTime.parse("2026-11-20"),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [],
              ),
            ],
            createdAt: DateTime.parse("2026-11-20"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        L.withDay('${L.restPeriod}4'),
      );
    });

    test("服用お休み中 (終了日が無い服用お休みがある) の時は、記録画面が「-」を出すため null を返す", () {
      expect(
        restDurationRangeEditSheetTodayPillNumberLabel(
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["pill_sheet_id_0"],
            pillSheets: [
              v1PillSheet(
                  groupIndex: 0,
                  beginDate: DateTime.parse("2026-12-01"),
                  restDurations: [
                    RestDuration(
                        id: "r",
                        beginDate: DateTime.parse("2026-12-12"),
                        endDate: null,
                        createdDate: DateTime.parse("2026-12-12")),
                  ]),
            ],
            createdAt: DateTime.parse("2026-12-01"),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
        ),
        isNull,
      );
    });
  });

  group("#restDurationRangeEditSheetTodayPillNumberText", () {
    /// テストの今日を [date] にする。副作用: todayRepository を差し替える
    void mockToday(DateTime date) {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(date);
    }

    /// 28 錠 (実薬のみ) のピルシートの種類の情報を返す
    PillSheetTypeInfo typeInfo() {
      const sheetType = PillSheetType.pillsheet_28_0;
      return PillSheetTypeInfo(
        dosingPeriod: sheetType.dosingPeriod,
        name: sheetType.fullName,
        totalCount: sheetType.totalCount,
        pillSheetTypeReferencePath: sheetType.rawPath,
      );
    }

    /// 12/1 に始め 12/13 まで服用した 28 錠のピルシート 1 枚に、12/7〜12/10 を休み 12/11 に服用再開した服用お休みがあるピルシートグループ。今日 12/14 は 10 番
    ({RestDuration restDuration, PillSheetGroup pillSheetGroup}) v1Fixture() {
      mockToday(DateTime.parse("2026-12-14"));
      final restDuration = RestDuration(
          id: "r",
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"),
          createdDate: DateTime.parse("2026-12-07"));
      return (
        restDuration: restDuration,
        pillSheetGroup: PillSheetGroup(
          pillSheetIDs: ["p"],
          pillSheets: [
            PillSheet.v1(
              id: "p",
              groupIndex: 0,
              beginDate: DateTime.parse("2026-12-01"),
              lastTakenDate: DateTime.parse("2026-12-13"),
              createdAt: DateTime.parse("2026-12-01"),
              typeInfo: typeInfo(),
              restDurations: [restDuration],
            ),
          ],
          createdAt: DateTime.parse("2026-12-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        ),
      );
    }

    group("v1", () {
      test("お休みを 1 日短くすると、今日の番号は 1 つ進む", () {
        final fixture = v1Fixture();
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-09"),
          ),
          L.restDurationRangeEditSheetTodayPillNumber(
              L.formattedPillNumber('10'), L.formattedPillNumber('11')),
        );
      });

      test("お休みを 1 日長くすると、今日の番号は 1 つ戻る", () {
        final fixture = v1Fixture();
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-11"),
          ),
          L.restDurationRangeEditSheetTodayPillNumber(
              L.formattedPillNumber('10'), L.formattedPillNumber('9')),
        );
      });

      test("開いたままの期間では、今日の番号は変わらないため文を出さない", () {
        final fixture = v1Fixture();
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-10"),
          ),
          isNull,
        );
      });

      test("日数を変えずに期間をずらすと、今日の番号は変わらないため文を出さない", () {
        final fixture = v1Fixture();
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-06"),
            lastPauseDate: DateTime.parse("2026-12-09"),
          ),
          isNull,
        );
      });

      test("最後に休む日がお休み開始日より前の期間 (保存できない期間) でも、今日の番号は日付から決まるため文を返す", () {
        final fixture = v1Fixture();
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-06"),
          ),
          L.restDurationRangeEditSheetTodayPillNumber(
              L.formattedPillNumber('10'), L.formattedPillNumber('14')),
        );
      });

      test("他の服用お休みと重なる期間では、保存できないため null を返す", () {
        mockToday(DateTime.parse("2026-12-20"));
        final restDuration = RestDuration(
            id: "r1",
            beginDate: DateTime.parse("2026-12-07"),
            endDate: DateTime.parse("2026-12-11"),
            createdDate: DateTime.parse("2026-12-07"));
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: PillSheetGroup(
          pillSheetIDs: ["p"],
          pillSheets: [
            PillSheet.v1(
              id: "p",
              groupIndex: 0,
              beginDate: DateTime.parse("2026-12-01"),
              lastTakenDate: DateTime.parse("2026-12-19"),
              createdAt: DateTime.parse("2026-12-01"),
              typeInfo: typeInfo(),
              restDurations: [
                restDuration,
                RestDuration(
                    id: "r2",
                    beginDate: DateTime.parse("2026-12-13"),
                    endDate: DateTime.parse("2026-12-15"),
                    createdDate: DateTime.parse("2026-12-13")),
              ],
            ),
          ],
          createdAt: DateTime.parse("2026-12-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        ),
            restDuration: restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-13"),
          ),
          isNull,
        );
      });

      test("年をまたぐお休みを 1 日長くすると、年明けの今日の番号は 1 つ戻る", () {
        mockToday(DateTime.parse("2027-01-05"));
        // 12/20 に始め 12/30〜12/31 を休み 1/1 に服用再開。1/5 は 17 日目で、2 日休んだので 15 番
        final restDuration = RestDuration(
            id: "r",
            beginDate: DateTime.parse("2026-12-30"),
            endDate: DateTime.parse("2027-01-01"),
            createdDate: DateTime.parse("2026-12-30"));
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: PillSheetGroup(
          pillSheetIDs: ["p"],
          pillSheets: [
            PillSheet.v1(
              id: "p",
              groupIndex: 0,
              beginDate: DateTime.parse("2026-12-20"),
              lastTakenDate: DateTime.parse("2027-01-04"),
              createdAt: DateTime.parse("2026-12-20"),
              typeInfo: typeInfo(),
              restDurations: [restDuration],
            ),
          ],
          createdAt: DateTime.parse("2026-12-20"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        ),
            restDuration: restDuration,
            beginDate: DateTime.parse("2026-12-30"),
            lastPauseDate: DateTime.parse("2027-01-01"),
          ),
          L.restDurationRangeEditSheetTodayPillNumber(
              L.formattedPillNumber('15'), L.formattedPillNumber('14')),
        );
      });

      test("変えた後の期間では今日がピルシートの最後の日より後になる時は、記録画面が「-」を出すため null を返す", () {
        // 12/1 に始め 12/7〜12/10 の 4 日を休んだ 28 錠は 1/1 が 28 番。お休みを 1 日短くすると 12/31 で終わり、1/1 は今日に当たるピルシートが無い
        final fixture = v1Fixture();
        mockToday(DateTime.parse("2027-01-01"));
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-09"),
          ),
          isNull,
        );
      });

      test("変える前は今日がピルシートの最後の日より後で記録画面が「-」を出している時は、変えた後に番号が出る期間でも null を返す", () {
        // 12/1 に始め 12/7〜12/10 の 4 日を休んだ 28 錠は 1/1 で終わり、1/2 は今日に当たるピルシートが無い。お休みを 1 日長くすると 1/2 が 28 番になる
        final fixture = v1Fixture();
        mockToday(DateTime.parse("2027-01-02"));
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: fixture.pillSheetGroup,
            restDuration: fixture.restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-11"),
          ),
          isNull,
        );
      });

      test("変える前の期間がどのピルシートにも当てはまらない時 (データの整合性が崩れている) は、例外を投げずに null を返す", () {
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: v1Fixture().pillSheetGroup,
            // ピルシートの開始日 (12/1) より前に始まり、ピルシートグループに無い id の期間
            restDuration: RestDuration(
                id: "not_in_pill_sheet_group",
                beginDate: DateTime.parse("2026-11-01"),
                endDate: DateTime.parse("2026-11-03"),
                createdDate: DateTime.parse("2026-11-01")),
            // 登録済みの服用お休み (12/7〜12/10) と重ならない期間にする。重なると、当てはまるピルシートを探す前に重なりのエラーで null になる
            beginDate: DateTime.parse("2026-12-12"),
            lastPauseDate: DateTime.parse("2026-12-13"),
          ),
          isNull,
        );
      });

      group("1 枚目のピルシートの服用お休みを変え、今日は 2 枚目の時", () {
        /// 今日を 12/14 にし、28 錠のピルシート 2 枚のピルシートグループと 1 枚目の服用お休みを返す。
        /// 1 枚目は 11/3 に始め 11/10〜11/12 を休み 11/13 に服用再開 (3 日) したため 12/3 で終わり、2 枚目は 12/4 に始まる。今日 12/14 は 2 枚目の 11 番
        ({RestDuration restDuration, PillSheetGroup pillSheetGroup})
            twoPillSheetsFixture(
                {required PillSheetAppearanceMode pillSheetAppearanceMode,
                PillSheetGroupDisplayNumberSetting? displayNumberSetting}) {
          mockToday(DateTime.parse("2026-12-14"));
          final restDuration = RestDuration(
              id: "r",
              beginDate: DateTime.parse("2026-11-10"),
              endDate: DateTime.parse("2026-11-13"),
              createdDate: DateTime.parse("2026-11-10"));
          return (
            restDuration: restDuration,
            pillSheetGroup: PillSheetGroup(
              pillSheetIDs: ["p0", "p1"],
              pillSheets: [
                PillSheet.v1(
                  id: "p0",
                  groupIndex: 0,
                  beginDate: DateTime.parse("2026-11-03"),
                  lastTakenDate: DateTime.parse("2026-12-03"),
                  createdAt: DateTime.parse("2026-11-03"),
                  typeInfo: typeInfo(),
                  restDurations: [restDuration],
                ),
                PillSheet.v1(
                  id: "p1",
                  groupIndex: 1,
                  beginDate: DateTime.parse("2026-12-04"),
                  lastTakenDate: DateTime.parse("2026-12-13"),
                  createdAt: DateTime.parse("2026-11-03"),
                  typeInfo: typeInfo(),
                  restDurations: [],
                ),
              ],
              createdAt: DateTime.parse("2026-11-03"),
              pillSheetAppearanceMode: pillSheetAppearanceMode,
              displayNumberSetting: displayNumberSetting,
            ),
          );
        }

        test("番号表示では、1 枚目のお休みを 1 日にすると 2 枚目が 2 日早く始まり、今日の番号は 2 つ進む", () {
          final fixture = twoPillSheetsFixture(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number);
          expect(
            restDurationRangeEditSheetTodayPillNumberText(
              pillSheetGroup: fixture.pillSheetGroup,
              restDuration: fixture.restDuration,
              beginDate: DateTime.parse("2026-11-10"),
              lastPauseDate: DateTime.parse("2026-11-10"),
            ),
            L.restDurationRangeEditSheetTodayPillNumber(
                L.formattedPillNumber('11'), L.formattedPillNumber('13')),
          );
        });

        test(
            "1 枚目のお休みを 2 枚目の日付 (12/5 の 1 日) へ移すと、保存と同じく 2 枚目の期間として数え、今日の番号は 2 つ進む",
            () {
          // 1 枚目はお休みが無くなり 11/30 で終わり、2 枚目は 12/1 に始まって 12/5 を休むため、12/14 は 14 日目から 1 日引いた 13 番
          final fixture = twoPillSheetsFixture(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number);
          expect(
            restDurationRangeEditSheetTodayPillNumberText(
              pillSheetGroup: fixture.pillSheetGroup,
              restDuration: fixture.restDuration,
              beginDate: DateTime.parse("2026-12-05"),
              lastPauseDate: DateTime.parse("2026-12-05"),
            ),
            L.restDurationRangeEditSheetTodayPillNumber(
                L.formattedPillNumber('11'), L.formattedPillNumber('13')),
          );
        });

        test(
            "連番表示では、記録画面と同じく服用お休み明けから数え直した服用日数で出す (11/13 から数えて 32 日目、11/11 から数えて 34 日目)",
            () {
          final fixture = twoPillSheetsFixture(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential);
          expect(
            restDurationRangeEditSheetTodayPillNumberText(
              pillSheetGroup: fixture.pillSheetGroup,
              restDuration: fixture.restDuration,
              beginDate: DateTime.parse("2026-11-10"),
              lastPauseDate: DateTime.parse("2026-11-10"),
            ),
            L.restDurationRangeEditSheetTodayPillNumber(
                '32${L.dayNumber}', '34${L.dayNumber}'),
          );
        });

        test("日付表示では、記録画面と同じくピルシート内の番号で出す", () {
          final fixture = twoPillSheetsFixture(
              pillSheetAppearanceMode: PillSheetAppearanceMode.date);
          expect(
            restDurationRangeEditSheetTodayPillNumberText(
              pillSheetGroup: fixture.pillSheetGroup,
              restDuration: fixture.restDuration,
              beginDate: DateTime.parse("2026-11-10"),
              lastPauseDate: DateTime.parse("2026-11-10"),
            ),
            L.restDurationRangeEditSheetTodayPillNumber(
                L.formattedPillNumber('11'), L.formattedPillNumber('13')),
          );
        });

        group("周期の連番表示で、変更後の今日が 11/11 から数えて 34 日目になる時", () {
          /// 周期の連番表示の終了の番号を [endPillNumber] にし、1 枚目の服用お休みを 11/10 の 1 日に変えた時の、今日の番号の変わり方の文を返す
          String? todayPillNumberText({required int endPillNumber}) {
            // 開始の番号はピルシートグループの最初だけに使い、終了の番号を超えた後は 1 に戻る。10 にして、10 に戻らないことも確かめる
            final fixture = twoPillSheetsFixture(
                pillSheetAppearanceMode:
                    PillSheetAppearanceMode.cyclicSequential,
                displayNumberSetting: PillSheetGroupDisplayNumberSetting(
                    beginPillNumber: 10, endPillNumber: endPillNumber));
            return restDurationRangeEditSheetTodayPillNumberText(
              pillSheetGroup: fixture.pillSheetGroup,
              restDuration: fixture.restDuration,
              beginDate: DateTime.parse("2026-11-10"),
              lastPauseDate: DateTime.parse("2026-11-10"),
            );
          }

          test("終了の番号が 34 なら、34 日目のまま出す", () {
            expect(
              todayPillNumberText(endPillNumber: 34),
              L.restDurationRangeEditSheetTodayPillNumber(
                  '32${L.dayNumber}', '34${L.dayNumber}'),
            );
          });

          test("終了の番号が 33 なら、超えた日にあたるため 1 日目に戻る", () {
            expect(
              todayPillNumberText(endPillNumber: 33),
              L.restDurationRangeEditSheetTodayPillNumber(
                  '32${L.dayNumber}', '1${L.dayNumber}'),
            );
          });
        });
      });
    });

    group("v2", () {
      test("お休みを 1 日短くすると、v1 と同じく今日の番号は 1 つ進む", () {
        mockToday(DateTime.parse("2026-12-14"));
        final restDuration = RestDuration(
            id: "r",
            beginDate: DateTime.parse("2026-12-07"),
            endDate: DateTime.parse("2026-12-11"),
            createdDate: DateTime.parse("2026-12-07"));
        expect(
          restDurationRangeEditSheetTodayPillNumberText(
            pillSheetGroup: PillSheetGroup(
          pillSheetIDs: ["p"],
          pillSheets: [
            PillSheet.v2(
              id: "p",
              groupIndex: 0,
              beginDate: DateTime.parse("2026-12-01"),
              createdAt: DateTime.parse("2026-12-01"),
              typeInfo: typeInfo(),
              restDurations: [restDuration],
              pills: Pill.testGenerateAndIterateTo(
                pillSheetType: PillSheetType.pillsheet_28_0,
                fromDate: DateTime.parse("2026-12-01"),
                lastTakenDate: DateTime.parse("2026-12-06"),
                pillTakenCount: 2,
              ),
            ),
          ],
          createdAt: DateTime.parse("2026-12-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        ),
            restDuration: restDuration,
            beginDate: DateTime.parse("2026-12-07"),
            lastPauseDate: DateTime.parse("2026-12-09"),
          ),
          L.restDurationRangeEditSheetTodayPillNumber(
              L.formattedPillNumber('10'), L.formattedPillNumber('11')),
        );
      });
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

    test("今のピルシートグループの期間を編集するシートは、渡したピルシートグループを、今日の番号の変わり方を求めるピルシートグループとして持つ", () {
      final fixture = finishedRestDurationFixture(beginDate: DateTime.parse("2026-12-07"), endDate: DateTime.parse("2026-12-11"));
      expect(
        RestDurationRangeEditSheet.currentPillSheetGroup(
          restDuration: fixture.restDuration,
          pillSheetGroup: fixture.pillSheetGroup,
        ).todayPillNumberPillSheetGroup,
        fixture.pillSheetGroup,
      );
    });

    test("今のピルシートグループの期間を編集するシートは、渡した服用お休み期間を、今日の番号の変わり方を求める時の変える前の期間として持つ", () {
      final fixture = finishedRestDurationFixture(beginDate: DateTime.parse("2026-12-07"), endDate: DateTime.parse("2026-12-11"));
      expect(
        RestDurationRangeEditSheet.currentPillSheetGroup(
          restDuration: fixture.restDuration,
          pillSheetGroup: fixture.pillSheetGroup,
        ).todayPillNumberRestDuration,
        fixture.restDuration,
      );
    });

    testWidgets("登録済みの期間を開くと、カレンダーと保存ボタンが表示されてそのまま保存でき、今日の番号は変わらないため矢印つきの行は出ない",
        (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet.currentPillSheetGroup(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );

      expect(find.byType(RestDurationRangeEditSheetCalendar), findsOneWidget);
      expect(find.textContaining('→'), findsNothing);
      expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNotNull);
    });

    testWidgets(
        "保存済みの0日のお休み (お休み開始日と服用再開日が同じ日) を開くと、最後に休む日が開始日より前になり保存ボタンが押せず、今日の番号の変わり方も出さない",
        (tester) async {
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-11"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet.currentPillSheetGroup(
                  restDuration: fixture.restDuration,
                  pillSheetGroup: fixture.pillSheetGroup),
            ),
          ),
        ),
      );

      expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
          isNull);
      expect(find.textContaining('→'), findsNothing);
    });

    testWidgets("選んでいる期間が登録済みの期間と違い今日の番号が変わる時は、要約の下に番号の変わり方の行を出す",
        (tester) async {
      // 登録済みは 12/7〜12/10 の 4 日間。最後に休む日に 12/9 を選んだ状態で描画する
      final fixture = finishedRestDurationFixture(
          beginDate: DateTime.parse("2026-12-07"),
          endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                restDurationID: fixture.restDuration.id,
                initialBeginDate: DateTime.parse("2026-12-07"),
                initialLastPauseDate: DateTime.parse("2026-12-09"),
                isEditingLastPauseDateInitially: true,
                firstDate: DateTime.parse("2026-12-01"),
                beginDateLimit: DateTime.parse("2026-12-13"),
                lastPauseDateLimit: DateTime.parse("2026-12-13"),
                lastPauseDateLimitText: null,
                todayPillNumberPillSheetGroup: fixture.pillSheetGroup,
                todayPillNumberRestDuration: fixture.restDuration,
              ),
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byWidgetPredicate((widget) =>
              widget is Semantics && widget.properties.liveRegion == true),
          matching: find.byType(Text),
        ),
        findsNWidgets(2),
      );
      // 4 日間のお休みを 3 日間にすると、今日 12/14 の番号は 10 番から 11 番に進む
      expect(
        find.text(L.restDurationRangeEditSheetTodayPillNumber(L.formattedPillNumber('10'), L.formattedPillNumber('11'))),
        findsOneWidget,
      );
    });

    testWidgets("服用お休み最終日がお休み開始日より前 (保存できない期間) の状態では、今日の番号が変わる期間でもエラーだけを出し、今日の番号の行は出さない", (tester) async {
      final fixture = finishedRestDurationFixture(beginDate: DateTime.parse("2026-12-07"), endDate: DateTime.parse("2026-12-11"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: RestDurationRangeEditSheet(
                restDurationID: fixture.restDuration.id,
                initialBeginDate: DateTime.parse("2026-12-07"),
                initialLastPauseDate: DateTime.parse("2026-12-06"),
                isEditingLastPauseDateInitially: true,
                firstDate: DateTime.parse("2026-12-01"),
                beginDateLimit: DateTime.parse("2026-12-13"),
                lastPauseDateLimit: DateTime.parse("2026-12-13"),
                lastPauseDateLimitText: null,
                todayPillNumberPillSheetGroup: fixture.pillSheetGroup,
                todayPillNumberRestDuration: fixture.restDuration,
              ),
            ),
          ),
        ),
      );

      // この期間で今日の番号が 10 番から 14 番に変わることは #restDurationRangeEditSheetTodayPillNumberText のテストが確かめている。
      // 今日の番号の行も出ると Text が 2 件になるため、エラーの 1 件だけであることを確かめる
      expect(
        find.descendant(
          of: find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.liveRegion == true),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );
      expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    });

    group("開いた時に編集する側", () {
      /// お休み開始日 2026-11-28・最後に休む日 2026-12-02 (月をまたぐ期間) を初期値にしたシートを描画し、
      /// カレンダーに出ている月と、日付欄 (お休み開始日・服用お休み最終日の順) のうち編集中を示している欄を返す
      Future<({DateTime displayMonth, List<bool?> dateFieldSelections})> pumpSheet(
          WidgetTester tester,
          {required bool isEditingLastPauseDateInitially}) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
            child: MaterialApp(
              home: Scaffold(
                body: RestDurationRangeEditSheet(
                  restDurationID: null,
                  initialBeginDate: DateTime.parse("2026-11-28"),
                  initialLastPauseDate: DateTime.parse("2026-12-02"),
                  isEditingLastPauseDateInitially:
                      isEditingLastPauseDateInitially,
                  firstDate: DateTime.parse("2026-11-01"),
                  beginDateLimit: DateTime.parse("2026-12-17"),
                  lastPauseDateLimit: DateTime.parse("2026-12-17"),
                  lastPauseDateLimitText: null,
                  todayPillNumberPillSheetGroup: null,
                  todayPillNumberRestDuration: null,
                ),
              ),
            ),
          ),
        );
        return (
          displayMonth: tester
              .widget<RestDurationRangeEditSheetCalendar>(
                  find.byType(RestDurationRangeEditSheetCalendar))
              .displayMonth
              .value,
          dateFieldSelections: tester
              .widgetList<Semantics>(find.byWidgetPredicate((widget) =>
                  widget is Semantics &&
                  widget.properties.button == true &&
                  widget.properties.selected != null))
              .map((semantics) => semantics.properties.selected)
              .toList(),
        );
      }

      testWidgets("期間を足す時 (お休み開始日の側から開く) は、お休み開始日の欄が編集中で、お休み開始日の月を出す",
          (tester) async {
        final sheet =
            await pumpSheet(tester, isEditingLastPauseDateInitially: false);
        expect(sheet.displayMonth, DateTime(2026, 11));
        expect(sheet.dateFieldSelections, [true, false]);
      });

      testWidgets("期間を変える時 (服用お休み最終日の側から開く) は、服用お休み最終日の欄が編集中で、服用お休み最終日の月を出す",
          (tester) async {
        final sheet =
            await pumpSheet(tester, isEditingLastPauseDateInitially: true);
        expect(sheet.displayMonth, DateTime(2026, 12));
        expect(sheet.dateFieldSelections, [false, true]);
      });
    });

    group("後に次の服用お休みがあり、お休み開始日の上限が服用お休み最終日の上限より後になる時", () {
      /// 次の服用お休みが 12/16 から始まり服用お休み最終日の上限が 12/15、お休み開始日の上限が 12/21 のシートをお休み開始日の側から開き、
      /// カレンダーで [date] を選べるかどうかを返す
      Future<bool> isSelectableWithNextRestDuration(WidgetTester tester,
          {required DateTime date}) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
            child: MaterialApp(
              home: Scaffold(
                body: RestDurationRangeEditSheet(
                  restDurationID: null,
                  initialBeginDate: DateTime.parse("2026-12-07"),
                  initialLastPauseDate: DateTime.parse("2026-12-10"),
                  isEditingLastPauseDateInitially: false,
                  firstDate: DateTime.parse("2026-12-01"),
                  beginDateLimit: DateTime.parse("2026-12-21"),
                  lastPauseDateLimit: DateTime.parse("2026-12-15"),
                  lastPauseDateLimitText: null,
                  todayPillNumberPillSheetGroup: null,
                  todayPillNumberRestDuration: null,
                ),
              ),
            ),
          ),
        );
        return tester
            .widget<RestDurationRangeEditSheetCalendar>(
                find.byType(RestDurationRangeEditSheetCalendar))
            .isSelectable(date);
      }

      testWidgets("服用お休み最終日の上限の日は、1日のお休みにできるためお休み開始日に選べる", (tester) async {
        expect(
            await isSelectableWithNextRestDuration(tester,
                date: DateTime.parse("2026-12-15")),
            isTrue);
      });
      testWidgets("服用お休み最終日の上限の翌日は、選べる服用お休み最終日が無くなるためお休み開始日に選べない",
          (tester) async {
        expect(
            await isSelectableWithNextRestDuration(tester,
                date: DateTime.parse("2026-12-16")),
            isFalse);
      });
      testWidgets("お休み開始日の上限の日でも、服用お休み最終日の上限より後ならお休み開始日に選べない",
          (tester) async {
        expect(
            await isSelectableWithNextRestDuration(tester,
                date: DateTime.parse("2026-12-21")),
            isFalse);
      });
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
              body: RestDurationRangeEditSheet.currentPillSheetGroup(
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
              body: RestDurationRangeEditSheet.currentPillSheetGroup(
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
                body: RestDurationRangeEditSheet.currentPillSheetGroup(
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

  group("#showRestDurationRangeEditSheet", () {
    testWidgets("渡したシートを、背景が透明で高さの制限が無いモーダルとして開き、シートを閉じる時に渡した期間を返す", (tester) async {
      analytics = FakeAnalytics();
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-14"));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: const MaterialApp(home: Scaffold()),
        ),
      );
      final restDurationRangeEditSheet = RestDurationRangeEditSheet(
        restDurationID: null,
        initialBeginDate: DateTime.parse("2026-12-07"),
        initialLastPauseDate: DateTime.parse("2026-12-10"),
        isEditingLastPauseDateInitially: true,
        firstDate: DateTime.parse("2026-12-01"),
        beginDateLimit: DateTime.parse("2026-12-13"),
        lastPauseDateLimit: DateTime.parse("2026-12-13"),
        lastPauseDateLimitText: null,
        todayPillNumberPillSheetGroup: null,
        todayPillNumberRestDuration: null,
      );
      final selectedRange = showRestDurationRangeEditSheet(
        tester.element(find.byType(Scaffold)),
        restDurationRangeEditSheet: restDurationRangeEditSheet,
      );
      await tester.pumpAndSettle();

      expect(find.byWidget(restDurationRangeEditSheet), findsOneWidget);
      final sheetContext = tester.element(find.byWidget(restDurationRangeEditSheet));
      final route = ModalRoute.of(sheetContext)! as ModalBottomSheetRoute<DateTimeRange>;
      expect(route.backgroundColor, Colors.transparent);
      expect(route.isScrollControlled, isTrue);

      Navigator.of(sheetContext).pop(DateTimeRange(start: DateTime.parse("2026-12-07"), end: DateTime.parse("2026-12-11")));
      await tester.pumpAndSettle();
      expect(await selectedRange, DateTimeRange(start: DateTime.parse("2026-12-07"), end: DateTime.parse("2026-12-11")));
    });
  });

  group("#RestDurationRangeEditSheetCalendar", () {
    /// [displayMonth] の月を表示し、[firstDate] の月まで前へ、[lastDate] の月まで次へ移動できるカレンダーを表示する
    Future<void> pumpCalendar(
      WidgetTester tester, {
      required DateTime displayMonth,
      required DateTime firstDate,
      required DateTime lastDate,
    }) async {
      analytics = FakeAnalytics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [firstWeekdayProvider.overrideWithValue(Weekday.Sunday)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RestDurationRangeEditSheetCalendar(
                  displayMonth: ValueNotifier(displayMonth),
                  beginDate: DateTime.parse("2026-12-07"),
                  lastPauseDate: DateTime.parse("2026-12-10"),
                  firstDate: firstDate,
                  lastDate: lastDate,
                  isSelectable: (date) => true,
                  onSelected: (date) {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// [icon] の月移動ボタン (前の月は chevron_left、次の月は chevron_right) が押せる状態かどうかを返す
    bool canMove(WidgetTester tester, {required IconData icon}) =>
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, icon))
            .onPressed !=
        null;

    group("前の月へのボタン", () {
      testWidgets("表示している月が、移動できる最初の日の月より後なら押せる", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-11-30"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_left), isTrue);
      });
      testWidgets("表示している月が、移動できる最初の日 (月の途中) と同じ月なら押せない", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-12-15"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_left), isFalse);
      });
      testWidgets("表示している月が、移動できる最初の日 (月の1日) と同じ月なら押せない", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_left), isFalse);
      });
      testWidgets("表示している月が、移動できる最初の日の月より前 (0日のお休みを開いた時) なら押せない",
          (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 11),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_left), isFalse);
      });
    });

    group("次の月へのボタン", () {
      testWidgets("表示している月が、移動できる最後の日の月より前なら押せる", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2027-01-01"));
        expect(canMove(tester, icon: Icons.chevron_right), isTrue);
      });
      testWidgets("表示している月が、移動できる最後の日 (月の途中) と同じ月なら押せない", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2026-12-15"));
        expect(canMove(tester, icon: Icons.chevron_right), isFalse);
      });
      testWidgets("表示している月が、移動できる最後の日 (月の末日) と同じ月なら押せない", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2026, 12),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_right), isFalse);
      });
      testWidgets("表示している月が、移動できる最後の日の月より後なら押せない", (tester) async {
        await pumpCalendar(tester,
            displayMonth: DateTime(2027, 1),
            firstDate: DateTime.parse("2026-12-01"),
            lastDate: DateTime.parse("2026-12-31"));
        expect(canMove(tester, icon: Icons.chevron_right), isFalse);
      });
    });
  });
}
