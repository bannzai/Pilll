import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/rest_duration/provider.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/rest_duration_range_edit_sheet.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// 前回のピルシートグループの服用お休み期間の一覧と、期間の追加・変更の操作
/// 新しいピルシートグループに切り替わった後でも、前回のピルシートグループの期間内の服用お休みを後から記録・修正できるようにする
/// 継続中 (終了日なし) の服用お休みはここでは作らず、終了日つきの期間だけを扱う。継続中の服用お休みは最新のピルシートグループの服用お休み開始で記録する
class BeforePillSheetGroupRestDurationSection extends HookConsumerWidget {
  final PillSheetGroup pillSheetGroup;

  const BeforePillSheetGroupRestDurationSection({super.key, required this.pillSheetGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeData = Theme.of(context);
    return Theme(
      data: themeData.copyWith(
        listTileTheme: themeData.listTileTheme.copyWith(
          iconColor: AppColors.primary,
          titleTextStyle: const TextStyle(
            color: TextColor.main,
            fontSize: 14,
            fontFamily: FontFamily.japanese,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final restDuration in pillSheetGroup.restDurations) _ChangeRestDuration(restDuration: restDuration, pillSheetGroup: pillSheetGroup),
          _AddRestDuration(pillSheetGroup: pillSheetGroup),
        ],
      ),
    );
  }
}

String _format(DateTime dateTime) => '${DateTimeFormatter.monthAndDay(dateTime)}(${DateTimeFormatter.shortWeekday(dateTime)})';

/// 前回のピルシートグループの服用お休み期間を編集する [RestDurationRangeEditSheet] を作る。
/// [restDuration] は変更する期間で、期間を追加する時は null。
/// 選べる日の範囲は、前回のピルシートグループの期間内で完結する期間だけを扱う ([BeforePillSheetGroupRestDurationDomain]) ため、
/// 今のピルシートグループのシート ([RestDurationRangeEditSheet.currentPillSheetGroup]) とは別に求める
RestDurationRangeEditSheet beforePillSheetGroupRestDurationRangeEditSheet({
  required PillSheetGroup pillSheetGroup,
  required RestDuration? restDuration,
}) {
  final beginDateLimit = pillSheetGroup.latestSelectableRestDurationBeginDateForBeforePillSheetGroup;
  // 服用再開日は今日まで選べるため、服用お休み最終日は昨日まで。継続中 (終了日なし) の服用お休みは今日を服用再開日の初期値にする
  // 変更対象の既存の服用再開日が今日より後なら、その前日までは選べるようにする (既存の値を開いた時に、選べない日が選択済みになるのを防ぐため)
  final initialEndDate = restDuration == null ? null : (restDuration.endDate ?? today()).date();
  final lastPauseDateLimit = (initialEndDate != null && initialEndDate.isAfter(today()) ? initialEndDate : today()).addDays(-1);
  // 期間を追加する時は、選べる最後のお休み開始日からの1日のお休みを初期値にする
  final addingInitialDate = beginDateLimit.isBefore(lastPauseDateLimit) ? beginDateLimit : lastPauseDateLimit;
  final initialBeginDate = restDuration?.beginDate.date() ?? addingInitialDate;
  final firstBeginDate = pillSheetGroup.pillSheets.first.beginDate.date();
  return RestDurationRangeEditSheet(
    restDurationID: restDuration?.id,
    initialBeginDate: initialBeginDate,
    initialLastPauseDate: initialEndDate?.addDays(-1) ?? addingInitialDate,
    // 期間を追加する時はお休み開始日から選んでもらう。変更する時は問い合わせで多い終わりの日の選び間違いを直せるように最後に休む日の側から
    isEditingLastPauseDateInitially: restDuration != null,
    // 変更対象の既存の開始日は常に選べるようにする
    firstDate: initialBeginDate.isBefore(firstBeginDate) ? initialBeginDate : firstBeginDate,
    beginDateLimit: beginDateLimit,
    lastPauseDateLimit: lastPauseDateLimit,
    lastPauseDateLimitText: isSameDay(lastPauseDateLimit, today().addDays(-1)) ? L.pauseLastDateLimitIsYesterday : null,
    todayPillNumberPillSheetGroup: null,
    todayPillNumberRestDuration: null,
  );
}

/// 前回のピルシートグループの服用お休み期間を編集するシートを開き、選ばれた期間 (start: お休み開始日, end: 服用再開日) を返す。閉じた時は null
Future<DateTimeRange?> _showRestDurationRangeEditSheet(
  BuildContext context, {
  required PillSheetGroup pillSheetGroup,
  required RestDuration? restDuration,
}) {
  return showModalBottomSheet<DateTimeRange>(
    context: context,
    builder: (context) => beforePillSheetGroupRestDurationRangeEditSheet(pillSheetGroup: pillSheetGroup, restDuration: restDuration),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

/// 前回のピルシートグループの服用お休み期間の開始日・服用お休み最終日を変更する行。
/// 服用お休み期間の削除を提供しない理由と問い合わせ時の案内は `ChangeManualRestDuration` の document コメントに書いてある。
class _ChangeRestDuration extends HookConsumerWidget {
  final RestDuration restDuration;
  final PillSheetGroup pillSheetGroup;

  const _ChangeRestDuration({required this.restDuration, required this.pillSheetGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changeRestDuration = ref.watch(changeRestDurationProvider);
    final endDate = restDuration.endDate;

    return ListTile(
      leading: const Icon(Icons.date_range_outlined),
      title: Text(L.changePausePeriod),
      // 編集するシートが服用お休み最終日を選ばせるため、行にも服用再開日ではなく服用お休み最終日を出す
      subtitle: Text(
          '${_format(restDuration.beginDate)} - ${endDate != null ? _format(restDurationLastPauseDate(beginDate: restDuration.beginDate, endDate: endDate)) : L.duringPauseTaking}'),
      onTap: () async {
        analytics.logEvent(
          name: 'change_rest_duration_in_before_group',
          parameters: {'rest_duration_id': restDuration.id},
        );

        // 継続中 (終了日なし) の服用お休みも、終了日つきの期間として変更してもらう
        final dateTimeRange = await _showRestDurationRangeEditSheet(context, pillSheetGroup: pillSheetGroup, restDuration: restDuration);
        if (dateTimeRange == null || !context.mounted) {
          return;
        }

        final errorMessage = pillSheetGroup.restDurationRangeErrorMessageForBeforePillSheetGroup(
          dateTimeRange: dateTimeRange,
          excludingRestDuration: restDuration,
        );
        if (errorMessage != null) {
          showErrorAlert(context, AlertError(errorMessage));
          return;
        }

        try {
          await changeRestDuration(
            fromRestDuration: restDuration,
            toRestDuration: RestDuration(
              id: firestoreIDGenerator(),
              beginDate: dateTimeRange.start,
              endDate: dateTimeRange.end,
              createdDate: now(),
            ),
            pillSheetGroup: pillSheetGroup,
          );
          ref.invalidate(beforePillSheetGroupProvider);
          if (!context.mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(duration: const Duration(seconds: 2), content: Text(L.editPausePeriod)),
          );
        } catch (e) {
          debugPrint(e.toString());
          if (context.mounted) {
            showErrorAlert(context, e);
          }
        }
      },
    );
  }
}

class _AddRestDuration extends HookConsumerWidget {
  final PillSheetGroup pillSheetGroup;

  const _AddRestDuration({required this.pillSheetGroup});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addCompletedRestDuration = ref.watch(addCompletedRestDurationProvider);

    return ListTile(
      leading: const Icon(Icons.dark_mode_outlined),
      title: Text(L.addPausePeriod),
      onTap: () async {
        analytics.logEvent(name: 'add_rest_duration_to_before_group');

        final dateTimeRange = await _showRestDurationRangeEditSheet(context, pillSheetGroup: pillSheetGroup, restDuration: null);
        if (dateTimeRange == null || !context.mounted) {
          return;
        }

        final errorMessage = pillSheetGroup.restDurationRangeErrorMessageForBeforePillSheetGroup(
          dateTimeRange: dateTimeRange,
          excludingRestDuration: null,
        );
        if (errorMessage != null) {
          showErrorAlert(context, AlertError(errorMessage));
          return;
        }

        try {
          await addCompletedRestDuration(
            restDuration: RestDuration(
              id: firestoreIDGenerator(),
              beginDate: dateTimeRange.start,
              endDate: dateTimeRange.end,
              createdDate: now(),
            ),
            pillSheetGroup: pillSheetGroup,
          );
          ref.invalidate(beforePillSheetGroupProvider);
          if (!context.mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(duration: const Duration(seconds: 2), content: Text(L.addedPausePeriod)),
          );
        } catch (e) {
          debugPrint(e.toString());
          if (context.mounted) {
            showErrorAlert(context, e);
          }
        }
      },
    );
  }
}
