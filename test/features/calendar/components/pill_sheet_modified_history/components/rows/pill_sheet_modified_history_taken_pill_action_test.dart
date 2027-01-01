import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history_value.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/core/pill_number.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/core/row_layout.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/rows/pill_sheet_modified_history_taken_pill_action.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../../../helper/mock.mocks.dart';

void main() {
  group('#PillSheetModifiedHistoryTakenPillAction', () {
    group('表示モードが cyclicSequential の場合', () {
      testWidgets(
          'lastTakenDate が服用終了予定日より2日以上後ろのピルシート(28錠)を含むスナップショットでも、例外を投げずにピル番号が表示される',
          (tester) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2020-10-10'));

        // 28錠のピルシートは 2020-09-01 開始で 2020-09-28 に服用終了予定。lastTakenDate から計算するピル番号は 9/29 で29、9/30 で30 になり、錠数を超える
        PillSheetGroup pillSheetGroup({required DateTime lastTakenDate}) =>
            PillSheetGroup(
              id: 'group_id',
              pillSheetIDs: ['pill_sheet_id_1'],
              pillSheets: [
                PillSheet.v1(
                  id: 'pill_sheet_id_1',
                  typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                  beginDate: DateTime(2020, 9, 1),
                  lastTakenDate: lastTakenDate,
                  createdAt: DateTime(2020, 9, 1),
                ),
              ],
              createdAt: DateTime(2020, 9, 1),
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            );
        final history = PillSheetModifiedHistory(
          id: 'taken_pill_history_id',
          actionType: PillSheetModifiedActionType.takenPill.name,
          estimatedEventCausingDate: DateTime(2020, 9, 30, 10),
          createdAt: DateTime(2020, 9, 30, 10),
          value:
              const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
          beforePillSheetGroup:
              pillSheetGroup(lastTakenDate: DateTime(2020, 9, 29)),
          afterPillSheetGroup:
              pillSheetGroup(lastTakenDate: DateTime(2020, 9, 30)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: PillSheetModifiedHistoryTakenPillAction(
                  premiumOrTrial: true,
                  estimatedEventCausingDate: history.estimatedEventCausingDate,
                  history: history,
                  value: history.value.takenPill,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(RowLayout), findsOneWidget);
        expect(find.byType(PillNumber), findsOneWidget);
        // before / after のどちらもピルシートの最後の番号 28 に収まり、開始と終了が逆転した「29-28日目」にならない
        expect(find.text('28日目'), findsOneWidget);
      });
    });

    group('表示モードが cyclicSequential で開始番号が 10 の場合', () {
      // 未服用の before は表示番号 0 ではなく開始番号の 1 つ前 (9) として扱われ、最初の服用記録が「1-10日目」にならない

      /// 開始番号 10 の cyclicSequential 表示のグループを、指定したピルシート 1 枚で作る
      PillSheetGroup pillSheetGroup({required PillSheet pillSheet}) =>
          PillSheetGroup(
            id: 'group_id',
            pillSheetIDs: ['pill_sheet_id_1'],
            pillSheets: [pillSheet],
            createdAt: DateTime(2020, 9, 1),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
          );

      testWidgets('v1 (1錠飲み) の最初の 1 錠の服用記録は「10日目」と表示される', (tester) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2020-09-01'));

        /// 2020-09-01 開始の 21 錠 v1 ピルシートを、指定した最終服用日で作る
        PillSheet pillSheet({required DateTime? lastTakenDate}) => PillSheet.v1(
              id: 'pill_sheet_id_1',
              typeInfo: PillSheetType.pillsheet_21.typeInfo,
              beginDate: DateTime(2020, 9, 1),
              lastTakenDate: lastTakenDate,
              createdAt: DateTime(2020, 9, 1),
            );
        final history = PillSheetModifiedHistory(
          id: 'taken_pill_history_id',
          actionType: PillSheetModifiedActionType.takenPill.name,
          estimatedEventCausingDate: DateTime(2020, 9, 1, 10),
          createdAt: DateTime(2020, 9, 1, 10),
          value:
              const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
          beforePillSheetGroup:
              pillSheetGroup(pillSheet: pillSheet(lastTakenDate: null)),
          afterPillSheetGroup: pillSheetGroup(
              pillSheet: pillSheet(lastTakenDate: DateTime(2020, 9, 1))),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: PillSheetModifiedHistoryTakenPillAction(
                  premiumOrTrial: true,
                  estimatedEventCausingDate: history.estimatedEventCausingDate,
                  history: history,
                  value: history.value.takenPill,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(PillNumber), findsOneWidget);
        expect(find.text('10日目'), findsOneWidget);
      });

      testWidgets('v2 (2錠飲み) の最初のピルの服用記録は「10日目」と表示される', (tester) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2020-09-01'));

        /// 2020-09-01 開始の 21 錠 v2 (2錠飲み) ピルシートを、指定した最終服用日まで服用済みで作る
        PillSheet pillSheet({required DateTime? lastTakenDate}) =>
            PillSheet.create(
              PillSheetType.pillsheet_21,
              beginDate: DateTime(2020, 9, 1),
              lastTakenDate: lastTakenDate,
              pillTakenCount: 2,
            );
        final history = PillSheetModifiedHistory(
          id: 'taken_pill_history_id',
          actionType: PillSheetModifiedActionType.takenPill.name,
          estimatedEventCausingDate: DateTime(2020, 9, 1, 10),
          createdAt: DateTime(2020, 9, 1, 10),
          value:
              const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
          beforePillSheetGroup:
              pillSheetGroup(pillSheet: pillSheet(lastTakenDate: null)),
          afterPillSheetGroup: pillSheetGroup(
              pillSheet: pillSheet(lastTakenDate: DateTime(2020, 9, 1))),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: PillSheetModifiedHistoryTakenPillAction(
                  premiumOrTrial: true,
                  estimatedEventCausingDate: history.estimatedEventCausingDate,
                  history: history,
                  value: history.value.takenPill,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(PillNumber), findsOneWidget);
        expect(find.text('10日目'), findsOneWidget);
      });
    });

    group('表示モードが cyclicSequential で開始番号が前のグループの続き (28 錠の次の 29) の場合', () {
      // 「＋ ピルシートを追加」が前のグループの最後の番号 + 1 を開始番号にする経路 (add_pill_sheet_group/provider.dart)。
      // 未服用の before の表示番号 (28) がピルシートの錠数 (28) と一致しても、1 つ前のピルシートの最後と誤認して null にせず「29日目」と表示する
      testWidgets('v1 (1錠飲み) の最初の 1 錠の服用記録は「29日目」と表示される', (tester) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2020-09-01'));

        /// 開始番号 29 の cyclicSequential 表示のグループを、2020-09-01 開始の 28 錠 v1 ピルシート 1 枚 (指定した最終服用日) で作る
        PillSheetGroup pillSheetGroup({required DateTime? lastTakenDate}) =>
            PillSheetGroup(
              id: 'group_id',
              pillSheetIDs: ['pill_sheet_id_1'],
              pillSheets: [
                PillSheet.v1(
                  id: 'pill_sheet_id_1',
                  typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                  beginDate: DateTime(2020, 9, 1),
                  lastTakenDate: lastTakenDate,
                  createdAt: DateTime(2020, 9, 1),
                ),
              ],
              createdAt: DateTime(2020, 9, 1),
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              displayNumberSetting:
                  const PillSheetGroupDisplayNumberSetting(beginPillNumber: 29),
            );
        final history = PillSheetModifiedHistory(
          id: 'taken_pill_history_id',
          actionType: PillSheetModifiedActionType.takenPill.name,
          estimatedEventCausingDate: DateTime(2020, 9, 1, 10),
          createdAt: DateTime(2020, 9, 1, 10),
          value:
              const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
          beforePillSheetGroup: pillSheetGroup(lastTakenDate: null),
          afterPillSheetGroup:
              pillSheetGroup(lastTakenDate: DateTime(2020, 9, 1)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: PillSheetModifiedHistoryTakenPillAction(
                  premiumOrTrial: true,
                  estimatedEventCausingDate: history.estimatedEventCausingDate,
                  history: history,
                  value: history.value.takenPill,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(PillNumber), findsOneWidget);
        expect(find.text('29日目'), findsOneWidget);
      });
    });

    group('最後の錠まで服用済みのピルシートがある場合', () {
      /// 表示モードが number のグループを、指定したピルシートで作る
      PillSheetGroup pillSheetGroup({required List<PillSheet> pillSheets}) =>
          PillSheetGroup(
            id: 'group_id',
            pillSheetIDs: pillSheets.map((pillSheet) => pillSheet.id!).toList(),
            pillSheets: pillSheets,
            createdAt: DateTime(2020, 9, 1),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

      /// 2020-09-28 (最後の錠の日) に服用お休みをして翌日に再開した 28 錠 v1 ピルシートを、指定した最終服用日で作る
      PillSheet restedPillSheet({required DateTime lastTakenDate}) =>
          PillSheet.v1(
            id: 'pill_sheet_id_1',
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: DateTime(2020, 9, 1),
            lastTakenDate: lastTakenDate,
            createdAt: DateTime(2020, 9, 1),
            restDurations: [
              RestDuration(
                id: 'rest_duration_id',
                beginDate: DateTime(2020, 9, 28),
                endDate: DateTime(2020, 9, 29),
                createdDate: DateTime(2020, 9, 28),
              ),
            ],
          );

      /// 指定した before / after の服用記録の行を表示する
      Future<void> pumpTakenPillAction(
        WidgetTester tester, {
        required DateTime estimatedEventCausingDate,
        required PillSheetGroup beforePillSheetGroup,
        required PillSheetGroup afterPillSheetGroup,
      }) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(estimatedEventCausingDate);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: PillSheetModifiedHistoryTakenPillAction(
                  premiumOrTrial: true,
                  estimatedEventCausingDate: estimatedEventCausingDate,
                  history: PillSheetModifiedHistory(
                    id: 'taken_pill_history_id',
                    actionType: PillSheetModifiedActionType.takenPill.name,
                    estimatedEventCausingDate: estimatedEventCausingDate,
                    createdAt: estimatedEventCausingDate,
                    value: const PillSheetModifiedHistoryValue(
                        takenPill: TakenPillValue()),
                    beforePillSheetGroup: beforePillSheetGroup,
                    afterPillSheetGroup: afterPillSheetGroup,
                  ),
                  value: const TakenPillValue(),
                ),
              ),
            ),
          ),
        );
      }

      /// 1 枚目の続きの 2020-09-29 開始の 28 錠 v1 ピルシートを、指定した最終服用日で作る
      PillSheet nextPillSheet({required DateTime? lastTakenDate}) =>
          PillSheet.v1(
            id: 'pill_sheet_id_2',
            groupIndex: 1,
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: DateTime(2020, 9, 29),
            lastTakenDate: lastTakenDate,
            createdAt: DateTime(2020, 9, 1),
          );

      testWidgets('最後の錠の日に服用お休みが重なった翌日の服用記録は「28番」と表示される', (tester) async {
        await pumpTakenPillAction(
          tester,
          estimatedEventCausingDate: DateTime(2020, 9, 29, 10),
          beforePillSheetGroup: pillSheetGroup(pillSheets: [
            restedPillSheet(lastTakenDate: DateTime(2020, 9, 28)),
          ]),
          afterPillSheetGroup: pillSheetGroup(pillSheets: [
            restedPillSheet(lastTakenDate: DateTime(2020, 9, 29)),
          ]),
        );

        expect(find.text('28番'), findsOneWidget);
      });

      testWidgets('v2 (2錠飲み) の最後の錠の 2 回目の服用記録は「28番」と表示される', (tester) async {
        final takenAllPillSheet = PillSheet.create(
          PillSheetType.pillsheet_28_0,
          beginDate: DateTime(2020, 9, 1),
          lastTakenDate: DateTime(2020, 9, 28),
          pillTakenCount: 2,
        ).copyWith(id: 'pill_sheet_id_1') as PillSheetV2;

        await pumpTakenPillAction(
          tester,
          estimatedEventCausingDate: DateTime(2020, 9, 28, 20),
          beforePillSheetGroup: pillSheetGroup(pillSheets: [
            takenAllPillSheet.copyWith(pills: [
              ...takenAllPillSheet.pills.take(27),
              takenAllPillSheet.pills.last.copyWith(
                  pillTakens: [takenAllPillSheet.pills.last.pillTakens.first]),
            ]),
          ]),
          afterPillSheetGroup: pillSheetGroup(pillSheets: [takenAllPillSheet]),
        );

        expect(find.text('28番'), findsOneWidget);
      });

      testWidgets('次のピルシートの最初の 1 錠の服用記録は「1番」と表示される', (tester) async {
        final takenAllPillSheet = PillSheet.v1(
          id: 'pill_sheet_id_1',
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: DateTime(2020, 9, 1),
          lastTakenDate: DateTime(2020, 9, 28),
          createdAt: DateTime(2020, 9, 1),
        );

        await pumpTakenPillAction(
          tester,
          estimatedEventCausingDate: DateTime(2020, 9, 29, 10),
          beforePillSheetGroup: pillSheetGroup(pillSheets: [
            takenAllPillSheet,
            nextPillSheet(lastTakenDate: null),
          ]),
          afterPillSheetGroup: pillSheetGroup(pillSheets: [
            takenAllPillSheet,
            nextPillSheet(lastTakenDate: DateTime(2020, 9, 29)),
          ]),
        );

        expect(find.text('1番'), findsOneWidget);
      });

      testWidgets('前のピルシートを 26 番までしか服用していない時は、次のピルシートの服用記録の番号を省略せず「27-1番」と表示される',
          (tester) async {
        final takenUntil26PillSheet = PillSheet.v1(
          id: 'pill_sheet_id_1',
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: DateTime(2020, 9, 1),
          lastTakenDate: DateTime(2020, 9, 26),
          createdAt: DateTime(2020, 9, 1),
        ) as PillSheetV1;

        await pumpTakenPillAction(
          tester,
          estimatedEventCausingDate: DateTime(2020, 9, 29, 10),
          beforePillSheetGroup: pillSheetGroup(pillSheets: [
            takenUntil26PillSheet,
            nextPillSheet(lastTakenDate: null),
          ]),
          afterPillSheetGroup: pillSheetGroup(pillSheets: [
            takenUntil26PillSheet.copyWith(lastTakenDate: DateTime(2020, 9, 28)),
            nextPillSheet(lastTakenDate: DateTime(2020, 9, 29)),
          ]),
        );

        expect(find.text('27-1番'), findsOneWidget);
      });

      testWidgets(
          '開始番号が 29 の cyclicSequential で 2 枚とも未服用の時は、2 枚目の服用記録の番号を省略せず「29-57日目」と表示される',
          (tester) async {
        /// 開始番号 29 の cyclicSequential 表示のグループを、2 枚の 28 錠 v1 ピルシート (指定した最終服用日) で作る
        PillSheetGroup cyclicSequentialPillSheetGroup({
          required DateTime? firstLastTakenDate,
          required DateTime? nextLastTakenDate,
        }) =>
            pillSheetGroup(pillSheets: [
              PillSheet.v1(
                id: 'pill_sheet_id_1',
                typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                beginDate: DateTime(2020, 9, 1),
                lastTakenDate: firstLastTakenDate,
                createdAt: DateTime(2020, 9, 1),
              ),
              nextPillSheet(lastTakenDate: nextLastTakenDate),
            ]).copyWith(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              displayNumberSetting:
                  const PillSheetGroupDisplayNumberSetting(beginPillNumber: 29),
            );

        await pumpTakenPillAction(
          tester,
          estimatedEventCausingDate: DateTime(2020, 9, 29, 10),
          beforePillSheetGroup: cyclicSequentialPillSheetGroup(
              firstLastTakenDate: null, nextLastTakenDate: null),
          afterPillSheetGroup: cyclicSequentialPillSheetGroup(
              firstLastTakenDate: DateTime(2020, 9, 28),
              nextLastTakenDate: DateTime(2020, 9, 29)),
        );

        expect(find.text('29-57日目'), findsOneWidget);
      });
    });
  });
}
