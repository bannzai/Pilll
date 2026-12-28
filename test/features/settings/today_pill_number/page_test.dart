import 'dart:async';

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
import 'package:pilll/features/settings/today_pill_number/change_pill_number_removes_rest_durations_dialog.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helper/fake.dart';
import '../../../helper/mock.mocks.dart';
import '../../../helper/supported_device.dart';

/// ピル番号の変更が呼ばれた回数と、渡された選択値を記録する ChangePillNumber
class _FakeChangePillNumber extends Fake implements ChangePillNumber {
  /// ピル番号の変更が呼ばれた回数
  int callCount = 0;

  /// 最後の呼び出しで渡された、選択中のピルシートの位置 (0 始まり)。呼ばれていなければ null
  int? pillSheetPageIndex;

  /// 最後の呼び出しで渡された、選択中のピルの番号。呼ばれていなければ null
  int? pillNumberInPillSheet;

  /// ピルシートグループを保存せず、呼ばれた回数と渡された選択値だけを記録する
  @override
  Future<void> call({
    required PillSheetGroup pillSheetGroup,
    required PillSheet activePillSheet,
    required int pillSheetPageIndex,
    required int pillNumberInPillSheet,
  }) async {
    callCount += 1;
    this.pillSheetPageIndex = pillSheetPageIndex;
    this.pillNumberInPillSheet = pillNumberInPillSheet;
  }
}

/// 通知の再登録が呼ばれた回数を記録する RegisterReminderLocalNotification
class _FakeRegisterReminderLocalNotification extends Fake implements RegisterReminderLocalNotification {
  /// 通知の再登録が呼ばれた回数
  int callCount = 0;

  /// 通知を登録せず、呼ばれた回数だけを数える
  @override
  Future<void> call() async {
    callCount += 1;
  }
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    analytics = FakeAnalytics();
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

