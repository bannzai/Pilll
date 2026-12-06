import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/ai_guide/page.dart';

/// 2020-09-18 まで服用済みの 28 錠のピルシート 1 枚のピルシートグループ
PillSheetGroup buildPillSheetGroup() {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: DateTime.parse('2020-09-18'),
        createdAt: DateTime.parse('2020-09-01'),
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
}

void main() {
  group('AIGuidePage', () {
    testWidgets('開いた直後は、入力欄が理由の表示なしで出て、入力欄が空のため読み取るボタンは押せない', (
      WidgetTester tester,
    ) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.errorText,
        isNull,
      );
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
    });

    testWidgets('入力欄に文章がある時は、読み取るボタンを押せる', (WidgetTester tester) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '今日は15番にして');
      await tester.pump();

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('入力欄が空白だけの時は、読み取るボタンは押せない', (WidgetTester tester) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '  \n ');
      await tester.pump();

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
    });
  });

  group('AIGuideResumeTakingConfirmDialog', () {
    testWidgets('確認のダイアログに、キャンセルと服用再開の 2 つのボタンが表示される', (
      WidgetTester tester,
    ) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuideResumeTakingConfirmDialog(
              restDuration: RestDuration(
                id: 'rest_duration_id',
                beginDate: DateTime.parse('2020-09-19'),
                createdDate: DateTime.parse('2020-09-19'),
              ),
              activePillSheet: pillSheetGroup.pillSheets[0],
              pillSheetGroup: pillSheetGroup,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(AlertButton), findsNWidgets(2));
    });
  });
}
