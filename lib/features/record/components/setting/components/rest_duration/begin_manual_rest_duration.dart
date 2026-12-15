import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/pill_sheet/components/record_page_rest_duration_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/invalid_already_taken_pill_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/local_notification.dart';

class BeginManualRestDuration extends ConsumerWidget {
  final PillSheetAppearanceMode appearanceMode;
  final PillSheet activePillSheet;
  final PillSheetGroup pillSheetGroup;

  const BeginManualRestDuration({
    super.key,
    required this.appearanceMode,
    required this.activePillSheet,
    required this.pillSheetGroup,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // identifier: 翻訳の画面比較の撮影フロー (.maestro/flows/translation_screenshot/capture.yaml) が言語に依存せずタップするため
    return Semantics(
      identifier: 'begin_manual_rest_duration_row',
      button: true,
      child: ListTile(
        leading: const Icon(Icons.dark_mode_outlined),
        title: Text(L.startPauseTaking),
        onTap: () {
          analytics.logEvent(
            name: 'begin_manual_rest_duration_pressed',
            parameters: {'pill_sheet_id': activePillSheet.id},
          );
          showBeginManualRestDurationDialog(
            context,
            ref,
            appearanceMode: appearanceMode,
            activePillSheet: activePillSheet,
            pillSheetGroup: pillSheetGroup,
            initialEndDate: null,
          );
        },
      ),
    );
  }
}

/// 服用お休みを始める確認のダイアログを出し、利用者が確定したら服用お休みを保存して記録画面まで戻る。
/// 今日のピルを飲み終えている時は服用お休みを始められないため、代わりにその説明のダイアログを出す。
/// [initialEndDate] は確認のダイアログで選択済みにする服用再開予定日。選択なしで出す時は null
void showBeginManualRestDurationDialog(
  BuildContext context,
  WidgetRef ref, {
  required PillSheetAppearanceMode appearanceMode,
  required PillSheet activePillSheet,
  required PillSheetGroup pillSheetGroup,
  required DateTime? initialEndDate,
}) {
  if (switch (activePillSheet) {
    PillSheetV1 v1 => v1.todayPillIsAlreadyTaken,
    PillSheetV2 v2 => v2.todayPillAllTaken,
  }) {
    showInvalidAlreadyTakenPillDialog(context);
    return;
  }
  showRecordPageRestDurationDialog(
    context,
    appearanceMode: appearanceMode,
    pillSheetGroup: pillSheetGroup,
    initialEndDate: initialEndDate,
    onDone: (endDate) async {
      analytics.logEvent(
        name: 'done_rest_duration',
        parameters: {'has_end_date': endDate != null},
      );
      // ref は呼び出し元の Widget のもので、保存を待つ間にその Widget が破棄されると、以後の ref.read が StateError を投げてリマインドを更新できない。
      // 破棄されてもリマインドを更新するため、保存を待つ前に読む
      final cancelReminderLocalNotification = ref.read(
        cancelReminderLocalNotificationProvider,
      );
      final registerReminderLocalNotification = ref.read(
        registerReminderLocalNotificationProvider,
      );
      // NOTE: batch.commit でリモートのDBに書き込む時間がかかるので事前にバッジを0にする
      AppBadgePlus.updateBadge(0);
      await ref.read(beginRestDurationProvider)(
        pillSheetGroup: pillSheetGroup,
        endDate: endDate,
      );
      if (endDate == null) {
        await cancelReminderLocalNotification();
      } else {
        // 服用再開予定日以降のリマインドを登録する。予定日が来ても登録しなおす契機(手動の服用再開)が無いため。登録の前に既存の通知は全てキャンセルされる
        await registerReminderLocalNotification();
      }
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(L.startedPauseTaking),
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    },
  );
}
