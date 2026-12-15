import 'package:flutter/rendering.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/record/components/button/cancel_button.dart';
import 'package:pilll/features/record/components/button/record_page_button.dart';
import 'package:pilll/features/record/components/button/rest_duration_button.dart';
import 'package:pilll/features/record/components/button/taken_button.dart';
import 'package:pilll/provider/revert_take_pill.dart';
import 'package:pilll/provider/take_pill.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helper/fake.dart';
import '../../../../helper/mock.mocks.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    initializeDateFormatting('ja_JP');
    Environment.isTest = true;
    for (var element in RendererBinding.instance.renderViews) {
      element.configuration = TestViewConfiguration.fromView(
        view: WidgetsBinding.instance.platformDispatcher.views.single,
        size: const Size(375.0, 667.0),
      );
    }
  });

  group('#RecordPageButton', () {
    group('#RestDurationButton', () {
      testWidgets('pill sheet has activeRestDuration', (
        WidgetTester tester,
      ) async {
        final firstPillSheetBeginDate = now().subtract(
          const Duration(days: 10),
        );
        var pillSheets = [
          PillSheet.v1(
            id: "pill_sheet_id_1",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate,
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_2",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 28)),
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_3",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 56)),
            lastTakenDate: null,
            createdAt: now(),
          ),
        ];
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: pillSheets.map((e) => e.id!).toList(),
          pillSheets: pillSheets,
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // Reason for subtract seconds: 1, pass condition of if (restDurations.last.beginDate.isBefore(now()))
        final activePillSheet = pillSheetGroup.activePillSheet!.copyWith(
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: now().subtract(const Duration(seconds: 1)),
              createdDate: now(),
              endDate: null,
            ),
          ],
        );
        pillSheets.replaceRange(0, 1, [activePillSheet]);
        expect(activePillSheet.activeRestDuration, isNotNull);
        expect(pillSheetGroup.activePillSheet, activePillSheet);

        await tester.pumpWidget(
          ProviderScope(
            overrides: const [],
            child: MaterialApp(
              home: Material(
                child: RecordPageButton(
                  pillSheetGroup: pillSheetGroup,
                  currentPillSheet: activePillSheet,
                  userIsPremiumOtTrial: false,
                  user: FakeUser(),
                  setting: const Setting(
                    pillNumberForFromMenstruation: 1,
                    durationMenstruation: 4,
                    reminderTimes: [],
                    timezoneDatabaseName: null,
                    partnerNotificationTime: null,
                    partnerNotificationMessage: null,
                    isOnReminder: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate((widget) => widget is RestDurationButton),
          findsOneWidget,
        );
      });
    });
    group('#CancelButton', () {
      testWidgets('activePillSheet.todayPillIsAlreadyTaken', (
        WidgetTester tester,
      ) async {
        final firstPillSheetBeginDate = now().subtract(
          const Duration(days: 10),
        );
        var pillSheets = [
          PillSheet.v1(
            id: "pill_sheet_id_1",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate,
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_2",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 28)),
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_3",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 56)),
            lastTakenDate: null,
            createdAt: now(),
          ),
        ];
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: pillSheets.map((e) => e.id!).toList(),
          pillSheets: pillSheets,
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        final activePillSheet = (pillSheetGroup.activePillSheet!.copyWith(
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: now().subtract(const Duration(days: 1)),
              createdDate: now().subtract(const Duration(days: 1)),
              endDate: now(),
            ),
          ],
        ) as PillSheetV1)
            .copyWith(lastTakenDate: now());
        pillSheets.replaceRange(0, 1, [activePillSheet]);
        expect(activePillSheet.activeRestDuration, isNull);
        expect(activePillSheet.todayPillIsAlreadyTaken, true);
        expect(pillSheetGroup.activePillSheet, activePillSheet);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              revertTakePillProvider.overrideWith(
                (ref) => MockRevertTakePill(),
              ),
            ],
            child: MaterialApp(
              home: Material(
                child: RecordPageButton(
                  pillSheetGroup: pillSheetGroup,
                  currentPillSheet: activePillSheet,
                  userIsPremiumOtTrial: false,
                  user: FakeUser(),
                  setting: const Setting(
                    pillNumberForFromMenstruation: 1,
                    durationMenstruation: 4,
                    reminderTimes: [],
                    timezoneDatabaseName: null,
                    partnerNotificationTime: null,
                    partnerNotificationMessage: null,
                    isOnReminder: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate((widget) => widget is CancelButton),
          findsOneWidget,
        );
      });
    });
    group('#TakenButton', () {
      testWidgets('show TakenButton', (WidgetTester tester) async {
        final firstPillSheetBeginDate = now().subtract(
          const Duration(days: 10),
        );
        var pillSheets = [
          PillSheet.v1(
            id: "pill_sheet_id_1",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate,
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_2",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 28)),
            lastTakenDate: null,
            createdAt: now(),
          ),
          PillSheet.v1(
            id: "pill_sheet_id_3",
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: firstPillSheetBeginDate.add(const Duration(days: 56)),
            lastTakenDate: null,
            createdAt: now(),
          ),
        ];
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: pillSheets.map((e) => e.id!).toList(),
          pillSheets: pillSheets,
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // Reason for subtract seconds: 1, pass condition of if (restDurations.last.endDate.isBefore(now()))
        final activePillSheet = (pillSheetGroup.activePillSheet!.copyWith(
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: now().subtract(const Duration(days: 1)),
              createdDate: now().subtract(const Duration(days: 1)),
              endDate: now().subtract(const Duration(seconds: 1)),
            ),
          ],
        ) as PillSheetV1)
            .copyWith(lastTakenDate: yesterday());
        pillSheets.replaceRange(0, 1, [activePillSheet]);
        expect(activePillSheet.activeRestDuration, isNull);
        expect(activePillSheet.todayPillIsAlreadyTaken, false);
        expect(pillSheetGroup.activePillSheet, activePillSheet);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [takePillProvider.overrideWith((ref) => MockTakePill())],
            child: MaterialApp(
              home: Material(
                child: RecordPageButton(
                  pillSheetGroup: pillSheetGroup,
                  currentPillSheet: activePillSheet,
                  userIsPremiumOtTrial: false,
                  user: FakeUser(),
                  setting: const Setting(
                    pillNumberForFromMenstruation: 1,
                    durationMenstruation: 4,
                    reminderTimes: [],
                    timezoneDatabaseName: null,
                    partnerNotificationTime: null,
                    partnerNotificationMessage: null,
                    isOnReminder: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate((widget) => widget is TakenButton),
          findsOneWidget,
        );
      });
    });
  });
}
