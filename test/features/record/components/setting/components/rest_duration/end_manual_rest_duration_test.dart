import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/end_manual_rest_duration.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';

import '../../../../../../helper/fake.dart';
import '../../../../../../helper/mock.mocks.dart';

/// 呼ばれた回数を記録する [EndRestDuration]。[completer] がある時はそれが終わるまで、[error] がある時はそれを投げて保存を終える
class RecordingEndRestDuration extends Fake implements EndRestDuration {
  /// 呼ばれた回数
  int callCount = 0;

  /// 保存を終える時点を決める。null の時はすぐに終える
  Completer<void>? completer;

  /// 保存の失敗として投げる値。null の時は成功する
  Object? error;

  @override
  Future<PillSheetGroup> call({
    required RestDuration restDuration,
    required PillSheet activePillSheet,
    required PillSheetGroup pillSheetGroup,
  }) async {
    callCount++;
    await completer?.future;
    if (error != null) {
      throw error!;
    }
    return pillSheetGroup;
  }
}

/// 呼ばれた回数を記録する [RegisterReminderLocalNotification]
class RecordingRegisterReminderLocalNotification extends Fake
    implements RegisterReminderLocalNotification {
  /// 呼ばれた回数
  int callCount = 0;

  @override
  Future<void> call() async {
    callCount++;
  }
}

/// 2020-09-01 に始まる 28 錠のピルシート 1 枚で、2020-09-17 まで服用し、2020-09-18 から服用お休みが続いているピルシートグループ
PillSheetGroup buildPillSheetGroupInRestDuration() {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: DateTime.parse('2020-09-17'),
        createdAt: DateTime.parse('2020-09-01'),
        restDurations: [
          RestDuration(
            id: 'rest_duration_id',
            beginDate: DateTime.parse('2020-09-18'),
            createdDate: DateTime.parse('2020-09-18'),
          ),
        ],
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
  );
}

/// 最初の画面の上に呼び出し元の画面を積み、そこから [endManualRestDuration] を呼ぶボタンを押した直後の画面にする。
/// 呼び出し元の画面の route を返す (保存の途中で呼び出し元を破棄するテストが使う)
Future<Route<void>> callFromCaller(
  WidgetTester tester, {
  required RecordingEndRestDuration endRestDuration,
  required RecordingRegisterReminderLocalNotification
      registerReminderLocalNotification,
}) async {
  final pillSheetGroup = buildPillSheetGroupInRestDuration();
  final callerRoute = MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => endManualRestDuration(
            context,
            ref,
            restDuration: pillSheetGroup.pillSheets[0].restDurations.last,
            activePillSheet: pillSheetGroup.pillSheets[0],
            pillSheetGroup: pillSheetGroup,
          ),
          child: const Text('caller'),
        ),
      ),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        endRestDurationProvider.overrideWith((ref) => endRestDuration),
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
  await tester.tap(find.text('caller'));
  await tester.pump();
  return callerRoute;
}

void main() {
  setUp(() {
    analytics = FakeAnalytics();
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('#endManualRestDuration', () {
    testWidgets('保存に成功すると、リマインドを登録しなおし、最初の画面まで戻って SnackBar を出す', (
      WidgetTester tester,
    ) async {
      final endRestDuration = RecordingEndRestDuration();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await callFromCaller(
        tester,
        endRestDuration: endRestDuration,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );
      await tester.pumpAndSettle();

      expect(endRestDuration.callCount, 1);
      expect(registerReminderLocalNotification.callCount, 1);
      expect(find.text('caller'), findsNothing);
      expect(find.text('first'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('保存に失敗すると、リマインドを登録しなおさず、画面も戻さず SnackBar も出さない', (
      WidgetTester tester,
    ) async {
      final endRestDuration = RecordingEndRestDuration()
        ..error = Exception('batch commit failed');
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      await callFromCaller(
        tester,
        endRestDuration: endRestDuration,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );
      await tester.pumpAndSettle();

      expect(endRestDuration.callCount, 1);
      expect(registerReminderLocalNotification.callCount, 0);
      expect(find.text('caller'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('保存を待つ間に呼び出し元の画面が破棄されても、リマインドは登録しなおし、SnackBar は出さない', (
      WidgetTester tester,
    ) async {
      final endRestDuration = RecordingEndRestDuration()
        ..completer = Completer<void>();
      final registerReminderLocalNotification =
          RecordingRegisterReminderLocalNotification();
      final callerRoute = await callFromCaller(
        tester,
        endRestDuration: endRestDuration,
        registerReminderLocalNotification: registerReminderLocalNotification,
      );
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .removeRoute(callerRoute);
      await tester.pump();
      endRestDuration.completer!.complete();
      await tester.pumpAndSettle();

      expect(registerReminderLocalNotification.callCount, 1);
      expect(find.text('first'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
