import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// 終了日 (服用再開日) が決まった服用お休み期間の、お休み開始日と服用再開日を編集するシート。
///
/// 標準の DateRangePicker は開始日から終了日までを同じ塗りでハイライトするため、終了日に選んだ服用再開日が
/// 「最後のお休みの日」に見える。保存されるのは「その日に服用を再開する」で、お休みの日数は1日少ない。
/// このシートは2つの日付欄を分け、カレンダーでは休む日を塗り、服用再開日は塗らずに枠と「再開」の印で区別して、
/// 見た目と保存内容 ([RestDuration.endDate] は服用再開日でお休みに含まない) を一致させる。
/// 選んだ期間は [DateTimeRange] (start: お休み開始日, end: 服用再開日) で返し、保存は呼び出し側が行う。
class RestDurationRangeEditSheet extends HookWidget {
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
  Widget build(BuildContext context) {
    final beginDate = useState(restDuration.beginDate.date());
    // 開いた時は服用再開日の側を編集する。問い合わせで多いのは服用再開日の選び間違いのため
    final isEditingResumeDate = useState(true);
    final resumeDate = useState(restDuration.endDate!.date());
    final displayMonth = useState(DateTime(resumeDate.value.year, resumeDate.value.month));
    final firstDate = pillSheetGroup.pillSheets.first.beginDate.date();
    final lastDate = pillSheetGroup.availableRestDurationEndDate(restDuration: restDuration).date();
    final errorText = restDurationRangeEditSheetErrorText(
      beginDate: beginDate.value,
      resumeDate: resumeDate.value,
      beginDateLimit: pillSheetGroup.availableRestDurationBeginDateExcluding(excludingRestDuration: restDuration),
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
              const SizedBox(height: 16),
              RestDurationRangeEditSheetCalendar(
                displayMonth: displayMonth,
                beginDate: beginDate.value,
                resumeDate: resumeDate.value,
                firstDate: firstDate,
                lastDate: lastDate,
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
              Text(
                isEditingResumeDate.value
                    ? [L.restDurationRangeEditSheetResumeDateHint, if (resumeDateLimitText != null) resumeDateLimitText].join('\n')
                    : pillSheetGroup.availableRestDurationBeginDateHelpText(restDuration: restDuration),
                style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 12, color: TextColor.main),
              ),
              const SizedBox(height: 12),
              // 要約とエラーは保存できるかどうかと一緒に変わるため、読み上げにも変化を伝える
              Semantics(
                liveRegion: true,
                child: Text(
                  errorText ?? restDurationRangeEditSheetSummary(beginDate: beginDate.value, resumeDate: resumeDate.value),
                  style: TextStyle(
                    fontFamily: FontFamily.japanese,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: errorText == null ? TextColor.main : AppColors.danger,
                  ),
                ),
              ),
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
              Text(label, style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 11, color: TextColor.main)),
              const SizedBox(height: 4),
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

/// [RestDurationRangeEditSheet] の月のカレンダー。休む日を塗り、服用再開日は塗らずに枠と「再開」の印で示す
class RestDurationRangeEditSheetCalendar extends StatelessWidget {
  /// 表示している月の1日。前後の月への移動で書き換える
  final ValueNotifier<DateTime> displayMonth;

  /// お休み開始日
  final DateTime beginDate;

  /// 服用再開日
  final DateTime resumeDate;

  /// 選べる最初の日
  final DateTime firstDate;

  /// 選べる最後の日
  final DateTime lastDate;

  /// 選べる日をタップした時に、その日を渡して呼ぶ。どちらの日付欄に入れるかはシートが決めるため、コールバックで渡す
  final void Function(DateTime date) onSelected;

  const RestDurationRangeEditSheetCalendar({
    super.key,
    required this.displayMonth,
    required this.beginDate,
    required this.resumeDate,
    required this.firstDate,
    required this.lastDate,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final materialLocalizations = MaterialLocalizations.of(context);
    final month = displayMonth.value;
    final leadingBlankCount = (month.weekday % 7 - materialLocalizations.firstDayOfWeekIndex + 7) % 7;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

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
        Row(
          children: List.generate(
            7,
            (index) => Expanded(
              child: ExcludeSemantics(
                child: Text(
                  materialLocalizations.narrowWeekdays[(index + materialLocalizations.firstDayOfWeekIndex) % 7],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 12, color: TextColor.gray),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.9,
          children: [
            for (var i = 0; i < leadingBlankCount; i++) const SizedBox.shrink(),
            for (var day = 1; day <= daysInMonth; day++)
              _DayCell(
                date: DateTime(month.year, month.month, day),
                dayState: restDurationRangeEditSheetDayState(
                  date: DateTime(month.year, month.month, day),
                  beginDate: beginDate,
                  resumeDate: resumeDate,
                ),
                isSelectable:
                    !DateTime(month.year, month.month, day).isBefore(firstDate) && !DateTime(month.year, month.month, day).isAfter(lastDate),
                onSelected: onSelected,
              ),
          ],
        ),
      ],
    );
  }
}

/// [RestDurationRangeEditSheetCalendar] の1日分のマス
class _DayCell extends StatelessWidget {
  /// マスの日付
  final DateTime date;

  /// 服用お休み期間との関係。塗りと印を決める
  final RestDurationRangeEditSheetDayState dayState;

  /// 選べる日かどうか
  final bool isSelectable;

  /// 選べる日をタップした時に呼ぶ
  final void Function(DateTime date) onSelected;

  const _DayCell({required this.date, required this.dayState, required this.isSelectable, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: isSelectable,
      enabled: isSelectable,
      label: [
        MaterialLocalizations.of(context).formatFullDate(date),
        if (dayState == RestDurationRangeEditSheetDayState.rest) L.restDurationRangeEditSheetRestDayLabel,
        if (dayState == RestDurationRangeEditSheetDayState.resume) L.restDurationRangeEditSheetResumeDateLabel,
      ].join(', '),
      // excludeSemantics で子の InkWell のタップ操作も読み上げから外れるため、読み上げ操作で日付を選べるようにここでも渡す
      onTap: isSelectable ? () => onSelected(date) : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: isSelectable ? () => onSelected(date) : null,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Container(
            decoration: BoxDecoration(
              color: dayState == RestDurationRangeEditSheetDayState.rest ? AppColors.pillSheet : null,
              borderRadius: BorderRadius.circular(8),
              border: dayState == RestDurationRangeEditSheetDayState.resume ? Border.all(color: AppColors.primary, width: 2) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontFamily: FontFamily.number,
                    fontSize: 14,
                    fontWeight: dayState == RestDurationRangeEditSheetDayState.outside ? FontWeight.w400 : FontWeight.w700,
                    color: isSelectable ? TextColor.main : TextColor.lightGray,
                  ),
                ),
                if (dayState == RestDurationRangeEditSheetDayState.resume)
                  Text(
                    L.restDurationRangeEditSheetResumeDayMark,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: FontFamily.japanese, fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
              ],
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

/// 選んだお休み開始日と服用再開日を保存できない理由を返す。保存できる時は null。
/// お休み開始日の上限は [PillSheetGroupRestDurationDomain.availableRestDurationBeginDateExcluding]。
/// 上限より後に始めると、最後の服用日との間に服用記録も服用お休みも無い日ができるため。
/// 服用再開日がお休み開始日より前だと期間が成り立たないため。服用再開日がお休み開始日と同じ日 (0日のお休み) は、
/// 期間を取り除きたい時の案内 (ChangeManualRestDuration のドキュメントコメント) に使うため保存できる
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

/// 選んだお休み開始日と服用再開日から、休む日数・休む日の範囲・服用再開日を1文で返す。
/// 休む日の最後は服用再開日の前日。0日のお休みは休む日の範囲が無いため、別の文にする
String restDurationRangeEditSheetSummary({
  required DateTime beginDate,
  required DateTime resumeDate,
}) {
  final days = daysBetween(beginDate, resumeDate);
  if (days == 0) {
    return L.restDurationRangeEditSheetSummaryZeroDays(DateTimeFormatter.monthAndDay(resumeDate));
  }
  return L.restDurationRangeEditSheetSummary(
    days.toString(),
    DateTimeFormatter.monthAndDay(beginDate),
    DateTimeFormatter.monthAndDay(resumeDate.addDays(-1)),
    DateTimeFormatter.monthAndDay(resumeDate),
  );
}