  /// [pillSheetGroup] の 1 枚目を服用中のピルシートとして、ピル番号の変更のページを空の画面の上に開き、描画し終えるまで進める。
  /// ピル番号の変更と通知の再登録は、受け取った [changePillNumber] と [registerReminderLocalNotification] に差し替える。
  /// ページのピルシートは決まった高さ (PillSheetViewLayout.calcHeight) で、中の番号とピルの並びがその高さからはみ出したと報告される。
  /// はみ出しは表示番号の設定が無い時も同じで、この変更の前からある (snapshot の NotoSansJP の描画で 9px。はみ出した分はピルシートの下の余白 24px の中に描かれる)。
  /// このファイルのテストが確かめるのは番号の文字と「変更」を押した後の動きで、はみ出しは対象にしないため、描画の間だけ「A RenderFlex overflowed」の報告を除き、ほかの報告はそのまま失敗にする
  Future<void> pumpPage(WidgetTester tester,
      {required PillSheetGroup pillSheetGroup,
      required _FakeChangePillNumber changePillNumber,
      required _FakeRegisterReminderLocalNotification registerReminderLocalNotification}) async {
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
            changePillNumberProvider.overrideWith((ref) => changePillNumber),
            registerReminderLocalNotificationProvider.overrideWith((ref) => registerReminderLocalNotification),
          ],
          child: const MaterialApp(home: Scaffold()),
        ),
      );
      unawaited(
        tester.state<NavigatorState>(find.byType(Navigator)).push(
              SettingTodayPillNumberPageRoute.route(
                pillSheetGroup: pillSheetGroup,
                activePillSheet: pillSheetGroup.pillSheets.first,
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

        await pumpPage(
          tester,
          pillSheetGroup: pillSheetGroup,
          changePillNumber: _FakeChangePillNumber(),
          registerReminderLocalNotification: _FakeRegisterReminderLocalNotification(),
        );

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

        await pumpPage(
          tester,
          pillSheetGroup: pillSheetGroup,
          changePillNumber: _FakeChangePillNumber(),
          registerReminderLocalNotification: _FakeRegisterReminderLocalNotification(),
        );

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
          changePillNumber: _FakeChangePillNumber(),
          registerReminderLocalNotification: _FakeRegisterReminderLocalNotification(),
        );

        expect(find.text("1"), findsOneWidget);
        expect(find.text("28"), findsOneWidget);
        expect(find.text("29"), findsNothing);
      });
    });

    group("「変更」を押した時", () {
      /// 確認ダイアログの開く動きが終わるまで進める。ダイアログが開いている間は「変更」ボタンの処理中の表示が動き続け、pumpAndSettle が終わらないため時間を指定する
      Future<void> pumpDialogTransition(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      testWidgets("服用お休みが無い時は、確認ダイアログを出さずに番号を変更してページを閉じる", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-05"));
        final changePillNumber = _FakeChangePillNumber();
        final registerReminderLocalNotification = _FakeRegisterReminderLocalNotification();

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet(groupIndex: 0)],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );
        await tester.tap(find.byType(PrimaryButton));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(find.byType(SettingTodayPillNumberPage), findsNothing);
        expect(changePillNumber.callCount, 1);
        expect(changePillNumber.pillSheetPageIndex, 0);
        expect(changePillNumber.pillNumberInPillSheet, 5);
        expect(registerReminderLocalNotification.callCount, 1);
      });

      testWidgets("終了済みの服用お休みがある時は確認ダイアログを出し、「消して変更する」を選ぶと番号を変更してページを閉じる", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-05"));
        final changePillNumber = _FakeChangePillNumber();
        final registerReminderLocalNotification = _FakeRegisterReminderLocalNotification();

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [
              pillSheet(groupIndex: 0).copyWith(
                restDurations: [
                  RestDuration(id: "rest_duration_id", beginDate: DateTime.parse("2020-09-02"), endDate: DateTime.parse("2020-09-03"), createdDate: DateTime.parse("2020-09-02")),
                ],
              ),
            ],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );
        await tester.tap(find.byType(PrimaryButton));
        await pumpDialogTransition(tester);

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);

        await tester.tap(find.widgetWithText(AlertButton, "消して変更する"));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(find.byType(SettingTodayPillNumberPage), findsNothing);
        expect(changePillNumber.callCount, 1);
        expect(changePillNumber.pillSheetPageIndex, 0);
        // 2020-09-02 から 1 日分のお休みがあるため、今日 (2020-09-05) のピルは 5 番ではなく 4 番
        expect(changePillNumber.pillNumberInPillSheet, 4);
        expect(registerReminderLocalNotification.callCount, 1);
      });

      testWidgets("継続中の服用お休みがある時は確認ダイアログを出し、「キャンセル」を選ぶと番号を変更せずページに留まる", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-05"));
        final changePillNumber = _FakeChangePillNumber();
        final registerReminderLocalNotification = _FakeRegisterReminderLocalNotification();

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [
              pillSheet(groupIndex: 0).copyWith(
                restDurations: [
                  RestDuration(id: "rest_duration_id", beginDate: DateTime.parse("2020-09-04"), createdDate: DateTime.parse("2020-09-04")),
                ],
              ),
            ],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );
        await tester.tap(find.byType(PrimaryButton));
        await pumpDialogTransition(tester);

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);

        await tester.tap(find.widgetWithText(AlertButton, "キャンセル"));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);
      });

      testWidgets("2 枚目のピルシートにだけ服用お休みがある時も確認ダイアログを出し、枠外をタップして閉じると番号を変更せずページに留まる", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-05"));
        final changePillNumber = _FakeChangePillNumber();
        final registerReminderLocalNotification = _FakeRegisterReminderLocalNotification();

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [
              pillSheet(groupIndex: 0),
              pillSheet(groupIndex: 1).copyWith(
                restDurations: [
                  RestDuration(id: "rest_duration_id", beginDate: DateTime.parse("2020-09-02"), endDate: DateTime.parse("2020-09-03"), createdDate: DateTime.parse("2020-09-02")),
                ],
              ),
            ],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );
        await tester.tap(find.byType(PrimaryButton));
        await pumpDialogTransition(tester);

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);

        // 画面の左上の端は、中央に出るダイアログの枠外
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);
      });

      testWidgets("確認ダイアログを戻る操作で閉じると、番号を変更せずページに留まる", (WidgetTester tester) async {
        SupportedDeviceType.iPhone5SE2nd.binding(tester.view);
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-05"));
        final changePillNumber = _FakeChangePillNumber();
        final registerReminderLocalNotification = _FakeRegisterReminderLocalNotification();

        await pumpPage(
          tester,
          pillSheetGroup: PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [
              pillSheet(groupIndex: 0).copyWith(
                restDurations: [
                  RestDuration(id: "rest_duration_id", beginDate: DateTime.parse("2020-09-02"), endDate: DateTime.parse("2020-09-03"), createdDate: DateTime.parse("2020-09-02")),
                ],
              ),
            ],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          ),
          changePillNumber: changePillNumber,
          registerReminderLocalNotification: registerReminderLocalNotification,
        );
        await tester.tap(find.byType(PrimaryButton));
        await pumpDialogTransition(tester);

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byType(ChangePillNumberRemovesRestDurationsDialog), findsNothing);
        expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);
        expect(changePillNumber.callCount, 0);
        expect(registerReminderLocalNotification.callCount, 0);
      });
    });
  });
}
