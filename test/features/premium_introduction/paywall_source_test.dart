import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';

void main() {
  group('#PaywallSourceFunction', () {
    test('全 PaywallSource の value が Firebase Analytics の40字制限内', () {
      for (final source in PaywallSource.values) {
        expect(source.value.length, lessThanOrEqualTo(40),
            reason: source.value);
      }
    });

    test('代表値の value が期待通り', () {
      expect(PaywallSource.appLaunch.value, 'app_launch');
      expect(PaywallSource.settingsPremiumIntroductionRow.value,
          'settings_premium_introduction_row');
      expect(PaywallSource.settingsAlarmKitRow.value, 'settings_alarm_kit_row');
      expect(PaywallSource.settingsPartnerLineNotificationRow.value,
          'settings_partner_line_notification_row');
      expect(PaywallSource.featureAppealAlarmKit.value,
          'feature_appeal_alarm_kit');
      expect(PaywallSource.specialOfferingBar2.value, 'special_offering_bar2');
      expect(PaywallSource.endedPillSheetDialogHistory.value,
          'ended_pill_sheet_dialog_history');
      expect(PaywallSource.endedPillSheetDialogSummary.value,
          'ended_pill_sheet_dialog_summary');
      expect(PaywallSource.onboarding.value, 'onboarding');
    });
  });
}
