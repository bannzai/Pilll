import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history_value.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/core/row_layout.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/pill_sheet_modified_history_list.dart';
import 'package:pilll/features/error/error_boundary.dart';
import 'package:pilll/features/error/page.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../helper/mock.mocks.dart';

void main() {
  group('#PillSheetModifiedHistoryList', () {
    testWidgets('描画に失敗する履歴が1件あっても、その履歴だけが fallback の表示になり、同じ一覧の他の履歴は表示される',
        (tester) async {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-29'));

      PillSheetGroup pillSheetGroup({required List<PillSheet> pillSheets}) =>
          PillSheetGroup(
            id: 'group_id',
            pillSheetIDs: ['pill_sheet_id_1'],
            pillSheets: pillSheets,
            createdAt: DateTime(2020, 9, 1),
          );
      PillSheet pillSheet({required DateTime lastTakenDate}) => PillSheet.v1(
            id: 'pill_sheet_id_1',
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: DateTime(2020, 9, 1),
            lastTakenDate: lastTakenDate,
            createdAt: DateTime(2020, 9, 1),
          );
      final displayableHistory = PillSheetModifiedHistory(
        id: 'displayable_history_id',
        actionType: PillSheetModifiedActionType.takenPill.name,
        estimatedEventCausingDate: DateTime(2020, 9, 11, 10),
        createdAt: DateTime(2020, 9, 11, 10),
        value: const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
        beforePillSheetGroup: pillSheetGroup(
            pillSheets: [pillSheet(lastTakenDate: DateTime(2020, 9, 10))]),
        afterPillSheetGroup: pillSheetGroup(
            pillSheets: [pillSheet(lastTakenDate: DateTime(2020, 9, 11))]),
      );
      // ピルシートが空のスナップショットは lastTakenPillSheetOrFirstPillSheet の pillSheets[0] で RangeError になり、行の build が失敗する
      final undisplayableHistory = PillSheetModifiedHistory(
        id: 'undisplayable_history_id',
        actionType: PillSheetModifiedActionType.takenPill.name,
        estimatedEventCausingDate: DateTime(2020, 9, 10, 10),
        createdAt: DateTime(2020, 9, 10, 10),
        value: const PillSheetModifiedHistoryValue(takenPill: TakenPillValue()),
        beforePillSheetGroup: pillSheetGroup(pillSheets: []),
        afterPillSheetGroup: pillSheetGroup(pillSheets: []),
      );

      final originalErrorWidgetBuilder = ErrorWidget.builder;
      // テスト環境では ForceUpdate が ErrorWidget.builder を設定しないため、本番と同じ builder をこのテストの間だけ設定する。
      // flutter_test はテストの終了時に ErrorWidget.builder が元に戻っていることを検査するため、テストの本体の中で戻す
      ErrorWidget.builder =
          (details) => buildErrorWidget(details: details, reload: () {});
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: SingleChildScrollView(
                  child: PillSheetModifiedHistoryList(
                    pillSheetModifiedHistories: [
                      displayableHistory,
                      undisplayableHistory
                    ],
                    premiumOrTrial: true,
                  ),
                ),
              ),
            ),
          ),
        );

        // 行の build の例外は FlutterError に報告されたうえで、その行だけが fallback の表示に差し替わる
        expect(tester.takeException(), isNotNull);
        expect(find.byType(UniversalErrorPage), findsNothing);
        expect(find.byType(ErrorBoundary), findsNWidgets(2));
        // 描画できる履歴は通常の行として表示される
        expect(
          find.descendant(
              of: find.byType(ErrorBoundary).first,
              matching: find.byType(RowLayout)),
          findsOneWidget,
        );
        // 描画に失敗した履歴は通常の行の代わりに fallback の Text だけが表示される
        expect(
          find.descendant(
              of: find.byType(ErrorBoundary).last,
              matching: find.byType(RowLayout)),
          findsNothing,
        );
        expect(
          find.descendant(
              of: find.byType(ErrorBoundary).last, matching: find.byType(Text)),
          findsOneWidget,
        );
      } finally {
        ErrorWidget.builder = originalErrorWidgetBuilder;
      }
    });
    group('日付が空いた行の間の点線', () {
      // estimatedEventCausingDate の日時に起きた、ピルシートの追加の履歴を返す。行の描画にピルシートの中身を要らない種類の履歴を選んでいる
      PillSheetModifiedHistory createdPillSheetHistory({
        required DateTime estimatedEventCausingDate,
      }) => PillSheetModifiedHistory(
        id: 'history_id_${estimatedEventCausingDate.toIso8601String()}',
        actionType: PillSheetModifiedActionType.createdPillSheet.name,
        estimatedEventCausingDate: estimatedEventCausingDate,
        createdAt: estimatedEventCausingDate,
        value: const PillSheetModifiedHistoryValue(),
        beforePillSheetGroup: null,
        afterPillSheetGroup: null,
      );
      // histories を渡した PillSheetModifiedHistoryList を描画する。today() が読む todayRepository を差し替える副作用がある
      Future<void> pumpList(
        WidgetTester tester, {
        required List<PillSheetModifiedHistory> histories,
      }) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2026-12-29'));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            ],
            child: MaterialApp(
              home: Material(
                child: SingleChildScrollView(
                  child: PillSheetModifiedHistoryList(
                    pillSheetModifiedHistories: histories,
                    premiumOrTrial: true,
                  ),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets('新しい順に 2 日空いた 2 行の間に点線が出る', (tester) async {
        await pumpList(
          tester,
          histories: [
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 27, 10),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 10),
            ),
          ],
        );
        expect(find.byType(SvgPicture), findsOneWidget);
      });
      testWidgets('12/28・12/25・12/2 の 3 行では、行の間の 2 か所に点線が出る', (tester) async {
        await pumpList(
          tester,
          histories: [
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 28, 10),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 10),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 2, 10),
            ),
          ],
        );
        expect(find.byType(SvgPicture), findsNWidgets(2));
      });
      testWidgets('新しい順に 1 日違いの 2 行の間には点線が出ない', (tester) async {
        await pumpList(
          tester,
          histories: [
            // 時刻の差が 24 時間未満でも日付が 1 日違う境界
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 26, 0, 1),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 23, 59),
            ),
          ],
        );
        expect(find.byType(SvgPicture), findsNothing);
      });
      testWidgets('同じ日の 2 行の間には点線が出ない', (tester) async {
        await pumpList(
          tester,
          histories: [
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 23, 59),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 0, 1),
            ),
          ],
        );
        expect(find.byType(SvgPicture), findsNothing);
      });
      testWidgets('表示しない種類の履歴が間に挟まっても、表示される 1 日違いの 2 行の間には点線が出ない',
          (tester) async {
        await pumpList(tester, histories: [
          // 新しい版のアプリが書いた、今のアプリが知らない種類の履歴は一覧に出ない
          PillSheetModifiedHistory(
            id: 'unknown_action_history_id',
            actionType: 'unknownActionTypeOfNewerApp',
            estimatedEventCausingDate: DateTime(2026, 12, 28, 10),
            createdAt: DateTime(2026, 12, 28, 10),
            value: const PillSheetModifiedHistoryValue(),
            beforePillSheetGroup: null,
            afterPillSheetGroup: null,
          ),
          createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 25, 10)),
          createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 24, 10)),
        ]);
        expect(find.byType(SvgPicture), findsNothing);
      });
      testWidgets('表示しない種類の履歴を挟んで 2 日空いた、表示される 2 行の間には点線が出る',
          (tester) async {
        await pumpList(tester, histories: [
          createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 28, 10)),
          PillSheetModifiedHistory(
            id: 'unknown_action_history_id',
            actionType: 'unknownActionTypeOfNewerApp',
            estimatedEventCausingDate: DateTime(2026, 12, 27, 10),
            createdAt: DateTime(2026, 12, 27, 10),
            value: const PillSheetModifiedHistoryValue(),
            beforePillSheetGroup: null,
            afterPillSheetGroup: null,
          ),
          createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 26, 10)),
        ]);
        expect(find.byType(SvgPicture), findsOneWidget);
      });
      testWidgets('月をまたいで日付が空いた 2 行は月の見出しで分かれ、点線は出ない', (tester) async {
        await pumpList(
          tester,
          histories: [
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 12, 3, 10),
            ),
            createdPillSheetHistory(
              estimatedEventCausingDate: DateTime(2026, 11, 28, 10),
            ),
          ],
        );
        expect(find.byType(SvgPicture), findsNothing);
      });
    });
  });
}
