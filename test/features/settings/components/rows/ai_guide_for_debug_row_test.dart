import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/settings/components/rows/ai_guide_for_debug_row.dart';

void main() {
  group('AIGuideForDebugRow', () {
    testWidgets('行の名前と、モデルの答えを差し替えることの説明が表示される', (WidgetTester tester) async {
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
  });
}
