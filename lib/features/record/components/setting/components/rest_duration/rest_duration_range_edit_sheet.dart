import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/molecules/diagonal_striped_line.dart';
import 'package:pilll/components/organisms/calendar/band/calendar_band.dart';
import 'package:pilll/components/organisms/calendar/week/utility.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/record/weekday_badge.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/date_range.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// 終了日 (服用再開日) が決まった服用お休み期間の、お休み開始日と最後にお休みする日 (服用お休み最終日) を編集するシート。
///
/// 保存する [RestDuration.endDate] は服用再開日でお休みに含まないが、問い合わせでは「◯日まで休んだ」と最後に休んだ日で
/// 考える人が多く、標準の DateRangePicker で終了日に最後に休んだ日を選んで、お休みが1日短く保存されていた。
/// このシートは最後に休む日を選ばせ、カレンダーではお休み開始日から最後に休む日までに帯を引き、
/// 服用再開日 (最後に休む日の翌日) は要約の1文で添える。
/// 最後に休む日はお休み開始日より前にできないため、0日のお休みはこのシートでは作れない (2026-12 オーナー判断)。
/// カレンダーは記録・カレンダー画面と同じ曜日の見出し・週の初めの曜日の設定・帯を使う。
/// 選んだ期間は保存する形の [DateTimeRange] (start: お休み開始日, end: 服用再開日) で返し、保存は呼び出し側が行う。
class RestDurationRangeEditSheet extends HookConsumerWidget {
  /// 編集する服用お休み期間。endDate が決まっていることを前提にする
  final RestDuration restDuration;

  /// [restDuration] を含むピルシートグループ。選べる日の範囲と上限の理由を求めるのに使う
  final PillSheetGroup pillSheetGroup;

