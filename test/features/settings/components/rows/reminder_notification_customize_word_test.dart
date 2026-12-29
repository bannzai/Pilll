import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/settings/components/rows/reminder_notification_customize_word.dart';
import 'package:pilll/l10n/app_localizations.dart';

void main() {
  group('#ReminderNotificationCustomizeWord', () {
    /// 表示言語を [lang] にして、幅 402 の画面に行を描く
    Future<void> pumpRow(WidgetTester tester, {required String lang, required bool isPremium}) async {
      final originalL = L;
      addTearDown(() => L = originalL);
      L = lookupAppLocalizations(Locale(lang));
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: ReminderNotificationCustomizeWord(
                setting: const Setting(
                  pillNumberForFromMenstruation: 0,
                  durationMenstruation: 0,
                  isOnReminder: true,
                  timezoneDatabaseName: 'Asia/Tokyo',
                ),
                isTrial: false,
                isPremium: isPremium,
                trialDeadlineDate: null,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('表示言語が te で無料ユーザーの場合、文言が折り返し、Premium バッジが行の中に収まる', (tester) async {
      await pumpRow(tester, lang: 'te', isPremium: false);

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(PremiumBadge)).right, lessThanOrEqualTo(402 - 16));
    });

    testWidgets('表示言語が te でプレミアムユーザーの場合、Premium バッジは無く、文言が行の中に収まる', (tester) async {
      await pumpRow(tester, lang: 'te', isPremium: true);

      expect(tester.takeException(), isNull);
      expect(find.byType(PremiumBadge), findsNothing);
    });
  });
}
