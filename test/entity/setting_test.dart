import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/setting.codegen.dart';

void main() {
  /// reminderTimes だけを指定した Setting を返す
  Setting settingOf({required List<ReminderTime> reminderTimes}) {
    return Setting(
      pillNumberForFromMenstruation: 22,
      durationMenstruation: 4,
      isOnReminder: true,
      timezoneDatabaseName: null,
      partnerNotificationTime: null,
      partnerNotificationMessage: null,
      reminderTimes: reminderTimes,
    );
  }

  group('#defaultPartnerNotificationTime', () {
    test('通知時刻が 1 つなら、その 1 時間後', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 21, minute: 30)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 22, minute: 30));
    });

    test('通知時刻が複数なら、最も遅い時刻の 1 時間後', () {
      expect(
          settingOf(reminderTimes: [
            const ReminderTime(hour: 20, minute: 0),
            const ReminderTime(hour: 21, minute: 10),
            const ReminderTime(hour: 7, minute: 50),
          ]).defaultPartnerNotificationTime,
          const ReminderTime(hour: 22, minute: 10));
    });

    test('同じ時の通知時刻は、分が遅い方の 1 時間後', () {
      expect(
          settingOf(reminderTimes: [
            const ReminderTime(hour: 21, minute: 40),
            const ReminderTime(hour: 21, minute: 10),
          ]).defaultPartnerNotificationTime,
          const ReminderTime(hour: 22, minute: 40));
    });

    test('最も遅い通知時刻が 22:59 なら 23:59 (1 時間後が同じ日に収まる最後)', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 22, minute: 59)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 59));
    });

    test('最も遅い通知時刻が 23:00 なら、1 時間後が翌日になるので 23:50', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 23, minute: 0)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 50));
    });

    test('最も遅い通知時刻が 23:50 でも 23:50', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 23, minute: 50)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 50));
    });

    test('通知時刻が 0:00 なら 1:00', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 0, minute: 0)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 1, minute: 0));
    });

    test('通知時刻が無ければ 22:00', () {
      expect(settingOf(reminderTimes: []).defaultPartnerNotificationTime,
          const ReminderTime(hour: 22, minute: 0));
    });
  });
}
