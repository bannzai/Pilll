import 'package:async_value_group/async_value_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band_model.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band_provider.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/calendar/components/const.dart';
import 'package:pilll/features/menstruation/components/calendar/menstruation_calendar_header.dart';
import 'package:pilll/features/menstruation/components/menstruation_card_list.dart';
import 'package:pilll/features/menstruation/components/menstruation_record_button.dart';
import 'package:pilll/features/menstruation/data.dart';
import 'package:pilll/features/record/weekday_badge.dart';
import 'package:pilll/entity/diary.codegen.dart';
import 'package:pilll/entity/menstruation.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/schedule.codegen.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/error/page.dart';
import 'package:pilll/provider/diary.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/provider/menstruation.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/root.dart';
import 'package:pilll/provider/schedule.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

abstract class MenstruationPageConst {
  static const double calendarHeaderDropShadowOffset = 2;
  static const double tileHeight = CalendarConstants.tileHeight + calendarHeaderDropShadowOffset;
  static const double calendarHeaderHeight = WeekdayBadgeConst.height + tileHeight;
}

class MenstruationPage extends HookConsumerWidget {
  const MenstruationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useAutomaticKeepAlive(wantKeepAlive: true);

    return AsyncValueGroup.group10(
      ref.watch(latestPillSheetGroupProvider),
      ref.watch(userProvider),
      ref.watch(allMenstruationProvider),
      ref.watch(latestMenstruationProvider),
      ref.watch(settingProvider),
      ref.watch(diariesFor90Days(today())),
      ref.watch(schedules90Days(today())),
      ref.watch(calendarMenstruationBandListProvider),
      ref.watch(calendarScheduledMenstruationBandListProvider),
      ref.watch(calendarNextPillSheetBandListProvider),
    ).when(
      data: (data) {
        return MenstruationPageBody(
          // 週の始まりの曜日が変わると今日を含む週のページ位置が変わるため、表示中のページ位置を作り直す
          key: ValueKey(ref.watch(firstWeekdayProvider)),
          latestPillSheetGroup: data.$1,
          user: data.$2,
          allMenstruation: data.$3,
          latestMenstruation: data.$4,
          setting: data.$5,
          diaries: data.$6,
          schedules: data.$7,
          calendarMenstruationBandModels: data.$8,
          calendarScheduledMenstruationBandModels: data.$9,
          calendarNextPillSheetBandModels: data.$10,
        );
      },
      error: (error, _) => UniversalErrorPage(
        error: error,
        child: null,
        reload: () => ref.refresh(refreshAppProvider),
      ),
      loading: () => const ScaffoldIndicator(),
    );
  }
}

class MenstruationPageBody extends HookConsumerWidget {
  final PillSheetGroup? latestPillSheetGroup;
  final User user;
  final List<Menstruation> allMenstruation;
  final Menstruation? latestMenstruation;
  final Setting setting;
  final List<Diary> diaries;
  final List<Schedule> schedules;
  final List<CalendarMenstruationBandModel> calendarMenstruationBandModels;
  final List<CalendarScheduledMenstruationBandModel> calendarScheduledMenstruationBandModels;
  final List<CalendarNextPillSheetBandModel> calendarNextPillSheetBandModels;

  const MenstruationPageBody({
    super.key,
    required this.latestPillSheetGroup,
    required this.user,
    required this.allMenstruation,
    required this.latestMenstruation,
    required this.setting,
    required this.diaries,
    required this.schedules,
    required this.calendarMenstruationBandModels,
    required this.calendarScheduledMenstruationBandModels,
    required this.calendarNextPillSheetBandModels,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstWeekday = ref.watch(firstWeekdayProvider);
    // 今日を含む週のページ位置は、MenstruationCalendarHeader の週ごとの日付と同じく作った時点の今日で固定する
    final todayPageIndex = useMemoized(() => todayCalendarPageIndex(firstWeekday: firstWeekday), [firstWeekday]);
    final page = useState(todayPageIndex);
    final pageController = usePageController(initialPage: page.value);
    pageController.addListener(() {
      final pageControllerPage = pageController.page;
      if (pageControllerPage != null) {
        page.value = pageControllerPage.toInt();
      }
    });

    // identifier: 翻訳の画面比較の撮影フロー (.maestro/flows/translation_screenshot/capture.yaml) が
    // タブの切り替え前の画面や読み込み中のインジケーターではなく生理記録の表示を待ってから撮るため
    return Semantics(
      identifier: 'menstruation_page_body',
      child: horizontalSafeAreaPage(
        backgroundColor: AppColors.background,
        scaffold: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: SizedBox(
              child: Text(
                DateTimeFormatter.abbreviatedMonth(
                  endDayOfWeekday(
                    today().addDays((page.value - todayPageIndex) * Weekday.values.length),
                    firstWeekday: firstWeekday,
                  ),
                ),
                style: const TextStyle(color: TextColor.black),
              ),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
          ),
          body: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    MenstruationCalendarHeader(
                      pageController: pageController,
                      calendarMenstruationBandModels: calendarMenstruationBandModels,
                      calendarNextPillSheetBandModels: calendarNextPillSheetBandModels,
                      calendarScheduledMenstruationBandModels: calendarScheduledMenstruationBandModels,
                      diaries: diaries,
                      schedules: schedules,
                    ),
                    MenstruationCardList(
                      calendarScheduledMenstruationBandModels: calendarScheduledMenstruationBandModels,
                      user: user,
                      setting: setting,
                      latestPillSheetGroup: latestPillSheetGroup,
                      latestMenstruation: latestMenstruation,
                      allMenstruation: allMenstruation,
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: MenstruationRecordButton(
                      latestMenstruation: latestMenstruation,
                      setting: setting,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
