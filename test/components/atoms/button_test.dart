import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';

void main() {
  group('#PrimaryButton', () {
    /// [text] を出すボタンを、幅 240 の中に表示する
    Future<void> pumpPrimaryButton(WidgetTester tester, {required String text}) => tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 240,
                  child: PrimaryButton(onPressed: () async {}, text: text),
                ),
              ),
            ),
          ),
        );

    testWidgets('文言が 1 行に収まる時は、高さが 48 のまま', (tester) async {
      await pumpPrimaryButton(tester, text: '購入');

      expect(tester.getSize(find.byType(ElevatedButton)).height, 48);
    });

    testWidgets('文言が 2 行以上に折り返した時は、文言が切れない高さに伸び、各行を中央にそろえる', (tester) async {
      await pumpPrimaryButton(tester, text: '何が使えるようになるか、よくわからなかったので、もう一度説明を見たい');

      final textRect = tester.getRect(find.byType(Text));
      final buttonRect = tester.getRect(find.byType(ElevatedButton));
      expect(textRect.height, greaterThan(44));
      expect(textRect.top, greaterThanOrEqualTo(buttonRect.top));
      expect(textRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
      expect(tester.widget<Text>(find.byType(Text)).textAlign, TextAlign.center);
      expect(tester.takeException(), isNull);
    });
  });

  group('#AppOutlinedButton', () {
    testWidgets('文言が 2 行以上に折り返しても、各行を中央にそろえる', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: AppOutlinedButton(onPressed: () async {}, text: '何が使えるようになるか、よくわからなかった'),
              ),
            ),
          ),
        ),
      );

      expect(tester.widget<Text>(find.byType(Text)).textAlign, TextAlign.center);
      expect(tester.takeException(), isNull);
    });
  });
}
