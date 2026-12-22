import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_with_number_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/settings/today_pill_number/change_pill_number_removes_rest_durations_dialog.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/ignore_render_flex_overflow.dart';
import '../../../helper/mock.mocks.dart';
import '../../../helper/pump_past_transition.dart';
import '../../../helper/supported_device.dart';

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
      changePillNumberProvider.overrideWith((ref) => FakeChangePillNumber()),
      registerReminderLocalNotificationProvider.overrideWith(
        (ref) => FakeRegisterReminderLocalNotification(),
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

/// [page] を描画して 1 フレーム進める。ピルシートの枠の 1px のはみ出しは無視する ([runIgnoringRenderFlexOverflow])
Future<void> pumpPageIgnoringPillSheetOverflow(
        WidgetTester tester, Widget page) =>
    runIgnoringRenderFlexOverflow(() async {
      await tester.pumpWidget(page);
      await tester.pump();
    });

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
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
              initialSelectedPill: null,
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

    group('変更のボタンを押した時の保存', () {
      /// 最初の画面の上に、2020-09-01 に始まる 28 錠のピルシート 2 枚 (1 枚目に [restDurations]) で [initialSelectedPill] を渡した
      /// [SettingTodayPillNumberPage] を積んだ画面にする
      Future<void> pushPage(
        WidgetTester tester, {
        required ({int pillSheetPageIndex, int pillNumberInPillSheet})? initialSelectedPill,
        required List<RestDuration> restDurations,
        required RecordingChangePillNumber changePillNumber,
        required RecordingRegisterReminderLocalNotification registerReminderLocalNotification,
      }) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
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
              restDurations: restDurations,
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
        await runIgnoringRenderFlexOverflow(() async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                changePillNumberProvider.overrideWith((ref) => changePillNumber),
                registerReminderLocalNotificationProvider.overrideWith(
                  (ref) => registerReminderLocalNotification,
                ),
              ],
              child: MaterialApp(
                home: Builder(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        SettingTodayPillNumberPageRoute.route(
                          pillSheetGroup: pillSheetGroup,
                          activePillSheet: pillSheetGroup.pillSheets[0],
                          initialSelectedPill: initialSelectedPill,
                        ),
                      ),
                      child: const Text('first'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('first'));
          await pumpPastTransition(tester);
        });
      }

      /// 変更のボタンを押して、保存と画面の戻しが終わるまで進める
      Future<void> tapChangeButton(WidgetTester tester) =>
          runIgnoringRenderFlexOverflow(() async {
            await tester.tap(find.byType(PrimaryButton));
            await pumpPastTransition(tester);
          });

      testWidgets('服用お休みが無い時は、選択済みの今日のピル (1 枚目の 19 番) で保存し、リマインドを登録しなおして前の画面に戻る', (
        WidgetTester tester,
      ) async {
        final changePillNumber = RecordingChangePillNumber();
        final registerReminderLocalNotification = RecordingRegisterReminderLocalNotification();
        await pushPage(
          tester,
          initialSelectedPill: null,
          restDurations: [],
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );

        await tapChangeButton(tester);

        expect(changePillNumber.pillPositions, [(pillSheetPageIndex: 0, pillNumberInPillSheet: 19)]);
        expect(registerReminderLocalNotification.callCount, 1);
        expect(find.byType(SettingTodayPillNumberPage), findsNothing);
        expect(find.text('first'), findsOneWidget);
      });

      testWidgets('文章で入力するページから 2 枚目の 3 番を渡して開いた時は、2 枚目の 3 番で保存する', (
        WidgetTester tester,
      ) async {
        final changePillNumber = RecordingChangePillNumber();
        await pushPage(
          tester,
          initialSelectedPill: (pillSheetPageIndex: 1, pillNumberInPillSheet: 3),
          restDurations: [],
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: RecordingRegisterReminderLocalNotification(),
        );

        await tapChangeButton(tester);

        expect(changePillNumber.pillPositions, [(pillSheetPageIndex: 1, pillNumberInPillSheet: 3)]);
      });

      testWidgets('服用お休みがある時は、保存の前に服用お休みが消える確認のダイアログを出し、キャンセルすると保存せずページに留まる', (
        WidgetTester tester,
      ) async {
        final changePillNumber = RecordingChangePillNumber();
        final registerReminderLocalNotification = RecordingRegisterReminderLocalNotification();
        await pushPage(
          tester,
          initialSelectedPill: (pillSheetPageIndex: 0, pillNumberInPillSheet: 5),
          restDurations: [
            RestDuration(
              id: 'rest_duration_id',
              beginDate: DateTime.parse('2020-09-06'),
              endDate: DateTime.parse('2020-09-11'),
              createdDate: DateTime.parse('2020-09-06'),
            ),
          ],
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );

        await tapChangeButton(tester);
        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsOneWidget);
        expect(changePillNumber.pillPositions, isEmpty);

        await runIgnoringRenderFlexOverflow(() async {
          await tester.tap(find.text(L.cancel));
          await pumpPastTransition(tester);
        });

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(changePillNumber.pillPositions, isEmpty);
        expect(registerReminderLocalNotification.callCount, 0);
        expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);
      });

      testWidgets('服用お休みがある時は、確認のダイアログで「消して変更する」を押すと、選択済みのピルで保存して前の画面に戻る', (
        WidgetTester tester,
      ) async {
        final changePillNumber = RecordingChangePillNumber();
        final registerReminderLocalNotification = RecordingRegisterReminderLocalNotification();
        await pushPage(
          tester,
          initialSelectedPill: (pillSheetPageIndex: 0, pillNumberInPillSheet: 5),
          restDurations: [
            RestDuration(
              id: 'rest_duration_id',
              beginDate: DateTime.parse('2020-09-06'),
              endDate: DateTime.parse('2020-09-11'),
              createdDate: DateTime.parse('2020-09-06'),
            ),
          ],
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );

        await tapChangeButton(tester);
        await runIgnoringRenderFlexOverflow(() async {
          await tester.tap(find.text(L.changePillNumberRemovesPauseDialogConfirm));
          await pumpPastTransition(tester);
        });

        expect(changePillNumber.pillPositions, [(pillSheetPageIndex: 0, pillNumberInPillSheet: 5)]);
        expect(registerReminderLocalNotification.callCount, 1);
        expect(find.byType(SettingTodayPillNumberPage), findsNothing);
        expect(find.text('first'), findsOneWidget);
      });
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
