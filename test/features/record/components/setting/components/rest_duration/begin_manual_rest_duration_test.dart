import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/record/components/pill_sheet/components/record_page_rest_duration_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/begin_manual_rest_duration.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/invalid_already_taken_pill_dialog.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';

import '../../../../../../helper/fake.dart';
import '../../../../../../helper/pill_sheet_group.dart';
import '../../../../../../helper/ignore_render_flex_overflow.dart';
import '../../../../../../helper/mock.mocks.dart';

/// 受け取った服用再開予定日を記録する [BeginRestDuration]。[completer] がある時は、それが終わるまで保存を終えない
class RecordingBeginRestDuration extends Fake implements BeginRestDuration {
  /// 呼ばれるたびに受け取った服用再開予定日
  final endDates = <DateTime?>[];

  /// 保存を終える時点を決める。null の時はすぐに終える
  Completer<void>? completer;

  @override
  Future<void> call({
    required PillSheetGroup pillSheetGroup,
    required DateTime? endDate,
  }) async {
    endDates.add(endDate);
    await completer?.future;
  }
}

/// 呼ばれた回数を記録する [CancelReminderLocalNotification]
class RecordingCancelReminderLocalNotification extends Fake
    implements CancelReminderLocalNotification {
  /// 呼ばれた回数
  int callCount = 0;

  @override
  Future<void> call() async {
    callCount++;
  }
}

/// 最初の画面の上に呼び出し元の画面を積み、そこから [showBeginManualRestDurationDialog] を呼んだ後の画面にする。
/// 呼び出し元の画面の route を返す (保存の途中で呼び出し元を破棄するテストが使う)
Future<Route<void>> showDialogFromCaller(
  WidgetTester tester, {
  required PillSheetGroup pillSheetGroup,
  required DateTime? initialEndDate,
  required RecordingBeginRestDuration beginRestDuration,
  required RecordingCancelReminderLocalNotification
      cancelReminderLocalNotification,
  required RecordingRegisterReminderLocalNotification
      registerReminderLocalNotification,
}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // 保存の前にバッジを 0 にする AppBadgePlus.updateBadge は await されないため、プラグインの応答が無いとテストの外で例外になる
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('app_badge_plus'),
    (call) async => null,
  );
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('app_badge_plus'), null),
  );
  final callerRoute = MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => showBeginManualRestDurationDialog(
            context,
            ref,
            appearanceMode: pillSheetGroup.pillSheetAppearanceMode,
            activePillSheet: pillSheetGroup.pillSheets[0],
            pillSheetGroup: pillSheetGroup,
            initialEndDate: initialEndDate,
          ),
          child: const Text('caller'),
        ),
      ),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        beginRestDurationProvider.overrideWith((ref) => beginRestDuration),
        cancelReminderLocalNotificationProvider.overrideWithValue(
          cancelReminderLocalNotification,
        ),
        registerReminderLocalNotificationProvider.overrideWith(
          (ref) => registerReminderLocalNotification,
        ),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(callerRoute),
              child: const Text('first'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('first'));
  await tester.pumpAndSettle();
  await runIgnoringRenderFlexOverflow(() async {
    await tester.tap(find.text('caller'));
    await tester.pumpAndSettle();
  });
  return callerRoute;
}

