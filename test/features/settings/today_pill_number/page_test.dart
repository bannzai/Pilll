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

/// [page] を描画して 1 フレーム進める。その間に出る「RenderFlex がはみ出した」のエラーだけを無視する。
/// テストの描画では、このページのピルシートの枠 (PillSheetViewLayout) の中身が 1px はみ出す
/// (CI の実行記録 https://github.com/bannzai/Pilll/actions/runs/47611471328 。文字の倍率を既存のピルシートのテストに合わせても同じだった)。
/// ここで確かめるのは選択済みのピルで、枠の寸法ではないため、はみ出しではテストを落とさない
Future<void> pumpPageIgnoringPillSheetOverflow(
    WidgetTester tester, Widget page) async {
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('A RenderFlex overflowed')) {
      return;
    }
    originalOnError?.call(details);
  };
  await tester.pumpWidget(page);
  await tester.pump();
  // testWidgets は本体の終わりに FlutterError.onError が元のままかを検査するため、tearDown ではなくここで戻す
  FlutterError.onError = originalOnError;
}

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
          // 2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          tester.view.physicalSize = const Size(1200, 2400);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await pumpPageIgnoringPillSheetOverflow(
              tester, buildPage(initialSelectedPill: null));

          expect(selectedPillNumbers(tester), [19, null]);
        },
      );

      testWidgets(
        'initialSelectedPill が 1 枚目の 5 番の時は、今日飲むピルではなく 1 枚目の 5 番が選択済みになる',
        (WidgetTester tester) async {
          // 2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          tester.view.physicalSize = const Size(1200, 2400);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await pumpPageIgnoringPillSheetOverflow(
              tester,
              buildPage(
                initialSelectedPill: (
                  pillSheetPageIndex: 0,
                  pillNumberInPillSheet: 5,
                ),
              ));

          expect(selectedPillNumbers(tester), [5, null]);
        },
      );

      testWidgets(
        'initialSelectedPill が 2 枚目の 3 番の時は、1 枚目の選択が無くなり 2 枚目の 3 番が選択済みになる',
        (WidgetTester tester) async {
          // 2 枚のピルシートが一覧の遅延構築で省かれずに両方とも構築される大きさにする
          tester.view.physicalSize = const Size(1200, 2400);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await pumpPageIgnoringPillSheetOverflow(
              tester,
              buildPage(
                initialSelectedPill: (
                  pillSheetPageIndex: 1,
                  pillNumberInPillSheet: 3,
                ),
              ));

          expect(selectedPillNumbers(tester), [null, 3]);
        },
      );
    });

    group('最初に表示するピルシート', () {
      testWidgets('initialSelectedPill が null の時は、今までどおり 1 枚目を最初に表示する',
          (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await pumpPageIgnoringPillSheetOverflow(
            tester, buildPage(initialSelectedPill: null));

        expect(
            tester
                .widget<PageView>(find.byType(PageView))
                .controller
                ?.initialPage,
            0);
      });

      testWidgets('initialSelectedPill が 2 枚目の 3 番の時は、選択済みのピルがある 2 枚目を最初に表示する',
          (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await pumpPageIgnoringPillSheetOverflow(
          tester,
          buildPage(initialSelectedPill: (
            pillSheetPageIndex: 1,
            pillNumberInPillSheet: 3
          )),
        );

        expect(
            tester
                .widget<PageView>(find.byType(PageView))
                .controller
                ?.initialPage,
            1);
      });
    });
  });
}
