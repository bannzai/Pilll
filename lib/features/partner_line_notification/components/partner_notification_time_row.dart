import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/picker/time_picker.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// パートナーの LINE へ知らせる時刻を表示し、タップで時刻を選び直して保存する行。
/// まだ時刻を保存していない時は Setting.defaultPartnerNotificationTime を表示する。
/// 選べる時刻に上限は置かない。23:51〜23:59 を選んだ時は、サーバーがその日の最後の判定 (23:50) で送る。
class PartnerNotificationTimeRow extends HookConsumerWidget {
  /// 表示と保存の元にする、ユーザーの現在の設定
  final Setting setting;

  const PartnerNotificationTimeRow({super.key, required this.setting});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setSetting = ref.watch(setSettingProvider);
    final partnerNotificationTime = setting.partnerNotificationTime ?? setting.defaultPartnerNotificationTime;

    return ListTile(
      title: Text(
        L.partnerLineNotificationTime,
        style: const TextStyle(
          fontFamily: FontFamily.roboto,
          fontWeight: FontWeight.w300,
          fontSize: 16,
        ),
      ),
      subtitle: Text(L.partnerLineNotificationTimeDescription),
      trailing: Text(
        DateTimeFormatter.militaryTime(partnerNotificationTime.dateTime()),
        style: const TextStyle(
          fontFamily: FontFamily.roboto,
          fontWeight: FontWeight.w400,
          fontSize: 16,
        ),
      ),
      onTap: () {
        analytics.logEvent(name: 'did_select_partner_notification_time');
        showModalBottomSheet(
          context: context,
          builder: (BuildContext sheetContext) {
            return TimePicker(
              initialDateTime: partnerNotificationTime.dateTime(),
              done: (dateTime) {
                analytics.logEvent(name: 'edited_partner_notification_time');
                unawaited(
                  setSetting(
                    setting.copyWith(
                      partnerNotificationTime: ReminderTime(
                        hour: dateTime.hour,
                        minute: dateTime.minute,
                      ),
                    ),
                  ).catchError((error) {
                    // 保存はシートを閉じた後に失敗し得るため、閉じたシートではなく行の context でエラーを出す
                    if (context.mounted) showErrorAlert(context, error);
                  }),
                );
                Navigator.pop(sheetContext);
              },
            );
          },
        );
      },
    );
  }
}
