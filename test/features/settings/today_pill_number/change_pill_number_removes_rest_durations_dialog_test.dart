import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/features/settings/today_pill_number/change_pill_number_removes_rest_durations_dialog.dart';

void main() {
  group("#ChangePillNumberRemovesRestDurationsDialog", () {
    testWidgets("見出しと本文、キャンセルと「消して変更する」の 2 つのボタンが表示される",
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ChangePillNumberRemovesRestDurationsDialog()),
        ),
      );

      expect(find.byType(AlertDialog), findsOneWidget);
      // 見出しと本文の 2 つに、2 つのボタンの文言を合わせた 4 つ
      expect(find.byType(Text), findsNWidgets(4));
      expect(find.byType(AlertButton), findsNWidgets(2));
    });
  });
}
