import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';

import '../../../helper/mock.mocks.dart';
import '../../../helper/supported_device.dart';

/// 表示の確認だけで保存は行わないため、呼ばれない前提の差し替え
class _FakeChangePillNumber extends Fake implements ChangePillNumber {}

/// 表示の確認だけで通知の登録は行わないため、呼ばれない前提の差し替え
class _FakeRegisterReminderLocalNotification extends Fake
    implements RegisterReminderLocalNotification {}

/// 2020-09-01 に始まる 28 錠のピルシート 2 枚で、[initialSelectedPill] を渡して開いた [SettingTodayPillNumberPage]
Widget buildPage({
  required ({
    int pillSheetPageIndex,
    int pillNumberInPillSheet
  })? initialSelectedPill,
}) {
  final pillSheetGroup = PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id_1', 'pill_sheet_id_2'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id_1',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: DateTime.parse('2020-09-18'),
        createdAt: DateTime.parse('2020-09-01'),
      ),
      PillSheet.v1(
        id: 'pill_sheet_id_2',
        groupIndex: 1,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-29'),
        lastTakenDate: null,
        createdAt: DateTime.parse('2020-09-01'),
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
  return ProviderScope(
    overrides: [
      changePillNumberProvider.overrideWith((ref) => _FakeChangePillNumber()),
      registerReminderLocalNotificationProvider.overrideWith(
        (ref) => _FakeRegisterReminderLocalNotification(),
      ),
    ],
    child: MaterialApp(
      home: SettingTodayPillNumberPage(
        pillSheetGroup: pillSheetGroup,
        activePillSheet: pillSheetGroup.pillSheets[0],
        initialSelectedPill: initialSelectedPill,
      ),
    ),
  );
}

/// 画面に出ているピルシートごとの、選択済みのピル番号 (選択が無いピルシートは null)。ピルシートの並び順
List<int?> selectedPillNumbers(WidgetTester tester) => tester
    .widgetList<SettingPillSheetView>(find.byType(SettingPillSheetView))
    .map((view) => view.selectedPillNumberIntoPillSheet)
    .toList();

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('SettingTodayPillNumberPage', () {
    group('選択済みのピル', () {
      testWidgets(
        'initialSelectedPill が null の時は、今日飲むピル (1 枚目の 19 番) が選択済みになる',
        (WidgetTester tester) async {
          // テスト用のフォントは実機のフォントより大きくピルシートの枠からはみ出すため、既存のピルシートのテストと同じ文字の倍率にする。
          // 高さは、2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
          tester.view.physicalSize = const Size(750, 4000);
          addTearDown(tester.view.reset);
          addTearDown(tester.view.platformDispatcher.clearAllTestValues);

          await tester.pumpWidget(buildPage(initialSelectedPill: null));
          await tester.pump();

          expect(selectedPillNumbers(tester), [19, null]);
        },
      );

      testWidgets(
        'initialSelectedPill が 1 枚目の 5 番の時は、今日飲むピルではなく 1 枚目の 5 番が選択済みになる',
        (WidgetTester tester) async {
          // テスト用のフォントは実機のフォントより大きくピルシートの枠からはみ出すため、既存のピルシートのテストと同じ文字の倍率にする。
          // 高さは、2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
          tester.view.physicalSize = const Size(750, 4000);
          addTearDown(tester.view.reset);
          addTearDown(tester.view.platformDispatcher.clearAllTestValues);

          await tester.pumpWidget(
            buildPage(
              initialSelectedPill: (
                pillSheetPageIndex: 0,
                pillNumberInPillSheet: 5,
              ),
            ),
          );
          await tester.pump();

          expect(selectedPillNumbers(tester), [5, null]);
        },
      );

      testWidgets(
        'initialSelectedPill が 2 枚目の 3 番の時は、1 枚目の選択が無くなり 2 枚目の 3 番が選択済みになる',
        (WidgetTester tester) async {
          // テスト用のフォントは実機のフォントより大きくピルシートの枠からはみ出すため、既存のピルシートのテストと同じ文字の倍率にする。
          // 高さは、2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
          tester.view.physicalSize = const Size(750, 4000);
          addTearDown(tester.view.reset);
          addTearDown(tester.view.platformDispatcher.clearAllTestValues);

          await tester.pumpWidget(
            buildPage(
              initialSelectedPill: (
                pillSheetPageIndex: 1,
                pillNumberInPillSheet: 3,
              ),
            ),
          );
          await tester.pump();

          expect(selectedPillNumbers(tester), [null, 3]);
        },
      );
    });
  });
}
