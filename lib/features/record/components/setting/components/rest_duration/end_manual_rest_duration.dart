import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/utils/local_notification.dart';

class EndManualRestDuration extends ConsumerWidget {
  final RestDuration restDuration;
  final PillSheet activePillSheet;
  final PillSheetGroup pillSheetGroup;
  final Setting setting;

  const EndManualRestDuration({
    super.key,
    required this.restDuration,
    required this.activePillSheet,
    required this.pillSheetGroup,
    required this.setting,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.play_arrow),
      title: Text(L.resumeTaking),
      onTap: () async {
        analytics.logEvent(name: 'end_manual_rest_duration_pressed');
        await endManualRestDuration(
          context,
          ref,
          restDuration: restDuration,
          activePillSheet: activePillSheet,
          pillSheetGroup: pillSheetGroup,
        );
      },
    );
  }
}

/// 続いている服用お休み [restDuration] を今日で終えて保存し、リマインドを登録しなおして記録画面まで戻る。
/// 保存に失敗した時は何も表示せず、画面も戻さない
Future<void> endManualRestDuration(
  BuildContext context,
  WidgetRef ref, {
  required RestDuration restDuration,
  required PillSheet activePillSheet,
  required PillSheetGroup pillSheetGroup,
}) async {
  // ref は呼び出し元の Widget のもので、保存を待つ間にその Widget が破棄されると、以後の ref.read が StateError を投げてリマインドを登録しなおせない。
  // 破棄されてもリマインドを登録しなおすため、保存を待つ前に読む
  final registerReminderLocalNotification = ref.read(
    registerReminderLocalNotificationProvider,
  );
  try {
    await ref.read(endRestDurationProvider)(
      restDuration: restDuration,
      activePillSheet: activePillSheet,
      pillSheetGroup: pillSheetGroup,
    );
    await registerReminderLocalNotification();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(L.pauseTakingPeriodEnded),
      ),
    );
  } catch (e) {
    debugPrint('endRestDuration error: $e');
  }
}
