import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';

void main() {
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
