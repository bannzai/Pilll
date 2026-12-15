import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/partner_line_notification/components/partner_notification_time_row.dart';
import 'package:pilll/provider/setting.dart';

import '../../../helper/mock.mocks.dart';

void main() {
  /// partnerNotificationTime を指定した Setting で PartnerNotificationTimeRow を表示する Widget を返す。
  /// リマインダーは 20:15 の 1 つ
  Widget subject({required ReminderTime? partnerNotificationTime}) {
    return ProviderScope(
      overrides: [setSettingProvider.overrideWith((ref) => MockSetSetting())],
      child: MaterialApp(
        home: Material(
          child: PartnerNotificationTimeRow(
            setting: Setting(
              pillNumberForFromMenstruation: 22,
              durationMenstruation: 4,
              isOnReminder: true,
              timezoneDatabaseName: null,
              reminderTimes: const [ReminderTime(hour: 20, minute: 15)],
              partnerNotificationTime: partnerNotificationTime,
              partnerNotificationMessage: null,
            ),
          ),
        ),
      ),
    );
  }

  group('#Text', () {
    testWidgets('知らせる時刻を保存済みなら、その時刻を表示する', (tester) async {
      await tester.pumpWidget(subject(
          partnerNotificationTime: const ReminderTime(hour: 9, minute: 5)));

      expect(find.text('09:05'), findsOneWidget);
      expect(find.text('21:15'), findsNothing);
    });

    testWidgets('知らせる時刻が未保存なら、最も遅いリマインダーの 1 時間後を表示する', (tester) async {
      await tester.pumpWidget(subject(partnerNotificationTime: null));

      expect(find.text('21:15'), findsOneWidget);
    });
  });
}
