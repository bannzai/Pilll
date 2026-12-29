import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/initial_setting/premium_trial/popular_features_badge.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';

void main() {
  group('#PopularFeaturesBadge', () {
    /// 表示言語を [lang] にして、バッジを上限の無い大きさの中に描く
    Future<void> pumpBadge(WidgetTester tester, {required String lang}) async {
      final originalL = L;
      addTearDown(() => L = originalL);
      L = lookupAppLocalizations(Locale(lang));
      await tester.pumpWidget(
        const MaterialApp(
          home: Stack(children: [Positioned(left: 100, top: 100, child: PopularFeaturesBadge())]),
        ),
      );
    }

    // my は全言語で訳文が最も長い
    for (final lang in ['ja', 'ru', 'kk', 'my']) {
      testWidgets('表示言語が $lang の場合、文字の四隅がバッジの円の中に収まる', (tester) async {
        await pumpBadge(tester, lang: lang);

        final badge = tester.getRect(find.byType(PopularFeaturesBadge));
        final text = tester.getRect(find.byType(Text));
        for (final corner in [text.topLeft, text.topRight, text.bottomLeft, text.bottomRight]) {
          expect((corner - badge.center).distance, lessThanOrEqualTo(badge.height / 2));
        }
      });
    }

    testWidgets('文字が短い ja の場合、バッジの大きさは画像の原寸のまま', (tester) async {
      await pumpBadge(tester, lang: 'ja');

      expect(tester.getSize(find.byType(PopularFeaturesBadge)), const Size(60, 59));
    });

    testWidgets('文字が最も長い my の場合、バッジの幅は紹介画像の文面に重ならない 96 で止まる', (tester) async {
      await pumpBadge(tester, lang: 'my');

      expect(tester.getSize(find.byType(PopularFeaturesBadge)).width, 96);
    });
  });
}
