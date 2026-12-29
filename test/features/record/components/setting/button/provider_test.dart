import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history.codegen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../helper/mock.mocks.dart';

// NOTE: DatePickerの表示制御により、最後に服用記録をつけた日付(lastTakenDate)+1以上の日付は選択できない
void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  /// 1枚目に終了済みの服用お休み (12/26 - 12/29)、2枚目に [restDuration] を持つ、28錠3枚のピルシートグループを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
  PillSheetGroup pillSheetGroupOf({
    required RestDuration restDuration,
    required String? finishedRestDurationID,
    required DateTime thirdPillSheetBeginDate,
    required bool isV2,
  }) {
    final beginDates = [
      DateTime.parse("2026-11-29"),
      DateTime.parse("2026-12-30"),
      thirdPillSheetBeginDate,
    ];
    final restDurationsByPillSheet = [
      [
        RestDuration(
          id: finishedRestDurationID,
          beginDate: DateTime.parse("2026-12-26"),
          endDate: DateTime.parse("2026-12-29"),
          createdDate: DateTime.parse("2026-12-29"),
        ),
      ],
      [restDuration],
      <RestDuration>[],
    ];
    // 1枚目だけ最後の錠 (12/26) まで服用済み
    final lastTakenDates = [DateTime.parse("2026-12-26"), null, null];
    return PillSheetGroup(
      id: "group_id",
      pillSheetIDs: [
        for (var i = 0; i < 3; i++) "pill_sheet_id_${i + 1}",
      ],
      pillSheets: [
        for (var i = 0; i < 3; i++)
          if (isV2)
            PillSheet.v2(
              id: "pill_sheet_id_${i + 1}",
              groupIndex: i,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              beginDate: beginDates[i],
              createdAt: DateTime.parse("2026-11-29"),
              restDurations: restDurationsByPillSheet[i],
              pills: Pill.testGenerateAndIterateTo(
                pillSheetType: PillSheetType.pillsheet_28_0,
                fromDate: beginDates[i],
                lastTakenDate: lastTakenDates[i],
                pillTakenCount: 2,
              ),
            )
          else
            PillSheet.v1(
              id: "pill_sheet_id_${i + 1}",
              groupIndex: i,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              beginDate: beginDates[i],
              lastTakenDate: lastTakenDates[i],
              createdAt: DateTime.parse("2026-11-29"),
              restDurations: restDurationsByPillSheet[i],
            ),
      ],
      createdAt: DateTime.parse("2026-11-29"),
    );
  }

  group("#beginRestDuration", () {
    test("ピルシートが1枚の時。未服用の場合は当日から服用お休み開始", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;
      final notYetEndRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now(),
        createdDate: now(),
        endDate: null,
      );

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet = PillSheet.v1(
        id: "pill_sheet_id_1",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: null,
        beginDate: now(),
        createdAt: now(),
      );
      final updatedPillSheet = pillSheet.copyWith(
        restDurations: [notYetEndRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [pillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final updatedPillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [updatedPillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createBeganRestDurationAction(
        restDuration: notYetEndRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final beginRestDuration = BeginRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await beginRestDuration.call(
          pillSheetGroup: pillSheetGroup, endDate: null);

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test("ピルシートが1枚の時。服用済みの場合は次の日から服用お休み開始", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;
      final notYetEndRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now().addDays(1),
        createdDate: now(),
        endDate: null,
      );

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet = PillSheet.v1(
        id: "pill_sheet_id_1",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: now(),
        beginDate: now(),
        createdAt: now(),
      );
      final updatedPillSheet = pillSheet.copyWith(
        restDurations: [notYetEndRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [pillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final updatedPillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [updatedPillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createBeganRestDurationAction(
        restDuration: notYetEndRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final beginRestDuration = BeginRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await beginRestDuration.call(
          pillSheetGroup: pillSheetGroup, endDate: null);

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test(
      "ピルシートが複数枚。最後に服用記録がついたピルシートに未服用のピルがある。最後に服用記録がついたピルシートに次の日から服用お休み期間が適応される",
      () async {
        var mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-19");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);

        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now().addDays(-2),
          beginDate: now().addDays(-28),
          createdAt: now(),
        );
        expect(pillSheet1.isTakenAll, false);

        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: now(),
          createdAt: now(),
        );
        final notYetEndRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: pillSheet1.lastTakenDate!.addDays(1),
          createdDate: now(),
          endDate: null,
        );
        final updatedPillSheet = pillSheet1.copyWith(
          restDurations: [notYetEndRestDuration],
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet, pillSheet2],
        );

        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createBeganRestDurationAction(
          restDuration: notYetEndRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final beginRestDuration = BeginRestDuration(
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await beginRestDuration.call(
            pillSheetGroup: pillSheetGroup, endDate: null);

        verify(batchFactory.batch()).called(1);

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );
    test("ピルシートが複数枚。最後に服用記録がついたピルシートがすべて服用済み。次のピルシートに服用お休み期間が適応される", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet1 = PillSheet.v1(
        id: "pill_sheet_id_1",
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: now().addDays(-1),
        beginDate: now().addDays(-28),
        createdAt: now(),
      );
      expect(pillSheet1.isTakenAll, true);

      final pillSheet2 = PillSheet.v1(
        id: "pill_sheet_id_2",
        groupIndex: 1,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: null,
        beginDate: now(),
        createdAt: now(),
      );
      final notYetEndRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now(),
        createdDate: now(),
        endDate: null,
      );
      final updatedPillSheet = pillSheet2.copyWith(
        restDurations: [notYetEndRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
        pillSheets: [pillSheet1, pillSheet2],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final updatedPillSheetGroup = pillSheetGroup.copyWith(
        pillSheets: [pillSheet1, updatedPillSheet],
      );

      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createBeganRestDurationAction(
        restDuration: notYetEndRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final beginRestDuration = BeginRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await beginRestDuration.call(
          pillSheetGroup: pillSheetGroup, endDate: null);

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test("endDateありで開始するとrestDurationにendDateが入り、2枚目のbeginDateが予定終了日+1日になる",
        () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      // 9/19から9/24の前日までの5日間お休みする。1枚目(28錠)は9/10開始なので、お休みの全日数を含めると10/12に服用が終わる
      final plannedEndDate = DateTime.parse("2020-09-24");
      final pillSheet1 = PillSheet.v1(
        id: "pill_sheet_id_1",
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: DateTime.parse("2020-09-18"),
        beginDate: DateTime.parse("2020-09-10"),
        createdAt: now(),
      );
      final pillSheet2 = PillSheet.v1(
        id: "pill_sheet_id_2",
        groupIndex: 1,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: null,
        beginDate: DateTime.parse("2020-10-08"),
        createdAt: now(),
      );
      final plannedRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2020-09-19"),
        createdDate: now(),
        endDate: plannedEndDate,
      );
      final updatedPillSheet1 = pillSheet1.copyWith(
        restDurations: [plannedRestDuration],
      );
      final updatedPillSheet2 = pillSheet2.copyWith(
        beginDate: DateTime.parse("2020-10-13"),
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
        pillSheets: [pillSheet1, pillSheet2],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final updatedPillSheetGroup = pillSheetGroup.copyWith(
        pillSheets: [updatedPillSheet1, updatedPillSheet2],
      );

      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createBeganRestDurationAction(
        restDuration: plannedRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final beginRestDuration = BeginRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await beginRestDuration.call(
        pillSheetGroup: pillSheetGroup,
        endDate: plannedEndDate,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    group("終了済みの服用お休みの後に服用記録を付けずに服用お休みを開始する場合", () {
      /// 2026-10-13 開始で 10/25 まで服用済みの pillsheet_28_0 のピルシートを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
      PillSheet pillSheet({required bool isV2}) {
        final beginDate = DateTime.parse("2026-10-13");
        final lastTakenDate = DateTime.parse("2026-10-25");
        final restDurations = [
          RestDuration(
            id: "finished_rest_duration_id",
            beginDate: DateTime.parse("2026-10-26"),
            endDate: DateTime.parse("2026-10-29"),
            createdDate: DateTime.parse("2026-10-26"),
          ),
        ];
        if (isV2) {
          return PillSheet.v2(
            id: "pill_sheet_id_1",
            groupIndex: 0,
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: beginDate,
            createdAt: beginDate,
            restDurations: restDurations,
            pills: Pill.testGenerateAndIterateTo(
              pillSheetType: PillSheetType.pillsheet_28_0,
              fromDate: beginDate,
              lastTakenDate: lastTakenDate,
              pillTakenCount: 2,
            ),
          );
        }
        return PillSheet.v1(
          id: "pill_sheet_id_1",
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: beginDate,
          lastTakenDate: lastTakenDate,
          createdAt: beginDate,
          restDurations: restDurations,
        );
      }

      /// [pillSheet] を持つグループで今日 (2026-10-29) から服用お休みを開始し、保存されたピルシートグループを返す
      Future<PillSheetGroup> beginRestDurationAndCaptureGroup(
          {required PillSheet pillSheet}) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2026-10-29"));
        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(batchSetPillSheetGroup(any, any)).thenAnswer((invocation) =>
            invocation.positionalArguments[1] as PillSheetGroup);
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(any, any)).thenReturn(null);

        await BeginRestDuration(
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        ).call(
          pillSheetGroup: PillSheetGroup(
            id: "group_id",
            pillSheetIDs: ["pill_sheet_id_1"],
            pillSheets: [pillSheet],
            createdAt: DateTime.parse("2026-10-13"),
          ),
          endDate: null,
        );
        return verify(batchSetPillSheetGroup(batch, captureAny)).captured.single
            as PillSheetGroup;
      }

      test("v1: 追加される服用お休みは終了済みの服用お休みの終了日から始まる", () async {
        final updatedPillSheetGroup = await beginRestDurationAndCaptureGroup(
            pillSheet: pillSheet(isV2: false));

        expect(
            updatedPillSheetGroup.pillSheets.first.restDurations.last.beginDate,
            DateTime.parse("2026-10-29"));
      });

      group("v2", () {
        test("追加される服用お休みは終了済みの服用お休みの終了日から始まる", () async {
          final updatedPillSheetGroup = await beginRestDurationAndCaptureGroup(
              pillSheet: pillSheet(isV2: true));

          expect(
              updatedPillSheetGroup
                  .pillSheets.first.restDurations.last.beginDate,
              DateTime.parse("2026-10-29"));
        });
      });
    });
  });
  group("#endRestDuration", () {
    /// [restDuration] を終了し、保存されたピルシートグループを返す
    Future<PillSheetGroup> endRestDuration({
      required PillSheetGroup pillSheetGroup,
      required RestDuration restDuration,
    }) async {
      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(batchSetPillSheetGroup(any, any)).thenAnswer(
          (invocation) => invocation.positionalArguments[1] as PillSheetGroup);
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(any, any)).thenReturn(null);

      await EndRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      ).call(
        pillSheetGroup: pillSheetGroup,
        restDuration: restDuration,
      );

      verify(batch.commit()).called(1);
      return verify(batchSetPillSheetGroup(batch, captureAny)).captured.single
          as PillSheetGroup;
    }

    test("group has only one pill sheet", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final notYetEndRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now().subtract(const Duration(days: 1)),
        createdDate: now().subtract(const Duration(days: 1)),
        endDate: null,
      );
      final endedRestDuration = notYetEndRestDuration.copyWith(endDate: now());

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet = PillSheet.v1(
        id: "pill_sheet_id_1",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: now(),
        lastTakenDate: null,
        restDurations: [notYetEndRestDuration],
        createdAt: now(),
      );
      final updatedPillSheet = pillSheet.copyWith(
        restDurations: [endedRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [pillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final updatedPillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [updatedPillSheet],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createEndedRestDurationAction(
        restDuration: endedRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final endRestDuration = EndRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await endRestDuration.call(
        pillSheetGroup: pillSheetGroup,
        restDuration: notYetEndRestDuration,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });
    test("group has three pill sheets", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final notYetEndRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now().subtract(const Duration(days: 1)),
        createdDate: now().subtract(const Duration(days: 1)),
        endDate: null,
      );
      final endedRestDuration = notYetEndRestDuration.copyWith(endDate: now());

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final firstPillSheetBeginDate = now().subtract(const Duration(days: 10));
      var pillSheets = [
        PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: firstPillSheetBeginDate,
          lastTakenDate: null,
          restDurations: [notYetEndRestDuration],
          createdAt: now(),
        ),
        PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: firstPillSheetBeginDate.add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
        ),
        PillSheet.v1(
          id: "pill_sheet_id_3",
          groupIndex: 2,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: firstPillSheetBeginDate.add(const Duration(days: 56)),
          lastTakenDate: null,
          createdAt: now(),
        ),
      ];
      final updatedPillShee$1 = pillSheets[0].copyWith(
        restDurations: [endedRestDuration],
      );
      final updatedPillShee$2 = pillSheets[1].copyWith(
        beginDate: updatedPillShee$1.estimatedEndTakenDate.add(
          const Duration(days: 1),
        ),
      );
      final updatedPillShee$3 = pillSheets[2].copyWith(
        beginDate: updatedPillShee$2.estimatedEndTakenDate.add(
          const Duration(days: 1),
        ),
      );
      final updatedPillSheets = [
        updatedPillShee$1,
        updatedPillShee$2,
        updatedPillShee$3,
      ];

      expect(
        isSameDay(pillSheets[0].beginDate, updatedPillShee$1.beginDate),
        true,
      );
      expect(
        isSameDay(pillSheets[1].beginDate, updatedPillShee$2.beginDate),
        false,
      );
      expect(
        isSameDay(pillSheets[2].beginDate, updatedPillShee$3.beginDate),
        false,
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: pillSheets.map((e) => e.id!).toList(),
        pillSheets: pillSheets,
        createdAt: now(),
      );
      final updatedPillSheetGroup = pillSheetGroup.copyWith(
        pillSheets: updatedPillSheets,
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createEndedRestDurationAction(
        restDuration: endedRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final endRestDuration = EndRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await endRestDuration.call(
        pillSheetGroup: pillSheetGroup,
        restDuration: notYetEndRestDuration,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test(
        "endDateが未来の服用お休み期間を今日で終了すると、endDateが今日になり2枚目のbeginDateが今日までの服用お休みで再計算される",
        () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final plannedRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: DateTime.parse("2020-09-17"),
        createdDate: DateTime.parse("2020-09-17"),
        endDate: DateTime.parse("2020-09-24"),
      );
      final endedRestDuration = plannedRestDuration.copyWith(endDate: now());

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheets = [
        PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: DateTime.parse("2020-09-10"),
          lastTakenDate: null,
          restDurations: [plannedRestDuration],
          createdAt: now(),
        ),
        PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          // 予定の終了日(9/24)まで全日数含めた値で確定されていた開始日
          beginDate: DateTime.parse("2020-10-15"),
          lastTakenDate: null,
          createdAt: now(),
        ),
      ];
      expect(pillSheets[0].activeRestDuration, plannedRestDuration);

      final updatedPillSheet1 = pillSheets[0].copyWith(
        restDurations: [endedRestDuration],
      );
      final updatedPillSheet2 = pillSheets[1].copyWith(
        beginDate: updatedPillSheet1.estimatedEndTakenDate.add(
          const Duration(days: 1),
        ),
      );
      // 9/17から今日(9/19)までの2日だけ数えるので、2枚目は予定の終了日までの全日数で確定されていた10/15より早くなる
      expect(
          updatedPillSheet2.beginDate.isBefore(pillSheets[1].beginDate), true);
      expect(updatedPillSheet1.activeRestDuration, null);

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: pillSheets.map((e) => e.id!).toList(),
        pillSheets: pillSheets,
        createdAt: now(),
      );
      final updatedPillSheetGroup = pillSheetGroup.copyWith(
        pillSheets: [updatedPillSheet1, updatedPillSheet2],
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createEndedRestDurationAction(
        restDuration: endedRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final endRestDuration = EndRestDuration(
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await endRestDuration.call(
        pillSheetGroup: pillSheetGroup,
        restDuration: plannedRestDuration,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    // 服用お休みの開始日を1枚目の最後の錠の日へ変えて再開した後に、もう一度お休みを始めた状態。
    // 1枚目は終了済みのお休みの日数だけ延びて今日を含み、新しいお休みは2枚目に入る https://github.com/bannzai/Pilll/issues/2327
    group("終了する服用お休みが、今日を含むピルシートとは別のピルシートにある場合", () {
      for (final isV2 in [false, true]) {
        group(isV2 ? "v2" : "v1", () {
          setUp(() {
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(mockTodayRepository.now())
                .thenReturn(DateTime.parse("2026-12-29"));
          });

          // 2024-03-28 より前に作られた服用お休みには id が無い
          for (final hasID in [true, false]) {
            test(
                "${hasID ? "idがある" : "idが無い"}時、渡した服用お休みに終了日が入り、終了済みの服用お休みは変わらない",
                () async {
              final notYetEndRestDuration = RestDuration(
                id: hasID ? "rest_duration_id" : null,
                beginDate: DateTime.parse("2026-12-29"),
                endDate: null,
                createdDate: DateTime.parse("2026-12-29"),
              );
              final pillSheetGroup = pillSheetGroupOf(
                restDuration: notYetEndRestDuration,
                finishedRestDurationID:
                    hasID ? "finished_rest_duration_id" : null,
                thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
                isV2: isV2,
              );
              expect(pillSheetGroup.activePillSheet?.id, "pill_sheet_id_1");
              expect(
                  pillSheetGroup.lastActiveRestDuration, notYetEndRestDuration);

              final updatedPillSheetGroup = await endRestDuration(
                pillSheetGroup: pillSheetGroup,
                restDuration: notYetEndRestDuration,
              );

              expect(updatedPillSheetGroup.lastActiveRestDuration, null);
              expect(updatedPillSheetGroup.pillSheets[0],
                  pillSheetGroup.pillSheets[0]);
              expect(updatedPillSheetGroup.pillSheets[1].restDurations, [
                notYetEndRestDuration.copyWith(
                    endDate: DateTime.parse("2026-12-29")),
              ]);
              expect(
                updatedPillSheetGroup.pillSheets
                    .map((e) => e.beginDate.date())
                    .toList(),
                [
                  DateTime.parse("2026-11-29"),
                  DateTime.parse("2026-12-30"),
                  DateTime.parse("2027-01-27"),
                ],
              );
            });
          }

          test("2枚目の開始日の前日に始めた服用お休みを2枚目の期間に終了すると、3枚目のbeginDateが2枚目の最後の錠の次の日になる",
              () async {
            when(todayRepository.now())
                .thenReturn(DateTime.parse("2027-01-02"));
            final notYetEndRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: null,
              createdDate: DateTime.parse("2026-12-29"),
            );
            final updatedPillSheetGroup = await endRestDuration(
              pillSheetGroup: pillSheetGroupOf(
                restDuration: notYetEndRestDuration,
                finishedRestDurationID: "finished_rest_duration_id",
                thirdPillSheetBeginDate: DateTime.parse("2027-01-31"),
                isV2: isV2,
              ),
              restDuration: notYetEndRestDuration,
            );

            expect(updatedPillSheetGroup.pillSheets[1].dates.last,
                DateTime.parse("2027-01-29"));
            expect(
              updatedPillSheetGroup.pillSheets
                  .map((e) => e.beginDate.date())
                  .toList(),
              [
                DateTime.parse("2026-11-29"),
                DateTime.parse("2026-12-30"),
                DateTime.parse("2027-01-30"),
              ],
            );
          });

          test("服用再開予定日より前に終了すると、3枚目のbeginDateだけが予定日までのお休みを除いた日に戻る", () async {
            final plannedRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: DateTime.parse("2027-01-05"),
              createdDate: DateTime.parse("2026-12-29"),
            );
            final updatedPillSheetGroup = await endRestDuration(
              pillSheetGroup: pillSheetGroupOf(
                restDuration: plannedRestDuration,
                finishedRestDurationID: "finished_rest_duration_id",
                // 2枚目の28錠 (12/30 - 1/26) に予定日までのお休み7日を足した次の日
                thirdPillSheetBeginDate: DateTime.parse("2027-02-03"),
                isV2: isV2,
              ),
              restDuration: plannedRestDuration,
            );

            expect(updatedPillSheetGroup.lastActiveRestDuration, null);
            expect(
              updatedPillSheetGroup.pillSheets
                  .map((e) => e.beginDate.date())
                  .toList(),
              [
                DateTime.parse("2026-11-29"),
                DateTime.parse("2026-12-30"),
                DateTime.parse("2027-01-27"),
              ],
            );
          });
        });
      }
    });

    for (final isV2 in [false, true]) {
      test("${isV2 ? "v2" : "v1"}: 同じピルシートに終了済みの服用お休みもある時、渡した服用お休みだけに終了日が入る",
          () async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2026-12-29"));

        final beginDate = DateTime.parse("2026-12-10");
        final lastTakenDate = DateTime.parse("2026-12-26");
        final restDurations = [
          RestDuration(
            id: "finished_rest_duration_id",
            beginDate: DateTime.parse("2026-12-15"),
            endDate: DateTime.parse("2026-12-17"),
            createdDate: DateTime.parse("2026-12-15"),
          ),
          RestDuration(
            id: "rest_duration_id",
            beginDate: DateTime.parse("2026-12-27"),
            endDate: null,
            createdDate: DateTime.parse("2026-12-27"),
          ),
        ];

        expect(
            (await endRestDuration(
              pillSheetGroup: PillSheetGroup(
                id: "group_id",
                pillSheetIDs: ["pill_sheet_id_1"],
                pillSheets: [
                  if (isV2)
                    PillSheet.v2(
                      id: "pill_sheet_id_1",
                      groupIndex: 0,
                      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                      beginDate: beginDate,
                      createdAt: beginDate,
                      restDurations: restDurations,
                      pills: Pill.testGenerateAndIterateTo(
                        pillSheetType: PillSheetType.pillsheet_28_0,
                        fromDate: beginDate,
                        lastTakenDate: lastTakenDate,
                        pillTakenCount: 2,
                      ),
                    )
                  else
                    PillSheet.v1(
                      id: "pill_sheet_id_1",
                      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                      beginDate: beginDate,
                      lastTakenDate: lastTakenDate,
                      createdAt: beginDate,
                      restDurations: restDurations,
                    ),
                ],
                createdAt: beginDate,
              ),
              restDuration: restDurations[1],
            ))
                .pillSheets
                .single
                .restDurations,
            [
              restDurations[0],
              restDurations[1].copyWith(endDate: DateTime.parse("2026-12-29")),
            ]);
      });
    }

    test("渡した服用お休みがどのピルシートにも無い時は、保存せずにエラーになる", () async {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2026-12-29"));

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();

      await expectLater(
        EndRestDuration(
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        ).call(
          pillSheetGroup: PillSheetGroup(
            id: "group_id",
            pillSheetIDs: ["pill_sheet_id_1"],
            pillSheets: [
              PillSheet.v1(
                id: "pill_sheet_id_1",
                typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                beginDate: DateTime.parse("2026-12-20"),
                lastTakenDate: DateTime.parse("2026-12-25"),
                createdAt: DateTime.parse("2026-12-20"),
                restDurations: [
                  RestDuration(
                    id: "finished_rest_duration_id",
                    beginDate: DateTime.parse("2026-12-26"),
                    endDate: DateTime.parse("2026-12-28"),
                    createdDate: DateTime.parse("2026-12-26"),
                  ),
                ],
              ),
            ],
            createdAt: DateTime.parse("2026-12-20"),
          ),
          restDuration: RestDuration(
            id: "rest_duration_id",
            beginDate: DateTime.parse("2026-12-28"),
            endDate: null,
            createdDate: DateTime.parse("2026-12-28"),
          ),
        ),
        throwsA(isA<AssertionError>()),
      );
      verifyNever(batchSetPillSheetGroup(any, any));
      verifyNever(batchSetPillSheetModifiedHistory(any, any));
      verifyNever(batch.commit());
    });
  });

  group("#changeRestDurationBeginDate", () {
    test("ピルシートが1枚の場合", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;
      final beforeRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now(),
        createdDate: now(),
        endDate: null,
      );
      final afterRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now().subtract(const Duration(days: 1)),
        createdDate: now(),
        endDate: null,
      );

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet = PillSheet.v1(
        id: "pill_sheet_id_1",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: null,
        beginDate: now(),
        createdAt: now(),
        restDurations: [beforeRestDuration],
      );
      final updatedPillSheet = pillSheet.copyWith(
        restDurations: [afterRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [pillSheet],
        createdAt: now(),
      );
      final updatedPillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [updatedPillSheet],
        createdAt: now(),
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createChangedRestDurationBeginDateAction(
        beforeRestDuration: beforeRestDuration,
        afterRestDuration: afterRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final changeRestDuration = ChangeRestDuration(
        actionType: PillSheetModifiedActionType.changedRestDurationBeginDate,
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await changeRestDuration.call(
        fromRestDuration: beforeRestDuration,
        toRestDuration: afterRestDuration,
        pillSheetGroup: pillSheetGroup,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test(
      "ピルシートが複数枚。2枚目から1枚目に変更する場合。2枚目以降のpillSheet.beginDateも変更される & 2枚目以降のlastTakenDateはクリアされる",
      () async {
        var mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-19");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);

        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;
        final beforeRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: null,
        );
        final afterRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now().addDays(-3),
          createdDate: now(),
          endDate: null,
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now().addDays(-4),
          beginDate: now().addDays(-30),
          createdAt: now(),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now(),
          beginDate: now().addDays(-2),
          createdAt: now(),
          restDurations: [beforeRestDuration],
        );
        final pillSheet3 = PillSheet.v1(
          id: "pill_sheet_id_3",
          groupIndex: 2,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: pillSheet2.estimatedEndTakenDate.addDays(1).date(),
          createdAt: now(),
          restDurations: [],
        );
        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterRestDuration],
        );
        // afterRestDuration.beginDateで生じた差(-3)の数だけ、pillSheet.beginDateが動く
        final updatedPillSheet2 = (pillSheet2 as PillSheetV1).copyWith(
          beginDate: pillSheet2.beginDate.addDays(3),
          lastTakenDate: null,
          restDurations: [],
        );
        final updatedPillSheet3 = pillSheet3.copyWith(
          beginDate: updatedPillSheet2.estimatedEndTakenDate.addDays(1).date(),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: [
            "pill_sheet_id_1",
            "pill_sheet_id_2",
            "pill_sheet_id_3",
          ],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2, updatedPillSheet3],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationBeginDateAction(
          beforeRestDuration: beforeRestDuration,
          afterRestDuration: afterRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDurationBeginDate,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: beforeRestDuration,
          toRestDuration: afterRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchFactory.batch()).called(1);

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    test(
      "ピルシートが複数枚。2枚目から1枚目に変更する場合。変更後もrestDurationを1つ持っている。2枚目以降のpillSheet.beginDateも変更される & 2枚目以降のlastTakenDateはクリアされない",
      () async {
        var mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-19");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);

        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;
        final beforeRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: null,
        );
        // テストケース的に日付の差分は考えなくて良いので begin == end のデータを用意して、テストケースの用意を簡略化している
        final notChangeRestDuration = RestDuration(
          id: "_rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: now(),
        );
        final afterRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now().addDays(-3),
          createdDate: now(),
          endDate: null,
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now().addDays(-4),
          beginDate: now().addDays(-30),
          createdAt: now(),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now(),
          beginDate: now().addDays(-2),
          createdAt: now(),
          restDurations: [notChangeRestDuration, beforeRestDuration],
        );
        final pillSheet3 = PillSheet.v1(
          id: "pill_sheet_id_3",
          groupIndex: 2,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: pillSheet2.estimatedEndTakenDate.addDays(1).date(),
          createdAt: now(),
          restDurations: [],
        );
        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterRestDuration],
        );
        // afterRestDuration.beginDateで生じた差(-3)の数だけ、pillSheet.beginDateが動く
        final updatedPillSheet2 = pillSheet2.copyWith(
          beginDate: pillSheet2.beginDate.addDays(3),
          // 変更されない
          // lastTakenDate: null,
          restDurations: [notChangeRestDuration],
        );
        final updatedPillSheet3 = pillSheet3.copyWith(
          beginDate: updatedPillSheet2.estimatedEndTakenDate.addDays(1).date(),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: [
            "pill_sheet_id_1",
            "pill_sheet_id_2",
            "pill_sheet_id_3",
          ],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2, updatedPillSheet3],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationBeginDateAction(
          beforeRestDuration: beforeRestDuration,
          afterRestDuration: afterRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDurationBeginDate,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: beforeRestDuration,
          toRestDuration: afterRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchFactory.batch()).called(1);

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    group("服用お休み中の開始日を、終了済みの別の服用お休みと重なる日に変更する場合", () {
      final finishedRestDuration = RestDuration(
        id: "finished_rest_duration_id",
        beginDate: DateTime.parse("2026-10-26"),
        endDate: DateTime.parse("2026-10-29"),
        createdDate: DateTime.parse("2026-10-26"),
      );
      final activeRestDuration = RestDuration(
        id: "active_rest_duration_id",
        beginDate: DateTime.parse("2026-10-29"),
        endDate: null,
        createdDate: DateTime.parse("2026-10-29"),
      );

      /// 2026-10-13 開始で 10/25 まで服用済みの、終了済みと服用お休み中の服用お休みを持つ pillsheet_28_0 のピルシートを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
      PillSheet pillSheet({required bool isV2}) {
        final beginDate = DateTime.parse("2026-10-13");
        final lastTakenDate = DateTime.parse("2026-10-25");
        if (isV2) {
          return PillSheet.v2(
            id: "pill_sheet_id_1",
            groupIndex: 0,
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: beginDate,
            createdAt: beginDate,
            restDurations: [finishedRestDuration, activeRestDuration],
            pills: Pill.testGenerateAndIterateTo(
              pillSheetType: PillSheetType.pillsheet_28_0,
              fromDate: beginDate,
              lastTakenDate: lastTakenDate,
              pillTakenCount: 2,
            ),
          );
        }
        return PillSheet.v1(
          id: "pill_sheet_id_1",
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: beginDate,
          lastTakenDate: lastTakenDate,
          createdAt: beginDate,
          restDurations: [finishedRestDuration, activeRestDuration],
        );
      }

      /// 服用お休み中の開始日を終了済みの服用お休みと重なる日へ変更し、保存されずに AlertError になることを検証する
      Future<void> expectNotSavedWithError(
          {required PillSheet pillSheet}) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2026-10-30"));

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();

        await expectLater(
          ChangeRestDuration(
            actionType:
                PillSheetModifiedActionType.changedRestDurationBeginDate,
            batchFactory: batchFactory,
            batchSetPillSheetGroup: batchSetPillSheetGroup,
            batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
          ).call(
            fromRestDuration: activeRestDuration,
            toRestDuration: RestDuration(
              id: "changed_rest_duration_id",
              beginDate: DateTime.parse("2026-10-28"),
              endDate: null,
              createdDate: DateTime.parse("2026-10-30"),
            ),
            pillSheetGroup: PillSheetGroup(
              id: "group_id",
              pillSheetIDs: ["pill_sheet_id_1"],
              pillSheets: [pillSheet],
              createdAt: DateTime.parse("2026-10-13"),
            ),
          ),
          throwsA(isA<AlertError>()),
        );
        verifyNever(batchSetPillSheetGroup(any, any));
        verifyNever(batchSetPillSheetModifiedHistory(any, any));
        verifyNever(batch.commit());
      }

      test("v1: 保存せずにエラーになる", () async {
        await expectNotSavedWithError(pillSheet: pillSheet(isV2: false));
      });

      group("v2", () {
        test("保存せずにエラーになる", () async {
          await expectNotSavedWithError(pillSheet: pillSheet(isV2: true));
        });
      });
    });
  });

  group("#changeRestDuration", () {
    test("ピルシートが1枚の時", () async {
      var mockTodayRepository = MockTodayService();
      final mockToday = DateTime.parse("2020-09-19");
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockToday);

      final mockIDGenerator = MockFirestoreIDGenerator();
      when(mockIDGenerator.call()).thenReturn("rest_duration_id");
      firestoreIDGenerator = mockIDGenerator;
      final beforeRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now(),
        createdDate: now(),
        endDate: now(),
      );
      final afterRestDuration = RestDuration(
        id: "rest_duration_id",
        beginDate: now().subtract(const Duration(days: 2)),
        createdDate: now(),
        endDate: now().subtract(const Duration(days: 1)),
      );

      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);

      final pillSheet = PillSheet.v1(
        id: "pill_sheet_id_1",
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        lastTakenDate: null,
        beginDate: now(),
        createdAt: now(),
        restDurations: [beforeRestDuration],
      );
      final updatedPillSheet = pillSheet.copyWith(
        restDurations: [afterRestDuration],
      );

      final pillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [pillSheet],
        createdAt: now(),
      );
      final updatedPillSheetGroup = PillSheetGroup(
        id: "group_id",
        pillSheetIDs: ["pill_sheet_id_1"].toList(),
        pillSheets: [updatedPillSheet],
        createdAt: now(),
      );
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(
        batchSetPillSheetGroup(batch, updatedPillSheetGroup),
      ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

      final history = PillSheetModifiedHistoryServiceActionFactory
          .createChangedRestDurationAction(
        beforeRestDuration: beforeRestDuration,
        afterRestDuration: afterRestDuration,
        beforePillSheetGroup: pillSheetGroup,
        afterPillSheetGroup: updatedPillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

      final beginRestDuration = ChangeRestDuration(
        actionType: PillSheetModifiedActionType.changedRestDuration,
        batchFactory: batchFactory,
        batchSetPillSheetGroup: batchSetPillSheetGroup,
        batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
      );
      await beginRestDuration.call(
        fromRestDuration: beforeRestDuration,
        toRestDuration: afterRestDuration,
        pillSheetGroup: pillSheetGroup,
      );

      verify(batchFactory.batch()).called(1);

      verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
      verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
    });

    test(
      "ピルシートが複数枚。2枚目から1枚目に変更する場合。2枚目以降のpillSheet.beginDateも変更される & 2枚目以降のlastTakenDateはクリアされる",
      () async {
        var mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-19");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);

        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;
        final beforeRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: now(),
        );
        // テストケース的に日付の差分は考えなくて良いので begin == end のデータを用意して、テストケースの用意を簡略化している
        final notChangeRestDuration = RestDuration(
          id: "_rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: now(),
        );
        final afterRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now().addDays(-3),
          createdDate: now(),
          endDate: now().addDays(-2),
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now().addDays(-4),
          beginDate: now().addDays(-30),
          createdAt: now(),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now(),
          beginDate: now().addDays(-2),
          createdAt: now(),
          restDurations: [notChangeRestDuration, beforeRestDuration],
        );
        final pillSheet3 = PillSheet.v1(
          id: "pill_sheet_id_3",
          groupIndex: 2,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: pillSheet2.estimatedEndTakenDate.addDays(1).date(),
          createdAt: now(),
          restDurations: [],
        );
        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterRestDuration],
        );
        final updatedPillSheet2 = pillSheet2.copyWith(
          beginDate: updatedPillSheet1.estimatedEndTakenDate.date().addDays(1),
          // 変更されない
          // lastTakenDate: null,
          restDurations: [notChangeRestDuration],
        );
        final updatedPillSheet3 = pillSheet3.copyWith(
          beginDate: updatedPillSheet2.estimatedEndTakenDate.addDays(1).date(),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: [
            "pill_sheet_id_1",
            "pill_sheet_id_2",
            "pill_sheet_id_3",
          ],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2, updatedPillSheet3],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationAction(
          beforeRestDuration: beforeRestDuration,
          afterRestDuration: afterRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: beforeRestDuration,
          toRestDuration: afterRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchFactory.batch()).called(1);

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    test(
      "ピルシートが複数枚。2枚目から1枚目に変更する場合。変更後もrestDurationを1つ持っている。2枚目以降のpillSheet.beginDateも変更される & 2枚目以降のlastTakenDateはクリアされない",
      () async {
        var mockTodayRepository = MockTodayService();
        final mockToday = DateTime.parse("2020-09-19");
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(mockToday);

        final mockIDGenerator = MockFirestoreIDGenerator();
        when(mockIDGenerator.call()).thenReturn("rest_duration_id");
        firestoreIDGenerator = mockIDGenerator;
        final beforeRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now(),
          createdDate: now(),
          endDate: now(),
        );
        final afterRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: now().addDays(-3),
          createdDate: now(),
          endDate: now().addDays(-2),
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now().addDays(-4),
          beginDate: now().addDays(-30),
          createdAt: now(),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: now(),
          beginDate: now().addDays(-2),
          createdAt: now(),
          restDurations: [beforeRestDuration],
        );
        final pillSheet3 = PillSheet.v1(
          id: "pill_sheet_id_3",
          groupIndex: 2,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: pillSheet2.estimatedEndTakenDate.addDays(1).date(),
          createdAt: now(),
          restDurations: [],
        );
        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterRestDuration],
        );
        final updatedPillSheet2 = (pillSheet2 as PillSheetV1).copyWith(
          beginDate: updatedPillSheet1.estimatedEndTakenDate.date().addDays(1),
          lastTakenDate: null,
          restDurations: [],
        );
        final updatedPillSheet3 = pillSheet3.copyWith(
          beginDate: updatedPillSheet2.estimatedEndTakenDate.addDays(1).date(),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: [
            "pill_sheet_id_1",
            "pill_sheet_id_2",
            "pill_sheet_id_3",
          ],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2, updatedPillSheet3],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup.copyWith(id: "group_id"));

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationAction(
          beforeRestDuration: beforeRestDuration,
          afterRestDuration: afterRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: beforeRestDuration,
          toRestDuration: afterRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchFactory.batch()).called(1);

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    test(
      "服用再開予定日(endDateが未来)ありの服用お休み中に終了日を2日延ばすと、2枚目のbeginDateが新しい予定終了日+1日になる",
      () async {
        var mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-19"));

        // 9/17開始で服用再開予定日が9/24の服用お休み中
        final beforeRestDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-17"),
          createdDate: DateTime.parse("2020-09-17"),
          endDate: DateTime.parse("2020-09-24"),
        );
        // 服用再開予定日を9/26へ2日延ばす
        final afterRestDuration = beforeRestDuration.copyWith(
          endDate: DateTime.parse("2020-09-26"),
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: DateTime.parse("2020-09-16"),
          beginDate: DateTime.parse("2020-09-10"),
          createdAt: DateTime.parse("2020-09-10"),
          restDurations: [beforeRestDuration],
        );
        // 変更前: 9/10 + 27日 + 服用お休み7日(9/17〜9/24) = 10/14 なので、2枚目は10/15開始
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: DateTime.parse("2020-10-15"),
          createdAt: DateTime.parse("2020-09-10"),
        );
        expect(
          pillSheet1.estimatedEndTakenDateWithPlannedResume.date().addDays(1),
          DateTime.parse("2020-10-15"),
        );
        // 表示用のestimatedEndTakenDateは今日(9/19)までの2日で打ち切るので、2枚目の開始日の確定には使えない
        expect(
          pillSheet1.estimatedEndTakenDate.date().addDays(1),
          DateTime.parse("2020-10-10"),
        );

        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterRestDuration],
        );
        // 変更後: 9/10 + 27日 + 服用お休み9日(9/17〜9/26) = 10/16 なので、2枚目は10/17開始
        final updatedPillSheet2 = pillSheet2.copyWith(
          beginDate: DateTime.parse("2020-10-17"),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: DateTime.parse("2020-09-10"),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup);

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationAction(
          beforeRestDuration: beforeRestDuration,
          afterRestDuration: afterRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: beforeRestDuration,
          toRestDuration: afterRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    test(
      "服用再開予定日ありの服用お休み中に同じシートの過去の服用お休みを変更しても、restDurationsは開始日順に保たれ、2枚目のbeginDateは予定終了日+1日から計算される",
      () async {
        var mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-19"));

        // 9/12〜9/14(2日)の終了済みの服用お休みと、9/17開始で服用再開予定日が9/24の服用お休み中
        final pastRestDuration = RestDuration(
          id: "rest_duration_id_past",
          beginDate: DateTime.parse("2020-09-12"),
          createdDate: DateTime.parse("2020-09-12"),
          endDate: DateTime.parse("2020-09-14"),
        );
        final plannedRestDuration = RestDuration(
          id: "rest_duration_id_planned",
          beginDate: DateTime.parse("2020-09-17"),
          createdDate: DateTime.parse("2020-09-17"),
          endDate: DateTime.parse("2020-09-24"),
        );
        // 過去の服用お休みを9/12〜9/15(3日)に1日延ばす
        final afterPastRestDuration = pastRestDuration.copyWith(
          endDate: DateTime.parse("2020-09-15"),
        );

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);

        final pillSheet1 = PillSheet.v1(
          id: "pill_sheet_id_1",
          groupIndex: 0,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: DateTime.parse("2020-09-16"),
          beginDate: DateTime.parse("2020-09-10"),
          createdAt: DateTime.parse("2020-09-10"),
          restDurations: [pastRestDuration, plannedRestDuration],
        );
        // 変更前: 9/10 + 27日 + 服用お休み2日 + 7日(9/17〜9/24) = 10/16 なので、2枚目は10/17開始
        final pillSheet2 = PillSheet.v1(
          id: "pill_sheet_id_2",
          groupIndex: 1,
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          lastTakenDate: null,
          beginDate: DateTime.parse("2020-10-17"),
          createdAt: DateTime.parse("2020-09-10"),
        );
        expect(
          pillSheet1.estimatedEndTakenDateWithPlannedResume.date().addDays(1),
          DateTime.parse("2020-10-17"),
        );

        // 変更後の末尾は、過去の服用お休みではなく服用再開予定日ありの服用お休み
        final updatedPillSheet1 = pillSheet1.copyWith(
          restDurations: [afterPastRestDuration, plannedRestDuration],
        );
        // 変更後: 9/10 + 27日 + 服用お休み3日 + 7日 = 10/17 なので、2枚目は10/18開始
        final updatedPillSheet2 = pillSheet2.copyWith(
          beginDate: DateTime.parse("2020-10-18"),
        );

        final pillSheetGroup = PillSheetGroup(
          id: "group_id",
          pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: DateTime.parse("2020-09-10"),
        );
        final updatedPillSheetGroup = pillSheetGroup.copyWith(
          pillSheets: [updatedPillSheet1, updatedPillSheet2],
        );
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(
          batchSetPillSheetGroup(batch, updatedPillSheetGroup),
        ).thenReturn(updatedPillSheetGroup);

        final history = PillSheetModifiedHistoryServiceActionFactory
            .createChangedRestDurationAction(
          beforeRestDuration: pastRestDuration,
          afterRestDuration: afterPastRestDuration,
          beforePillSheetGroup: pillSheetGroup,
          afterPillSheetGroup: updatedPillSheetGroup,
        );
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(batch, history)).thenReturn(null);

        final changeRestDuration = ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        );
        await changeRestDuration.call(
          fromRestDuration: pastRestDuration,
          toRestDuration: afterPastRestDuration,
          pillSheetGroup: pillSheetGroup,
        );

        verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup)).called(1);
        verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
      },
    );

    group("lastTakenDateの補正", () {
      test(
        "1枚のシートで28番まで服用済みの状態で服用お休み期間を4日から2日に短くすると、lastTakenDateが新しい終了予定日の日付に補正されlastTakenOrZeroPillNumberが28のまま",
        () async {
          var mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2020-12-01"));

          final beforeRestDuration = RestDuration(
            id: "rest_duration_id",
            beginDate: DateTime.parse("2020-09-10"),
            createdDate: DateTime.parse("2020-09-10"),
            endDate: DateTime.parse("2020-09-14"),
          );
          final afterRestDuration = RestDuration(
            id: "rest_duration_id",
            beginDate: DateTime.parse("2020-09-10"),
            createdDate: DateTime.parse("2020-09-10"),
            endDate: DateTime.parse("2020-09-12"),
          );

          final batchFactory = MockBatchFactory();
          final batch = MockWriteBatch();
          when(batchFactory.batch()).thenReturn(batch);

          // 28錠を服用お休み4日分延びた10/2に28番まで服用済み
          final pillSheet = PillSheet.v1(
            id: "pill_sheet_id_1",
            groupIndex: 0,
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            lastTakenDate: DateTime.parse("2020-10-02"),
            beginDate: DateTime.parse("2020-09-01"),
            createdAt: DateTime.parse("2020-09-01"),
            restDurations: [beforeRestDuration],
          );
          expect(pillSheet.lastTakenOrZeroPillNumber, 28);
          // 補正しない場合は短くした2日分、錠数を超える
          expect(
            pillSheet.copyWith(
                restDurations: [afterRestDuration]).lastTakenOrZeroPillNumber,
            30,
          );
          final updatedPillSheet = (pillSheet as PillSheetV1).copyWith(
            lastTakenDate: DateTime.parse("2020-09-30"),
            restDurations: [afterRestDuration],
          );
          expect(updatedPillSheet.lastTakenOrZeroPillNumber, 28);

          final pillSheetGroup = PillSheetGroup(
            id: "group_id",
            pillSheetIDs: ["pill_sheet_id_1"],
            pillSheets: [pillSheet],
            createdAt: DateTime.parse("2020-09-01"),
          );
          final updatedPillSheetGroup = pillSheetGroup.copyWith(
            pillSheets: [updatedPillSheet],
          );
          final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
          when(
            batchSetPillSheetGroup(batch, updatedPillSheetGroup),
          ).thenReturn(updatedPillSheetGroup);

          final history = PillSheetModifiedHistoryServiceActionFactory
              .createChangedRestDurationAction(
            beforeRestDuration: beforeRestDuration,
            afterRestDuration: afterRestDuration,
            beforePillSheetGroup: pillSheetGroup,
            afterPillSheetGroup: updatedPillSheetGroup,
          );
          final batchSetPillSheetModifiedHistory =
              MockBatchSetPillSheetModifiedHistory();
          when(batchSetPillSheetModifiedHistory(batch, history))
              .thenReturn(null);

          final changeRestDuration = ChangeRestDuration(
            actionType: PillSheetModifiedActionType.changedRestDuration,
            batchFactory: batchFactory,
            batchSetPillSheetGroup: batchSetPillSheetGroup,
            batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
          );
          await changeRestDuration.call(
            fromRestDuration: beforeRestDuration,
            toRestDuration: afterRestDuration,
            pillSheetGroup: pillSheetGroup,
          );

          verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup))
              .called(1);
          verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
        },
      );

      for (final isTakenAllSecondPillSheet in [true, false]) {
        test(
          isTakenAllSecondPillSheet
              ? "複数シートで1枚目の服用お休み期間を短くした時、2枚目が全て服用済みなら2枚目のlastTakenDateも新しい終了予定日に補正される"
              : "複数シートで1枚目の服用お休み期間を短くした時、2枚目が服用途中ならlastTakenDateは変わらない",
          () async {
            var mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(mockTodayRepository.now())
                .thenReturn(DateTime.parse("2020-12-01"));

            final beforeRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-14"),
            );
            final afterRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            );
            // 変更対象ではない2枚目の服用お休み期間。2枚目がlastTakenDateをクリアされず保持される条件
            final secondPillSheetRestDuration = RestDuration(
              id: "second_rest_duration_id",
              beginDate: DateTime.parse("2020-10-10"),
              createdDate: DateTime.parse("2020-10-10"),
              endDate: DateTime.parse("2020-10-12"),
            );

            final batchFactory = MockBatchFactory();
            final batch = MockWriteBatch();
            when(batchFactory.batch()).thenReturn(batch);

            final pillSheet1 = PillSheet.v1(
              id: "pill_sheet_id_1",
              groupIndex: 0,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              lastTakenDate: DateTime.parse("2020-10-02"),
              beginDate: DateTime.parse("2020-09-01"),
              createdAt: DateTime.parse("2020-09-01"),
              restDurations: [beforeRestDuration],
            );
            // 変更前の終了予定日は 10/3 + 27日 + 服用お休み2日 = 11/1
            final pillSheet2 = PillSheet.v1(
              id: "pill_sheet_id_2",
              groupIndex: 1,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              lastTakenDate: DateTime.parse(
                isTakenAllSecondPillSheet ? "2020-11-01" : "2020-10-20",
              ),
              beginDate: DateTime.parse("2020-10-03"),
              createdAt: DateTime.parse("2020-09-01"),
              restDurations: [secondPillSheetRestDuration],
            );
            final updatedPillSheet1 = (pillSheet1 as PillSheetV1).copyWith(
              lastTakenDate: DateTime.parse("2020-09-30"),
              restDurations: [afterRestDuration],
            );
            // 変更後の2枚目は 10/1 開始で終了予定日が 10/30 になる
            final updatedPillSheet2 = (pillSheet2 as PillSheetV1).copyWith(
              lastTakenDate: DateTime.parse(
                isTakenAllSecondPillSheet ? "2020-10-30" : "2020-10-20",
              ),
              beginDate: DateTime.parse("2020-10-01"),
            );
            expect(
              updatedPillSheet2.estimatedEndTakenDate.date(),
              DateTime.parse("2020-10-30"),
            );
            expect(
              updatedPillSheet2.lastTakenOrZeroPillNumber,
              isTakenAllSecondPillSheet ? 28 : 18,
            );

            final pillSheetGroup = PillSheetGroup(
              id: "group_id",
              pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
              pillSheets: [pillSheet1, pillSheet2],
              createdAt: DateTime.parse("2020-09-01"),
            );
            final updatedPillSheetGroup = pillSheetGroup.copyWith(
              pillSheets: [updatedPillSheet1, updatedPillSheet2],
            );
            final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
            when(
              batchSetPillSheetGroup(batch, updatedPillSheetGroup),
            ).thenReturn(updatedPillSheetGroup);

            final history = PillSheetModifiedHistoryServiceActionFactory
                .createChangedRestDurationAction(
              beforeRestDuration: beforeRestDuration,
              afterRestDuration: afterRestDuration,
              beforePillSheetGroup: pillSheetGroup,
              afterPillSheetGroup: updatedPillSheetGroup,
            );
            final batchSetPillSheetModifiedHistory =
                MockBatchSetPillSheetModifiedHistory();
            when(batchSetPillSheetModifiedHistory(batch, history))
                .thenReturn(null);

            final changeRestDuration = ChangeRestDuration(
              actionType: PillSheetModifiedActionType.changedRestDuration,
              batchFactory: batchFactory,
              batchSetPillSheetGroup: batchSetPillSheetGroup,
              batchSetPillSheetModifiedHistory:
                  batchSetPillSheetModifiedHistory,
            );
            await changeRestDuration.call(
              fromRestDuration: beforeRestDuration,
              toRestDuration: afterRestDuration,
              pillSheetGroup: pillSheetGroup,
            );

            verify(batchSetPillSheetGroup(batch, updatedPillSheetGroup))
                .called(1);
            verify(batchSetPillSheetModifiedHistory(batch, history)).called(1);
          },
        );
      }
    });

    group("同じピルシートの別の服用お休みとの重なり", () {
      final firstRestDuration = RestDuration(
        id: "first_rest_duration_id",
        beginDate: DateTime.parse("2026-10-26"),
        endDate: DateTime.parse("2026-10-29"),
        createdDate: DateTime.parse("2026-10-26"),
      );
      final secondRestDuration = RestDuration(
        id: "second_rest_duration_id",
        beginDate: DateTime.parse("2026-10-29"),
        endDate: DateTime.parse("2026-10-30"),
        createdDate: DateTime.parse("2026-10-29"),
      );

      /// 2026-10-13 開始で 10/25 まで服用済みの、2 つの服用お休みを持つ pillsheet_28_0 のピルシートを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
      PillSheet pillSheet({required bool isV2}) {
        final beginDate = DateTime.parse("2026-10-13");
        final lastTakenDate = DateTime.parse("2026-10-25");
        if (isV2) {
          return PillSheet.v2(
            id: "pill_sheet_id_1",
            groupIndex: 0,
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            beginDate: beginDate,
            createdAt: beginDate,
            restDurations: [firstRestDuration, secondRestDuration],
            pills: Pill.testGenerateAndIterateTo(
              pillSheetType: PillSheetType.pillsheet_28_0,
              fromDate: beginDate,
              lastTakenDate: lastTakenDate,
              pillTakenCount: 2,
            ),
          );
        }
        return PillSheet.v1(
          id: "pill_sheet_id_1",
          typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
          beginDate: beginDate,
          lastTakenDate: lastTakenDate,
          createdAt: beginDate,
          restDurations: [firstRestDuration, secondRestDuration],
        );
      }

      /// [secondRestDuration] を [toRestDuration] へ変更し、保存の検証に使うモックを返す
      Future<
          ({
            MockBatchSetPillSheetGroup batchSetPillSheetGroup,
            MockWriteBatch batch
          })> changeSecondRestDuration({
        required PillSheet pillSheet,
        required RestDuration toRestDuration,
      }) async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2026-10-31"));

        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(batchSetPillSheetGroup(any, any)).thenAnswer((invocation) =>
            invocation.positionalArguments[1] as PillSheetGroup);
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(any, any)).thenReturn(null);

        await ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        ).call(
          fromRestDuration: secondRestDuration,
          toRestDuration: toRestDuration,
          pillSheetGroup: PillSheetGroup(
            id: "group_id",
            pillSheetIDs: ["pill_sheet_id_1"],
            pillSheets: [pillSheet],
            createdAt: DateTime.parse("2026-10-13"),
          ),
        );
        return (batchSetPillSheetGroup: batchSetPillSheetGroup, batch: batch);
      }

      for (final isV2 in [false, true]) {
        group(isV2 ? "v2" : "v1", () {
          test("別の服用お休みと重なる期間へ変更すると、保存せずにエラーになる", () async {
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(mockTodayRepository.now())
                .thenReturn(DateTime.parse("2026-10-31"));

            final batchFactory = MockBatchFactory();
            final batch = MockWriteBatch();
            when(batchFactory.batch()).thenReturn(batch);
            final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
            final batchSetPillSheetModifiedHistory =
                MockBatchSetPillSheetModifiedHistory();

            await expectLater(
              ChangeRestDuration(
                actionType: PillSheetModifiedActionType.changedRestDuration,
                batchFactory: batchFactory,
                batchSetPillSheetGroup: batchSetPillSheetGroup,
                batchSetPillSheetModifiedHistory:
                    batchSetPillSheetModifiedHistory,
              ).call(
                fromRestDuration: secondRestDuration,
                toRestDuration: RestDuration(
                  id: "changed_rest_duration_id",
                  beginDate: DateTime.parse("2026-10-28"),
                  endDate: DateTime.parse("2026-10-30"),
                  createdDate: DateTime.parse("2026-10-31"),
                ),
                pillSheetGroup: PillSheetGroup(
                  id: "group_id",
                  pillSheetIDs: ["pill_sheet_id_1"],
                  pillSheets: [pillSheet(isV2: isV2)],
                  createdAt: DateTime.parse("2026-10-13"),
                ),
              ),
              throwsA(isA<AlertError>()),
            );
            verifyNever(batchSetPillSheetGroup(any, any));
            verifyNever(batchSetPillSheetModifiedHistory(any, any));
            verifyNever(batch.commit());
          });

          test("変更後の開始日が別の服用お休みの終了日と同じ日なら重ならない扱いで保存される", () async {
            final mocks = await changeSecondRestDuration(
              pillSheet: pillSheet(isV2: isV2),
              toRestDuration: RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-10-29"),
                endDate: DateTime.parse("2026-10-31"),
                createdDate: DateTime.parse("2026-10-31"),
              ),
            );
            verify(mocks.batchSetPillSheetGroup(mocks.batch, any)).called(1);
            verify(mocks.batch.commit()).called(1);
          });
        });
      }
    });

    // ピルシートの追加 (buildPillSheetGroup) は beginDate に追加した時刻を含めて保存する。
    // 期間を変更する DateRangePicker の開始日は 0 時なので、beginDate と同じ日に始まる服用お休みの開始日が beginDate より前になる
    // https://github.com/bannzai/Pilll/issues/2142
    group("ピルシートのbeginDateに時刻が含まれる時に服用再開予定日ありの服用お休みの終了日を延ばす", () {
      /// [pillSheetGroup] の [fromRestDuration] を [toRestDuration] へ変更し、保存したピルシートグループを返す
      Future<PillSheetGroup> changeRestDuration({
        required PillSheetGroup pillSheetGroup,
        required RestDuration fromRestDuration,
        required RestDuration toRestDuration,
      }) async {
        final batchFactory = MockBatchFactory();
        final batch = MockWriteBatch();
        when(batchFactory.batch()).thenReturn(batch);
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(batchSetPillSheetGroup(any, any)).thenAnswer((invocation) =>
            invocation.positionalArguments[1] as PillSheetGroup);
        final batchSetPillSheetModifiedHistory =
            MockBatchSetPillSheetModifiedHistory();
        when(batchSetPillSheetModifiedHistory(any, any)).thenReturn(null);

        await ChangeRestDuration(
          actionType: PillSheetModifiedActionType.changedRestDuration,
          batchFactory: batchFactory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
        ).call(
          fromRestDuration: fromRestDuration,
          toRestDuration: toRestDuration,
          pillSheetGroup: pillSheetGroup,
        );
        verify(batch.commit()).called(1);
        return verify(batchSetPillSheetGroup(batch, captureAny)).captured.single
            as PillSheetGroup;
      }

      /// pillsheet_28_4 のピルシートを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
      PillSheet pillSheet({
        required bool isV2,
        required String id,
        required int groupIndex,
        required DateTime beginDate,
        required DateTime? lastTakenDate,
        required List<RestDuration> restDurations,
      }) {
        if (isV2) {
          return PillSheet.v2(
            id: id,
            groupIndex: groupIndex,
            typeInfo: PillSheetType.pillsheet_28_4.typeInfo,
            beginDate: beginDate,
            createdAt: beginDate,
            restDurations: restDurations,
            pills: Pill.testGenerateAndIterateTo(
              pillSheetType: PillSheetType.pillsheet_28_4,
              fromDate: beginDate,
              lastTakenDate: lastTakenDate,
              pillTakenCount: 2,
            ),
          );
        }
        return PillSheet.v1(
          id: id,
          groupIndex: groupIndex,
          typeInfo: PillSheetType.pillsheet_28_4.typeInfo,
          beginDate: beginDate,
          lastTakenDate: lastTakenDate,
          createdAt: beginDate,
          restDurations: restDurations,
        );
      }

      for (final isV2 in [false, true]) {
        group(isV2 ? "v2" : "v1", () {
          test(
            "1枚目の1番を未服用のまま今日から始めた服用お休みの終了日を延ばすと保存され、2枚目のbeginDateが延ばした日数だけずれる",
            () async {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-09"));

              // 11/9 20:52 にピルシートを追加し、1番を未服用のまま11/10再開予定で服用お休みを開始した状態
              final fromRestDuration = RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-10"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              // 服用再開予定日を11/12へ延ばす。ChangeManualRestDuration と同じく新しいidで作る
              final toRestDuration = RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-12"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              final pillSheet1 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_1",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-11-09 20:52:00"),
                lastTakenDate: null,
                restDurations: [fromRestDuration],
              );
              // 11/9 + 27日 + 服用お休み1日(11/9〜11/10) = 12/7 なので、2枚目は12/8開始
              final pillSheet2 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_2",
                groupIndex: 1,
                beginDate: DateTime.parse("2026-12-08"),
                lastTakenDate: null,
                restDurations: [],
              );
              expect(
                pillSheet1.estimatedEndTakenDateWithPlannedResume
                    .date()
                    .addDays(1),
                DateTime.parse("2026-12-08"),
              );

              final updatedPillSheetGroup = await changeRestDuration(
                pillSheetGroup: PillSheetGroup(
                  id: "group_id",
                  pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
                  pillSheets: [pillSheet1, pillSheet2],
                  createdAt: DateTime.parse("2026-11-09 20:52:00"),
                ),
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
              );

              expect(updatedPillSheetGroup.pillSheets[0].restDurations,
                  [toRestDuration]);
              expect(updatedPillSheetGroup.pillSheets[0].beginDate,
                  DateTime.parse("2026-11-09 20:52:00"));
              // 11/9 + 27日 + 服用お休み3日(11/9〜11/12) = 12/9 なので、2枚目は12/10開始
              expect(updatedPillSheetGroup.pillSheets[1].beginDate,
                  DateTime.parse("2026-12-10"));
              expect(updatedPillSheetGroup.pillSheets[1].restDurations, []);
            },
          );

          test(
            "最終服用日の翌日から始めた服用お休みの終了日を延ばしても、lastTakenDateは変わらず2枚目のbeginDateが延ばした日数だけずれる",
            () async {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-09"));

              // 11/1 20:52 にピルシートを追加して8番(11/8)まで服用し、最終服用日の翌日の11/9から11/10再開予定で服用お休みを開始した状態
              final fromRestDuration = RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-10"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              final toRestDuration = RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-12"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              final pillSheet1 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_1",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-11-01 20:52:00"),
                lastTakenDate: DateTime.parse("2026-11-08"),
                restDurations: [fromRestDuration],
              );
              // 11/1 + 27日 + 服用お休み1日(11/9〜11/10) = 11/29 なので、2枚目は11/30開始
              final pillSheet2 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_2",
                groupIndex: 1,
                beginDate: DateTime.parse("2026-11-30"),
                lastTakenDate: null,
                restDurations: [],
              );
              expect(pillSheet1.lastTakenOrZeroPillNumber, 8);

              final updatedPillSheetGroup = await changeRestDuration(
                pillSheetGroup: PillSheetGroup(
                  id: "group_id",
                  pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
                  pillSheets: [pillSheet1, pillSheet2],
                  createdAt: DateTime.parse("2026-11-01 20:52:00"),
                ),
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
              );

              expect(updatedPillSheetGroup.pillSheets[0].restDurations,
                  [toRestDuration]);
              expect(updatedPillSheetGroup.pillSheets[0].lastTakenDate,
                  pillSheet1.lastTakenDate);
              expect(
                  updatedPillSheetGroup.pillSheets[0].lastTakenOrZeroPillNumber,
                  8);
              // 11/1 + 27日 + 服用お休み3日(11/9〜11/12) = 12/1 なので、2枚目は12/2開始
              expect(updatedPillSheetGroup.pillSheets[1].beginDate,
                  DateTime.parse("2026-12-02"));
            },
          );

          test(
            "1枚目を飲み終えて2枚目の1日目から始めた服用お休みの終了日を延ばすと、2枚目の服用お休みとして保存される",
            () async {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-09"));

              // 10/12 20:52 に2枚のピルシートを追加して1枚目を11/8まで飲み終え、2枚目の1日目の11/9から11/10再開予定で服用お休みを開始した状態
              final fromRestDuration = RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-10"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              final toRestDuration = RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-12"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              final pillSheet1 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_1",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-10-12 20:52:00"),
                lastTakenDate: DateTime.parse("2026-11-08"),
                restDurations: [],
              );
              final pillSheet2 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_2",
                groupIndex: 1,
                beginDate: DateTime.parse("2026-11-09 20:52:00"),
                lastTakenDate: null,
                restDurations: [fromRestDuration],
              );
              expect(pillSheet1.isTakenAll, true);

              final updatedPillSheetGroup = await changeRestDuration(
                pillSheetGroup: PillSheetGroup(
                  id: "group_id",
                  pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
                  pillSheets: [pillSheet1, pillSheet2],
                  createdAt: DateTime.parse("2026-10-12 20:52:00"),
                ),
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
              );

              expect(updatedPillSheetGroup.pillSheets[0].restDurations, []);
              expect(updatedPillSheetGroup.pillSheets[1].restDurations,
                  [toRestDuration]);
            },
          );

          test(
            "1枚目の1番を未服用のまま始めて終了した服用お休みの終了日を延ばすと保存され、2枚目のbeginDateが延ばした日数だけずれる",
            () async {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-11"));

              // 11/9 20:52 にピルシートを追加し、1番を未服用のまま11/9から服用お休みを始めて11/10に終了した状態
              final fromRestDuration = RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-10"),
                createdDate: DateTime.parse("2026-11-09"),
              );
              // 終了済みの服用お休みの終了日は今日(11/11)まで選べる
              final toRestDuration = RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-11-09"),
                endDate: DateTime.parse("2026-11-11"),
                createdDate: DateTime.parse("2026-11-11"),
              );
              final pillSheet1 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_1",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-11-09 20:52:00"),
                lastTakenDate: null,
                restDurations: [fromRestDuration],
              );
              // 11/9 + 27日 + 服用お休み1日(11/9〜11/10) = 12/7 なので、2枚目は12/8開始
              final pillSheet2 = pillSheet(
                isV2: isV2,
                id: "pill_sheet_id_2",
                groupIndex: 1,
                beginDate: DateTime.parse("2026-12-08"),
                lastTakenDate: null,
                restDurations: [],
              );

              final updatedPillSheetGroup = await changeRestDuration(
                pillSheetGroup: PillSheetGroup(
                  id: "group_id",
                  pillSheetIDs: ["pill_sheet_id_1", "pill_sheet_id_2"],
                  pillSheets: [pillSheet1, pillSheet2],
                  createdAt: DateTime.parse("2026-11-09 20:52:00"),
                ),
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
              );

              expect(updatedPillSheetGroup.pillSheets[0].restDurations,
                  [toRestDuration]);
              // 11/9 + 27日 + 服用お休み2日(11/9〜11/11) = 12/8 なので、2枚目は12/9開始
              expect(updatedPillSheetGroup.pillSheets[1].beginDate,
                  DateTime.parse("2026-12-09"));
            },
          );
        });
      }
    });
  });

  group("#changedRestDurationPillSheetGroup", () {
    group("変更元の服用お休みが、今日を含むピルシートの次のピルシートにある場合", () {
      for (final isV2 in [false, true]) {
        group(isV2 ? "v2" : "v1", () {
          setUp(() {
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(mockTodayRepository.now())
                .thenReturn(DateTime.parse("2026-12-29"));
          });

          // 2024-03-28 より前に作られた服用お休みには id が無い
          for (final hasID in [true, false]) {
            test(
                "${hasID ? "idがある" : "idが無い"}時、開始日を2枚目の開始日に変えると2枚目の服用お休みだけが変わり、1枚目の終了済みの服用お休みは変わらない",
                () {
              final fromRestDuration = RestDuration(
                id: hasID ? "rest_duration_id" : null,
                beginDate: DateTime.parse("2026-12-29"),
                endDate: null,
                createdDate: DateTime.parse("2026-12-29"),
              );
              final toRestDuration = RestDuration(
                id: "changed_rest_duration_id",
                beginDate: DateTime.parse("2026-12-30"),
                endDate: null,
                createdDate: DateTime.parse("2026-12-29"),
              );
              final pillSheetGroup = pillSheetGroupOf(
                restDuration: fromRestDuration,
                finishedRestDurationID:
                    hasID ? "finished_rest_duration_id" : null,
                thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
                isV2: isV2,
              );
              expect(pillSheetGroup.activePillSheet?.id, "pill_sheet_id_1");

              final changedPillSheetGroup = changedRestDurationPillSheetGroup(
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
                pillSheetGroup: pillSheetGroup,
              );

              expect(changedPillSheetGroup.pillSheets[0],
                  pillSheetGroup.pillSheets[0]);
              expect(changedPillSheetGroup.pillSheets[1].restDurations,
                  [toRestDuration]);
              expect(changedPillSheetGroup.pillSheets[2].restDurations, []);
              expect(
                changedPillSheetGroup.pillSheets
                    .map((e) => e.beginDate.date())
                    .toList(),
                [
                  DateTime.parse("2026-11-29"),
                  DateTime.parse("2026-12-30"),
                  DateTime.parse("2027-01-27"),
                ],
              );
            });
          }

          test("開始日を1枚目の期間のまま終了日を変えると、変更元の服用お休みは残らず、変更後の服用お休みが1件だけになる", () {
            final fromRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: DateTime.parse("2027-01-05"),
              createdDate: DateTime.parse("2026-12-29"),
            );
            final toRestDuration = RestDuration(
              id: "changed_rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: DateTime.parse("2027-01-07"),
              createdDate: DateTime.parse("2026-12-29"),
            );
            final pillSheetGroup = pillSheetGroupOf(
              restDuration: fromRestDuration,
              finishedRestDurationID: "finished_rest_duration_id",
              thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
              isV2: isV2,
            );

            expect(
              changedRestDurationPillSheetGroup(
                fromRestDuration: fromRestDuration,
                toRestDuration: toRestDuration,
                pillSheetGroup: pillSheetGroup,
              ).restDurations,
              [
                pillSheetGroup.pillSheets[0].restDurations.single,
                toRestDuration,
              ],
            );
          });

          test("開始日を変えずに終了日を延ばすと、服用お休みは2枚目に残り、終了日に2枚目の1番が今日のピルになる", () {
            when(todayRepository.now())
                .thenReturn(DateTime.parse("2027-01-07"));
            final fromRestDuration = RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: DateTime.parse("2027-01-05"),
              createdDate: DateTime.parse("2026-12-29"),
            );
            final toRestDuration = RestDuration(
              id: "changed_rest_duration_id",
              beginDate: DateTime.parse("2026-12-29"),
              endDate: DateTime.parse("2027-01-07"),
              createdDate: DateTime.parse("2026-12-29"),
            );

            final changedPillSheetGroup = changedRestDurationPillSheetGroup(
              fromRestDuration: fromRestDuration,
              toRestDuration: toRestDuration,
              pillSheetGroup: pillSheetGroupOf(
                restDuration: fromRestDuration,
                finishedRestDurationID: "finished_rest_duration_id",
                thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
                isV2: isV2,
              ),
            );

            expect(changedPillSheetGroup.pillSheets[1].restDurations,
                [toRestDuration]);
            expect(
                changedPillSheetGroup.activePillSheet?.id, "pill_sheet_id_2");
            expect(changedPillSheetGroup.activePillSheet?.todayPillNumber, 1);
          });

          test("2枚目を飲み始めた後に、開始日を変えずに終了日を変えても、2枚目の服用記録は消えない", () {
            when(todayRepository.now())
                .thenReturn(DateTime.parse("2027-01-07"));
            final fromRestDuration = RestDuration(
              id: "rest_duration_id",
              // 「服用をお休みする」で始めたお休みの開始日には時刻が入り、期間の編集画面が返す開始日は0時になる
              beginDate: DateTime.parse("2026-12-29 20:52"),
              endDate: DateTime.parse("2027-01-05"),
              createdDate: DateTime.parse("2026-12-29"),
            );
            final notTakenPillSheetGroup = pillSheetGroupOf(
              restDuration: fromRestDuration,
              finishedRestDurationID: "finished_rest_duration_id",
              thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
              isV2: isV2,
            );
            expect(
              changedRestDurationPillSheetGroup(
                fromRestDuration: fromRestDuration,
                toRestDuration: RestDuration(
                  id: "changed_rest_duration_id",
                  beginDate: DateTime.parse("2026-12-29"),
                  endDate: DateTime.parse("2027-01-04"),
                  createdDate: DateTime.parse("2026-12-29"),
                ),
                // 2枚目の1番と2番を1/5と1/6に服用済み
                pillSheetGroup: notTakenPillSheetGroup.replaced(
                  switch (notTakenPillSheetGroup.pillSheets[1]) {
                    final PillSheetV1 pillSheet => pillSheet.copyWith(
                        lastTakenDate: DateTime.parse("2027-01-06"),
                      ),
                    final PillSheetV2 pillSheet => pillSheet.copyWith(
                        pills: Pill.testGenerateAndIterateTo(
                          pillSheetType: PillSheetType.pillsheet_28_0,
                          fromDate: DateTime.parse("2027-01-05"),
                          lastTakenDate: DateTime.parse("2027-01-06"),
                          pillTakenCount: 2,
                        ),
                      ),
                  },
                ),
              ).pillSheets[1].lastTakenDate,
              DateTime.parse("2027-01-06"),
            );
          });

          test("変更元の服用お休みがどのピルシートにも無い時は、エラーになる", () {
            expect(
              () => changedRestDurationPillSheetGroup(
                fromRestDuration: RestDuration(
                  id: "unknown_rest_duration_id",
                  beginDate: DateTime.parse("2026-12-30"),
                  endDate: null,
                  createdDate: DateTime.parse("2026-12-29"),
                ),
                toRestDuration: RestDuration(
                  id: "changed_rest_duration_id",
                  beginDate: DateTime.parse("2027-01-08"),
                  endDate: DateTime.parse("2027-01-10"),
                  createdDate: DateTime.parse("2026-12-29"),
                ),
                pillSheetGroup: pillSheetGroupOf(
                  restDuration: RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2026-12-29"),
                    endDate: DateTime.parse("2027-01-05"),
                    createdDate: DateTime.parse("2026-12-29"),
                  ),
                  finishedRestDurationID: "finished_rest_duration_id",
                  thirdPillSheetBeginDate: DateTime.parse("2027-01-27"),
                  isV2: isV2,
                ),
              ),
              throwsA(isA<AssertionError>()),
            );
          });
        });
      }
    });
  });
}
