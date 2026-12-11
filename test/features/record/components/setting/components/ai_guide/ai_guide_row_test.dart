import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/ai_guide/page.dart';
import 'package:pilll/features/record/components/setting/components/ai_guide/ai_guide_row.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/utils/analytics.dart';

import '../../../../../../helper/fake.dart';

/// 端末内の言語モデルを使えるかが [isAIGuideAvailable] の時の [AIGuideRow]
Widget buildRow({required bool isAIGuideAvailable}) {
  final pillSheetGroup = PillSheetGroup(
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
  return ProviderScope(
    overrides: [
      isAIGuideAvailableProvider.overrideWith((ref) => isAIGuideAvailable),
    ],
    child: MaterialApp(
      home: Material(
        child: AIGuideRow(
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('AIGuideRow', () {
    testWidgets('端末内の言語モデルを使えて表示言語が日本語の時は、行が表示される', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildRow(isAIGuideAvailable: true));
      await tester.pump();

      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('端末内の言語モデルを使えない時は、行が表示されない', (WidgetTester tester) async {
      await tester.pumpWidget(buildRow(isAIGuideAvailable: false));
      await tester.pump();

      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('表示言語が日本語でない時は、端末内の言語モデルを使えても行が表示されない', (
      WidgetTester tester,
    ) async {
      L = lookupAppLocalizations(const Locale('en'));
      addTearDown(() => L = lookupAppLocalizations(const Locale('ja')));

      await tester.pumpWidget(buildRow(isAIGuideAvailable: true));
      await tester.pump();

      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('文章で入力するページから戻ると、行がある画面 (設定のシート) も閉じる',
        (WidgetTester tester) async {
      final pillSheetGroup = PillSheetGroup(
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
      await tester.pumpWidget(
        ProviderScope(
          overrides: [isAIGuideAvailableProvider.overrideWith((ref) => true)],
          child: MaterialApp(
            // 設定のシートの代わりに、行を置いた画面を最初の画面の上に積む
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Material(
                          child: AIGuideRow(
                              pillSheetGroup: pillSheetGroup,
                              activePillSheet: pillSheetGroup.pillSheets[0])),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(find.byType(AIGuidePage), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      expect(find.byType(AIGuidePage, skipOffstage: false), findsNothing);
      expect(find.byType(AIGuideRow, skipOffstage: false), findsNothing);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('文章で入力するページから確定して先頭の画面まで閉じた時 (服用お休みの開始・再開) は、先頭の画面を閉じない',
        (WidgetTester tester) async {
      final pillSheetGroup = PillSheetGroup(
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
      await tester.pumpWidget(
        ProviderScope(
          overrides: [isAIGuideAvailableProvider.overrideWith((ref) => true)],
          child: MaterialApp(
            // 先頭の画面 (記録画面の代わり) の上に、行を置いた画面 (設定のシートの代わり) を積む
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Material(
                          child: AIGuideRow(
                              pillSheetGroup: pillSheetGroup,
                              activePillSheet: pillSheetGroup.pillSheets[0])),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(find.byType(AIGuidePage), findsOneWidget);

      // 服用お休みの開始・再開を確定した時の閉じ方 (showBeginManualRestDurationDialog・endManualRestDuration と同じ)
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();

      expect(find.byType(AIGuidePage, skipOffstage: false), findsNothing);
      expect(find.byType(AIGuideRow, skipOffstage: false), findsNothing);
      expect(find.byType(TextButton), findsOneWidget);
    });
  });
}
