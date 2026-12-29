import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:pilll/components/theme/date_range_picker.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';
import 'package:pilll/utils/local_notification.dart';

/// 服用お休み期間の開始日・終了日を変更する行。
///
/// 服用お休み期間の「削除」はあえて提供しない (https://github.com/bannzai/Pilll/issues/2035 )。
/// 前のピルシートの服用お休みを取り除くと、後続のピルシートの開始日が服用お休みの日数分だけ前にずれ、
/// 今飲んでいるシートの今日の番号が変わる。その時に服用記録を残すと飲んでいないピルが服用済みの表示になり、
/// 消すと服用記録そのものが失われるため、どちらに倒しても当人の記録と食い違う。
/// この判断は owner が https://github.com/bannzai/Pilll/pull/2038 で行った。
/// 以前は取り除きたい時の案内として、開始日と終了日を同じ日にして期間を 0 日にする操作を使っていたが、
/// 終了済みの期間は RestDurationRangeEditSheet で最後に休む日を選ぶ形にしたため、0 日にはできなくなった
/// (問い合わせで多い「最後に休んだ日を終了日に選ぶ」選び間違いを防ぐことを優先した。2026-12 オーナー判断)。
class ChangeManualRestDuration extends HookConsumerWidget {
  final RestDuration restDuration;
  final PillSheetGroup pillSheetGroup;

  const ChangeManualRestDuration({
    super.key,
    required this.restDuration,
    required this.pillSheetGroup,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changeRestDurationBeginDate = ref.watch(
      changeRestDurationBeginDateProvider,
    );
    final changeRestDuration = ref.watch(changeRestDurationProvider);
    final registerReminderLocalNotification = ref.watch(
      registerReminderLocalNotificationProvider,
    );

    final begin = DateTimeFormatter.monthAndDayWithShortWeekday(restDuration.beginDate);
    // RestDurationRangeEditSheet が服用お休み最終日を選ばせるため、行にも服用再開日ではなく服用お休み最終日を出す
    final end = restDuration.endDate != null
        ? DateTimeFormatter.monthAndDayWithShortWeekday(restDurationLastPauseDate(beginDate: restDuration.beginDate, endDate: restDuration.endDate!))
        : null;

    void onChanged() {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(L.editPausePeriod),
        ),
      );

      Navigator.of(context).pop();
    }

    void onError(Object e) {
      debugPrint(e.toString());
      showErrorAlert(context, e);
    }

    if (end == null) {
      return ListTile(
        leading: const Icon(Icons.date_range_outlined),
        title: Text(L.editPausePeriod),
        subtitle: Text(begin),
        onTap: () async {
          analytics.logEvent(
            name: 'change_manual_rest_duration_day',
            parameters: {'rest_duration_id': restDuration.id},
          );

          // NOTE: DatePickerの表示制御により、最後に服用記録をつけた日付+1以上の日付は選択できない
          // よって、lastTakenDateが変動することがない前提になる
          final dateTime = await showDatePicker(
            context: context,
            initialEntryMode: DatePickerEntryMode.calendarOnly,
            initialDate: pillSheetGroup.lastActiveRestDuration?.beginDate ?? today(),
            firstDate: pillSheetGroup.pillSheets.first.beginDate,
            lastDate: pillSheetGroup.availableRestDurationBeginDateExcluding(excludingRestDuration: restDuration),
            helpText: pillSheetGroup.availableRestDurationBeginDateHelpText(restDuration: restDuration),
            fieldLabelText: L.pauseStartDate,
            builder: (context, child) {
              return DateRangePickerTheme(child: child!);
            },
          );

          if (dateTime == null) {
            return;
          }

          final toRestDuration = RestDuration(
            id: firestoreIDGenerator(),
            beginDate: dateTime,
            endDate: null,
            createdDate: now(),
          );

          try {
            await changeRestDurationBeginDate(
              fromRestDuration: restDuration,
              toRestDuration: toRestDuration,
              pillSheetGroup: pillSheetGroup,
            );
          } catch (e) {
            onError(e);
            return;
          }

          onChanged();
        },
      );
    } else {
      return ListTile(
        leading: const Icon(Icons.date_range_outlined),
        title: Text(L.changePausePeriod),
        subtitle: Text('$begin - $end'),
        onTap: () async {
          analytics.logEvent(
            name: 'change_manual_rest_duration_range',
            parameters: {'rest_duration_id': restDuration.id},
          );

          // 標準の DateRangePicker は服用再開日 (終了日) までを休む日と同じ塗りで出すため、開始日と服用再開日を分けた専用のシートで選ぶ
          // 選べる日付の上限と開始日の検証はシートが行う
          final dateTimeRange = await showRestDurationRangeEditSheet(
            context,
            restDurationRangeEditSheet: RestDurationRangeEditSheet.currentPillSheetGroup(
              restDuration: restDuration,
              pillSheetGroup: pillSheetGroup,
            ),
          );

          if (dateTimeRange == null) {
            return;
          }

          final toRestDuration = RestDuration(
            id: firestoreIDGenerator(),
            beginDate: dateTimeRange.start,
            endDate: dateTimeRange.end,
            createdDate: now(),
          );

          try {
            await changeRestDuration(
              fromRestDuration: restDuration,
              toRestDuration: toRestDuration,
              pillSheetGroup: pillSheetGroup,
            );
          } catch (e) {
            onError(e);
            return;
          }

          // 服用再開予定日が変わると、服用再開予定日以降のリマインドを登録する日が変わるため、更新後の状態で登録しなおす
          // 服用お休みの変更は保存済みのため、登録に失敗しても保存の失敗としては扱わず画面を閉じる (end_manual_rest_duration と同じ扱い)
          try {
            await registerReminderLocalNotification();
          } catch (e) {
            debugPrint('registerReminderLocalNotification error: $e');
          }

          onChanged();
        },
      );
    }
  }
}
