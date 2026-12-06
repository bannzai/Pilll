import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/setting/components/ai_guide/ai_guide_row.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/native/ai_guide.dart';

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
  group('AIGuideRow', () {
    testWidgets('端末内の言語モデルを使えて表示言語が日本語の時は、行が表示される', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildRow(isAIGuideAvailable: true));
      await tester.pump();

      expect(find.byType(ListTile), findsOneWidget);
      expect(find.text(L.aiGuideTitle), findsOneWidget);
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
  });
}
