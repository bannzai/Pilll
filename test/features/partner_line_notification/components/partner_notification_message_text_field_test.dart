import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/partner_line_notification/components/partner_notification_message_text_field.dart';

void main() {
  /// message の文面で PartnerNotificationMessageTextField を表示する Widget を返す
  Widget subject({required String message}) {
    return MaterialApp(
      home: Material(
        child: PartnerNotificationMessageTextField(
          message: ValueNotifier(message),
          textFieldController: TextEditingController(text: message),
          focusNode: FocusNode(),
          submit: () {},
        ),
      ),
    );
  }

  group('#TextField', () {
    testWidgets('入力できる文字数の上限は 100 文字', (tester) async {
      await tester.pumpWidget(subject(message: 'のんでね'));

      expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 100);
    });
  });

  group('#Text', () {
    testWidgets('文面の文字数と上限を表示する', (tester) async {
      await tester.pumpWidget(subject(message: 'のんでね'));

      expect(find.text('4/100'), findsOneWidget);
    });

    testWidgets('絵文字は 1 文字として数える', (tester) async {
      await tester.pumpWidget(subject(message: '💊👨‍👩‍👧'));

      expect(find.text('2/100'), findsOneWidget);
    });

    testWidgets('文面が空白だけなら、説明の文を赤字で表示する', (tester) async {
      await tester.pumpWidget(subject(message: ' '));

      expect(
          tester
              .widgetList<Text>(find.descendant(
                  of: find.byType(TextField), matching: find.byType(Text)))
              .where((text) => text.style?.color == TextColor.danger)
              .length,
          1);
    });

    testWidgets('文面が 1 文字以上なら、赤字の文を表示しない', (tester) async {
      await tester.pumpWidget(subject(message: 'あ'));

      expect(
          tester
              .widgetList<Text>(find.descendant(
                  of: find.byType(TextField), matching: find.byType(Text)))
              .where((text) => text.style?.color == TextColor.danger)
              .length,
          0);
    });
  });
}
