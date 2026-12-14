import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/ai_guide/page.dart';
import 'package:pilll/features/settings/components/rows/ai_guide_for_debug_row.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';

import '../../../../helper/fake.dart';
import '../../../../helper/ignore_render_flex_overflow.dart';
import '../../../../helper/mock.mocks.dart';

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

/// [AIGuideForDebugRow] を表示し、行を押してモデルの答えを選ぶダイアログを開いた後の画面にする
Future<void> openAnswerDialog(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final pillSheetGroup = buildPillSheetGroup();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        changePillNumberProvider.overrideWith((ref) => FakeChangePillNumber()),
        registerReminderLocalNotificationProvider.overrideWith(
          (ref) => FakeRegisterReminderLocalNotification(),
        ),
      ],
      child: MaterialApp(
        home: Material(
          child: AIGuideForDebugRow(
            pillSheetGroup: pillSheetGroup,
            activePillSheet: pillSheetGroup.pillSheets[0],
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(ListTile));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('AIGuideForDebugRow', () {
    testWidgets('行の名前と、モデルの答えを差し替えることの説明が表示される', (WidgetTester tester) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Material(
              child: AIGuideForDebugRow(
                pillSheetGroup: pillSheetGroup,
                activePillSheet: pillSheetGroup.pillSheets[0],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('文章で入力する (AIガイド)'), findsOneWidget);
      expect(find.text('モデルの答えを固定の値に差し替えて確認'), findsOneWidget);
    });

    testWidgets('行を押すと、答えの選択のダイアログに 7 つの答えが並ぶ', (WidgetTester tester) async {
      await openAnswerDialog(tester);

      expect(find.byType(SimpleDialog), findsOneWidget);
      expect(find.byType(SimpleDialogOption), findsNWidgets(7));
      expect(find.text('今日飲むピル番号の変更 (15番)'), findsOneWidget);
      expect(find.text('対応していない操作'), findsOneWidget);
    });

    testWidgets('答えを選ぶと入力ページを開き、読み取るボタンを押すと選んだ答えが使われる', (
      WidgetTester tester,
    ) async {
      await openAnswerDialog(tester);
      await tester.tap(find.text('今日飲むピル番号の変更 (15番)'));
      await tester.pumpAndSettle();

      expect(find.byType(AIGuidePage), findsOneWidget);

      await tester.enterText(find.byType(TextField), '文章');
      await tester.pump();
      await runIgnoringRenderFlexOverflow(() async {
        await tester.tap(find.byType(PrimaryButton));
        // 番号の変更ページのピルの印が止まらないアニメーションを持つため、pumpAndSettle ではなく遷移 (300ms) が終わる 1 秒だけ進める
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      });

      // 端末内の言語モデルの代わりに、選んだ「15番への変更」の答えで番号の変更ページが開く
      expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);
    });

    testWidgets('答えを選ばずにダイアログを閉じると、入力ページを開かない', (WidgetTester tester) async {
      await openAnswerDialog(tester);
      // ダイアログの外を押して閉じる
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byType(SimpleDialog), findsNothing);
      expect(find.byType(AIGuidePage), findsNothing);
      expect(find.byType(AIGuideForDebugRow), findsOneWidget);
    });
  });
}
