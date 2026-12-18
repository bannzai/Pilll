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
  group("#restDurationRangeEditSheetIsRestDay", () {
    // 12/7 から 12/10 まで休む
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
    // お休み開始日 12/7、選べる最初の日 12/1、お休み開始日の上限 12/13、服用お休み最終日の上限 12/14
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
      group("後に次の服用お休みがあり、お休み開始日の上限が服用お休み最終日の上限より後になる時", () {
        // 次の服用お休みが 12/15 から始まり服用お休み最終日の上限は 12/15、お休み開始日の上限は 12/21
        bool isSelectableWithNextRestDuration({required DateTime date}) =>
            restDurationRangeEditSheetIsSelectable(
              date: date,
              isEditingLastPauseDate: false,
              beginDate: DateTime.parse("2026-12-07"),
              firstDate: DateTime.parse("2026-12-01"),
              beginDateLimit: DateTime.parse("2026-12-21"),
              lastPauseDateLimit: DateTime.parse("2026-12-15"),
            );

        test("服用お休み最終日の上限の日は、1日のお休みにできるため選べる", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-15")),
              isTrue);
        });
        test("服用お休み最終日の上限の翌日は、選べる服用お休み最終日が無くなるため選べない", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-16")),
              isFalse);
        });
        test("お休み開始日の上限の日でも、服用お休み最終日の上限より後なら選べない", () {
          expect(
              isSelectableWithNextRestDuration(
                  date: DateTime.parse("2026-12-21")),
              isFalse);
        });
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
      final lastLine = WeekCalendarDateRangeCalculator(DateTime(2026, 12),
          firstWeekday: Weekday.Sunday);
      expect(
        restDurationRangeEditSheetRestBandColumns(
          month: DateTime(2026, 12),
          weekDateRange: lastLine.dateRangeOfLine(lastLine.weeklineCount()),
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
    // お休み開始日の上限は 12/13、服用お休み最終日の上限は 12/13 (昨日)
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
              body: RestDurationRangeEditSheet.currentPillSheetGroup(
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

    testWidgets(
        "保存済みの0日のお休み (お休み開始日と服用再開日が同じ日) を開くと、最後に休む日が開始日より前になり保存ボタンが押せない",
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
