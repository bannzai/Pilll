import 'package:pilll/components/organisms/pill_mark/pill_mark_with_number_layout.dart';
import 'package:pilll/components/organisms/pill_mark/pill_marks.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/supported_device.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
  });
  group("for check appearance pill mark types", () {
    testWidgets('pill sheet types has rest duration', (
      WidgetTester tester,
    ) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

      const pillSheetType = PillSheetType.pillsheet_21;
      final widget = SettingPillSheetView(
        pageIndex: 0,
        appearanceMode: PillSheetAppearanceMode.number,
        pillSheetTypes: const [pillSheetType],
        displayNumberSetting: null,
        selectedPillNumberIntoPillSheet: null,
        markSelected: (p, i) => {},
      );
      await tester.pumpWidget(MaterialApp(home: Container(child: widget)));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(
        find.byWidgetPredicate((widget) => widget is NormalPillMark),
        findsNWidgets(21),
      );
      expect(
        find.byWidgetPredicate((widget) => widget is RestPillMark),
        findsNWidgets(7),
      );
    });

    testWidgets('pill sheet types has fake duration', (
      WidgetTester tester,
    ) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

      const pillSheetType = PillSheetType.pillsheet_28_4;
      final widget = SettingPillSheetView(
        pageIndex: 0,
        appearanceMode: PillSheetAppearanceMode.number,
        pillSheetTypes: const [pillSheetType],
        displayNumberSetting: null,
        selectedPillNumberIntoPillSheet: null,
        markSelected: (p, i) => {},
      );
      await tester.pumpWidget(MaterialApp(home: Container(child: widget)));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(
        find.byWidgetPredicate((widget) => widget is NormalPillMark),
        findsNWidgets(24),
      );
      expect(
        find.byWidgetPredicate((widget) => widget is FakePillMark),
        findsNWidgets(4),
      );
    });

    testWidgets('pill sheet types only normal type', (
      WidgetTester tester,
    ) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

      const pillSheetType = PillSheetType.pillsheet_28_0;
      final widget = SettingPillSheetView(
        pageIndex: 0,
        appearanceMode: PillSheetAppearanceMode.number,
        pillSheetTypes: const [pillSheetType],
        displayNumberSetting: null,
        selectedPillNumberIntoPillSheet: 10,
        markSelected: (p, i) => {},
      );
      await tester.pumpWidget(MaterialApp(home: Container(child: widget)));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(
        find.byWidgetPredicate((widget) => widget is NormalPillMark),
        findsNWidgets(27),
      );
      expect(
        find.byWidgetPredicate((widget) => widget is SelectedPillMark),
        findsNWidgets(1),
      );
    });

    testWidgets('exists selected pill number', (WidgetTester tester) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);

      const pillSheetType = PillSheetType.pillsheet_28_0;
      final widget = SettingPillSheetView(
        pageIndex: 0,
        appearanceMode: PillSheetAppearanceMode.number,
        pillSheetTypes: const [pillSheetType],
        displayNumberSetting: null,
        selectedPillNumberIntoPillSheet: null,
        markSelected: (p, i) => {},
      );
      await tester.pumpWidget(MaterialApp(home: Container(child: widget)));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(
        find.byWidgetPredicate((widget) => widget is NormalPillMark),
        findsNWidgets(28),
      );
    });
  });
  group("連番の表示の番号", () {
    /// 28 錠のピルシート 2 枚のうち [pageIndex] 枚目を、[appearanceMode] と [displayNumberSetting] で表示する
    Future<void> pumpSettingPillSheetView(
      WidgetTester tester, {
      required int pageIndex,
      required PillSheetAppearanceMode appearanceMode,
      required PillSheetGroupDisplayNumberSetting? displayNumberSetting,
    }) async {
      SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
      await tester.pumpWidget(
        MaterialApp(
          home: SettingPillSheetView(
            pageIndex: pageIndex,
            appearanceMode: appearanceMode,
            pillSheetTypes: const [
              PillSheetType.pillsheet_28_0,
              PillSheetType.pillsheet_28_0,
            ],
            displayNumberSetting: displayNumberSetting,
            selectedPillNumberIntoPillSheet: null,
            markSelected: (p, i) => {},
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    group("表示番号の設定が無い", () {
      testWidgets("2 枚目は 1 枚目の続きの 29〜56 になる", (WidgetTester tester) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 1,
          appearanceMode: PillSheetAppearanceMode.sequential,
          displayNumberSetting: null,
        );
        expect(find.text("29"), findsOneWidget);
        expect(find.text("56"), findsOneWidget);
        expect(find.text("28"), findsNothing);
        expect(find.text("57"), findsNothing);
      });
    });

    group("始まりの番号だけがある", () {
      testWidgets("1 枚目は始まりの番号 10 から 37 までになる", (WidgetTester tester) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 0,
          appearanceMode: PillSheetAppearanceMode.sequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
          ),
        );
        expect(find.text("10"), findsOneWidget);
        expect(find.text("37"), findsOneWidget);
        expect(find.text("9"), findsNothing);
        expect(find.text("38"), findsNothing);
      });
      testWidgets("2 枚目は 1 枚目の最後の 37 の続きの 38 から始まる", (
        WidgetTester tester,
      ) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 1,
          appearanceMode: PillSheetAppearanceMode.sequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
          ),
        );
        expect(find.text("38"), findsOneWidget);
        expect(find.text("65"), findsOneWidget);
        expect(find.text("37"), findsNothing);
        expect(find.text("66"), findsNothing);
      });
    });

    group("終わりの番号だけがある", () {
      testWidgets("終わりの番号 7 の次は 1 に戻り、1〜7 を 4 回繰り返す", (
        WidgetTester tester,
      ) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 0,
          appearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            endPillNumber: 7,
          ),
        );
        expect(find.text("1"), findsNWidgets(4));
        expect(find.text("7"), findsNWidgets(4));
        expect(find.text("8"), findsNothing);
      });
    });

    group("始まりと終わりの番号がある", () {
      testWidgets("1 枚目は 10〜28 の後に 1 に戻って 1〜9 になる", (
        WidgetTester tester,
      ) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 0,
          appearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: 28,
          ),
        );
        expect(find.text("10"), findsOneWidget);
        expect(find.text("28"), findsOneWidget);
        expect(find.text("1"), findsOneWidget);
        expect(find.text("9"), findsOneWidget);
        expect(find.text("29"), findsNothing);
        // 番号はピルの並び順に、始まりの番号 10 から終わりの番号 28 まで、その後 1〜9 になる
        expect(
          tester.widgetList<PillMarkWithNumberLayout>(find.byType(PillMarkWithNumberLayout)).map((layout) => (layout.pillNumber as Text).data).toList(),
          [for (var pillNumber = 10; pillNumber <= 28; pillNumber++) "$pillNumber", for (var pillNumber = 1; pillNumber <= 9; pillNumber++) "$pillNumber"],
        );
      });
      testWidgets("2 枚目は 1 枚目の最後の 9 の続きの 10 から始まる", (
        WidgetTester tester,
      ) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 1,
          appearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: 28,
          ),
        );
        // 2 枚目も 10〜28, 1〜9 の並び。1 枚目からの続き (29〜56) にはならない
        expect(find.text("10"), findsOneWidget);
        expect(find.text("9"), findsOneWidget);
        expect(find.text("29"), findsNothing);
        expect(find.text("56"), findsNothing);
        // 番号はピルの並び順に、始まりの番号 10 から終わりの番号 28 まで、その後 1〜9 になる
        expect(
          tester.widgetList<PillMarkWithNumberLayout>(find.byType(PillMarkWithNumberLayout)).map((layout) => (layout.pillNumber as Text).data).toList(),
          [for (var pillNumber = 10; pillNumber <= 28; pillNumber++) "$pillNumber", for (var pillNumber = 1; pillNumber <= 9; pillNumber++) "$pillNumber"],
        );
      });
    });

    group("番号の表示 (number)", () {
      testWidgets("表示番号の設定があってもピルシートの中の番号 1〜28 を出す", (
        WidgetTester tester,
      ) async {
        await pumpSettingPillSheetView(
          tester,
          pageIndex: 1,
          appearanceMode: PillSheetAppearanceMode.number,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: 20,
          ),
        );
        expect(find.text("1"), findsOneWidget);
        expect(find.text("28"), findsOneWidget);
        expect(find.text("29"), findsNothing);
      });
    });
  });
}
