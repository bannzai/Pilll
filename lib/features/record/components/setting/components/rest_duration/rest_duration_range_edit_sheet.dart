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
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/weekday.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/weekday_badge.dart';
import 'package:pilll/provider/first_weekday.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/date_range.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// 終了日 (服用再開日) が決まった服用お休み期間の、お休み開始日と服用再開日を編集するシート。
///
/// 標準の DateRangePicker は開始日から終了日までを同じ塗りでハイライトするため、終了日に選んだ服用再開日が
/// 「最後のお休みの日」に見える。保存されるのは「その日に服用を再開する」で、お休みの日数は1日少ない。
/// このシートは2つの日付欄を分け、カレンダーでは休む日だけに帯を引き、服用再開日は帯を引かずに丸い枠で示して、
/// 見た目と保存内容 ([RestDuration.endDate] は服用再開日でお休みに含まない) を一致させる。
/// カレンダーは記録・カレンダー画面と同じ曜日の見出し・週の初めの曜日の設定・帯を使う。
/// 選んだ期間は [DateTimeRange] (start: お休み開始日, end: 服用再開日) で返し、保存は呼び出し側が行う。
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
    // 開いた時は服用再開日の側を編集する。問い合わせで多いのは服用再開日の選び間違いのため
    final isEditingResumeDate = useState(true);
    final resumeDate = useState(restDuration.endDate!.date());
    final displayMonth = useState(DateTime(resumeDate.value.year, resumeDate.value.month));
    final beginDateLimit = pillSheetGroup.availableRestDurationBeginDateExcluding(excludingRestDuration: restDuration).date();
    final errorText = restDurationRangeEditSheetErrorText(
      beginDate: beginDate.value,
      resumeDate: resumeDate.value,
      beginDateLimit: beginDateLimit,
    );
    final resumeDateLimitText = pillSheetGroup.availableRestDurationEndDateLimitText(restDuration: restDuration);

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
                      isEditing: !isEditingResumeDate.value,
                      onTap: () {
                        analytics.logEvent(name: 'rest_duration_range_edit_begin_field', parameters: {'rest_duration_id': restDuration.id});
                        isEditingResumeDate.value = false;
                        displayMonth.value = DateTime(beginDate.value.year, beginDate.value.month);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DateField(
                      label: L.restDurationRangeEditSheetResumeDateLabel,
                      date: resumeDate.value,
                      isEditing: isEditingResumeDate.value,
                      onTap: () {
                        analytics.logEvent(name: 'rest_duration_range_edit_resume_field', parameters: {'rest_duration_id': restDuration.id});
                        isEditingResumeDate.value = true;
                        displayMonth.value = DateTime(resumeDate.value.year, resumeDate.value.month);
                      },
                    ),
                  ),
                ],
              ),
              // お休み開始日を選ぶと編集する日付欄が服用再開日へ自動で切り替わるため、どちらを選んでいるかを読み上げで伝える
              Semantics(
                liveRegion: true,
                label: isEditingResumeDate.value ? L.restDurationRangeEditSheetResumeDateLabel : L.pauseStartDate,
                child: const SizedBox(height: 8),
              ),
              RestDurationRangeEditSheetCalendar(
                displayMonth: displayMonth,
                beginDate: beginDate.value,
                resumeDate: resumeDate.value,
                firstDate: pillSheetGroup.pillSheets.first.beginDate.date(),
                lastDate: pillSheetGroup.availableRestDurationEndDate(restDuration: restDuration).date(),
                isSelectable: (date) => restDurationRangeEditSheetIsSelectable(
                  date: date,
                  isEditingResumeDate: isEditingResumeDate.value,
                  beginDate: beginDate.value,
                  firstDate: pillSheetGroup.pillSheets.first.beginDate,
                  beginDateLimit: beginDateLimit,
                  lastDate: pillSheetGroup.availableRestDurationEndDate(restDuration: restDuration),
                ),
                onSelected: (date) {
                  analytics.logEvent(
                    name: 'rest_duration_range_edit_select_day',
                    parameters: {'rest_duration_id': restDuration.id, 'is_editing_resume_date': isEditingResumeDate.value},
                  );
                  if (isEditingResumeDate.value) {
                    resumeDate.value = date;
                  } else {
                    beginDate.value = date;
                    // お休み開始日を選んだら、続けて服用再開日を選べるように編集する側を切り替える
                    isEditingResumeDate.value = true;
                  }
                },
              ),
              const SizedBox(height: 12),
              // 要約とエラーは保存できるかどうかと一緒に変わるため、読み上げにも変化を伝える
              Semantics(
                liveRegion: true,
                child: Text(
                  errorText ?? restDurationRangeEditSheetSummary(beginDate: beginDate.value, resumeDate: resumeDate.value),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.japanese,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: errorText == null ? TextColor.main : AppColors.danger,
                  ),
                ),
              ),
              // 選べない日を灰色にするだけでは、そこで止まる理由が分からないため、編集している日付欄の上限を出す。
              // 服用再開日は今日や次の服用お休みで止まる理由がある時だけ出す
              if (!isEditingResumeDate.value || resumeDateLimitText != null) ...[
                const SizedBox(height: 4),
                Text(
                  isEditingResumeDate.value
                      ? resumeDateLimitText!
                      : pillSheetGroup.availableRestDurationBeginDateHelpText(restDuration: restDuration),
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
                            Navigator.of(context).pop(DateTimeRange(start: beginDate.value, end: resumeDate.value));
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
/// 休む日には帯を引き、服用再開日は帯を引かずに丸い枠で示す
class RestDurationRangeEditSheetCalendar extends ConsumerWidget {
  /// 表示している月の1日。前後の月への移動で書き換える
  final ValueNotifier<DateTime> displayMonth;

  /// お休み開始日
  final DateTime beginDate;

  /// 服用再開日
  final DateTime resumeDate;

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
    required this.resumeDate,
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
            resumeDate: resumeDate,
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

  /// 服用再開日
  final DateTime resumeDate;

  /// その日を選べるかどうか
  final bool Function(DateTime date) isSelectable;

  /// 選べる日をタップした時に呼ぶ
  final void Function(DateTime date) onSelected;

  const _WeekLine({
    required this.month,
    required this.weekDateRange,
    required this.beginDate,
    required this.resumeDate,
    required this.isSelectable,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restBandColumns = restDurationRangeEditSheetRestBandColumns(
      month: month,
      weekDateRange: weekDateRange,
      beginDate: beginDate,
      resumeDate: resumeDate,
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
                    dayState: restDurationRangeEditSheetDayState(date: date, beginDate: beginDate, resumeDate: resumeDate),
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
                    painter: DiagonalStripedLine(color: AppColors.duration, isNecessaryBorder: false),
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

  /// 服用お休み期間との関係
  final RestDurationRangeEditSheetDayState dayState;

  /// 選べる日かどうか
  final bool isSelectable;

  /// 選べる日をタップした時に呼ぶ
  final void Function(DateTime date) onSelected;

  const _DayTile({required this.date, required this.dayState, required this.isSelectable, required this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekday = WeekdayFunctions.weekdayFromDate(date);
    return Semantics(
      button: isSelectable,
      enabled: isSelectable,
      label: [
        MaterialLocalizations.of(context).formatFullDate(date),
        if (isSameDay(date, today())) MaterialLocalizations.of(context).currentDateLabel,
        if (dayState == RestDurationRangeEditSheetDayState.rest) L.restDurationRangeEditSheetRestDayLabel,
        if (dayState == RestDurationRangeEditSheetDayState.resume) L.restDurationRangeEditSheetResumeDateLabel,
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
                border: dayState == RestDurationRangeEditSheetDayState.resume ? Border.all(color: AppColors.secondary, width: 2) : null,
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

/// カレンダーの1日と、編集中の服用お休み期間との関係
enum RestDurationRangeEditSheetDayState {
  /// 服用お休み期間の外の日
  outside,

  /// 休む日。お休み開始日から服用再開日の前日まで
  rest,

  /// 服用再開日。お休みには含まない
  resume,
}

/// [date] が、[beginDate] から [resumeDate] の前日までを休む服用お休み期間のどの日に当たるかを返す。
/// 服用再開日はお休みに含まないため、お休み開始日と同じ日 (0日のお休み) でも [RestDurationRangeEditSheetDayState.resume] を返す
RestDurationRangeEditSheetDayState restDurationRangeEditSheetDayState({
  required DateTime date,
  required DateTime beginDate,
  required DateTime resumeDate,
}) {
  if (isSameDay(date, resumeDate)) {
    return RestDurationRangeEditSheetDayState.resume;
  }
  if (!date.date().isBefore(beginDate.date()) && date.date().isBefore(resumeDate.date())) {
    return RestDurationRangeEditSheetDayState.rest;
  }
  return RestDurationRangeEditSheetDayState.outside;
}

/// カレンダーで [date] を選べるかどうかを返す。編集している日付欄で選べる範囲が変わる。
/// お休み開始日は [firstDate] から [beginDateLimit] まで。[beginDateLimit] より後に始めると、
/// 最後の服用日との間に服用記録も服用お休みも無い日ができるため。
/// お休み開始日は [lastDate] より後にもできない。後に次の服用お休みがあると [beginDateLimit] が [lastDate] より後になり、
/// その間の日を開始日にすると、選べる服用再開日が無くなるため。
/// 服用再開日は [beginDate] から [lastDate] まで。お休み開始日より前は期間が成り立たず、
/// お休み開始日と同じ日 (0日のお休み) は期間を取り除きたい時の案内 (ChangeManualRestDuration のドキュメントコメント) に使うため選べる
bool restDurationRangeEditSheetIsSelectable({
  required DateTime date,
  required bool isEditingResumeDate,
  required DateTime beginDate,
  required DateTime firstDate,
  required DateTime beginDateLimit,
  required DateTime lastDate,
}) {
  if (isEditingResumeDate) {
    return !date.date().isBefore(beginDate.date()) && !date.date().isAfter(lastDate.date());
  }
  return !date.date().isBefore(firstDate.date()) && !date.date().isAfter(beginDateLimit.date()) && !date.date().isAfter(lastDate.date());
}

/// 選んだお休み開始日と服用再開日を保存できない理由を返す。保存できる時は null。
/// カレンダーでは選べない組み合わせだが、お休み開始日を服用再開日より後に選び直した時と、
/// 保存済みの期間がすでに上限を外れている時に出る。
/// お休み開始日の上限は [PillSheetGroupRestDurationDomain.availableRestDurationBeginDateExcluding]
String? restDurationRangeEditSheetErrorText({
  required DateTime beginDate,
  required DateTime resumeDate,
  required DateTime beginDateLimit,
}) {
  if (beginDate.date().isAfter(beginDateLimit.date())) {
    return L.pauseStartDateMustBeOnOrBefore('${DateTimeFormatter.monthAndDay(beginDateLimit)}(${DateTimeFormatter.shortWeekday(beginDateLimit)})');
  }
  if (resumeDate.date().isBefore(beginDate.date())) {
    return L.restDurationRangeEditSheetResumeDateBeforeBeginDate;
  }
  return null;
}

/// 選んだお休み開始日と服用再開日から、休む日数と休む日の範囲を1文で返す。
/// 服用再開日は日付欄に出ているため繰り返さない。休む日の最後は服用再開日の前日。
/// 0日のお休みは休む日の範囲が無いため、別の文にする
String restDurationRangeEditSheetSummary({
  required DateTime beginDate,
  required DateTime resumeDate,
}) {
  final days = daysBetween(beginDate, resumeDate);
  if (days == 0) {
    return L.restDurationRangeEditSheetSummaryZeroDays;
  }
  return L.restDurationRangeEditSheetSummary(
    days.toString(),
    DateTimeFormatter.monthAndDay(beginDate),
    DateTimeFormatter.monthAndDay(resumeDate.addDays(-1)),
  );
}

/// 週の行に引く休む日の帯の、左端の列 ([startColumn]) と列の数 ([columnCount]) を返す。帯を引かない時は null。
/// 休む日 (お休み開始日から服用再開日の前日まで) のうち、この週の行にあり、かつ表示している月の日だけに引く。
/// 前後の月の日はマスを空けているため、そこに帯を引くと何も無いマスに帯だけが出る。0日のお休みは休む日が無いため null
({int startColumn, int columnCount})? restDurationRangeEditSheetRestBandColumns({
  required DateTime month,
  required DateRange weekDateRange,
  required DateTime beginDate,
  required DateTime resumeDate,
}) {
  final bandBegin = [beginDate.date(), weekDateRange.begin.date(), DateTime(month.year, month.month, 1)].reduce((a, b) => a.isAfter(b) ? a : b);
  final bandEnd =
      [resumeDate.date().addDays(-1), weekDateRange.end.date(), DateTime(month.year, month.month + 1, 0)].reduce((a, b) => a.isBefore(b) ? a : b);
  if (bandEnd.isBefore(bandBegin)) {
    return null;
  }
  return (startColumn: daysBetween(weekDateRange.begin.date(), bandBegin), columnCount: daysBetween(bandBegin, bandEnd) + 1);
}
