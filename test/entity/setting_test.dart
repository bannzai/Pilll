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

    test('最も遅い通知時刻が 22:50 なら 23:50 (1 時間後がその日の最後の判定に間に合う最後)', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 22, minute: 50)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 50));
    });

    test('最も遅い通知時刻が 22:51 なら、1 時間後が最後の判定より後になるので 23:50', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 22, minute: 51)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 50));
    });

    test('最も遅い通知時刻が 22:59 でも 23:50', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 22, minute: 59)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 50));
    });

    test('最も遅い通知時刻が 22:49 なら 23:49', () {
      expect(
          settingOf(reminderTimes: [const ReminderTime(hour: 22, minute: 49)])
              .defaultPartnerNotificationTime,
          const ReminderTime(hour: 23, minute: 49));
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

    test('通知時刻が無ければ 21:00', () {
      expect(settingOf(reminderTimes: []).defaultPartnerNotificationTime,
          const ReminderTime(hour: 21, minute: 0));
    });
  });

  group('#preparedForPartnerInvite', () {
    final setting =
        settingOf(reminderTimes: [const ReminderTime(hour: 21, minute: 30)]);

    test('知らせる時刻が未保存なら、初期値 (最も遅い通知時刻の 1 時間後) を入れる', () {
      expect(
          setting
              .preparedForPartnerInvite(
                  message: 'のんでね', defaultMessage: '初期の文面')
              .partnerNotificationTime,
          const ReminderTime(hour: 22, minute: 30));
    });

    test('知らせる時刻が保存済みなら、その時刻を変えない', () {
      expect(
          setting
              .copyWith(
                  partnerNotificationTime:
                      const ReminderTime(hour: 9, minute: 5))
              .preparedForPartnerInvite(
                  message: 'のんでね', defaultMessage: '初期の文面')
              .partnerNotificationTime,
          const ReminderTime(hour: 9, minute: 5));
    });

    test('文面は入力された文をそのまま入れる (前後の空白も変えない)', () {
      expect(
          setting
              .preparedForPartnerInvite(
                  message: ' のんでね ', defaultMessage: '初期の文面')
              .partnerNotificationMessage,
          ' のんでね ');
    });

    test('文面が空なら、初期の文面を入れる', () {
      expect(
          setting
              .preparedForPartnerInvite(message: '', defaultMessage: '初期の文面')
              .partnerNotificationMessage,
          '初期の文面');
    });

    test('文面が空白と改行だけなら、初期の文面を入れる', () {
      expect(
          setting
              .preparedForPartnerInvite(
                  message: ' \n\t', defaultMessage: '初期の文面')
              .partnerNotificationMessage,
          '初期の文面');
    });

    test('ほかの設定 (通知時刻) は変えない', () {
      expect(
          setting
              .preparedForPartnerInvite(
                  message: 'のんでね', defaultMessage: '初期の文面')
              .reminderTimes,
          [const ReminderTime(hour: 21, minute: 30)]);
    });
  });
}
