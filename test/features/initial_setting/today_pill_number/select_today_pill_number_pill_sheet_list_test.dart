import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/features/initial_setting/today_pill_number/select_today_pill_number_pill_sheet_list.dart';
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

  // 21 錠 (3 行) と 28 錠 (4 行) のピルシートを選び、2 枚目の 3 番を今日飲むピルにした初期設定の状態を描き、その状態を持つ store を返す
  Future<InitialSettingStateNotifier> pumpPillSheetList(WidgetTester tester) async {
    final store = InitialSettingStateNotifier(
      MockEndInitialSetting(),
      MockBatchFactory(),
      MockBatchSetSetting(),
      MockBatchSetPillSheetModifiedHistory(),
      MockBatchSetPillSheetGroup(),
      RemoteConfigParameter(),
      MockRegisterReminderLocalNotificationRunner(),
      () async => null,
      ({required bool isYazFlex}) async {},
      DateTime.parse('2022-03-02'),
    );
    addTearDown(store.dispose);
    store.addPillSheetType(PillSheetType.pillsheet_21_0);
    store.addPillSheetType(PillSheetType.pillsheet_28_0);
    store.setTodayPillNumber(pageIndex: 1, pillNumberInPillSheet: 3);
    await pumpIgnoringOverflow(
      tester,
      size: const Size(375, 667),
      screen: ProviderScope(
        child: SelectTodayPillNumberPillSheetList(state: store.debugState, store: store),
      ),
    );
    return store;
  }

  group('#SelectTodayPillNumberPillSheetList', () {
    testWidgets('行数の違うピルシートが並ぶ時は、行数が多い 4 行のピルシートの高さになる', (tester) async {
      await pumpPillSheetList(tester);

      // 1 行 49.5 が 4 行と、上下の余白 24 ずつ
      expect(tester.getSize(find.byType(PageView)).height, 246);
    });

    testWidgets('ピルシートを選んだ順に並べ、番号はどのピルシートも 1 から始まる', (tester) async {
      await pumpPillSheetList(tester);

      expect(settingPillSheetPillNumberTexts(tester, pageIndex: 0), [for (var number = 1; number <= 21; number++) '$number']);
      expect(settingPillSheetPillNumberTexts(tester, pageIndex: 1), [for (var number = 1; number <= 28; number++) '$number']);
    });

    testWidgets('選択中の印は、今日飲むピルに選んだ 2 枚目の 3 番にだけ付く', (tester) async {
      await pumpPillSheetList(tester);

      expect(settingPillSheetSelectedPillNumbers(tester, pageIndex: 0), isEmpty);
      expect(settingPillSheetSelectedPillNumbers(tester, pageIndex: 1), [3]);
    });

    for (final (pageIndex, pillNumberInPillSheet) in [(0, 1), (0, 21), (1, 1), (1, 28)]) {
      testWidgets('${pageIndex + 1} 枚目の $pillNumberInPillSheet 番を選ぶと、store の今日飲むピルがその番号になり、analytics に 1 回送る', (tester) async {
        final store = await pumpPillSheetList(tester);

        settingPillSheetPills(tester, pageIndex: pageIndex)[pillNumberInPillSheet - 1].onTap();

        expect(store.debugState.todayPillNumber, InitialSettingTodayPillNumber(pageIndex: pageIndex, pillNumberInPillSheet: pillNumberInPillSheet));
        verify(
          analytics.logEvent(name: 'selected_today_number_initial_setting', parameters: {'pill_number': pillNumberInPillSheet, 'page': pageIndex}),
        ).called(1);
      });
    }
  });
}
