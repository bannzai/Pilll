import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/sheet/sheet_close_button.dart';
import 'package:pilll/components/sheet/survey_sheet.dart';

void main() {
  group('#showSurveySheet', () {
    testWidgets('シートを出し、閉じる時に渡された値を返す', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (builderContext) {
              context = builderContext;
              return const Scaffold();
            },
          ),
        ),
      );
      final result = showSurveySheet<String>(context, sheet: const Text('理由'));
      await tester.pumpAndSettle();

      expect(find.text('理由'), findsOneWidget);

      Navigator.of(tester.element(find.text('理由'))).pop('選んだ値');
      await tester.pumpAndSettle();

      expect(await result, '選んだ値');
      expect(find.text('理由'), findsNothing);
    });
  });

  group('#SurveySheetFrame', () {
    testWidgets('閉じるボタンと中身を出す', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SurveySheetFrame(content: Text('理由')))));

      expect(find.byType(SheetCloseButton), findsOneWidget);
      expect(find.text('理由'), findsOneWidget);
    });

    testWidgets('中身が画面より高い時も、はみ出さずにスクロールできる', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SurveySheetFrame(content: SizedBox(height: 5000)))));

      expect(tester.takeException(), isNull);
      expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, greaterThan(0));
    });
  });
}