/// 2020-09-01 に始まる 28 錠の v2 (1 日 2 錠) のピルシート 1 枚のピルシートグループ。
/// 2020-09-18 までは 2 錠とも服用済みで、今日 (2020-09-19) のピルは [todayTakenCount] 錠だけ服用済み
PillSheetGroup buildSingleV2PillSheetGroup({required int todayTakenCount}) {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id'],
    pillSheets: [
      PillSheet.v2(
        id: 'pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        createdAt: DateTime.parse('2020-09-01'),
        restDurations: [],
        pills: Pill.testGenerateAndIterateTo(
          pillSheetType: PillSheetType.pillsheet_28_0,
          fromDate: DateTime.parse('2020-09-01'),
          lastTakenDate: DateTime.parse('2020-09-18'),
          pillTakenCount: 2,
        ).map((pill) {
          if (pill.index != 18) {
            return pill;
          }
          return pill.copyWith(
            pillTakens: List.generate(
              todayTakenCount,
              (_) => PillTaken(
                recordedTakenDateTime: DateTime.parse('2020-09-19'),
                createdDateTime: DateTime.parse('2020-09-19'),
                updatedDateTime: DateTime.parse('2020-09-19'),
              ),
            ),
          );
        }).toList(),
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('#showBeginManualRestDurationDialog', () {
    testWidgets('服用再開予定日なしで確定すると、保存してリマインドを止め、SnackBar を出して最初の画面まで戻る', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration();
      final cancelReminderLocalNotification =
          RecordingCancelReminderLocalNotification();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSinglePillSheetGroup(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        initialEndDate: null,
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification: cancelReminderLocalNotification,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );

      expect(find.byType(RecordPageRestDurationDialog), findsOneWidget);

      await runIgnoringRenderFlexOverflow(() async {
        await tester.tap(find.byType(AppOutlinedButton));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      });

      expect(beginRestDuration.endDates, [null]);
      expect(cancelReminderLocalNotification.callCount, 1);
      expect(registerReminderLocalNotification.callCount, 0);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(RecordPageRestDurationDialog), findsNothing);
      expect(find.text('caller'), findsNothing);
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets('服用再開予定日を選んだまま確定すると、その日で保存してリマインドを登録しなおす', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration();
      final cancelReminderLocalNotification =
          RecordingCancelReminderLocalNotification();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSinglePillSheetGroup(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        initialEndDate: DateTime.parse('2020-09-24'),
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification: cancelReminderLocalNotification,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );

      await runIgnoringRenderFlexOverflow(() async {
        await tester.tap(find.byType(AppOutlinedButton));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      });

      expect(beginRestDuration.endDates, [DateTime.parse('2020-09-24')]);
      expect(registerReminderLocalNotification.callCount, 1);
      expect(cancelReminderLocalNotification.callCount, 0);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets('今日のピルを飲み終えている時は、確認のダイアログではなく始められない説明のダイアログを出す', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration();
      await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSinglePillSheetGroup(
            lastTakenDate: DateTime.parse('2020-09-19'), restDurations: []),
        initialEndDate: null,
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification:
            RecordingCancelReminderLocalNotification(),
        registerReminderLocalNotification:
            RecordingRegisterReminderLocalNotification(),
      );

      expect(find.byType(InvalidAlreadyTakenPillDialog), findsOneWidget);
      expect(find.byType(RecordPageRestDurationDialog), findsNothing);
      expect(beginRestDuration.endDates, isEmpty);
    });

    testWidgets('保存を待つ間に呼び出し元の画面が破棄されても、リマインドは止め、SnackBar と画面の戻しはしない', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration()
        ..completer = Completer<void>();
      final cancelReminderLocalNotification =
          RecordingCancelReminderLocalNotification();
      final callerRoute = await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSinglePillSheetGroup(
            lastTakenDate: DateTime.parse('2020-09-18'), restDurations: []),
        initialEndDate: null,
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification: cancelReminderLocalNotification,
        registerReminderLocalNotification:
            RecordingRegisterReminderLocalNotification(),
      );

      await runIgnoringRenderFlexOverflow(() async {
        await tester.tap(find.byType(AppOutlinedButton));
        await tester.pump();
        // 保存の途中で、ダイアログの下にある呼び出し元の画面だけを取り除く
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .removeRoute(callerRoute);
        await tester.pump();
        beginRestDuration.completer!.complete();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      });

      expect(tester.takeException(), isNull);
      expect(beginRestDuration.endDates, [null]);
      expect(cancelReminderLocalNotification.callCount, 1);
      expect(find.byType(SnackBar), findsNothing);
      // 呼び出し元が無いため popUntil を呼ばず、確認のダイアログは残る
      expect(find.byType(RecordPageRestDurationDialog), findsOneWidget);
    });

    testWidgets('v2 で今日のピルを 2 錠とも飲み終えている時は、始められない説明のダイアログを出す', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration();
      await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSingleV2PillSheetGroup(todayTakenCount: 2),
        initialEndDate: null,
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification:
            RecordingCancelReminderLocalNotification(),
        registerReminderLocalNotification:
            RecordingRegisterReminderLocalNotification(),
      );

      expect(find.byType(InvalidAlreadyTakenPillDialog), findsOneWidget);
      expect(find.byType(RecordPageRestDurationDialog), findsNothing);
      expect(beginRestDuration.endDates, isEmpty);
    });

    testWidgets('v2 で今日のピルを 2 錠のうち 1 錠だけ飲んだ時は、確認のダイアログを出し、確定すると保存する', (
      WidgetTester tester,
    ) async {
      final beginRestDuration = RecordingBeginRestDuration();
      await showDialogFromCaller(
        tester,
        pillSheetGroup: buildSingleV2PillSheetGroup(todayTakenCount: 1),
        initialEndDate: null,
        beginRestDuration: beginRestDuration,
        cancelReminderLocalNotification:
            RecordingCancelReminderLocalNotification(),
        registerReminderLocalNotification:
            RecordingRegisterReminderLocalNotification(),
      );

      expect(find.byType(InvalidAlreadyTakenPillDialog), findsNothing);
      expect(find.byType(RecordPageRestDurationDialog), findsOneWidget);

      await runIgnoringRenderFlexOverflow(() async {
        await tester.tap(find.byType(AppOutlinedButton));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      });

      expect(beginRestDuration.endDates, [null]);
    });
  });
}
