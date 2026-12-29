import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/app_lock/app_lock_screen.dart';
import 'package:pilll/utils/analytics.dart';

import '../../helper/fake.dart';

void main() {
  group('#AppLockScreen', () {
    testWidgets('ロックしていることと、ロックを解除するボタンを出す', (tester) async {
      analytics = FakeAnalytics();
      var authenticateCallCount = 0;
      await tester.pumpWidget(
        MaterialApp(
            home: AppLockScreen(
                errorMessage: null,
                onAuthenticate: () async => authenticateCallCount += 1)),
      );

      expect(find.text('Pilllはロックされています'), findsOneWidget);
      expect(find.text('ロックを解除'), findsOneWidget);

      await tester
          .widget<PrimaryButton>(find.byType(PrimaryButton))
          .onPressed!();
      expect(authenticateCallCount, 1);
    });

    testWidgets('本人確認ができなかった理由があれば、ボタンと一緒に出す', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
            home: AppLockScreen(
                errorMessage: '端末に画面ロックが設定されていません',
                onAuthenticate: () async {})),
      );

      expect(find.text('端末に画面ロックが設定されていません'), findsOneWidget);
      expect(find.text('ロックを解除'), findsOneWidget);
    });

    testWidgets('小さい画面で文字を最大まで大きくしても、はみ出さずボタンまでスクロールできる', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(3)),
            child: child!,
          ),
          home: AppLockScreen(
            errorMessage:
                '端末に画面ロックが設定されていません。端末の設定で顔認証・指紋認証またはパスコードを設定してから、もう一度お試しください',
            onAuthenticate: () async {},
          ),
        ),
      );
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(PrimaryButton)).bottom,
          lessThanOrEqualTo(568));
    });
  });
}