  const RestDurationRangeEditSheet({
    super.key,
    required this.restDuration,
    required this.pillSheetGroup,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beginDate = useState(restDuration.beginDate.date());
    // 開いた時は最後に休む日の側を編集する。問い合わせで多いのは終わりの日の選び間違いのため
    final isEditingLastPauseDate = useState(true);
    // 保存されている endDate は服用再開日のため、その前日が最後に休んだ日
    final lastPauseDate = useState(restDuration.endDate!.date().addDays(-1));
    final displayMonth = useState(DateTime(lastPauseDate.value.year, lastPauseDate.value.month));
    // 最後に休む日の上限は服用再開日の上限の前日
    final lastPauseDateLimit = pillSheetGroup.availableRestDurationEndDate(restDuration: restDuration).date().addDays(-1);
    // お休み開始日は最後に休む日より後にできないため、最後に休む日の上限でも打ち切る
    final beginDateLimit = [
      pillSheetGroup.availableRestDurationBeginDateExcluding(excludingRestDuration: restDuration).date(),
      lastPauseDateLimit,
    ].reduce((a, b) => a.isBefore(b) ? a : b);
    final errorText = restDurationRangeEditSheetErrorText(
      beginDate: beginDate.value,
      lastPauseDate: lastPauseDate.value,
      beginDateLimit: beginDateLimit,
    );
    final lastPauseDateLimitText = pillSheetGroup.availableRestDurationLastPauseDateLimitText(restDuration: restDuration);
    final todayPillNumberText = restDurationRangeEditSheetTodayPillNumberText(
      pillSheetGroup: pillSheetGroup,
      restDuration: restDuration,
      beginDate: beginDate.value,
      lastPauseDate: lastPauseDate.value,
    );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      L.editPausePeriod,
                      style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w700, fontSize: 16, color: TextColor.main),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () {
                      analytics.logEvent(name: 'rest_duration_range_edit_close', parameters: {'rest_duration_id': restDuration.id});
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      label: L.pauseStartDate,
                      date: beginDate.value,
                      isEditing: !isEditingLastPauseDate.value,
                      onTap: () {
                        analytics.logEvent(name: 'rest_duration_range_edit_begin_field', parameters: {'rest_duration_id': restDuration.id});
                        isEditingLastPauseDate.value = false;
                        displayMonth.value = DateTime(beginDate.value.year, beginDate.value.month);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DateField(
                      label: L.restDurationRangeEditSheetLastPauseDateLabel,
                      date: lastPauseDate.value,
                      isEditing: isEditingLastPauseDate.value,
                      onTap: () {
                        analytics.logEvent(name: 'rest_duration_range_edit_last_pause', parameters: {'rest_duration_id': restDuration.id});
                        isEditingLastPauseDate.value = true;
                        displayMonth.value = DateTime(lastPauseDate.value.year, lastPauseDate.value.month);
                      },
                    ),
                  ),
                ],
              ),
              // お休み開始日を選ぶと編集する日付欄が服用お休み最終日へ自動で切り替わるため、どちらを選んでいるかを読み上げで伝える
              Semantics(
                liveRegion: true,
                label: isEditingLastPauseDate.value ? L.restDurationRangeEditSheetLastPauseDateLabel : L.pauseStartDate,
                child: const SizedBox(height: 8),
              ),
              RestDurationRangeEditSheetCalendar(
                displayMonth: displayMonth,
                beginDate: beginDate.value,
                lastPauseDate: lastPauseDate.value,
                firstDate: pillSheetGroup.pillSheets.first.beginDate.date(),
                lastDate: lastPauseDateLimit,
                isSelectable: (date) => restDurationRangeEditSheetIsSelectable(
                  date: date,
                  isEditingLastPauseDate: isEditingLastPauseDate.value,
                  beginDate: beginDate.value,
                  firstDate: pillSheetGroup.pillSheets.first.beginDate,
                  beginDateLimit: beginDateLimit,
                  lastPauseDateLimit: lastPauseDateLimit,
                ),
                onSelected: (date) {
                  analytics.logEvent(
                    name: 'rest_duration_range_edit_select_day',
                    parameters: {'rest_duration_id': restDuration.id, 'is_editing_last_pause_date': isEditingLastPauseDate.value},
                  );
                  if (isEditingLastPauseDate.value) {
                    lastPauseDate.value = date;
                  } else {
                    beginDate.value = date;
                    // お休み開始日を選んだら、続けて服用お休み最終日を選べるように編集する側を切り替える
                    isEditingLastPauseDate.value = true;
                  }
                },
              ),
              const SizedBox(height: 12),
              // 要約とエラーは保存できるかどうかと一緒に変わるため、読み上げにも変化を伝える
              Semantics(
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      errorText ?? restDurationRangeEditSheetSummary(beginDate: beginDate.value, lastPauseDate: lastPauseDate.value),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.japanese,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: errorText == null ? TextColor.main : AppColors.danger,
                      ),
                    ),
                    // 服用お休み期間を変えると今日飲むピルの番号も変わるため、保存する前に変わり方を見せる
                    if (errorText == null && todayPillNumberText != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        todayPillNumberText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 13, color: TextColor.main),
                      ),
                    ],
                  ],
                ),
              ),
              // 選べない日を灰色にするだけでは、そこで止まる理由が分からないため、上限に達した時だけ理由を出す
              if (restDurationRangeEditSheetLimitText(
                isEditingLastPauseDate: isEditingLastPauseDate.value,
                beginDate: beginDate.value,
                lastPauseDate: lastPauseDate.value,
                beginDateLimit: beginDateLimit,
                lastPauseDateLimit: lastPauseDateLimit,
                lastPauseDateLimitText: lastPauseDateLimitText,
              )
                  case final limitText?) ...[
                const SizedBox(height: 4),
                Text(
                  limitText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 12, color: TextColor.gray),
                ),
              ],
              const SizedBox(height: 16),
              Center(
                child: SizedBox(
                  width: 180,
                  child: PrimaryButton(
                    text: L.save,
                    onPressed: errorText != null
                        ? null
                        : () async {
                            analytics.logEvent(
                              name: 'rest_duration_range_edit_save',
                              parameters: {'rest_duration_id': restDuration.id},
                            );
                            Navigator.of(context).pop(DateTimeRange(start: beginDate.value, end: lastPauseDate.value.addDays(1)));
                          },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [RestDurationRangeEditSheet] を開き、選ばれた期間 (start: お休み開始日, end: 服用再開日) を返す。閉じた時は null
Future<DateTimeRange?> showRestDurationRangeEditSheet(
  BuildContext context, {
  required RestDuration restDuration,
  required PillSheetGroup pillSheetGroup,
}) {
  return showModalBottomSheet<DateTimeRange>(
    context: context,
    builder: (context) => RestDurationRangeEditSheet(restDuration: restDuration, pillSheetGroup: pillSheetGroup),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

/// [RestDurationRangeEditSheet] の日付欄。タップすると、カレンダーで選ぶ日をこの欄の日付にする
class _DateField extends StatelessWidget {
  /// 欄の見出し
  final String label;

  /// 欄に出す日付
  final DateTime date;

  /// カレンダーで選ぶ日がこの欄の日付かどうか。枠を強調して示す
  final bool isEditing;

  /// 欄をタップした時の処理
  final VoidCallback onTap;

  const _DateField({required this.label, required this.date, required this.isEditing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isEditing,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isEditing ? AppColors.primary : AppColors.border, width: isEditing ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 11, color: TextColor.main)),
              const SizedBox(height: 2),
              Text(
                '${DateTimeFormatter.monthAndDay(date)}(${DateTimeFormatter.shortWeekday(date)})',
                style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w700, fontSize: 16, color: TextColor.main),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [RestDurationRangeEditSheet] の月のカレンダー。
/// 曜日の見出し ([WeekdayBadge])・週の初めの曜日の設定・週ごとの区切り線・帯は記録・カレンダー画面の月のカレンダーにそろえる。
/// お休み開始日から服用お休み最終日までに帯を引く
class RestDurationRangeEditSheetCalendar extends ConsumerWidget {
  /// 表示している月の1日。前後の月への移動で書き換える
  final ValueNotifier<DateTime> displayMonth;

  /// お休み開始日
  final DateTime beginDate;

  /// 服用お休み最終日。最後に休む日
  final DateTime lastPauseDate;

  /// 前の月へ移動できる最初の日
  final DateTime firstDate;

  /// 次の月へ移動できる最後の日
  final DateTime lastDate;

  /// その日をタップして選べるかどうか。編集している日付欄で選べる範囲が変わるため、シートから渡す
  final bool Function(DateTime date) isSelectable;

  /// 選べる日をタップした時に、その日を渡して呼ぶ。どちらの日付欄に入れるかはシートが決めるため、コールバックで渡す
  final void Function(DateTime date) onSelected;

  const RestDurationRangeEditSheetCalendar({
    super.key,
    required this.displayMonth,
    required this.beginDate,
    required this.lastPauseDate,
    required this.firstDate,
    required this.lastDate,
    required this.isSelectable,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materialLocalizations = MaterialLocalizations.of(context);
    final month = displayMonth.value;
    final firstWeekday = ref.watch(firstWeekdayProvider);
    final weekCalendarDateRangeCalculator = WeekCalendarDateRangeCalculator(month, firstWeekday: firstWeekday);

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: materialLocalizations.previousMonthTooltip,
              onPressed: isSameMonth(month, firstDate) || month.isBefore(firstDate)
                  ? null
                  : () {
                      analytics.logEvent(name: 'rest_duration_range_edit_prev_month');
                      displayMonth.value = DateTime(month.year, month.month - 1);
                    },
            ),
            Expanded(
              child: Text(
                materialLocalizations.formatMonthYear(month),
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: FontFamily.japanese, fontWeight: FontWeight.w700, fontSize: 14, color: TextColor.main),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: materialLocalizations.nextMonthTooltip,
              onPressed: isSameMonth(month, lastDate) || month.isAfter(lastDate)
                  ? null
                  : () {
                      analytics.logEvent(name: 'rest_duration_range_edit_next_month');
                      displayMonth.value = DateTime(month.year, month.month + 1);
                    },
            ),
          ],
        ),
        ExcludeSemantics(
          child: Row(
            children:
                WeekdayFunctions.weekdaysForFirstWeekday(firstWeekday).map((weekday) => Expanded(child: WeekdayBadge(weekday: weekday))).toList(),
          ),
        ),
        const Divider(height: 1),
        for (var line = 1; line <= weekCalendarDateRangeCalculator.weeklineCount(); line++) ...[
          _WeekLine(
            month: month,
            weekDateRange: weekCalendarDateRangeCalculator.dateRangeOfLine(line),
            beginDate: beginDate,
            lastPauseDate: lastPauseDate,
            isSelectable: isSelectable,
            onSelected: onSelected,
          ),
          const Divider(height: 1),
        ],
      ],
    );
  }
}

/// [RestDurationRangeEditSheetCalendar] の1週間分の行。休む日の帯は日付のマスの上に重ねて引く
class _WeekLine extends ConsumerWidget {
  /// 表示している月。前後の月の日はマスを空ける
  final DateTime month;

  /// この行の最初の日から最後の日まで
  final DateRange weekDateRange;

  /// お休み開始日
  final DateTime beginDate;

  /// 服用お休み最終日。最後に休む日
  final DateTime lastPauseDate;

  /// その日を選べるかどうか
  final bool Function(DateTime date) isSelectable;

  /// 選べる日をタップした時に呼ぶ
  final void Function(DateTime date) onSelected;

  const _WeekLine({
    required this.month,
    required this.weekDateRange,
    required this.beginDate,
    required this.lastPauseDate,
    required this.isSelectable,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restBandColumns = restDurationRangeEditSheetRestBandColumns(
      month: month,
      weekDateRange: weekDateRange,
      beginDate: beginDate,
      lastPauseDate: lastPauseDate,
    );
    // 帯の位置と長さはマスの幅の倍数で決める。記録・カレンダー画面の週の行 (CalendarWeekLine) と同じく、画面幅ではなく行自身の幅から求める
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth / Weekday.values.length;
        return Stack(
          children: [
            Row(
              children: List.generate(Weekday.values.length, (column) {
                final date = weekDateRange.begin.addDays(column);
                if (!isSameMonth(date, month)) {
                  return const Expanded(child: SizedBox(height: _DayTile.height));
                }
                return Expanded(
                  child: _DayTile(
                    date: date,
                    isRestDay: restDurationRangeEditSheetIsRestDay(date: date, beginDate: beginDate, lastPauseDate: lastPauseDate),
                    isSelectable: isSelectable(date),
                    onSelected: onSelected,
                  ),
                );
              }),
            ),
            if (restBandColumns != null)
              // 右から左へ書く言語では日付のマスも右から並ぶため、帯も書く向きの始まりから数える
              PositionedDirectional(
                start: restBandColumns.startColumn * tileWidth + 2,
                width: restBandColumns.columnCount * tileWidth - 4,
                bottom: 6,
                child: IgnorePointer(
                  child: CustomPaint(
                    // 休む日は生理が来る期間に当たるため、記録・カレンダー画面の生理の帯 (CalendarMenstruationBand) と同じ色にする。
                    // 青 (AppColors.duration) はカレンダーで新しいシートの始まりを表すため使わない
                    painter: DiagonalStripedLine(color: AppColors.menstruation.withValues(alpha: 0.6), isNecessaryBorder: false),
                    size: const Size.fromHeight(CalendarBandConst.height),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// [RestDurationRangeEditSheetCalendar] の1日分のマス。数字の見た目は記録・カレンダー画面の CalendarDayTile にそろえる
/// (CalendarDayTile は日記と予定の表示を含み高さも大きいため、そのままは使わない)
class _DayTile extends ConsumerWidget {
  /// マスの高さ。日付と帯が収まる高さ
  static const double height = 52;

  /// マスの日付
  final DateTime date;

  /// 休む日かどうか
  final bool isRestDay;

  /// 選べる日かどうか
  final bool isSelectable;

  /// 選べる日をタップした時に呼ぶ
  final void Function(DateTime date) onSelected;

  const _DayTile({required this.date, required this.isRestDay, required this.isSelectable, required this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekday = WeekdayFunctions.weekdayFromDate(date);
    return Semantics(
      button: isSelectable,
      enabled: isSelectable,
      label: [
        MaterialLocalizations.of(context).formatFullDate(date),
        if (isSameDay(date, today())) MaterialLocalizations.of(context).currentDateLabel,
        if (isRestDay) L.restDurationRangeEditSheetRestDayLabel,
      ].join(', '),
      // excludeSemantics で子の InkWell のタップ操作も読み上げから外れるため、読み上げ操作で日付を選べるようにここでも渡す
      onTap: isSelectable ? () => onSelected(date) : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: isSelectable ? () => onSelected(date) : null,
        child: SizedBox(
          height: height,
          child: Align(
            alignment: const Alignment(0, -0.5),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSameDay(date, today()) ? AppColors.primary : null,
              ),
              child: Text(
                '${date.day}',
                style: TextStyle(
                  fontFamily: FontFamily.number,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: isSameDay(date, today())
                      ? AppColors.white
                      : switch (weekday) {
                          Weekday.Sunday || Weekday.Saturday => weekday.weekdayColor(),
                          _ => TextColor.main,
                        }
                          .withAlpha((255 * (isSelectable ? 1 : 0.4)).floor()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [date] が、[beginDate] から [lastPauseDate] までを休む服用お休み期間の休む日かどうかを返す
bool restDurationRangeEditSheetIsRestDay({
  required DateTime date,
  required DateTime beginDate,
  required DateTime lastPauseDate,
}) {
  return !date.date().isBefore(beginDate.date()) && !date.date().isAfter(lastPauseDate.date());
}

/// カレンダーで [date] を選べるかどうかを返す。編集している日付欄で選べる範囲が変わる。
/// お休み開始日は [firstDate] から [beginDateLimit] まで。[beginDateLimit] より後に始めると、
/// 最後の服用日との間に服用記録も服用お休みも無い日ができるため。
/// お休み開始日は [lastPauseDateLimit] より後にもできない。後に次の服用お休みがあると [beginDateLimit] が [lastPauseDateLimit] より後になり、
/// その間の日を開始日にすると、選べる服用お休み最終日が無くなるため。
/// 服用お休み最終日は [beginDate] から [lastPauseDateLimit] まで。お休み開始日より前は期間が成り立たない。
/// お休み開始日と同じ日は1日のお休みになる。0日のお休みはこのシートでは作れない
bool restDurationRangeEditSheetIsSelectable({
  required DateTime date,
  required bool isEditingLastPauseDate,
  required DateTime beginDate,
  required DateTime firstDate,
  required DateTime beginDateLimit,
  required DateTime lastPauseDateLimit,
}) {
  if (isEditingLastPauseDate) {
    return !date.date().isBefore(beginDate.date()) && !date.date().isAfter(lastPauseDateLimit.date());
  }
  return !date.date().isBefore(firstDate.date()) && !date.date().isAfter(beginDateLimit.date()) && !date.date().isAfter(lastPauseDateLimit.date());
}

/// 選んだお休み開始日と服用お休み最終日を保存できない理由を返す。保存できる時は null。
/// カレンダーでは選べない組み合わせだが、お休み開始日を服用お休み最終日より後に選び直した時と、
/// 保存済みの期間がすでに上限を外れている時 (0日のお休みとして保存済みの時を含む) に出る
String? restDurationRangeEditSheetErrorText({
  required DateTime beginDate,
  required DateTime lastPauseDate,
  required DateTime beginDateLimit,
}) {
  if (beginDate.date().isAfter(beginDateLimit.date())) {
    return L.pauseStartDateMustBeOnOrBefore('${DateTimeFormatter.monthAndDay(beginDateLimit)}(${DateTimeFormatter.shortWeekday(beginDateLimit)})');
  }
  if (lastPauseDate.date().isBefore(beginDate.date())) {
    return L.restDurationRangeEditSheetLastPauseDateBeforeBeginDate;
  }
  return null;
}

/// 選んだお休み開始日と服用お休み最終日から、休む日数と服用再開日を1文で返す。
/// 保存されるのは服用再開日 (最後に休む日の翌日) のため、どの日から飲み始めるかを添える
/// 編集している日付欄の日付が上限に達している時だけ、その上限を伝える文言を返す。上限に達していなければ null。
/// 上限の手前では灰色の日を選べないことが見て分かるため、文字を増やさない。
/// 服用お休み最終日の上限は昨日や次の服用お休みで止まる理由がある時だけ [lastPauseDateLimitText] が渡る
String? restDurationRangeEditSheetLimitText({
  required bool isEditingLastPauseDate,
  required DateTime beginDate,
  required DateTime lastPauseDate,
  required DateTime beginDateLimit,
  required DateTime lastPauseDateLimit,
  required String? lastPauseDateLimitText,
}) {
  if (isEditingLastPauseDate) {
    return lastPauseDate.date().isBefore(lastPauseDateLimit.date()) ? null : lastPauseDateLimitText;
  }
  return beginDate.date().isBefore(beginDateLimit.date())
      ? null
      : L.pauseStartDateLimit('${DateTimeFormatter.monthAndDay(beginDateLimit)}(${DateTimeFormatter.shortWeekday(beginDateLimit)})');
}

String restDurationRangeEditSheetSummary({
  required DateTime beginDate,
  required DateTime lastPauseDate,
}) {
  return L.restDurationRangeEditSheetSummary(
    (daysBetween(beginDate, lastPauseDate) + 1).toString(),
    DateTimeFormatter.monthAndDay(lastPauseDate.addDays(1)),
  );
}

/// 週の行に引く休む日の帯の、左端の列 ([startColumn]) と列の数 ([columnCount]) を返す。帯を引かない時は null。
/// 休む日 (お休み開始日から服用お休み最終日まで) のうち、この週の行にあり、かつ表示している月の日だけに引く。
/// 前後の月の日はマスを空けているため、そこに帯を引くと何も無いマスに帯だけが出る
({int startColumn, int columnCount})? restDurationRangeEditSheetRestBandColumns({
  required DateTime month,
  required DateRange weekDateRange,
  required DateTime beginDate,
  required DateTime lastPauseDate,
}) {
  final bandBegin = [beginDate.date(), weekDateRange.begin.date(), DateTime(month.year, month.month, 1)].reduce((a, b) => a.isAfter(b) ? a : b);
  final bandEnd = [lastPauseDate.date(), weekDateRange.end.date(), DateTime(month.year, month.month + 1, 0)].reduce((a, b) => a.isBefore(b) ? a : b);
  if (bandEnd.isBefore(bandBegin)) {
    return null;
  }
  return (startColumn: daysBetween(weekDateRange.begin.date(), bandBegin), columnCount: daysBetween(bandBegin, bandEnd) + 1);
}

/// 服用お休み期間を [beginDate] から [lastPauseDate] までに変えて保存した時に、記録画面の「今日飲むピル」の表示がどう変わるかを表す文を返す。
/// 変わらない時は確かめることが無く文字が増えるだけのため、シートを開いたままの時も含めて null を返す。
/// 変更の前後どちらかで記録画面が今日の番号を出さない時 ([restDurationRangeEditSheetTodayPillNumberLabel] が null) や、
/// 保存処理が受け付けない期間の時は null を返す
String? restDurationRangeEditSheetTodayPillNumberText({
  required PillSheetGroup pillSheetGroup,
  required RestDuration restDuration,
  required DateTime beginDate,
  required DateTime lastPauseDate,
}) {
  final PillSheetGroup changedPillSheetGroup;
  try {
    changedPillSheetGroup = changedRestDurationPillSheetGroup(
      fromRestDuration: restDuration,
      // 保存する時 (ChangeManualRestDuration) と同じく新しい id で作る。保存処理は id が一致するピルシートを優先して期間を置くため、
      // 元の id のままだと、別のピルシートへ移した期間が元のピルシートに残る計算になり、保存後の番号と食い違う
      toRestDuration: RestDuration(
        id: firestoreIDGenerator(),
        beginDate: beginDate.date(),
        endDate: lastPauseDate.date().addDays(1),
        createdDate: now(),
      ),
      pillSheetGroup: pillSheetGroup,
    );
    // 他の服用お休み期間と重なる期間は、シートの選べる日の上限で選べないため通常は起きない
  } on AlertError {
    return null;
  } on AssertionError catch (error, stackTrace) {
    // 期間が当てはまるピルシートが無いなど、データの整合性が崩れている時に投げられる。確認の行を出さずにシートは使えるようにし、調査のためにログに残す
    debugPrint('restDurationRangeEditSheetTodayPillNumberText: $error\n$stackTrace');
    return null;
  }
  final beforeLabel = restDurationRangeEditSheetTodayPillNumberLabel(pillSheetGroup: pillSheetGroup);
  final afterLabel = restDurationRangeEditSheetTodayPillNumberLabel(pillSheetGroup: changedPillSheetGroup);
  if (beforeLabel == null || afterLabel == null || beforeLabel == afterLabel) {
    return null;
  }
  return L.restDurationRangeEditSheetTodayPillNumber(beforeLabel, afterLabel);
}

/// [pillSheetGroup] で、記録画面の上部 (TodayTakenPillNumber) が「今日飲むピル」として出す表示を文字列で返す。
/// 確認の表示が保存後に記録画面で見る表示と一致するよう、TodayTakenPillNumber と同じ分岐で作る。
/// 記録画面が番号を出さず「-」にする時 (今日に当たるピルシートが無い・服用お休み中) は null を返す
String? restDurationRangeEditSheetTodayPillNumberLabel({required PillSheetGroup pillSheetGroup}) {
  final activePillSheet = pillSheetGroup.activePillSheet;
  if (activePillSheet == null || pillSheetGroup.isDeactived || pillSheetGroup.lastActiveRestDuration != null) {
    return null;
  }
  if (activePillSheet.inNotTakenDuration) {
    return L.withDay('${activePillSheet.pillSheetType.notTakenWord}${activePillSheet.todayPillNumber - activePillSheet.typeInfo.dosingPeriod}');
  }
  return switch (pillSheetGroup.pillSheetAppearanceMode) {
    PillSheetAppearanceMode.number || PillSheetAppearanceMode.date => L.formattedPillNumber('${activePillSheet.todayPillNumber}'),
    PillSheetAppearanceMode.sequential || PillSheetAppearanceMode.cyclicSequential => '${pillSheetGroup.sequentialTodayPillNumber}${L.dayNumber}',
  };
}
