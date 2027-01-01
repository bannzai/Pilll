import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band_provider.dart';
import 'package:pilll/entity/diary.codegen.dart';
import 'package:pilll/entity/schedule.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/pill_sheet_modified_history_card.dart';
import 'package:pilll/features/calendar/components/title/calendar_page_title.dart';
import 'package:pilll/features/calendar/page.dart';
import 'package:pilll/provider/diary.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/provider/schedule.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../helper/mock.mocks.dart';

void main() {
  group("CalendarPageTitle", () {
    // 月のカレンダーは 120 か月分で、今日が 2020-09 の時は 2015-10 から 2025-09 まで
    for (final (scenario, page, displayedMonth, isPreviousEnabled, isNextEnabled) in [
      ('一番古い月では、前の月のボタンだけが無効', 0, DateTime(2015, 10), false, true),
      ('今日の月では、両方のボタンが有効', 59, DateTime(2020, 9), true, true),
      ('一番新しい月では、次の月のボタンだけが無効', 119, DateTime(2025, 9), true, false),
    ]) {
      testWidgets(scenario, (WidgetTester tester) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime(2020, 9, 14));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              pillSheetModifiedHistoriesWithLimitProvider(limit: CalendarPillSheetModifiedHistoryCardState.pillSheetModifiedHistoriesThreshold + 1)
                  .overrideWith((ref) => Stream.value([])),
              userProvider.overrideWith((ref) => Stream.value(const User(isPremium: true))),
              calendarMenstruationBandListProvider.overrideWithValue(const AsyncValue.data([])),
              calendarScheduledMenstruationBandListProvider.overrideWithValue(const AsyncValue.data([])),
              calendarNextPillSheetBandListProvider.overrideWithValue(const AsyncValue.data([])),
              diaryForTodayProvider.overrideWith((ref) => Stream.value(null)),
              diariesForMonthProvider.overrideWith((ref, month) => Stream.value(<Diary>[])),
              schedulesForMonthProvider.overrideWith((ref, month) => Stream.value(<Schedule>[])),
              firstWeekdayProvider.overrideWithValue(Weekday.Sunday),
            ],
            child: const MaterialApp(home: CalendarPage()),
          ),
        );
        await tester.pumpAndSettle();
        tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(page);
        await tester.pumpAndSettle();

        expect(tester.widget<CalendarPageTitle>(find.byType(CalendarPageTitle)).displayedMonth, displayedMonth);
        expect(
          tester
              .widgetList<IconButton>(find.descendant(of: find.byType(CalendarPageTitle), matching: find.byType(IconButton)))
              .map((iconButton) => iconButton.onPressed != null)
              .toList(),
          [isPreviousEnabled, isNextEnabled],
        );
      });
    }
  });
}
