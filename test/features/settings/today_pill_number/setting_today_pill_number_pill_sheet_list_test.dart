import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/settings/today_pill_number/setting_today_pill_number_pill_sheet_list.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/environment.dart';

import '../../../helper/mock.mocks.dart';
import '../../../helper/pump_ignoring_overflow.dart';
import '../../../helper/setting_pill_sheet.dart';

void main() {
  setUp(() {
    Environment.isTest = true;
    analytics = MockAnalytics();
  });

  // 21 錠 (3 行) と 28 錠 (4 行) のピルシートを、連番の始まりを 10 にして描く。2 枚目の 3 番が選択中
  Future<void> pumpPillSheetList(WidgetTester tester, {required Function(int pageIndex, int pillNumberInPillSheet) markSelected}) async {
    await pumpIgnoringOverflow(
      tester,
      size: const Size(375, 667),
      screen: ProviderScope(
        child: SettingTodayPillNumberPillSheetList(
          pillSheetTypes: const [PillSheetType.pillsheet_21_0, PillSheetType.pillsheet_28_0],
          selectedTodayPillNumberIntoPillSheet: (pageIndex) => pageIndex == 1 ? 3 : null,
          markSelected: markSelected,
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
        ),
      ),
    );
  }

  group('#SettingTodayPillNumberPillSheetList', () {
    testWidgets('行数の違うピルシートが並ぶ時は、行数が多い 4 行のピルシートの高さになる', (tester) async {
      await pumpPillSheetList(tester, markSelected: (_, __) {});

      // 1 行 49.5 が 4 行と、上下の余白 24 ずつ
      expect(tester.getSize(find.byType(PageView)).height, 246);
    });

    testWidgets('ピルシートを渡した順に並べ、2 枚目の番号は 1 枚目の続きになる', (tester) async {
      await pumpPillSheetList(tester, markSelected: (_, __) {});

      expect(settingPillSheetPillNumberTexts(tester, pageIndex: 0), [for (var number = 10; number <= 30; number++) '$number']);
      expect(settingPillSheetPillNumberTexts(tester, pageIndex: 1), [for (var number = 31; number <= 58; number++) '$number']);
    });

    testWidgets('選択中の印は、2 枚目の 3 番にだけ付く', (tester) async {
      await pumpPillSheetList(tester, markSelected: (_, __) {});

      expect(settingPillSheetSelectedPillNumbers(tester, pageIndex: 0), isEmpty);
      expect(settingPillSheetSelectedPillNumbers(tester, pageIndex: 1), [3]);
    });

    for (final (pageIndex, pillNumberInPillSheet) in [(0, 1), (0, 21), (1, 1), (1, 28)]) {
      testWidgets('${pageIndex + 1} 枚目の $pillNumberInPillSheet 番を選ぶと、ページとピルシートの中の番号を markSelected と analytics に 1 回渡す', (tester) async {
        final selectedPills = <(int, int)>[];
        await pumpPillSheetList(tester, markSelected: (pageIndex, pillNumberInPillSheet) => selectedPills.add((pageIndex, pillNumberInPillSheet)));

        settingPillSheetPills(tester, pageIndex: pageIndex)[pillNumberInPillSheet - 1].onTap();

        expect(selectedPills, [(pageIndex, pillNumberInPillSheet)]);
        verify(
          analytics.logEvent(name: 'selected_today_number_setting', parameters: {'pill_number': pillNumberInPillSheet, 'page': pageIndex}),
        ).called(1);
      });
    }
  });
}
