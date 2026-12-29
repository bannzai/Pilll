import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/molecules/premium_badge.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/settings/components/rows/critical_alert.dart';
import 'package:pilll/l10n/app_localizations.dart';

void main() {
  group('#CriticalAlert', () {
    /// 表示言語を [lang] にして、幅 [width] の画面に行を描く
    ///
    /// [width] の既定値 390 と高さ 844 は、iPhone 14 の画面の大きさ。はみ出しが見つかった幅で、基準画像を撮る画面とも同じ
    Future<void> pumpRow(WidgetTester tester, {required String lang, required bool isPremium, double width = 390}) async {
      final originalL = L;
      addTearDown(() => L = originalL);
      L = lookupAppLocalizations(Locale(lang));
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: CriticalAlert(
                setting: const Setting(
                  pillNumberForFromMenstruation: 0,
                  durationMenstruation: 0,
                  isOnReminder: true,
                  timezoneDatabaseName: 'Asia/Tokyo',
                ),
                isTrial: false,
                isPremium: isPremium,
              ),
            ),
          ),
        ),
      );
    }

    for (final (lang, name) in [('de', 'Benachrichtigungen auch im Lautlosmodus'), ('ru', 'Уведомления даже в беззвучном режиме')]) {
      testWidgets('表示言語が $lang で無料ユーザーの場合、行の名前が折り返し、Premium バッジが行の中に収まる', (tester) async {
        await pumpRow(tester, lang: lang, isPremium: false);

        expect(tester.takeException(), isNull);
        // 文字の大きさ 16 の 1 行より高いことで、折り返しを確かめる
        expect(tester.getSize(find.text(name)).height, greaterThan(16 * 1.5));
        // 行の右の余白は 6
        expect(tester.getRect(find.byType(PremiumBadge)).right, lessThanOrEqualTo(390 - 6));
      });
    }

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('表示言語が $locale で無料ユーザーの場合、iPhone で最も狭い幅 320 の画面でも Premium バッジが行の中に収まる', (tester) async {
        await pumpRow(tester, lang: locale.languageCode, isPremium: false, width: 320);

        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.byType(PremiumBadge)).right, lessThanOrEqualTo(320 - 6));
      });
    }

    testWidgets('表示言語が ja で無料ユーザーの場合、行の名前は 1 行のままで、Premium バッジが名前の 8 右に並ぶ', (tester) async {
      await pumpRow(tester, lang: 'ja', isPremium: false);

      final nameRect = tester.getRect(find.text('マナーモードでも通知設定'));
      expect(tester.takeException(), isNull);
      expect(nameRect.height, lessThan(16 * 1.5 + 1));
      expect(tester.getRect(find.byType(PremiumBadge)).left, nameRect.right + 8);
    });

    testWidgets('表示言語が de でプレミアムユーザーの場合、Premium バッジは無く、行の名前が行の中に収まる', (tester) async {
      await pumpRow(tester, lang: 'de', isPremium: true);

      expect(tester.takeException(), isNull);
      expect(find.byType(PremiumBadge), findsNothing);
      expect(tester.getRect(find.text('Benachrichtigungen auch im Lautlosmodus')).right, lessThanOrEqualTo(390 - 6));
    });
  });
}
