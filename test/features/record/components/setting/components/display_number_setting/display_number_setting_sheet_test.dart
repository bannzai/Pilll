import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/features/record/components/setting/components/display_number_setting/display_number_setting_sheet.dart';
import '../../../../../../helper/iphone_duo.dart';
import '../../../../../../helper/mock.mocks.dart';
import '../../../../../../helper/pill_sheet_page_fixture.dart';

void main() {
  group('#displayNumberSettingSheetUpdatedDisplayNumberSetting', () {
    test('始まりも終わりも未設定で、どちらも入力していない場合は保存する設定が無い', () {
      expect(
        displayNumberSettingSheetUpdatedDisplayNumberSetting(
          beginPillNumber: null,
          endPillNumber: null,
        ),
        isNull,
      );
    });

    test('始まりも終わりも未設定で、始まりの番号だけを 15 と入力した場合は終わりの番号が未設定のまま保存される', () {
      expect(
        displayNumberSettingSheetUpdatedDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: null,
        ),
        const PillSheetGroupDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: null,
        ),
      );
    });

    test(
      '始まりの番号だけが 1 で設定済み (ヤーズフレックス向けの初期設定の状態) で、何も入力していない場合は終わりの番号が未設定のまま保存される',
      () {
        expect(
          displayNumberSettingSheetUpdatedDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: null,
          ),
          const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: null,
          ),
        );
      },
    );

    test('終わりの番号を 30 と入力した場合は入力した値が終わりの番号として保存される', () {
      expect(
        displayNumberSettingSheetUpdatedDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: 30,
        ),
        const PillSheetGroupDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: 30,
        ),
      );
    });

    test('終わりの番号を 1 と入力した場合は 1 が終わりの番号として保存される', () {
      expect(
        displayNumberSettingSheetUpdatedDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: 1,
        ),
        const PillSheetGroupDisplayNumberSetting(
          beginPillNumber: 15,
          endPillNumber: 1,
        ),
      );
    });

    test('始まりの番号が未設定で、終わりの番号だけを 30 と入力した場合は始まりの番号が 1 で保存される', () {
      expect(
        displayNumberSettingSheetUpdatedDisplayNumberSetting(
          beginPillNumber: null,
          endPillNumber: 30,
        ),
        const PillSheetGroupDisplayNumberSetting(
          beginPillNumber: 1,
          endPillNumber: 30,
        ),
      );
    });
  });

  group('#DisplayNumberSettingSheet', () {
    testWidgets('iPhone Duo の外側の画面で、入力欄とボタンは時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            beforePillSheetGroupProvider.overrideWith((ref) async => null),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: DisplayNumberSettingSheet(
                pillSheetGroup: PillSheetGroup(
                  pillSheetIDs: ['pill_sheet_id'],
                  pillSheets: [
                    PillSheet.v1(
                      id: 'pill_sheet_id',
                      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                      beginDate: DateTime(2022, 3, 1),
                      lastTakenDate: null,
                      createdAt: DateTime(2022, 3, 1),
                    ),
                  ],
                  createdAt: DateTime(2022, 3, 1),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        tester
            .getRect(find
                .descendant(
                    of: find.byType(DisplayNumberSettingSheet),
                    matching: find.byType(Column))
                .first)
            .right,
        lessThanOrEqualTo(iPhoneDuoOuterSafeAreaRight),
      );
    });

    testWidgets('ピルシートグループが使用中の 1 件だけの場合は「前回のシートの最後」が出ない', (tester) async {
      final pillSheetGroup = twoPillSheetsGroup.copyWith(
        id: 'latest_group_id',
        pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            beforePillSheetGroupProvider.overrideWith(
              (ref) async => pillSheetGroup,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: DisplayNumberSettingSheet(pillSheetGroup: pillSheetGroup),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('前回のシートの最後'), findsNothing);
    });

    testWidgets('前回のピルシートグループがある場合は「前回のシートの最後」に前回の最後の番号が出る', (tester) async {
      final pillSheetGroup = twoPillSheetsGroup.copyWith(
        id: 'latest_group_id',
        pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            beforePillSheetGroupProvider.overrideWith(
              (ref) async => pillSheetGroup.copyWith(
                id: 'before_group_id',
                pillSheetIDs: ['sheet_1'],
                pillSheets: [pillSheetGroup.pillSheets.first],
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: DisplayNumberSettingSheet(pillSheetGroup: pillSheetGroup),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('前回のシートの最後：28番'), findsOneWidget);
    });
  });
}
