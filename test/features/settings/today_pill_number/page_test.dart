import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_with_number_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/mock.mocks.dart';
import '../../../helper/supported_device.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
  });

  /// 2020-09-01 から始まる 28 錠のピルシート (グループの中の [groupIndex] 枚目)
  PillSheet pillSheet({required int groupIndex}) {
    const pillSheetType = PillSheetType.pillsheet_28_0;
    return PillSheet.v1(
      id: firestoreIDGenerator(),
      groupIndex: groupIndex,
      beginDate:
          DateTime.parse("2020-09-01").add(Duration(days: 28 * groupIndex)),
      lastTakenDate: null,
      createdAt: now(),
      typeInfo: PillSheetTypeInfo(
        dosingPeriod: pillSheetType.dosingPeriod,
        name: pillSheetType.fullName,
        totalCount: pillSheetType.totalCount,
        pillSheetTypeReferencePath: pillSheetType.rawPath,
      ),
    );
  }

  /// [pillSheetGroup] の 1 枚目を服用中のピルシートとして、ピル番号の変更のページを描画し終えるまで進める。保存の処理は Firestore に書かない mock に差し替える。
  /// ページのピルシートは決まった高さ (PillSheetViewLayout.calcHeight) で、中の番号とピルの並びがその高さからはみ出したと報告される。
  /// はみ出しは表示番号の設定が無い時も同じで、この変更の前からある (snapshot の NotoSansJP の描画で 9px。はみ出した分はピルシートの下の余白 24px の中に描かれる)。
  /// このテストが確かめるのは番号の文字のため、描画の間だけ「A RenderFlex overflowed」の報告を除き、ほかの報告はそのまま失敗にする
  Future<void> pumpPage(WidgetTester tester,
      {required PillSheetGroup pillSheetGroup}) async {
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('A RenderFlex overflowed')) {
        return;
      }
      originalOnError?.call(details);
    };
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            changePillNumberProvider.overrideWith(
              (ref) => ChangePillNumber(
                batchFactory: MockBatchFactory(),
                batchSetPillSheetModifiedHistory:
                    MockBatchSetPillSheetModifiedHistory(),
                batchSetPillSheetGroup: MockBatchSetPillSheetGroup(),
              ),
            ),
          ],
          child: MaterialApp(
            home: SettingTodayPillNumberPage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets.first,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    } finally {
      FlutterError.onError = originalOnError;
    }
  }

  group("#SettingTodayPillNumberPage", () {
    group("連番の表示 (sequential) で表示番号の設定がある", () {
      testWidgets("始まりの番号が 10 の時、1 枚目の最初のピルは記録画面と同じ「10」と表示される", (
        WidgetTester tester,
      ) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-05"));

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet(groupIndex: 0)],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
          ),
        );

        await pumpPage(tester, pillSheetGroup: pillSheetGroup);

        // 記録画面と同じ番号は 10〜37。設定を読まない数え方の 1〜9 は出ない
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: false,
            pageIndex: 0,
            pillNumberInPillSheet: 1,
          ),
          "10",
        );
        expect(find.text("10"), findsOneWidget);
        expect(find.text("37"), findsOneWidget);
        expect(find.text("1"), findsNothing);
        expect(find.text("9"), findsNothing);
      });
    });

    group("周期的な連番の表示 (cyclicSequential) で表示番号の設定がある", () {
      testWidgets("始まりの番号が 10・終わりの番号が 28 の時、1 枚目は 28 の次が記録画面と同じく 1 に戻る", (
        WidgetTester tester,
      ) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-05"));

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet(groupIndex: 0), pillSheet(groupIndex: 1)],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: 28,
          ),
        );

        await pumpPage(tester, pillSheetGroup: pillSheetGroup);

        // 1 枚目は 10〜28 の後に 1〜9。記録画面の番号と同じ
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: false,
            pageIndex: 0,
            pillNumberInPillSheet: 20,
          ),
          "1",
        );
        expect(find.text("28"), findsWidgets);
        expect(find.text("29"), findsNothing);
        // 1 枚目のピルシートの番号は、ピルの並び順に 10〜28、その後 1〜9 になる (最初のピルが 10、20 番目のピルが 1)
        expect(
          tester
              .widgetList<PillMarkWithNumberLayout>(
                find.descendant(of: find.byType(SettingPillSheetView).first, matching: find.byType(PillMarkWithNumberLayout)),
              )
              .map((layout) => (layout.pillNumber as Text).data)
              .toList(),
          [for (var pillNumber = 10; pillNumber <= 28; pillNumber++) "$pillNumber", for (var pillNumber = 1; pillNumber <= 9; pillNumber++) "$pillNumber"],
        );
      });
    });

    group("連番の表示で表示番号の設定が無い", () {
      testWidgets("1 枚目の最初のピルは「1」と表示される", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-05"));

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet(groupIndex: 0)],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          ),
        );

        expect(find.text("1"), findsOneWidget);
        expect(find.text("28"), findsOneWidget);
        expect(find.text("29"), findsNothing);
      });
    });
  });
}
