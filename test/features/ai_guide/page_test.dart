import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/ai_guide/page.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/record/components/pill_sheet/components/record_page_rest_duration_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/invalid_already_taken_pill_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/native/ai_guide.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:mockito/mockito.dart';

import '../../helper/fake.dart';
import '../../helper/ignore_render_flex_overflow.dart';
import '../../helper/mock.mocks.dart';
import '../../helper/pump_past_transition.dart';

/// 2020-09-18 まで服用済みの 28 錠のピルシート 1 枚のピルシートグループ
PillSheetGroup buildPillSheetGroup() {
  return PillSheetGroup(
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
}

/// 2020-09-01 に始まる 28 錠のピルシート 1 枚で、[lastTakenDate] まで服用済み、[restDurations] の服用お休みを持つピルシートグループ
PillSheetGroup buildPillSheetGroupWith(
    {required DateTime lastTakenDate,
    required List<RestDuration> restDurations}) {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: lastTakenDate,
        createdAt: DateTime.parse('2020-09-01'),
        restDurations: restDurations,
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
}

/// 最初の画面から [pillSheetGroup] で [AIGuidePage] を積んで開き、入力欄に文章を入れて読み取るボタンを押した後の画面にする。
/// 端末内の言語モデルの代わりに、[requestAIGuideAnswer] が返す答え (または投げるエラー) を使う。
/// 開いた先の画面のピルシートの枠の 1px のはみ出しは無視する
Future<void> submitAIGuidePage(
  WidgetTester tester, {
  required PillSheetGroup pillSheetGroup,
  required Future<Map<String, dynamic>> Function({required String text})
      requestAIGuideAnswer,
}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        requestAIGuideAnswerProvider.overrideWithValue(requestAIGuideAnswer),
        changePillNumberProvider.overrideWith((ref) => FakeChangePillNumber()),
        registerReminderLocalNotificationProvider
            .overrideWith((ref) => FakeRegisterReminderLocalNotification()),
      ],
      child: MaterialApp(
        // 入力ページが自分を閉じる経路を確かめるため、入力ページの下に最初の画面を置く
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                AIGuidePageRoute.route(
                    pillSheetGroup: pillSheetGroup,
                    activePillSheet: pillSheetGroup.pillSheets[0]),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(TextButton));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '文章');
  await tester.pump();
  await runIgnoringRenderFlexOverflow(() async {
    await tester.tap(find.byType(PrimaryButton));
    await pumpPastTransition(tester);
  });
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('AIGuidePage', () {
    testWidgets('開いた直後は、入力欄が理由の表示なしで出て、入力欄が空のため読み取るボタンは押せない', (
      WidgetTester tester,
    ) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.errorText,
        isNull,
      );
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
    });

    testWidgets('入力欄に文章がある時は、読み取るボタンを押せる', (WidgetTester tester) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '今日は15番にして');
      await tester.pump();

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('入力欄が空白だけの時は、読み取るボタンは押せない', (WidgetTester tester) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuidePage(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '  \n ');
      await tester.pump();

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
    });
  });

  group('AIGuidePage の読み取った後の画面', () {
    testWidgets('今日飲むピル番号の変更を読み取った時は番号の変更ページを開き、それを閉じると入力ページも閉じる',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        requestAIGuideAnswer: ({required String text}) async =>
            {'operation': 'changeTodayPillNumber', 'pillNumberInPillSheet': 15},
      );

      expect(find.byType(SettingTodayPillNumberPage), findsOneWidget);

      await runIgnoringRenderFlexOverflow(() async {
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await pumpPastTransition(tester);
        // 番号の変更ページが閉じた後に、入力ページが自分を閉じる遷移を進める
        await pumpPastTransition(tester);
      });

      expect(find.byType(SettingTodayPillNumberPage), findsNothing);
      // 下に隠れたページは画面外 (offstage) に残るため、画面外も含めて探す
      expect(find.byType(AIGuidePage, skipOffstage: false), findsNothing);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('服用お休みの開始を読み取った時は、服用お休みの確認ダイアログを開く',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        requestAIGuideAnswer: ({required String text}) async => {
          'operation': 'beginRestDuration',
          'endKind': 'dayCount',
          'dayCount': 5
        },
      );

      expect(find.byType(RecordPageRestDurationDialog), findsOneWidget);
      expect(
          tester
              .widget<RecordPageRestDurationDialog>(
                  find.byType(RecordPageRestDurationDialog))
              .initialEndDate,
          DateTime.parse('2020-09-24'));
    });

    testWidgets('服用お休みの開始を読み取っても、今日のピルを飲み終えている時は服用お休みを始められない説明のダイアログを開く',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
            lastTakenDate: DateTime.parse('2020-09-19'), restDurations: []),
        requestAIGuideAnswer: ({required String text}) async =>
            {'operation': 'beginRestDuration', 'endKind': 'notSpecified'},
      );

      expect(find.byType(InvalidAlreadyTakenPillDialog), findsOneWidget);
      expect(find.byType(RecordPageRestDurationDialog), findsNothing);
    });

    testWidgets('服用お休み中に服用の再開を読み取った時は、服用再開の確認ダイアログを開く',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
          lastTakenDate: DateTime.parse('2020-09-17'),
          restDurations: [
            RestDuration(
                id: 'rest_duration_id',
                beginDate: DateTime.parse('2020-09-18'),
                createdDate: DateTime.parse('2020-09-18'))
          ],
        ),
        requestAIGuideAnswer: ({required String text}) async =>
            {'operation': 'endRestDuration'},
      );

      expect(find.byType(AIGuideResumeTakingConfirmDialog), findsOneWidget);
    });

    testWidgets('当てはめられない答えの時は、ページに留まり入力欄の下に理由を出す',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        requestAIGuideAnswer: ({required String text}) async =>
            {'operation': 'unsupported'},
      );

      expect(find.byType(AIGuidePage), findsOneWidget);
      expect(
          tester
              .widget<TextField>(find.byType(TextField))
              .decoration
              ?.errorText,
          L.aiGuideUnsupportedRequest);
    });

    testWidgets('モデルの呼び出しが失敗した時は、エラーのアラートを出してページに留まる',
        (WidgetTester tester) async {
      await submitAIGuidePage(
        tester,
        pillSheetGroup: buildPillSheetGroupWith(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        requestAIGuideAnswer: ({required String text}) async =>
            throw Exception('model is not ready'),
      );

      expect(find.byType(ErrorAlert), findsOneWidget);
      expect(find.byType(AIGuidePage), findsOneWidget);
    });
  });

  group('AIGuideResumeTakingConfirmDialog', () {
    testWidgets('確認のダイアログに、キャンセルと服用再開の 2 つのボタンが表示される', (
      WidgetTester tester,
    ) async {
      final pillSheetGroup = buildPillSheetGroup();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AIGuideResumeTakingConfirmDialog(
              restDuration: RestDuration(
                id: 'rest_duration_id',
                beginDate: DateTime.parse('2020-09-19'),
                createdDate: DateTime.parse('2020-09-19'),
              ),
              activePillSheet: pillSheetGroup.pillSheets[0],
              pillSheetGroup: pillSheetGroup,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(AlertButton), findsNWidgets(2));
    });

    /// 最初の画面から、続いている服用お休み [restDuration] を終える確認のダイアログを開いた後の画面にする
    Future<void> showConfirmDialog(
      WidgetTester tester, {
      required RestDuration restDuration,
      required RecordingEndRestDuration endRestDuration,
      required RecordingRegisterReminderLocalNotification
          registerReminderLocalNotification,
    }) async {
      final pillSheetGroup = buildPillSheetGroupWith(
        lastTakenDate: DateTime.parse('2020-09-17'),
        restDurations: [restDuration],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            endRestDurationProvider.overrideWith((ref) => endRestDuration),
            registerReminderLocalNotificationProvider
                .overrideWith((ref) => registerReminderLocalNotification),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => AIGuideResumeTakingConfirmDialog(
                      restDuration: restDuration,
                      activePillSheet: pillSheetGroup.pillSheets[0],
                      pillSheetGroup: pillSheetGroup,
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
    }

    testWidgets('服用再開を押すと、読み取った服用お休みを終えて保存し、リマインドを登録しなおしてダイアログを閉じる', (
      WidgetTester tester,
    ) async {
      final restDuration = RestDuration(
        id: 'rest_duration_id',
        beginDate: DateTime.parse('2020-09-18'),
        createdDate: DateTime.parse('2020-09-18'),
      );
      final endRestDuration = RecordingEndRestDuration();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await showConfirmDialog(
        tester,
        restDuration: restDuration,
        endRestDuration: endRestDuration,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );

      await tester.tap(find.text(L.resumeTaking));
      await pumpPastTransition(tester);

      expect(endRestDuration.restDurations, [restDuration]);
      expect(registerReminderLocalNotification.callCount, 1);
      expect(find.byType(AIGuideResumeTakingConfirmDialog), findsNothing);
      expect(find.text(L.pauseTakingPeriodEnded), findsOneWidget);
    });

    testWidgets('キャンセルを押すと、保存せずにダイアログを閉じる', (
      WidgetTester tester,
    ) async {
      final endRestDuration = RecordingEndRestDuration();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await showConfirmDialog(
        tester,
        restDuration: RestDuration(
          id: 'rest_duration_id',
          beginDate: DateTime.parse('2020-09-18'),
          createdDate: DateTime.parse('2020-09-18'),
        ),
        endRestDuration: endRestDuration,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );

      await tester.tap(find.text(L.cancel));
      await pumpPastTransition(tester);

      expect(endRestDuration.restDurations, isEmpty);
      expect(registerReminderLocalNotification.callCount, 0);
      expect(find.byType(AIGuideResumeTakingConfirmDialog), findsNothing);
      expect(find.text('first'), findsOneWidget);
    });
  });
}
