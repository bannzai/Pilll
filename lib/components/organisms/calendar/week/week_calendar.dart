import 'package:collection/collection.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/menstruation_edit/components/edit/menstruation_edit_selection_sheet.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band.dart';

import 'package:pilll/components/organisms/calendar/band/calendar_band_model.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_menstruation_band.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_next_pill_sheet_band.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_scheduled_menstruation_band.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band_function.dart';
import 'package:pilll/features/calendar/components/diary_or_schedule/diary_or_schedule_sheet.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_range.dart';
import 'package:pilll/features/diary_post/page.dart';
import 'package:flutter/material.dart';
import 'package:pilll/features/schedule_post/page.dart';
import 'package:pilll/entity/diary.codegen.dart';
import 'package:pilll/entity/schedule.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/diary_post/diary_confirmation_sheet.dart';
import 'package:pilll/provider/diary.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/day.dart';

class CalendarWeekLine extends HookConsumerWidget {
  final DateRange dateRange;
  final Widget Function(BuildContext, Weekday, DateTime) day;
  final List<CalendarMenstruationBandModel> calendarMenstruationBandModels;
  final List<CalendarScheduledMenstruationBandModel> calendarScheduledMenstruationBandModels;
  final List<CalendarNextPillSheetBandModel> calendarNextPillSheetBandModels;

  const CalendarWeekLine({
    super.key,
    required this.dateRange,
    required this.day,
    required this.calendarMenstruationBandModels,
    required this.calendarScheduledMenstruationBandModels,
    required this.calendarNextPillSheetBandModels,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 帯の位置と長さは日付タイルの幅の倍数で決める。タイルは Row の Expanded で週の行の幅を 7 等分したものなので、
    // 画面幅 (MediaQuery) ではなく行自身の幅から求める。iPhone Duo では OS が占有する右端の列ぶん画面幅と行の幅が
    // ずれるため、画面幅から求めると帯が右へずれて見切れる
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth / Weekday.values.length;
        return Stack(
          children: [
            Row(
              children: List.generate(Weekday.values.length, (column) {
                final date = dateRange.begin.addDays(column);
                final isOutOfBoundsInLine = !dateRange.inRange(date);
                if (isOutOfBoundsInLine) {
                  return Expanded(child: Container());
                }

                return day(context, WeekdayFunctions.weekdayFromDate(date), date);
              }),
            ),
            ...calendarMenstruationBandModels.where(_contains).map(
                  (e) => _buildBand(
                    calendarBandModel: e,
                    bottomOffset: CalendarBandConst.height,
                    tileWidth: tileWidth,
                    bandBuilder: (_, width) => CalendarMenstruationBand(
                      menstruation: e.menstruation,
                      width: width,
                      onTap: (menstruation) async {
                        analytics.logEvent(name: 'tap_calendar_menstruation_band');

                        showMenstruationEditSelectionSheet(
                          context,
                          MenstruationEditSelectionSheet(
                            menstruation: e.menstruation,
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ...calendarScheduledMenstruationBandModels.where(_contains).map(
                  (e) => _buildBand(
                    calendarBandModel: e,
                    bottomOffset: CalendarBandConst.height,
                    tileWidth: tileWidth,
                    bandBuilder: (_, width) => CalendarScheduledMenstruationBand(
                      begin: e.begin,
                      end: e.end,
                      width: width,
                    ),
                  ),
                ),
            ...calendarNextPillSheetBandModels.where(_contains).map(
                  (e) => _buildBand(
                    calendarBandModel: e,
                    bottomOffset: 0,
                    tileWidth: tileWidth,
                    bandBuilder: (isLineBreak, width) => CalendarNextPillSheetBand(
                      begin: e.begin,
                      end: e.end,
                      isLineBreak: isLineBreak,
                      width: width,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  bool _contains(CalendarBandModel calendarBandModel) {
    // 週の期間と生理期間が重なるかどうかを判定
    // 週の開始が生理期間の終了より前 かつ 週の終了が生理期間の開始より後
    final isOverlapping = dateRange.begin.isBefore(
          calendarBandModel.end.add(const Duration(days: 1)),
        ) &&
        dateRange.end.isAfter(
          calendarBandModel.begin.subtract(const Duration(days: 1)),
        );
    return isOverlapping;
  }

  Widget _buildBand({
    required CalendarBandModel calendarBandModel,
    required double bottomOffset,
    required double tileWidth,
    required Widget Function(bool isLineBreak, double width) bandBuilder,
  }) {
    bool isLineBreak = isNecessaryLineBreak(calendarBandModel.begin, dateRange);
    int start = offsetForStartPositionAtLine(
      calendarBandModel.begin,
      dateRange,
    );
    final length = bandLength(dateRange, calendarBandModel, isLineBreak);

    return Positioned(
      left: start.toDouble() * tileWidth,
      width: tileWidth * length,
      bottom: bottomOffset,
      child: bandBuilder(isLineBreak, tileWidth * length),
    );
  }
}

void transitionWhenCalendarDayTapped(
  BuildContext context, {
  required DateTime date,
  required List<Diary> diaries,
  required List<Schedule> schedules,
}) {
  if (date.date().isAfter(today())) {
    Navigator.of(context).push(SchedulePostPageRoute.route(date));
    return;
  }

  final diary = _diaryOf(date: date, diaries: diaries);
  if (schedules.where((e) => isSameDay(e.date, date)).isNotEmpty) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          // 読み込み中を日記なしとして扱うと、日記がある日に空の投稿画面が開くため、一覧が届くまではシートを開いた時の日記を使う
          final currentDiary = ref.watch(diariesForMonthProvider(DateTime(date.year, date.month, 1))).maybeWhen(
                data: (diaries) => _diaryOf(date: date, diaries: diaries),
                orElse: () => diary,
              );
          return DiaryOrScheduleSheet(
            showDiary: () => _showDiary(context, date: date, diary: currentDiary),
            showSchedule: () => Navigator.of(context).push(SchedulePostPageRoute.route(date)),
          );
        },
      ),
    );
    return;
  }

  _showDiary(context, date: date, diary: diary);
}

/// [diaries] から [date] と同じ日の日記を返す。無ければ null を返す
Diary? _diaryOf({required DateTime date, required List<Diary> diaries}) => diaries.lastWhereOrNull((e) => isSameDay(e.date, date));

/// [diary] があれば日記の確認シートを、無ければ [date] の空の日記の投稿画面を開く
void _showDiary(BuildContext context, {required DateTime date, required Diary? diary}) {
  if (diary == null) {
    Navigator.of(context).push(DiaryPostPageRoute.route(date, null));
  } else {
    _showConfirmDiarySheet(context, diary);
  }
}

void _showConfirmDiarySheet(BuildContext context, Diary diary) {
  showModalBottomSheet(
    context: context,
    builder: (context) => DiaryConfirmationSheet(date: diary.date),
    backgroundColor: Colors.transparent,
  );
}
