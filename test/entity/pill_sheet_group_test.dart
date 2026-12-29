import 'package:intl/date_symbol_data_local.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_mark_type.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/date_compare.dart';
import 'package:pilll/utils/datetime/date_range.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helper/mock.mocks.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    initializeDateFormatting('ja_JP');
  });

  group("#activePillSheet", () {
    group("ピルシートが空の場合", () {
      test("nullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [],
          pillSheets: [],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, isNull);
      });
    });

    group("ピルシートが1つの場合", () {
      test("今日がピルシートの期間内の場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet);
      });

      test("今日がピルシート開始日の場合はそのピルシートを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet);
      });

      test("今日がピルシート終了日の場合はそのピルシートを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21は21錠+休薬7日タイプでtotalCount=28日周期
        // 2020-09-01開始で2020-09-28（28日目）が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet);
      });

      test("今日がピルシート開始日前日の場合はnullを返す（境界値・期間外）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-08-31"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, isNull);
      });

      test("今日がピルシート終了日の翌日の場合はnullを返す（境界値・期間外）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21は21錠+休薬7日タイプでtotalCount=28日周期
        // 2020-09-01開始で2020-09-28が終了日。2020-09-29は期間外
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, isNull);
      });

      group("服用お休み期間がある場合", () {
        test("服用お休みにより終了日がずれた場合、今日がその終了日でもピルシートを返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          // pillsheet_21は21錠+休薬7日タイプでtotalCount=28日周期
          // 2020-09-01開始で本来の終了日は2020-09-28
          // 2020-09-10から2020-09-12まで休薬（2日間）
          // 終了日は2020-09-28 + 2日 = 2020-09-30が終了日
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-30"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(pillSheetGroup.activePillSheet, pillSheet);
        });

        test("服用お休みがまだ終了していない場合でもアクティブなピルシートを返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          // 休薬中（endDateがnull）
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-15"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: null,
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(pillSheetGroup.activePillSheet, pillSheet);
        });
      });
    });

    group("ピルシートが複数ある場合", () {
      test("今日が1枚目の期間内の場合は1枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        // pillsheet_21はtotalCount=28日周期
        // 1枚目: 2020-09-01~2020-09-28
        // 2枚目: 2020-09-29~
        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet1);
      });

      test("今日が1枚目の終了日の場合は1枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28日周期
        // 1枚目: 2020-09-01開始で2020-09-28が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet1);
      });

      test("今日が2枚目の開始日の場合は2枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目: 2020-09-29開始
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2020-09-29は2枚目の開始日であり、1枚目の終了日(2020-09-28)を過ぎている
        // よって2枚目のみがactiveとなる
        expect(pillSheetGroup.activePillSheet, pillSheet2);
      });

      test("今日が2枚目の期間内の場合は2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        // pillsheet_21はtotalCount=28日周期
        // 1枚目: 2020-09-01~2020-09-28
        // 2枚目: 2020-09-29~2020-10-26
        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet2);
      });

      test("今日が3枚目の終了日の場合は3枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28日周期
        // 1枚目: 2020-09-01~2020-09-28
        // 2枚目: 2020-09-29~2020-10-26
        // 3枚目: 2020-10-27~2020-11-23
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-23"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet3);
      });

      test("今日が全てのピルシート期間外の場合はnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 3枚目の終了日(2020-11-23)の翌日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-24"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, isNull);
      });
    });

    group("PillSheetTypeによる違い", () {
      test("28錠タイプ: 今日がピルシート終了日（28日目）の場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 28錠タイプ: 2020-09-01開始で2020-09-28が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet);
      });

      test("24錠タイプ: 今日がピルシート終了日（24日目）の場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 24錠タイプ: 2020-09-01開始で2020-09-24が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-24"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.activePillSheet, pillSheet);
      });
    });
  });

  group("#activePillSheetWhen", () {
    group("ピルシートが空の場合", () {
      test("nullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [],
          pillSheets: [],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-14")),
          isNull,
        );
      });
    });

    group("ピルシートが1枚の場合", () {
      // pillsheet_21はtotalCount=28日周期
      // 期間: 2020-09-01~2020-09-28
      test("開始日より前の日付ではnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-08-31")),
          isNull,
        );
      });

      test("開始日ちょうどの日付ではピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-01")),
          pillSheet,
        );
      });

      test("期間内の日付ではピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-14")),
          pillSheet,
        );
      });

      test("終了日ちょうどの日付ではピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        // pillsheet_21はtotalCount=28
        // 開始日: 2020-09-01から28日間 → 終了日: 2020-09-28
        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-28")),
          pillSheet,
        );
      });

      test("終了日より後の日付ではnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-29")),
          isNull,
        );
      });
    });

    group("ピルシートが複数枚の場合", () {
      // pillsheet_21はtotalCount=28日周期
      // 1枚目: 2020-09-01~2020-09-28
      // 2枚目: 2020-09-29~2020-10-26
      test("1枚目の期間内では1枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-10")),
          pillSheet1,
        );
      });

      test("1枚目の最終日では1枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-28")),
          pillSheet1,
        );
      });

      test("2枚目の開始日では2枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-29")),
          pillSheet2,
        );
      });

      test("2枚目の期間内では2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-10")),
          pillSheet2,
        );
      });

      test("2枚目の最終日では2枚目を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-26"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-26")),
          pillSheet2,
        );
      });

      test("全シートの期間外ではnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2枚目終了後
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-27")),
          isNull,
        );
        // 1枚目開始前
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-08-31")),
          isNull,
        );
      });
    });

    group("休薬期間（RestDuration）がある場合", () {
      test("休薬期間により終了日が延長されてアクティブなピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 休薬期間を考慮しない場合、2020-09-28が終了日
        // 3日間の休薬期間がある場合、2020-10-01が終了日になる
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          // 3日間の休薬期間: 2020-09-10~2020-09-12
          restDurations: [
            RestDuration(
              id: "rest_id",
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 通常終了日より後でも休薬期間延長により期間内
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-30")),
          pillSheet,
        );
      });

      test("休薬期間考慮後の終了日を超えた日付ではnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-02"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          // 3日間の休薬期間: 2020-09-10~2020-09-12
          restDurations: [
            RestDuration(
              id: "rest_id",
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 休薬期間延長後の終了日（2020-10-01）を超えた日付
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-02")),
          isNull,
        );
      });
    });

    group("3枚以上のピルシートがある場合", () {
      test("3枚目の期間内では3枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-10"));

        const sheetType = PillSheetType.pillsheet_21;
        // 1枚目: 2020-09-01~2020-09-28
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // 2枚目: 2020-09-29~2020-10-26
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // 3枚目: 2020-10-27~2020-11-23
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-11-10")),
          pillSheet3,
        );
      });

      test("2枚目と3枚目の境界で正しいピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2枚目の最終日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-26")),
          pillSheet2,
        );
        // 3枚目の開始日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-27")),
          pillSheet3,
        );
      });
    });

    group("継続中の休薬期間（endDateがnull）がある場合", () {
      test("今日までの休薬日数分だけ終了日が延長されてアクティブなピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 通常終了日: 2020-09-28
        // 休薬開始: 2020-09-10, 今日: 2020-09-30 → 休薬20日
        // 延長後終了日: 2020-09-28 + 20日 = 2020-10-18
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          // 継続中の休薬期間（endDateがnull）: 2020-09-10~
          restDurations: [
            RestDuration(
              id: "rest_id",
              beginDate: DateTime.parse("2020-09-10"),
              endDate: null,
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 通常終了日より後でも継続中の休薬期間により期間内
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-30")),
          pillSheet,
        );
      });

      test("今日が進むと終了日も延長される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 休薬開始: 2020-09-10, 今日: 2020-10-15 → 休薬35日
        // 通常終了日: 2020-09-28
        // 延長後終了日: 2020-09-28 + 35日 = 2020-11-02
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_id",
              beginDate: DateTime.parse("2020-09-10"),
              endDate: null,
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 10/15時点でもまだアクティブ
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-15")),
          pillSheet,
        );
      });
    });

    group("複数の休薬期間がある場合", () {
      test("複数の終了済み休薬期間の合計日数分だけ終了日が延長される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 通常終了日: 2020-09-28
        // 休薬1: 2020-09-05~2020-09-07 → daysBetween=2日
        // 休薬2: 2020-09-15~2020-09-17 → daysBetween=2日
        // 合計休薬: 4日間
        // 延長後終了日: 2020-09-28 + 4日 = 2020-10-02
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-07"),
              createdDate: DateTime.parse("2020-09-05"),
            ),
            RestDuration(
              id: "rest_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
              createdDate: DateTime.parse("2020-09-15"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 通常終了日より後でも複数休薬期間の合計分だけ延長されて期間内
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-01")),
          pillSheet,
        );
      });

      test("複数の休薬期間の延長後終了日を超えた日付ではnullを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-03"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: DateTime.parse("2020-09-01"),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-07"),
              createdDate: DateTime.parse("2020-09-05"),
            ),
            RestDuration(
              id: "rest_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
              createdDate: DateTime.parse("2020-09-15"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: DateTime.parse("2020-09-01"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 延長後終了日（2020-10-02）を超えた日付
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-03")),
          isNull,
        );
      });
    });

    group("異なるPillSheetType（錠数違い）の場合", () {
      test("24錠+4日偽薬型（pillsheet_28_4）で終了日が正しく計算される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        // pillsheet_28_4はtotalCount=28、dosingPeriod=24
        // 開始日: 2020-09-01から28日間 → 終了日: 2020-09-28
        const sheetType = PillSheetType.pillsheet_28_4;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 開始日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-01")),
          pillSheet,
        );
        // 終了日（28日後）
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-28")),
          pillSheet,
        );
        // 終了日の翌日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-29")),
          isNull,
        );
      });

      test("21錠型（pillsheet_21_0）で終了日が正しく計算される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        // pillsheet_21_0はtotalCount=21、dosingPeriod=21
        // 開始日: 2020-09-01から21日間 → 終了日: 2020-09-21
        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 開始日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-01")),
          pillSheet,
        );
        // 終了日（21日後）
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-21")),
          pillSheet,
        );
        // 終了日の翌日
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-22")),
          isNull,
        );
      });
    });

    group("異なるPillSheetTypeが混在する複数枚の場合", () {
      test("異なるタイプのピルシート間で正しく切り替わる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        // 1枚目: pillsheet_21_0 (21錠) 2020-09-01~2020-09-21
        const sheetType1 = PillSheetType.pillsheet_21_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        // 2枚目: pillsheet_21 (28錠) 2020-09-22~2020-10-19
        const sheetType2 = PillSheetType.pillsheet_21;
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 1枚目の期間内
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-10")),
          pillSheet1,
        );
        // 1枚目の最終日（境界値）
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-21")),
          pillSheet1,
        );
        // 2枚目の開始日（境界値）
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-09-22")),
          pillSheet2,
        );
        // 2枚目の期間内
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-10")),
          pillSheet2,
        );
        // 2枚目の最終日（境界値）
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-19")),
          pillSheet2,
        );
        // 全期間外
        expect(
          pillSheetGroup.activePillSheetWhen(DateTime.parse("2020-10-20")),
          isNull,
        );
      });
    });
  });

  group("#lastTakenPillSheetOrFirstPillSheet", () {
    group("ピルシートが1枚の場合", () {
      test("服用履歴がない場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet);
      });

      test("服用履歴がある場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet);
      });
    });

    group("ピルシートが複数枚の場合", () {
      test("どのピルシートにも服用履歴がない場合は最初のピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet1);
      });

      test("1枚目のみに服用履歴がある場合は1枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet1);
      });

      test("1枚目と2枚目両方に服用履歴がある場合は最後に服用したピルシート（2枚目）を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-03"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet2);
      });

      test("3枚すべてに服用履歴がある場合は最後のピルシート（3枚目）を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-11-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet3);
      });
    });

    group("境界値テスト", () {
      test("1枚目の最終日に服用済みで2枚目に服用履歴がない場合は1枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"), // 1枚目の最終日（28錠目）
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet1);
      });

      test("2枚目の初日のみに服用履歴がある場合は2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-09-29"), // 2枚目の初日
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet2);
      });
    });

    group("PillSheetTypeによる違い", () {
      test("pillsheet_28_0（28錠すべて実薬）で複数枚の場合も正しく動作する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet2);
      });

      test("pillsheet_24_rest_4（24錠+休薬4日）で1枚目の休薬期間中でも正しく動作する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-27"));

        const sheetType = PillSheetType.pillsheet_24_rest_4;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-24"), // 24錠目まで服用（休薬期間開始）
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastTakenPillSheetOrFirstPillSheet, pillSheet1);
      });
    });
  });

  group("#lastTakenPillNumberWithoutDate", () {
    group("服用履歴がない場合", () {
      test("lastTakenDateがnullの場合はnullを返す", () {
        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        expect(pillSheetGroup.lastTakenPillNumberWithoutDate, isNull);
      });

      test("複数ピルシートで全てのlastTakenDateがnullの場合はnullを返す", () {
        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        expect(pillSheetGroup.lastTakenPillNumberWithoutDate, isNull);
      });
    });

    group("PillSheetAppearanceModeによる分岐", () {
      group("numberモードの場合", () {
        test("ピルシート内の番号を返す", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 2020-09-10は開始日2020-09-01から10日目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 10);
        });

        test("1番目のピルを服用した場合は1を返す（境界値）", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-01"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 1);
        });

        test("最後のピルを服用した場合はtotalCountを返す（境界値）", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // pillsheet_21はtotalCount=28
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 28);
        });
      });

      group("dateモードの場合", () {
        test("ピルシート内の番号を返す（numberモードと同じ挙動）", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 10);
        });
      });

      group("sequentialモードの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-10"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 10);
        });
      });

      group("cyclicSequentialモードの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-10"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 10);
        });
      });
    });

    group("複数のピルシートがある場合", () {
      group("numberモードの場合", () {
        test("1枚目のみ服用がある場合、1枚目のピルシート内番号を返す", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-15"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 2020-09-15は1枚目の15番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 15);
        });

        test("2枚目のみ服用がある場合、2枚目のピルシート内番号を返す", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-05"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 2020-10-05は2枚目の7番目（2020-09-29から7日目）
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 7);
        });

        test("両方に服用がある場合、2枚目（後のピルシート）の番号を返す", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 逆順イテレートで2枚目が先に見つかるため、2枚目の12番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 12);
        });

        test("2枚目の1番目を服用した場合は1を返す（ピルシート境界値）", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-09-29"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 2枚目の1番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 1);
        });

        test("1枚目の最後を服用し2枚目は未服用の場合、1枚目の最終番号を返す（ピルシート境界値）", () {
          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 1枚目の28番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 28);
        });
      });

      group("cyclicSequentialモードの場合", () {
        test("2枚目で服用した場合、1枚目からの通し番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-05"));

          const sheetType = PillSheetType.pillsheet_21;
          // 1枚目: 2020-09-01〜2020-09-28（28日間）
          // 2枚目: 2020-09-29〜2020-10-26
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-05"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // 2020-10-05は2枚目の7番目、1枚目28錠 + 7 = 35
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 35);
        });

        test("2枚目の1番目を服用した場合、1枚目のtotalCount+1を返す（ピルシート境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-29"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-09-29"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // 1枚目28錠 + 1 = 29
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 29);
        });

        test("1枚目の最後を服用し2枚目は未服用の場合、1枚目のtotalCountを返す（ピルシート境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-28"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // 1枚目の28番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 28);
        });
      });

      group("sequentialモードの場合", () {
        test("2枚目で服用した場合、1枚目からの通し番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-05"));

          const sheetType = PillSheetType.pillsheet_21;
          // 1枚目: 2020-09-01〜2020-09-28（28日間）
          // 2枚目: 2020-09-29〜2020-10-26
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-05"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          // 2020-10-05は2枚目の7番目、1枚目28錠 + 7 = 35
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 35);
        });

        test("2枚目の1番目を服用した場合、1枚目のtotalCount+1を返す（ピルシート境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-29"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-09-29"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          // 1枚目28錠 + 1 = 29
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 29);
        });

        test("1枚目の最後を服用し2枚目は未服用の場合、1枚目のtotalCountを返す（ピルシート境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-28"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          // 1枚目の28番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 28);
        });
      });
    });

    group("displayNumberSettingがある場合", () {
      group("cyclicSequentialモードの場合", () {
        test("beginPillNumberが設定されている場合、開始番号がbeginPillNumberになる", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-10"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
            ),
          );
          // 開始番号5で10日目なので 5 + (10-1) = 14
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 14);
        });

        test("endPillNumberが設定されていて超過した場合、1から始まる", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-15"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-15"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 1,
              endPillNumber: 10,
            ),
          );
          // endPillNumber=10で15日目なので、11日目から1に戻る
          // 1〜10日目: 1〜10, 11〜15日目: 1〜5
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 5);
        });
      });
    });

    group("服用お休み期間がある場合", () {
      group("cyclicSequentialモードの場合", () {
        test("服用お休み期間終了後は1から番号が始まる", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-15"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-15"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            // 2020-09-06から2020-09-10まで服用お休み（5日間）
            // endDateの2020-09-10で番号が1にリセット
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-06"),
                createdDate: DateTime.parse("2020-09-06"),
                endDate: DateTime.parse("2020-09-10"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // 2020-09-10で1にリセット、2020-09-15は2020-09-10から数えて6番目
          expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 6);
        });
      });
    });

    group("3枚のピルシートがある場合", () {
      test("3枚目で服用した場合、通し番号を返す（cyclicSequentialモード）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-10-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目28錠 + 2枚目28錠 + 3枚目4番目 = 60
        expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 60);
      });

      test("2枚目の終了と3枚目の開始の境界値チェック（cyclicSequentialモード）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-10-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目28錠 + 2枚目28錠 + 3枚目1番目 = 57
        expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 57);
      });

      test("2枚目の最後を服用し3枚目は未服用の場合（ピルシート境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-26"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目28錠 + 2枚目28錠 = 56
        expect(pillSheetGroup.lastTakenPillNumberWithoutDate, 56);
      });
    });
  });

  group("#sequentialLastTakenPillNumber", () {
    group("activePillSheetがnullの場合（過去のピルシートグループ参照時など）", () {
      test("今日がピルシート期間外の場合は0を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // ピルシート終了日の翌日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(pillSheetGroup.activePillSheet, isNull);
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 0);
      });
    });

    group("lastTakenDateがnullの場合（まだ服用していない）", () {
      test("服用履歴がない場合は0を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 0);
      });
    });

    group("PillSheetAppearanceModeによる分岐", () {
      group("numberモードの場合", () {
        test("lastTakenDateがあっても0を返す（連続番号表示モードではないため）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 0);
        });
      });

      group("dateモードの場合", () {
        test("lastTakenDateがあっても0を返す（連続番号表示モードではないため）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 0);
        });
      });

      group("sequentialモードの場合", () {
        test("lastTakenDateに対応する連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-10"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-05"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          // lastTakenDateは2020-09-05、beginDateは2020-09-01なので5番目
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 5);
        });
      });

      group("cyclicSequentialモードの場合", () {
        test("lastTakenDateに対応する連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-10"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-05"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // lastTakenDateは2020-09-05、beginDateは2020-09-01なので5番目
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 5);
        });

        test("1番目のピル（境界値）を服用した場合は1を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-01"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-01"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 1);
        });

        test("最後のピル（境界値）を服用した場合はtotalCountを返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-28"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // pillsheet_21はtotalCount=28
          expect(pillSheetGroup.sequentialLastTakenPillNumber, 28);
        });
      });
    });

    group("複数のピルシートがある場合", () {
      test("2枚目のピルシートで服用した場合、1枚目からの通し番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        // 1枚目: 2020-09-01〜2020-09-28（28日間）
        // 2枚目: 2020-09-29〜2020-10-26
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 2020-10-05は2枚目の7番目（2020-09-29から7日目）
        // 通し番号では28 + 7 = 35番目
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 35);
      });

      test("2枚目の最初のピル（境界値）を服用した場合、29番を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-09-29"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目28錠 + 2枚目1錠目 = 29番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 29);
      });

      test("3枚目のピルシートで服用した場合の通し番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-10"));

        const sheetType = PillSheetType.pillsheet_21;
        // 1枚目: 2020-09-01〜2020-09-28
        // 2枚目: 2020-09-29〜2020-10-26
        // 3枚目: 2020-10-27〜2020-11-23
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-11-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 2020-11-10は3枚目の15番目（2020-10-27から15日目）
        // 通し番号では28 + 28 + 15 = 71番目
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 71);
      });
    });

    group("RestDurationがある場合", () {
      test("服用お休み期間があっても、lastTakenDateに対応する連続番号を正しく返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        // 2020-09-10〜2020-09-12が服用お休み期間（2日間）
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 2020-09-30は2020-09-01から30日目だが、休薬があるので日付がずれる
        // 服用お休み終了日(2020-09-12)で番号が1にリセットされる
        // 2020-09-12が1番、2020-09-13が2番、...、2020-09-30が19番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 19);
      });

      test("服用お休み終了日に服用した場合は1を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-12"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-12"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 服用お休み終了日は番号が1にリセットされる
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 1);
      });

      test("服用お休み期間中（endDateがnull）でも、lastTakenDateに対応する番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-15"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: null,
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // lastTakenDateは2020-09-09で、beginDateから9番目
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 9);
      });
    });

    group("displayNumberSettingがある場合", () {
      test("beginPillNumberが設定されている場合、開始番号からカウントする", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: null,
          ),
        );
        // beginPillNumber=10から始まるので、5番目のピルは10+4=14番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 14);
      });

      test("endPillNumberを超えた場合、1に戻る", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-25"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 21,
          ),
        );
        // endPillNumber=21なので、22番目以降は1に戻る
        // 25番目のピル: 21を超えるので 25-21=4番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 4);
      });

      test("endPillNumberちょうどの場合、その番号を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-21"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 21,
          ),
        );
        // 21番目のピル = endPillNumber
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 21);
      });
    });

    group("sequentialモードで複数ピルシートがある場合", () {
      test("2枚目のピルシートで服用した場合、1枚目からの通し番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
        );
        // 2020-10-05は2枚目の7番目（2020-09-29から7日目）
        // 通し番号では28 + 7 = 35番目
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 35);
      });
    });

    group("複数のRestDurationがある場合", () {
      test("2回の服用お休み期間があった場合、それぞれの終了時に番号がリセットされる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          restDurations: [
            // 1回目: 2020-09-05〜2020-09-07（終了で番号1にリセット）
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              createdDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-07"),
            ),
            // 2回目: 2020-09-15〜2020-09-17（終了で番号1にリセット）
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 2回目のお休み終了日(2020-09-17)で番号が1にリセット
        // 2020-09-17が1番、2020-09-18が2番、...、2020-09-30が14番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 14);
      });
    });

    group("異なる種類のピルシートが混在する場合", () {
      test("1枚目が21錠タイプ、2枚目が24錠タイプの場合の通し番号", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType1 = PillSheetType.pillsheet_21;
        const sheetType2 = PillSheetType.pillsheet_24_0;
        // 1枚目: 2020-09-01〜2020-09-28（pillsheet_21はtotalCount=28）
        // 2枚目: 2020-09-29〜（pillsheet_24_0はtotalCount=24）
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目28錠 + 2枚目の7番目 = 35番
        expect(pillSheetGroup.sequentialLastTakenPillNumber, 35);
      });
    });
  });

  group("#menstruationDateRanges", () {
    group("has one pill sheet", () {
      test(
        "setting.pillNumberForFromMenstruation or setting.durationMenstruation is not setting",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-19"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-14"),
            lastTakenDate: DateTime.parse("2020-09-18"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          // created at and id are anything value
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          const setting = Setting(
            pillNumberForFromMenstruation: 0,
            durationMenstruation: 0,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
        },
      );
      test("setting values in the range of pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 24,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-24"), DateTime.parse("2020-09-26")),
        ]);
      });
      test("setting values out the range of pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 29,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
      });
      test("setting values two appears in the range of pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 10,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-10"), DateTime.parse("2020-09-12")),
        ]);
      });
    });

    group("has three pill sheet", () {
      test(
        "setting.pillNumberForFromMenstruation or setting.durationMenstruation is not setting",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-01"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 * 2)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          // created at and id are anything value
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1", "2", "3"],
            pillSheets: [pillSheet, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          const setting = Setting(
            pillNumberForFromMenstruation: 0,
            durationMenstruation: 0,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
        },
      );
      test("setting values in the range of pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 * 2)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2", "3"],
          pillSheets: [pillSheet, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        const setting = Setting(
          pillNumberForFromMenstruation: 24,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-24"), DateTime.parse("2020-09-26")),
          DateRange(DateTime.parse("2020-10-22"), DateTime.parse("2020-10-24")),
          DateRange(DateTime.parse("2020-11-19"), DateTime.parse("2020-11-21")),
        ]);
      });
      test(
        "setting values in the range of pill sheet and with not ended rest durations",
        () {
          const pastDaysFromBeginRestDuration = 2;
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now()).thenReturn(
            DateTime.parse("2020-09-10").add(const Duration(days: 2)),
          );

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: null,
              ),
            ],
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 + pastDaysFromBeginRestDuration)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 * 2 + pastDaysFromBeginRestDuration)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          // created at and id are anything value
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1", "2", "3"],
            pillSheets: [pillSheet, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          const setting = Setting(
            pillNumberForFromMenstruation: 24,
            durationMenstruation: 3,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
            DateRange(
              DateTime.parse("2020-09-26"),
              DateTime.parse("2020-09-28"),
            ),
            DateRange(
              DateTime.parse("2020-10-24"),
              DateTime.parse("2020-10-26"),
            ),
            DateRange(
              DateTime.parse("2020-11-21"),
              DateTime.parse("2020-11-23"),
            ),
          ]);
        },
      );
      test(
        "setting values in the range of pill sheet and with ended rest durations",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));
          const restDurationDays = 2;

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse(
                  "2020-09-10",
                ).add(const Duration(days: restDurationDays)),
              ),
            ],
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 + restDurationDays)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 * 2 + restDurationDays)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          // created at and id are anything value
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1", "2", "3"],
            pillSheets: [pillSheet, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          const setting = Setting(
            pillNumberForFromMenstruation: 24,
            durationMenstruation: 3,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
            DateRange(
              DateTime.parse("2020-09-26"),
              DateTime.parse("2020-09-28"),
            ),
            DateRange(
              DateTime.parse("2020-10-24"),
              DateTime.parse("2020-10-26"),
            ),
            DateRange(
              DateTime.parse("2020-11-21"),
              DateTime.parse("2020-11-23"),
            ),
          ]);
        },
      );
      test("setting values out the range of pill sheet group", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 * 2)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2", "3"],
          pillSheets: [pillSheet, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        const setting = Setting(
          pillNumberForFromMenstruation: 100,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
      });
      test("setting values out of the range for each pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 * 2)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2", "3"],
          pillSheets: [pillSheet, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        const setting = Setting(
          pillNumberForFromMenstruation: 29,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-29"), DateTime.parse("2020-10-01")),
          DateRange(DateTime.parse("2020-10-28"), DateTime.parse("2020-10-30")),
        ]);
      });
      test("setting values two appears in the range of pill sheet", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 * 2)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // created at and id are anything value
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2", "3"],
          pillSheets: [pillSheet, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        const setting = Setting(
          pillNumberForFromMenstruation: 10,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-10"), DateTime.parse("2020-09-12")),
          DateRange(DateTime.parse("2020-10-08"), DateTime.parse("2020-10-10")),
          DateRange(DateTime.parse("2020-11-05"), DateTime.parse("2020-11-07")),
        ]);
      });
    });

    group("境界値テスト", () {
      test(
        "pillNumberForFromMenstruation が totalCount と等しい場合、elseブランチ経由で生理期間が設定される",
        () {
          // pillNumberForFromMenstruation < totalCount の条件を満たさないためelseブランチに入る
          // elseブランチでは summarizedPillCount ~/ pillNumberForFromMenstruation の計算で
          // fromMenstruations に 21 が含まれ、範囲内なので生理期間が設定される
          // pillsheet_21_0 を使用（totalCount == 21、すべて実薬のタイプ）
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-01"));

          const sheetType = PillSheetType.pillsheet_21_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount, // 21
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          const setting = Setting(
            pillNumberForFromMenstruation: 21, // == totalCount
            durationMenstruation: 3,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          // pillNumberForFromMenstruation (21) < totalCount (21) は false → elseブランチ
          // summarizedPillCount = 21, numberOfMenstruationSettingInPillSheetGroup = 21 ~/ 21 = 1
          // fromMenstruations = [21], offset = 0, begin = 1, end = 21
          // 21は範囲[1,21]内なので生理期間が設定される
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
            DateRange(
              DateTime.parse("2020-09-21"),
              DateTime.parse("2020-09-23"),
            ),
          ]);
        },
      );

      test(
        "pillNumberForFromMenstruation が totalCount を超える場合、1枚のシートでは生理期間が設定されない",
        () {
          // pillNumberForFromMenstruation > totalCount の場合、elseブランチに入る
          // 1枚のシートでは fromMenstruations が空になり生理期間が設定されない
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-01"));

          const sheetType = PillSheetType.pillsheet_21_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount, // 21
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          const setting = Setting(
            pillNumberForFromMenstruation: 22, // > totalCount
            durationMenstruation: 3,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          // pillNumberForFromMenstruation (22) < totalCount (21) は false → elseブランチ
          // summarizedPillCount = 21, numberOfMenstruationSettingInPillSheetGroup = 21 ~/ 22 = 0
          // fromMenstruations = [] (空) → 生理期間が設定されない
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
        },
      );

      test("pillNumberForFromMenstruation が totalCount - 1 の場合、生理期間が設定される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount, // 21
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 20, // == totalCount - 1
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 20番目 = 2020-09-20 から3日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-20"), DateTime.parse("2020-09-22")),
        ]);
      });

      test("pillNumberForFromMenstruation が 1 の場合、シート開始日から生理期間が設定される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 1,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 1番目 = 2020-09-01 から3日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-01"), DateTime.parse("2020-09-03")),
        ]);
      });

      test("durationMenstruation が 1 の場合、1日だけの生理期間", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 20,
          durationMenstruation: 1, // 最小値
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 20番目 = 2020-09-20 の1日だけ
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-20"), DateTime.parse("2020-09-20")),
        ]);
      });
    });

    group("設定値の個別0テスト", () {
      test("pillNumberForFromMenstruation のみ 0 の場合は空配列", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 0, // 0
          durationMenstruation: 3, // != 0
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
      });

      test("durationMenstruation のみ 0 の場合は空配列", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 20, // != 0
          durationMenstruation: 0, // 0
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), []);
      });
    });

    group("異なるPillSheetTypeの組み合わせ", () {
      test("21錠と28錠タイプが混在する場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType21 = PillSheetType.pillsheet_21;
        const sheetType28 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType21.dosingPeriod,
            name: sheetType21.fullName,
            totalCount: sheetType21.totalCount, // 21
            pillSheetTypeReferencePath: sheetType21.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType28.dosingPeriod,
            name: sheetType28.fullName,
            totalCount: sheetType28.totalCount, // 28
            pillSheetTypeReferencePath: sheetType28.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // 20番は21錠シートでは範囲内、28錠シートでも範囲内
        const setting = Setting(
          pillNumberForFromMenstruation: 20,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-20"), DateTime.parse("2020-09-22")),
          DateRange(DateTime.parse("2020-10-18"), DateTime.parse("2020-10-20")),
        ]);
      });

      test("21錠タイプ（実薬のみ）と28錠タイプが混在し、設定が21錠の境界値（21番）の場合", () {
        // pillsheet_21_0 を使用（totalCount == 21、すべて実薬）
        // pillsheet_21 は totalCount == 28（21錠+7日休薬）なので使用しない
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType21 = PillSheetType.pillsheet_21_0;
        const sheetType28 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType21.dosingPeriod,
            name: sheetType21.fullName,
            totalCount: sheetType21.totalCount, // 21
            pillSheetTypeReferencePath: sheetType21.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 21)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType28.dosingPeriod,
            name: sheetType28.fullName,
            totalCount: sheetType28.totalCount, // 28
            pillSheetTypeReferencePath: sheetType28.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // 21番は21錠シート(実薬のみ)では境界（totalCountと等しい）、28錠シートでは範囲内
        const setting = Setting(
          pillNumberForFromMenstruation: 21,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 21錠シート: pillNumberForFromMenstruation (21) < totalCount (21) は false → elseブランチ
        //   summarizedPillCount = 49, numberOfMenstruationSettingInPillSheetGroup = 49 ~/ 21 = 2
        //   fromMenstruations = [21, 42], 21は範囲[1,21]内 → 生理期間設定
        // 28錠シート: pillNumberForFromMenstruation (21) < totalCount (28) は true → ifブランチ
        //   displayPillTakeDate(21) → 2020-10-12 から3日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-21"), DateTime.parse("2020-09-23")),
          DateRange(DateTime.parse("2020-10-12"), DateTime.parse("2020-10-14")),
        ]);
      });

      test("24錠タイプ（実薬のみ）と28錠タイプが混在する場合", () {
        // pillsheet_24_0 は totalCount == 24（すべて実薬）
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType24 = PillSheetType.pillsheet_24_0;
        const sheetType28 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType24.dosingPeriod,
            name: sheetType24.fullName,
            totalCount: sheetType24.totalCount, // 24
            pillSheetTypeReferencePath: sheetType24.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 24)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType28.dosingPeriod,
            name: sheetType28.fullName,
            totalCount: sheetType28.totalCount, // 28
            pillSheetTypeReferencePath: sheetType28.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // 22番 は 24 < 22 なので24錠シートでは範囲内、28錠シートでも範囲内
        const setting = Setting(
          pillNumberForFromMenstruation: 22,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 24錠シート: pillNumberForFromMenstruation (22) < totalCount (24) は true なので適用
        // 28錠シート: pillNumberForFromMenstruation (22) < totalCount (28) は true なので適用
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-22"), DateTime.parse("2020-09-24")),
          DateRange(DateTime.parse("2020-10-16"), DateTime.parse("2020-10-18")),
        ]);
      });
    });

    group("生理期間がピルシートをまたぐケース", () {
      test("durationMenstruation が長くシート終了日を超える場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount, // 21
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // 20番から7日間 → 20〜26日（シートの21日を超える）
        const setting = Setting(
          pillNumberForFromMenstruation: 20,
          durationMenstruation: 7,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // menstruationDateRanges はシートの終了を考慮しない単純な日数加算
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-20"), DateTime.parse("2020-09-26")),
        ]);
      });
    });

    group("複数の生理期間が設定される場合（ヤーズフレックス等）", () {
      test(
        "pillNumberForFromMenstruation が totalCount を超え、複数回の生理期間が含まれる場合",
        () {
          // ヤーズフレックスのように長い周期で生理が来る設定
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-01"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse(
              "2020-09-01",
            ).add(const Duration(days: 28 * 2)),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["1", "2", "3"],
            pillSheets: [pillSheet1, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          // 46番ごとに生理 → 84錠グループで46番、92番が対象だが、84錠までしかないので46番のみ
          // 46番 = 2枚目の18番目 (28 + 18)
          const setting = Setting(
            pillNumberForFromMenstruation: 46,
            durationMenstruation: 4,
            isOnReminder: false,
            timezoneDatabaseName: "Asia/Tokyo",
            partnerNotificationTime: null,
            partnerNotificationMessage: null,
          );
          // summarizedPillCount = 84
          // numberOfMenstruationSettingInPillSheetGroup = 84 ~/ 46 = 1
          // fromMenstruations = [46]
          // pillSheet2: offset = 28, begin = 29, end = 56
          // 46は範囲内 (29 <= 46 <= 56) なので適用される
          // pillSheet2の (46 - 28) = 18番目の日付
          expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
            DateRange(
              DateTime.parse("2020-10-16"),
              DateTime.parse("2020-10-19"),
            ),
          ]);
        },
      );
    });

    group("2枚のピルシート", () {
      test("2枚とも同じタイプで生理期間が各シートに設定される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 22,
          durationMenstruation: 4,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-22"), DateTime.parse("2020-09-25")),
          DateRange(DateTime.parse("2020-10-20"), DateTime.parse("2020-10-23")),
        ]);
      });

      test("1枚目のピルシートにのみRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const restDurationDays = 3;
        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse(
                "2020-09-10",
              ).add(const Duration(days: restDurationDays)),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 + restDurationDays)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 22,
          durationMenstruation: 4,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 1枚目: 22番目 = 9/1 + 21日 + 3日(restDuration) = 9/25から4日間
        // 2枚目: 22番目 = 10/2 + 21日 = 10/23から4日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-25"), DateTime.parse("2020-09-28")),
          DateRange(DateTime.parse("2020-10-23"), DateTime.parse("2020-10-26")),
        ]);
      });
    });

    group("複数のRestDurationがある場合", () {
      test("1枚のシートに複数のRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              createdDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-07"), // 2日間
            ),
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-18"), // 3日間
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 20,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 20番目 = 9/1 + 19日 + 2日(1回目restDuration) + 3日(2回目restDuration) = 9/25から3日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-25"), DateTime.parse("2020-09-27")),
        ]);
      });

      test("複数シートの各シートにRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"), // 2日間
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse(
            "2020-09-01",
          ).add(const Duration(days: 28 + 2)), // 1枚目のrestDuration分ずれる
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-10-10"),
              createdDate: DateTime.parse("2020-10-10"),
              endDate: DateTime.parse("2020-10-13"), // 3日間
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        const setting = Setting(
          pillNumberForFromMenstruation: 22,
          durationMenstruation: 3,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // 1枚目: 22番目 = 9/1 + 21日 + 2日(restDuration) = 9/24から3日間
        // 2枚目: 22番目 = 10/1 + 21日 + 3日(restDuration) = 10/25から3日間
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-24"), DateTime.parse("2020-09-26")),
          DateRange(DateTime.parse("2020-10-25"), DateTime.parse("2020-10-27")),
        ]);
      });
    });

    group("シート境界付近での生理期間テスト", () {
      test("1枚目の最終日から始まる生理期間が2枚目にまたがる場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").add(const Duration(days: 28)),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["1", "2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        // 28番（最終日）から5日間の生理期間 → 2枚目にまたがる
        const setting = Setting(
          pillNumberForFromMenstruation: 28,
          durationMenstruation: 5,
          isOnReminder: false,
          timezoneDatabaseName: "Asia/Tokyo",
          partnerNotificationTime: null,
          partnerNotificationMessage: null,
        );
        // pillNumberForFromMenstruation (28) < totalCount (28) は false → elseブランチ
        // summarizedPillCount = 56, numberOfMenstruationSettingInPillSheetGroup = 56 ~/ 28 = 2
        // fromMenstruations = [28, 56]
        // pillSheet1: offset=0, begin=1, end=28, 28は範囲内
        // pillSheet2: offset=28, begin=29, end=56, 56は範囲内
        expect(pillSheetGroup.menstruationDateRanges(setting: setting), [
          DateRange(DateTime.parse("2020-09-28"), DateTime.parse("2020-10-02")),
          DateRange(DateTime.parse("2020-10-26"), DateTime.parse("2020-10-30")),
        ]);
      });
    });
  });

  group("#pillNumbersForCyclicSequential", () {
    group("ピルシートが1つの場合", () {
      test("服薬お休み期間がない場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            15,
            16,
            17,
            18,
            19,
            20,
            21,
            22,
            23,
            24,
            25,
            26,
            27,
            28,
          ],
        );
      });
      test("服薬お休み期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            15,
            // NOTE: 16番目から2日間休薬する。そのあと1番始まりになる
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
          ],
        );
      });
      test("服薬お休み期間がある。ただし、終了はしていない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: null,
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            15,
            16,
            17,
            18,
            19,
            20,
            21,
            22,
            23,
            24,
            25,
            26,
            27,
            28,
          ],
        );
      });
      test("服薬お休み期間がある場合。かつ、服用日数を開始番号を変更している場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 2,
          ),
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            15,
            16,
            // NOTE: 16番目から2日間休薬する。そのあと1番から始まる
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
          ],
        );
      });
      test("服薬お休み期間がある場合。かつ、服用日数を開始番号と終了番号を変更している場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 2,
            endPillNumber: 14,
          ),
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            // NOTE: 16番目が終了番号設定が14番目なので、1番目から始まる
            1,
            2,
            // NOTE: 16番目から2日間休薬する。そして、表示番号が2番からでも服用お休み後は1番から始まる
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
          ],
        );
      });
    });
    group("ピルシートが2つの場合", () {
      test("服薬お休み期間がない場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id", "sheet_id2"],
          pillSheets: [pillSheet, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(
          pillSheetGroup.pillNumbersForCyclicSequential.map((e) => e.number),
          [
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            9,
            10,
            11,
            12,
            13,
            14,
            15,
            16,
            17,
            18,
            19,
            20,
            21,
            22,
            23,
            24,
            25,
            26,
            27,
            28,
            29,
            30,
            31,
            32,
            33,
            34,
            35,
            36,
            37,
            38,
            39,
            40,
            41,
            42,
            43,
            44,
            45,
            46,
            47,
            48,
            49,
            50,
            51,
            52,
            53,
            54,
            55,
            56,
          ],
        );
      });
      test("服薬お休み期間がある場合（1枚目で休薬）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id", "sheet_id2"],
          pillSheets: [pillSheet, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1枚目: 1-15, 休薬後1-13 (計28)
        // 2枚目: 14-41 (計28)
        expect(numbers.sublist(0, 28), [
          1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
          // 休薬後に1から始まる
          1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13,
        ]);
        // 2枚目は1枚目の最後の番号+1から始まる（13+1=14）
        expect(numbers.sublist(28, 56), [
          14,
          15,
          16,
          17,
          18,
          19,
          20,
          21,
          22,
          23,
          24,
          25,
          26,
          27,
          28,
          29,
          30,
          31,
          32,
          33,
          34,
          35,
          36,
          37,
          38,
          39,
          40,
          41,
        ]);
      });
      test("服薬お休み期間がある。ただし、終了はしていない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-16"),
              createdDate: DateTime.parse("2020-09-16"),
              endDate: null, // 終了していない
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id", "sheet_id2"],
          pillSheets: [pillSheet, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 服用お休みが終わっていない場合は番号リセットは起きない
        expect(numbers, [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
          17,
          18,
          19,
          20,
          21,
          22,
          23,
          24,
          25,
          26,
          27,
          28,
          29,
          30,
          31,
          32,
          33,
          34,
          35,
          36,
          37,
          38,
          39,
          40,
          41,
          42,
          43,
          44,
          45,
          46,
          47,
          48,
          49,
          50,
          51,
          52,
          53,
          54,
          55,
          56,
        ]);
      });
      test("displayNumberSettingでendPillNumberが設定されている場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-14"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-14").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id", "sheet_id2"],
          pillSheets: [pillSheet, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 28, // 28でリセット
          ),
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1枚目: 1-28
        // 2枚目: 1-28 (endPillNumberで1にリセット)
        expect(numbers.sublist(0, 28), [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
          17,
          18,
          19,
          20,
          21,
          22,
          23,
          24,
          25,
          26,
          27,
          28,
        ]);
        expect(numbers.sublist(28, 56), [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
          17,
          18,
          19,
          20,
          21,
          22,
          23,
          24,
          25,
          26,
          27,
          28,
        ]);
      });
    });
    group("ピルシートが3つの場合", () {
      test("服薬お休み期間がない場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-09-01").addDays(56),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        expect(numbers.length, 84); // 28 * 3
        // 1枚目: 1-28
        expect(numbers.sublist(0, 28), List.generate(28, (i) => i + 1));
        // 2枚目: 29-56
        expect(numbers.sublist(28, 56), List.generate(28, (i) => i + 29));
        // 3枚目: 57-84
        expect(numbers.sublist(56, 84), List.generate(28, (i) => i + 57));
      });
      test("2枚目で服薬お休み期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28), // 2020-09-29
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-10-05"), // 2枚目の7日目
              createdDate: DateTime.parse("2020-10-05"),
              endDate: DateTime.parse("2020-10-08"),
            ),
          ],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-09-01").addDays(56),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1枚目: 1-28
        expect(numbers.sublist(0, 28), List.generate(28, (i) => i + 1));
        // 2枚目: 休薬開始は2020-10-05、終了は2020-10-08
        // buildDatesが休薬期間（10-05〜10-07の3日間）をスキップするため、
        // 09-29〜10-04で6日間（29-34）、10-08が休薬終了日なので1にリセット、その後22日間（1-22）
        expect(numbers.sublist(28, 56), [
          29, 30, 31, 32, 33, 34, // 6日間（09-29〜10-04）
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          16,
          17,
          18,
          19,
          20,
          21,
          22, // 休薬終了後1からリセット
        ]);
        // 3枚目: 前のシートの最後の番号22+1=23から始まる
        expect(numbers.sublist(56, 84), List.generate(28, (i) => i + 23));
      });
    });
    group("シート間の境界値テスト", () {
      test("1枚目の最後と2枚目の最初の番号が連続している", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        // 1枚目の最後
        final lastOfSheet1 = pillMarks[27]; // 0-indexed, 28番目
        expect(lastOfSheet1.number, 28);
        expect(lastOfSheet1.pillSheet.groupIndex, 0);
        // 2枚目の最初
        final firstOfSheet2 = pillMarks[28]; // 0-indexed, 29番目
        expect(firstOfSheet2.number, 29);
        expect(firstOfSheet2.pillSheet.groupIndex, 1);
        // 連続していることを確認
        expect(firstOfSheet2.number, lastOfSheet1.number + 1);
      });
      test("2枚目の最後と3枚目の最初の番号が連続している", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-09-01").addDays(56),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        // 2枚目の最後
        final lastOfSheet2 = pillMarks[55]; // 0-indexed
        expect(lastOfSheet2.number, 56);
        expect(lastOfSheet2.pillSheet.groupIndex, 1);
        // 3枚目の最初
        final firstOfSheet3 = pillMarks[56]; // 0-indexed
        expect(firstOfSheet3.number, 57);
        expect(firstOfSheet3.pillSheet.groupIndex, 2);
        // 連続していることを確認
        expect(firstOfSheet3.number, lastOfSheet2.number + 1);
      });
      test("境界でendPillNumberによるリセットが起こる場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 28,
          ),
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        // 1枚目の最後
        final lastOfSheet1 = pillMarks[27];
        expect(lastOfSheet1.number, 28);
        expect(lastOfSheet1.pillSheet.groupIndex, 0);
        // 2枚目の最初（endPillNumberで1にリセット）
        final firstOfSheet2 = pillMarks[28];
        expect(firstOfSheet2.number, 1);
        expect(firstOfSheet2.pillSheet.groupIndex, 1);
      });
    });
    group("異なるPillSheetTypeの組み合わせ", () {
      test("21錠タイプと28錠タイプの組み合わせ", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType1 = PillSheetType.pillsheet_21;
        const sheetType2 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          // pillsheet_21はtotalCount=28だが、dosingPeriod=21
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1枚目（21錠タイプ、ただしtotalCount=28）: 1-28
        expect(numbers.sublist(0, 28), List.generate(28, (i) => i + 1));
        // 2枚目（28錠タイプ）: 29-56
        expect(numbers.sublist(28, 56), List.generate(28, (i) => i + 29));
      });
    });
    group("beginPillNumberのみ設定（endPillNumberなし）", () {
      test("複数ピルシートで番号が連続増加し続ける", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: null,
          ),
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 10から始まり、リセットなく連続増加
        // 1枚目: 10-37
        expect(numbers.sublist(0, 28), List.generate(28, (i) => i + 10));
        // 2枚目: 38-65
        expect(numbers.sublist(28, 56), List.generate(28, (i) => i + 38));
      });
    });
    group("複数の休薬期間がある場合", () {
      test("2回の休薬でそれぞれ番号がリセットされる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            // 1回目の休薬: 9/8-9/10（3日間）
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-08"),
              createdDate: DateTime.parse("2020-09-08"),
              endDate: DateTime.parse("2020-09-11"),
            ),
            // 2回目の休薬: 9/18-9/20（3日間）
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-18"),
              createdDate: DateTime.parse("2020-09-18"),
              endDate: DateTime.parse("2020-09-21"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 9/1-9/7: 1-7 (7日間)
        // 9/8-9/10: 休薬期間（スキップ）
        // 9/11: 休薬終了日なので1にリセット
        // 9/11-9/17: 1-7 (7日間)
        // 9/18-9/20: 休薬期間（スキップ）
        // 9/21: 休薬終了日なので1にリセット
        // 9/21-...: 1から連続
        expect(numbers.sublist(0, 7), [1, 2, 3, 4, 5, 6, 7]); // 1回目の休薬前
        expect(numbers[7], 1); // 1回目の休薬終了後、リセット
        expect(numbers.sublist(7, 14), [1, 2, 3, 4, 5, 6, 7]); // 2回目の休薬前
        expect(numbers[14], 1); // 2回目の休薬終了後、リセット
      });

      test("複数ピルシートで異なるシートに休薬期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-01"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-10-10"),
              createdDate: DateTime.parse("2020-10-10"),
              endDate: DateTime.parse("2020-10-13"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1枚目: 9/1-9/14で14日、休薬後9/18にリセット、9/18-9/28で11日
        expect(numbers.sublist(0, 14), List.generate(14, (i) => i + 1));
        expect(numbers[14], 1); // 休薬終了後リセット
        // 2枚目: 1枚目最後は11、その後12から始まり...休薬後リセット
        final lastOfSheet1 = numbers[27];
        expect(numbers[28], lastOfSheet1 + 1); // 2枚目最初は連続
      });
    });
    group("日付(date)の検証", () {
      test("各番号に正しい日付が紐づいている", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        // 最初の日付は開始日
        expect(pillMarks.first.date, DateTime.parse("2020-09-01"));
        // 2番目は開始日+1
        expect(pillMarks[1].date, DateTime.parse("2020-09-02"));
        // 最後は開始日+27（28日間）
        expect(pillMarks.last.date, DateTime.parse("2020-09-28"));
      });

      test("休薬期間がある場合、休薬期間の日付がスキップされている", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-13"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        final dates = pillMarks.map((e) => e.date).toList();
        // 9/10, 9/11, 9/12は休薬期間なのでスキップされる
        expect(dates.contains(DateTime.parse("2020-09-10")), false);
        expect(dates.contains(DateTime.parse("2020-09-11")), false);
        expect(dates.contains(DateTime.parse("2020-09-12")), false);
        // 9/9と9/13は存在する
        expect(dates.contains(DateTime.parse("2020-09-09")), true);
        expect(dates.contains(DateTime.parse("2020-09-13")), true);
      });
    });
    group("pillSheet情報の検証", () {
      test("各番号が正しいpillSheetに紐づいている", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-01").addDays(28),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final pillMarks = pillSheetGroup.pillNumbersForCyclicSequential;
        // 1枚目のすべての番号がgroupIndex=0のpillSheetに紐づいている
        for (int i = 0; i < 28; i++) {
          expect(pillMarks[i].pillSheet.groupIndex, 0);
        }
        // 2枚目のすべての番号がgroupIndex=1のpillSheetに紐づいている
        for (int i = 28; i < 56; i++) {
          expect(pillMarks[i].pillSheet.groupIndex, 1);
        }
      });
    });
    group("24錠タイプのピルシート", () {
      test("pillsheet_24_0（偽薬4錠）の場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // pillsheet_24_0はtotalCount=24なので24番まで
        expect(numbers.length, 24);
        expect(numbers, List.generate(24, (i) => i + 1));
      });

      test("pillsheet_24_rest_4（休薬4日）の場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_24_rest_4;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // pillsheet_24_rest_4はtotalCount=28なので28番まで
        expect(numbers.length, 28);
        expect(numbers, List.generate(28, (i) => i + 1));
      });
    });
    group("PillSheetAppearanceModeに依存しない", () {
      // pillNumbersForCyclicSequentialはPillSheetAppearanceModeに関係なく同じ結果を返す
      // late finalで初期化されるため、どのモードでも同じ連続番号リストが計算される
      for (final mode in PillSheetAppearanceMode.values) {
        test("${mode.name}モードでも同じ結果を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-19"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-01").addDays(28),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id1", "sheet_id2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: mode,
          );

          final pillNumbers = pillSheetGroup.pillNumbersForCyclicSequential;

          // 2枚で合計56要素
          expect(pillNumbers.length, 56);
          // 番号は1から56まで連続
          for (int i = 0; i < pillNumbers.length; i++) {
            expect(pillNumbers[i].number, i + 1);
          }
        });
      }
    });
    group("PillSheetGroupDisplayNumberSettingの影響を確認", () {
      test("beginPillNumberのみ設定時は開始番号が変わり終了番号制限なしで連続", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 5,
            endPillNumber: null,
          ),
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 5から始まり、28個連続
        expect(numbers, List.generate(28, (i) => i + 5));
      });

      test("endPillNumberのみ設定時は1から始まり終了番号で折り返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: null,
            endPillNumber: 21,
          ),
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        // 1から21まで、その後1から7まで
        expect(numbers, [
          ...List.generate(21, (i) => i + 1),
          ...List.generate(7, (i) => i + 1),
        ]);
      });

      test("displayNumberSettingがnullの場合は1から連続", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-19"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: null,
        );

        final numbers = pillSheetGroup.pillNumbersForCyclicSequential
            .map((e) => e.number)
            .toList();
        expect(numbers, List.generate(28, (i) => i + 1));
      });
    });
  });

  group("#isDeactived", () {
    group("アクティブなピルシートがある場合", () {
      test("deletedAtがnullの場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("deletedAtが設定されている場合はtrueを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: DateTime.parse("2020-09-20"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });

    group("アクティブなピルシートがない場合", () {
      test("今日がピルシート開始日前日の場合はtrueを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-08-31"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });

      test("今日がピルシート終了日翌日の場合はtrueを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21は28日周期。2020-09-01開始で2020-09-28が終了日。翌日は2020-09-29
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });

      test("deletedAtも設定されている場合はtrueを返す（両条件）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: DateTime.parse("2020-09-20"),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });

    group("境界値テスト", () {
      test("今日がピルシート開始日の場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("今日がピルシート終了日の場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21は28日周期。2020-09-01開始で2020-09-28が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });
    });

    group("ピルシートが複数ある場合", () {
      test("2枚目がアクティブな期間でdeletedAtがnullの場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目の期間中
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("全ピルシートの期間外の場合はtrueを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目の終了日（2020-10-26）の翌日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });

      test("1枚目と2枚目の境界日（1枚目終了日）でdeletedAtがnullの場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 1枚目の終了日（28日目）= 2020-09-28
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("1枚目と2枚目の境界日（2枚目開始日）でdeletedAtがnullの場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目の開始日 = 2020-09-29
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });
    });

    group("服用お休み期間がある場合", () {
      test("服用お休みにより終了日がずれた場合でもアクティブならfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 本来の終了日は2020-09-28だが、2日間の休薬により2020-09-30が終了日になる
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("服用お休みにより終了日がずれた終了日の翌日はtrueを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 本来の終了日は2020-09-28だが、2日間の休薬により2020-09-30が終了日。翌日は2020-10-01
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });

    group("totalCountが異なるPillSheetTypeの場合", () {
      test("pillsheet_24_0（24錠）の開始日の場合はfalseを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("pillsheet_24_0（24錠）の終了日の場合はfalseを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_24_0は24日周期。2020-09-01開始で2020-09-24が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-24"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("pillsheet_24_0（24錠）の終了日翌日の場合はtrueを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_24_0は24日周期。2020-09-01開始で2020-09-24が終了日。翌日は2020-09-25
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });

      test("pillsheet_21_0（21錠）の終了日の場合はfalseを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21_0は21日周期。2020-09-01開始で2020-09-21が終了日
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-21"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("pillsheet_21_0（21錠）の終了日翌日の場合はtrueを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21_0は21日周期。2020-09-01開始で2020-09-21が終了日。翌日は2020-09-22
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-22"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });

    group("3枚以上のピルシートがある場合", () {
      test("2枚目と3枚目の境界日（2枚目終了日）でfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 1枚目: 2020-09-01〜2020-09-28（28日）
        // 2枚目: 2020-09-29〜2020-10-26（28日）。終了日は2020-10-26
        // 3枚目: 2020-10-27〜
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-26"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("2枚目と3枚目の境界日（3枚目開始日）でfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 3枚目開始日: 2020-10-27
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("3枚目終了日翌日の場合はtrueを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 3枚目: 2020-10-27〜2020-11-23（28日）。翌日は2020-11-24
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-24"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });

    group("異なるPillSheetTypeの混合の場合", () {
      test("21錠と24錠の組み合わせで2枚目（24錠）がアクティブな場合はfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 1枚目(pillsheet_21_0): 2020-09-01〜2020-09-21（21日）
        // 2枚目(pillsheet_24_0): 2020-09-22〜2020-10-15（24日）。期間中の2020-10-01
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-01"));

        const sheetType1 = PillSheetType.pillsheet_21_0;
        const sheetType2 = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("21錠と24錠の組み合わせで1枚目終了日（21錠の終了日）でfalseを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 1枚目(pillsheet_21_0)終了日: 2020-09-21
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-21"));

        const sheetType1 = PillSheetType.pillsheet_21_0;
        const sheetType2 = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("21錠と24錠の組み合わせで2枚目開始日（24錠の開始日）でfalseを返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目(pillsheet_24_0)開始日: 2020-09-22
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-22"));

        const sheetType1 = PillSheetType.pillsheet_21_0;
        const sheetType2 = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, false);
      });

      test("21錠と24錠の組み合わせで全期間終了後はtrueを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 2枚目(pillsheet_24_0): 2020-09-22〜2020-10-15。翌日は2020-10-16
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-16"));

        const sheetType1 = PillSheetType.pillsheet_21_0;
        const sheetType2 = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          deletedAt: null,
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.isDeactived, true);
      });
    });
  });

  group("#sequentialTodayPillNumber", () {
    group("PillSheetAppearanceModeがnumberまたはdateの場合", () {
      for (final mode in [
        PillSheetAppearanceMode.number,
        PillSheetAppearanceMode.date,
      ]) {
        test("${mode.name}モードの場合は0を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-13"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: mode,
          );

          expect(pillSheetGroup.sequentialTodayPillNumber, 0);
        });
      }
    });

    group("PillSheetAppearanceModeがsequentialまたはcyclicSequentialの場合", () {
      for (final mode in [
        PillSheetAppearanceMode.sequential,
        PillSheetAppearanceMode.cyclicSequential,
      ]) {
        group("${mode.name}モード", () {
          group("ピルシートが1つの場合", () {
            test("今日がピルシート期間内の場合は対応する番号を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 2020-09-01開始で2020-09-14は14日目
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-14"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-13"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 14);
            });

            test("今日がピルシート開始日（1日目）の場合は1を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-01"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 1);
            });

            test("今日がピルシート終了日の場合は最終番号を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // pillsheet_21のtotalCountは28
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-28"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 28);
            });

            test("今日がピルシート期間外（開始日前）の場合は0を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-08-31"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 0);
            });

            test("今日がピルシート期間外（終了日翌日）の場合は0を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-29"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 0);
            });
          });

          group("ピルシートが複数ある場合", () {
            test("1枚目の最終日の場合は1枚目の最終番号を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 1枚目: 2020-09-01〜2020-09-28 (28日間)
              // 1枚目最終日: 2020-09-28 → 28番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-28"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 28);
            });

            test("2枚目の開始日の場合は29を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 2枚目開始日: 2020-09-29 → 28 + 1 = 29番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-29"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 29);
            });

            test("2枚目の最終日の場合は56を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 2枚目最終日: 2020-09-29 + 27日 = 2020-10-26 → 28 + 28 = 56番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-10-26"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 56);
            });

            test("3枚目の開始日の場合は57を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 3枚目開始日: 2020-10-27 → 28 + 28 + 1 = 57番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-10-27"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet3 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 2,
                beginDate: DateTime.parse("2020-10-27"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
                pillSheets: [pillSheet1, pillSheet2, pillSheet3],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 57);
            });
          });

          group("DisplayNumberSettingがある場合", () {
            test("beginPillNumberが設定されている場合、開始番号から始まる", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 開始番号10の場合、1日目は10番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-01"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  beginPillNumber: 10,
                ),
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 10);
            });

            test("beginPillNumberが設定されている場合、14日目は23番（10 + 13）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-14"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  beginPillNumber: 10,
                ),
              );

              // 10 + 13 = 23
              expect(pillSheetGroup.sequentialTodayPillNumber, 23);
            });

            test("endPillNumberが設定されていて超過した場合、1にリセットされる", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // endPillNumber=21の場合、22日目は1番にリセット
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-22"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  endPillNumber: 21,
                ),
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 1);
            });

            test("endPillNumberちょうどの日は終了番号を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 21日目はendPillNumber=21でちょうど21
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-21"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  endPillNumber: 21,
                ),
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 21);
            });
          });

          group("RestDurationがある場合", () {
            test("服用お休み期間中（継続中）は休薬開始日の番号を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 2020-09-10から休薬中（endDate=null）
              // buildDatesでは休薬期間中の日付がtoday()までずれるため、
              // 今日(2020-09-12)は10番目の日付にマッピングされる
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-12"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: null, // 継続中
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 休薬期間中は日付がずれるため、今日は休薬開始日の番号（10番）に対応
              expect(pillSheetGroup.sequentialTodayPillNumber, 10);
            });

            test("服用お休み終了日の翌日は1にリセットされる", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 休薬終了日は2020-09-12。その日は番号が1にリセット
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-12"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: DateTime.parse("2020-09-12"), // 終了日
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 休薬終了日は1にリセットされる
              expect(pillSheetGroup.sequentialTodayPillNumber, 1);
            });

            test("服用お休み終了後の日は1から順にカウントアップ", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 休薬終了日が2020-09-12で、2020-09-13は1の翌日で2
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-13"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: DateTime.parse("2020-09-12"), // 終了日
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 休薬終了日の翌日は2
              expect(pillSheetGroup.sequentialTodayPillNumber, 2);
            });

            test("服用お休みにより日付がずれた場合も正しく期間外判定される", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // pillsheet_21のtotalCount=28日で、2日間休薬すると期間が2日延長
              // 元終了日2020-09-28 + 2日 = 2020-09-30が終了日
              // 2020-10-01は期間外
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-10-01"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: DateTime.parse("2020-09-12"),
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 0);
            });

            test("複数のRestDurationがある場合、各終了日でリセットされる", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 1回目の休薬: 2020-09-10〜2020-09-12（2020-09-12でリセット）
              // 2回目の休薬: 2020-09-20〜2020-09-22（2020-09-22でリセット）
              // 2020-09-23は2回目の休薬後の2日目なので2
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-23"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id_1",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: DateTime.parse("2020-09-12"),
                  ),
                  RestDuration(
                    id: "rest_duration_id_2",
                    beginDate: DateTime.parse("2020-09-20"),
                    createdDate: DateTime.parse("2020-09-20"),
                    endDate: DateTime.parse("2020-09-22"),
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 2);
            });
          });

          group("beginPillNumberとendPillNumberの両方が設定されている場合", () {
            test("開始番号から始まり、終了番号を超えたら1にリセットされる", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // beginPillNumber=5, endPillNumber=10の場合
              // 1日目: 5, 2日目: 6, ..., 6日目: 10, 7日目: 1にリセット
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-07"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  beginPillNumber: 5,
                  endPillNumber: 10,
                ),
              );

              // 7日目は endPillNumber(10) を超えたので 1 にリセット
              expect(pillSheetGroup.sequentialTodayPillNumber, 1);
            });

            test("終了番号ちょうどの日は終了番号を返す（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // beginPillNumber=5, endPillNumber=10の場合
              // 6日目: 10
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-06"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  beginPillNumber: 5,
                  endPillNumber: 10,
                ),
              );

              expect(pillSheetGroup.sequentialTodayPillNumber, 10);
            });

            test("リセット後も周期が継続する", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // beginPillNumber=5, endPillNumber=10の場合
              // 1日目: 5, ..., 6日目: 10, 7日目: 1, 8日目: 2, ..., 12日目: 6
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-12"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet = PillSheet.v1(
                id: firestoreIDGenerator(),
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id"],
                pillSheets: [pillSheet],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
                displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
                  beginPillNumber: 5,
                  endPillNumber: 10,
                ),
              );

              // 12日目: 7日目から1にリセットされ、その後 1,2,3,4,5,6 で6日目は6
              expect(pillSheetGroup.sequentialTodayPillNumber, 6);
            });
          });

          group("複数ピルシート + RestDurationの組み合わせ", () {
            test("1枚目のRestDuration終了後、2枚目をまたいで連番が続く", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 1枚目: 2020-09-01〜2020-09-28 (28日間)
              // 休薬: 2020-09-10〜2020-09-12 (2020-09-12でリセット)
              // 2020-09-12以降は1から再開
              // 2020-09-29は2枚目開始日 = 1枚目の休薬後のカウント + 2枚目の日数
              // 休薬終了日(2020-09-12)が1、2020-09-13が2、...、2020-09-28が17(28-12+1=17)
              // 2枚目の2020-09-29は18
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-29"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-09"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-10"),
                    createdDate: DateTime.parse("2020-09-10"),
                    endDate: DateTime.parse("2020-09-12"),
                  ),
                ],
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 2枚目開始日(2020-09-29)は1枚目の休薬後カウント(17) + 1 = 18
              expect(pillSheetGroup.sequentialTodayPillNumber, 18);
            });

            test("2枚目にRestDurationがある場合、2枚目のリセット後は1から再開", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 1枚目: 2020-09-01〜2020-09-28 (28日間、番号1〜28)
              // 2枚目: 2020-09-29〜2020-10-26 (28日間)
              // 2枚目に休薬: 2020-10-05〜2020-10-07 (2020-10-07でリセット)
              // 2020-10-07は1にリセット
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-10-07"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: DateTime.parse("2020-09-28"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: DateTime.parse("2020-10-04"),
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-10-05"),
                    createdDate: DateTime.parse("2020-10-05"),
                    endDate: DateTime.parse("2020-10-07"),
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 2枚目の休薬終了日(2020-10-07)は1にリセット
              expect(pillSheetGroup.sequentialTodayPillNumber, 1);
            });

            test("1枚目最終日と2枚目開始日の境界でRestDurationが跨らない（境界値）", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              // 1枚目: 2020-09-01〜2020-09-28 (28日間)
              // 休薬なし
              // 1枚目最終日(2020-09-28)は28番
              when(
                mockTodayRepository.now(),
              ).thenReturn(DateTime.parse("2020-09-28"));

              const sheetType = PillSheetType.pillsheet_21;
              final pillSheet1 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 0,
                beginDate: DateTime.parse("2020-09-01"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
              );
              final pillSheet2 = PillSheet.v1(
                id: firestoreIDGenerator(),
                groupIndex: 1,
                beginDate: DateTime.parse("2020-09-29"),
                lastTakenDate: null,
                createdAt: now(),
                typeInfo: PillSheetTypeInfo(
                  dosingPeriod: sheetType.dosingPeriod,
                  name: sheetType.fullName,
                  totalCount: sheetType.totalCount,
                  pillSheetTypeReferencePath: sheetType.rawPath,
                ),
                restDurations: [
                  RestDuration(
                    id: "rest_duration_id",
                    beginDate: DateTime.parse("2020-09-29"),
                    createdDate: DateTime.parse("2020-09-29"),
                    endDate: DateTime.parse("2020-10-01"),
                  ),
                ],
              );
              final pillSheetGroup = PillSheetGroup(
                pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
                pillSheets: [pillSheet1, pillSheet2],
                createdAt: now(),
                pillSheetAppearanceMode: mode,
              );

              // 1枚目最終日は28番（2枚目のRestDurationの影響は受けない）
              expect(pillSheetGroup.sequentialTodayPillNumber, 28);
            });
          });
        });
      }
    });
  });

  group("#sequentialEstimatedEndPillNumber", () {
    group("PillSheetAppearanceModeによる分岐", () {
      group("numberモードの場合", () {
        test("0を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );
          expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 0);
        });
      });

      group("dateモードの場合", () {
        test("0を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );
          expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 0);
        });
      });

      group("sequentialモードの場合", () {
        test("グループ全体の最後のピル番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );
          // pillsheet_21はtotalCount=28
          expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
        });
      });

      group("cyclicSequentialモードの場合", () {
        test("グループ全体の最後のピル番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );
          // pillsheet_21はtotalCount=28
          expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
        });
      });
    });

    group("異なるPillSheetTypeの場合", () {
      test("pillsheet_28の場合はtotalCount=28を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
      });

      test("pillsheet_24_0の場合はtotalCount=24を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // pillsheet_24_0はtotalCount=24
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 24);
      });

      test("pillsheet_21_0（休薬期間なし21錠タイプ）の場合はtotalCount=21を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 21);
      });
    });

    group("複数のピルシートがある場合", () {
      test("2枚のピルシート（28錠×2）の場合、通し番号で56を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 28錠 × 2枚 = 56
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 56);
      });

      test("3枚のピルシート（28錠×3）の場合、通し番号で84を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 28錠 × 3枚 = 84
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 84);
      });

      test("異なるPillSheetTypeの組み合わせ（28錠 + 21錠）の場合、49を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType1 = PillSheetType.pillsheet_21;
        const sheetType2 = PillSheetType.pillsheet_21_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 28錠 + 21錠 = 49
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 49);
      });
    });

    group("displayNumberSettingがある場合", () {
      test("beginPillNumberが設定されている場合、開始番号を考慮した終了番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: null,
          ),
        );
        // 開始番号10で28錠なので、10〜37の連続番号になる
        // 最後の番号は10 + 28 - 1 = 37
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 37);
      });

      test("endPillNumberが設定されている場合、周期に応じた終了番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 21,
          ),
        );
        // endPillNumber=21で28錠の場合、1〜21の後は1〜7になる
        // 最後の番号は7（28錠目 = 28-21 = 7）
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 7);
      });

      test("endPillNumber=28で28錠ピルシートの場合、28を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 28,
          ),
        );
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
      });

      test("beginPillNumber=5, endPillNumber=21で28錠の場合の周期", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 5,
            endPillNumber: 21,
          ),
        );
        // 開始5から21まで（17個）で折り返し、残り11個は1〜11
        // 5,6,7...21(17個), 1,2,3...11(11個) = 28個
        // 最後の番号は11
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 11);
      });

      test("複数ピルシートでendPillNumber設定がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 28,
          ),
        );
        // 1〜28で1周期(28)、次の28錠も1〜28
        // 最後の番号は28
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
      });
    });

    group("RestDurationがある場合", () {
      test("服用お休み期間がある場合でも、最終番号を正しく返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // buildDatesにより休薬期間分日付がずれる
        // 1〜9日目は番号1〜9
        // 10日目（休薬開始日）でbuildDatesにより日付が休薬終了日にずれ、番号1にリセット
        // 11〜28日目は番号2〜19（残り19日分）
        // 最後の番号は19
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 19);
      });

      test("服用お休み期間が進行中（endDateがnull）の場合でも、ピルシートの最終番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-15"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: null,
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 休薬が終わっていないため、番号はリセットされず連続
        // 最後の番号は28
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 28);
      });

      test("複数のピルシートで服用お休み期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-20"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-20"),
              createdDate: DateTime.parse("2020-09-20"),
              endDate: DateTime.parse("2020-09-22"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-01"),
          lastTakenDate: DateTime.parse("2020-10-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );
        // 1枚目: 1〜19、20日目（休薬開始）で日付がずれて番号1にリセット、21〜28日目は番号2〜9
        // 2枚目: 10〜37 (28日分)
        // 最後の番号は37
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 37);
      });
    });

    group("displayNumberSettingとRestDurationの複合ケース", () {
      test("beginPillNumber設定と服用お休み期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 5,
            endPillNumber: null,
          ),
        );
        // beginPillNumber=5で開始、1〜9日目は番号5〜13
        // 10日目（休薬開始日）で日付がずれて番号1にリセット
        // 11〜28日目は番号2〜19（残り19日分）
        // 最後の番号は19
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 19);
      });

      test("endPillNumber設定と服用お休み期間がある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"),
            ),
          ],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 1,
            endPillNumber: 21,
          ),
        );
        // 1〜9日目は番号1〜9
        // 10日目（休薬開始日）で日付がずれて番号1にリセット
        // 11〜28日目は番号2〜19（残り19日分）
        // 最後の番号は19（endPillNumber=21を超えないので折り返さない）
        expect(pillSheetGroup.sequentialEstimatedEndPillNumber, 19);
      });
    });
  });

  group("#pillNumbersInPillSheet", () {
    group("単一のピルシートの場合", () {
      test("ピル番号は1からtotalCountまで順番に割り当てられる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // totalCount = 28（21錠+休薬7日）
        expect(pillNumbers.length, sheetType.totalCount);

        // 番号は1からtotalCountまで順番
        for (int i = 0; i < pillNumbers.length; i++) {
          expect(pillNumbers[i].number, i + 1);
        }
      });

      test("日付はbuildDatesで計算された日付と一致する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;
        final expectedDates = pillSheet.buildDates();

        for (int i = 0; i < pillNumbers.length; i++) {
          expect(isSameDay(pillNumbers[i].date, expectedDates[i]), isTrue);
        }
      });

      test("各要素にpillSheetが正しく紐付く", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        for (final pillMark in pillNumbers) {
          expect(pillMark.pillSheet.id, pillSheet.id);
        }
      });
    });

    group("複数のピルシートの場合", () {
      test("各ピルシートごとに1から番号が始まる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType1 = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );

        const sheetType2 = PillSheetType.pillsheet_21;
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 合計はtotalCount * 2
        expect(
          pillNumbers.length,
          sheetType1.totalCount + sheetType2.totalCount,
        );

        // 1枚目: 1からtotalCountまで
        for (int i = 0; i < sheetType1.totalCount; i++) {
          expect(pillNumbers[i].number, i + 1);
          expect(pillNumbers[i].pillSheet.id, pillSheet1.id);
        }

        // 2枚目: 1からtotalCountまで（リセットされる）
        for (int i = 0; i < sheetType2.totalCount; i++) {
          expect(pillNumbers[sheetType1.totalCount + i].number, i + 1);
          expect(
            pillNumbers[sheetType1.totalCount + i].pillSheet.id,
            pillSheet2.id,
          );
        }
      });

      test("1枚目の最後の番号と2枚目の最初の番号が正しい（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType1 = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );

        const sheetType2 = PillSheetType.pillsheet_28_0;
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 1枚目の最後（28番）
        expect(
          pillNumbers[sheetType1.totalCount - 1].number,
          sheetType1.totalCount,
        );
        expect(
          pillNumbers[sheetType1.totalCount - 1].pillSheet.id,
          pillSheet1.id,
        );

        // 2枚目の最初（1番）
        expect(pillNumbers[sheetType1.totalCount].number, 1);
        expect(pillNumbers[sheetType1.totalCount].pillSheet.id, pillSheet2.id);
      });

      test("3枚のピルシートでも各シートごとに1から番号が始まる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 2枚目の最後と3枚目の最初（境界値）
        final secondSheetEnd = sheetType.totalCount * 2 - 1;
        final thirdSheetStart = sheetType.totalCount * 2;

        expect(pillNumbers[secondSheetEnd].number, sheetType.totalCount);
        expect(pillNumbers[secondSheetEnd].pillSheet.id, pillSheet2.id);

        expect(pillNumbers[thirdSheetStart].number, 1);
        expect(pillNumbers[thirdSheetStart].pillSheet.id, pillSheet3.id);
      });
    });

    group("服用お休み期間がある場合", () {
      test("番号は変わらないが日付がずれる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"), // 2日間の休薬
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 番号の数は変わらない
        expect(pillNumbers.length, sheetType.totalCount);

        // 番号は1からtotalCountまで順番（休薬期間で番号は変わらない）
        for (int i = 0; i < pillNumbers.length; i++) {
          expect(pillNumbers[i].number, i + 1);
        }

        // 休薬期間により日付がずれている
        // 9日目は2020-09-09、10日目は休薬終了後の2020-09-12（2日ずれ）
        expect(
          isSameDay(pillNumbers[8].date, DateTime.parse("2020-09-09")),
          isTrue,
        );
        expect(
          isSameDay(pillNumbers[9].date, DateTime.parse("2020-09-12")),
          isTrue,
        );
      });

      test("複数の服用お休み期間がある場合も番号は変わらない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-12"), // 2日間の休薬
            ),
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-20"),
              createdDate: DateTime.parse("2020-09-20"),
              endDate: DateTime.parse("2020-09-23"), // 3日間の休薬
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 番号の数は変わらない
        expect(pillNumbers.length, sheetType.totalCount);

        // 番号は1からtotalCountまで順番
        for (int i = 0; i < pillNumbers.length; i++) {
          expect(pillNumbers[i].number, i + 1);
        }
      });
    });

    group("PillSheetTypeによる違い", () {
      test("pillsheet_21の場合、totalCount=28で28個の要素が生成される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        expect(pillNumbers.length, 28);
        expect(pillNumbers.first.number, 1);
        expect(pillNumbers.last.number, 28);
      });

      test("pillsheet_28_0の場合、totalCount=28で28個の要素が生成される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        expect(pillNumbers.length, 28);
        expect(pillNumbers.first.number, 1);
        expect(pillNumbers.last.number, 28);
      });

      test("pillsheet_24_0の場合、totalCount=24で24個の要素が生成される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        expect(pillNumbers.length, 24);
        expect(pillNumbers.first.number, 1);
        expect(pillNumbers.last.number, 24);
      });
    });

    group("PillSheetAppearanceModeに依存しない", () {
      // pillNumbersInPillSheetはPillSheetAppearanceModeに関係なく同じ結果を返す
      // （pillMarksメソッドでモードによって呼び分けられる）
      for (final mode in PillSheetAppearanceMode.values) {
        test("${mode.name}モードでも同じ結果を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: mode,
          );

          final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

          expect(pillNumbers.length, sheetType.totalCount);
          for (int i = 0; i < pillNumbers.length; i++) {
            expect(pillNumbers[i].number, i + 1);
          }
        });
      }
    });

    group("PillSheetGroupDisplayNumberSettingに依存しない", () {
      // pillNumbersInPillSheetはdisplayNumberSettingに関係なく同じ結果を返す
      // （displayNumberSettingはpillNumbersForCyclicSequentialにのみ影響）
      test("displayNumberSettingが設定されていても結果は変わらない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            beginPillNumber: 10,
            endPillNumber: 50,
          ),
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // displayNumberSettingに関係なく1からtotalCountまで
        expect(pillNumbers.length, sheetType.totalCount);
        expect(pillNumbers.first.number, 1);
        expect(pillNumbers.last.number, 28);
      });
    });

    group("進行中の服用お休み期間がある場合（endDate=null）", () {
      test("now()の日付が影響して日付がずれる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 服用お休み期間が進行中で、現在日時が休薬開始から5日後
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-15"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: null, // 進行中
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 番号の数は変わらない
        expect(pillNumbers.length, sheetType.totalCount);

        // 番号は1からtotalCountまで順番
        for (int i = 0; i < pillNumbers.length; i++) {
          expect(pillNumbers[i].number, i + 1);
        }

        // 9日目（インデックス8）は2020-09-09
        expect(
          isSameDay(pillNumbers[8].date, DateTime.parse("2020-09-09")),
          isTrue,
        );
        // 10日目（インデックス9）はtoday()=2020-09-15まで休薬なので2020-09-15
        expect(
          isSameDay(pillNumbers[9].date, DateTime.parse("2020-09-15")),
          isTrue,
        );
      });

      test("now()が変わると日付も変わる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // 前のテストより2日後
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-17"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: null, // 進行中
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 10日目（インデックス9）はtoday()=2020-09-17まで休薬なので2020-09-17
        expect(
          isSameDay(pillNumbers[9].date, DateTime.parse("2020-09-17")),
          isTrue,
        );
      });
    });

    group("異なるPillSheetTypeの組み合わせ", () {
      test("21日タイプと24日タイプの組み合わせで正しい番号が割り当てられる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType1 = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );

        const sheetType2 = PillSheetType.pillsheet_24_0;
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 合計は28+24=52
        expect(
          pillNumbers.length,
          sheetType1.totalCount + sheetType2.totalCount,
        );

        // 1枚目: 1から28まで
        for (int i = 0; i < sheetType1.totalCount; i++) {
          expect(pillNumbers[i].number, i + 1);
          expect(pillNumbers[i].pillSheet.id, pillSheet1.id);
        }

        // 2枚目: 1から24まで（リセットされる）
        for (int i = 0; i < sheetType2.totalCount; i++) {
          expect(pillNumbers[sheetType1.totalCount + i].number, i + 1);
          expect(
            pillNumbers[sheetType1.totalCount + i].pillSheet.id,
            pillSheet2.id,
          );
        }
      });

      test("1枚目が28日タイプ、2枚目が21日タイプでも境界値が正しい", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType1 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );

        const sheetType2 = PillSheetType.pillsheet_21;
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 1枚目の最後（28番）
        expect(
          pillNumbers[sheetType1.totalCount - 1].number,
          sheetType1.totalCount,
        );
        expect(
          pillNumbers[sheetType1.totalCount - 1].pillSheet.id,
          pillSheet1.id,
        );

        // 2枚目の最初（1番）
        expect(pillNumbers[sheetType1.totalCount].number, 1);
        expect(pillNumbers[sheetType1.totalCount].pillSheet.id, pillSheet2.id);

        // 2枚目の最後（28番）
        expect(pillNumbers.last.number, sheetType2.totalCount);
        expect(pillNumbers.last.pillSheet.id, pillSheet2.id);
      });
    });

    group("複数のピルシートでそれぞれにRestDurationがある場合", () {
      test("各ピルシートのRestDurationがそれぞれ反映される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-13"), // 3日間の休薬
            ),
          ],
        );

        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-02"),
          lastTakenDate: DateTime.parse("2020-10-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-10-11"),
              createdDate: DateTime.parse("2020-10-11"),
              endDate: DateTime.parse("2020-10-15"), // 4日間の休薬
            ),
          ],
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        final pillNumbers = pillSheetGroup.pillNumbersInPillSheet;

        // 合計はtotalCount * 2
        expect(pillNumbers.length, sheetType.totalCount * 2);

        // 1枚目の9日目は2020-09-09
        expect(
          isSameDay(pillNumbers[8].date, DateTime.parse("2020-09-09")),
          isTrue,
        );
        // 1枚目の10日目は休薬終了後の2020-09-13
        expect(
          isSameDay(pillNumbers[9].date, DateTime.parse("2020-09-13")),
          isTrue,
        );

        // 2枚目の9日目は2020-10-10
        expect(
          isSameDay(
            pillNumbers[sheetType.totalCount + 8].date,
            DateTime.parse("2020-10-10"),
          ),
          isTrue,
        );
        // 2枚目の10日目は休薬終了後の2020-10-15
        expect(
          isSameDay(
            pillNumbers[sheetType.totalCount + 9].date,
            DateTime.parse("2020-10-15"),
          ),
          isTrue,
        );

        // 番号自体は各ピルシートで1から
        expect(pillNumbers[sheetType.totalCount].number, 1);
      });
    });
  });

  group("#replaced", () {
    group("例外がスローされるケース", () {
      test("pillSheet.idがnullの場合はFormatExceptionをスローする", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // idがnullのピルシートで置き換えようとする
        final newPillSheet = (pillSheet as PillSheetV1).copyWith(
          id: null,
          lastTakenDate: DateTime.parse("2020-09-10"),
        );

        expect(
          () => pillSheetGroup.replaced(newPillSheet),
          throwsA(isA<FormatException>()),
        );
      });

      test("pillSheet.idがpillSheetsに存在しない場合はFormatExceptionをスローする", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // 存在しないidのピルシートで置き換えようとする
        final nonExistentPillSheet = (pillSheet as PillSheetV1).copyWith(
          id: "non_existent_id",
          lastTakenDate: DateTime.parse("2020-09-10"),
        );

        expect(
          () => pillSheetGroup.replaced(nonExistentPillSheet),
          throwsA(isA<FormatException>()),
        );
      });
    });

    group("ピルシートが1枚の場合", () {
      test("正常にピルシートを置き換えられる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId = firestoreIDGenerator();
        final pillSheet = PillSheet.v1(
          id: sheetId,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        final updatedPillSheet = (pillSheet as PillSheetV1).copyWith(
          lastTakenDate: DateTime.parse("2020-09-10"),
        );
        final updatedGroup = pillSheetGroup.replaced(updatedPillSheet);

        expect(updatedGroup.pillSheets.length, 1);
        expect(updatedGroup.pillSheets[0].id, sheetId);
        expect(
          updatedGroup.pillSheets[0].lastTakenDate,
          DateTime.parse("2020-09-10"),
        );
      });

      test("元のpillSheetGroupは変更されない（不変性の確認）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId = firestoreIDGenerator();
        final pillSheet = PillSheet.v1(
          id: sheetId,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        final updatedPillSheet = (pillSheet as PillSheetV1).copyWith(
          lastTakenDate: DateTime.parse("2020-09-10"),
        );
        pillSheetGroup.replaced(updatedPillSheet);

        // 元のpillSheetGroupは変更されていないことを確認
        expect(pillSheetGroup.pillSheets[0].lastTakenDate, isNull);
      });
    });

    group("ピルシートが複数枚の場合", () {
      test("1枚目のピルシートを置き換える", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId1 = firestoreIDGenerator();
        final sheetId2 = firestoreIDGenerator();
        final sheetId3 = firestoreIDGenerator();

        final pillSheet1 = PillSheet.v1(
          id: sheetId1,
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: sheetId2,
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: sheetId3,
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId1, sheetId2, sheetId3],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );

        final updatedPillSheet1 = (pillSheet1 as PillSheetV1).copyWith(
          lastTakenDate: DateTime.parse("2020-09-10"),
        );
        final updatedGroup = pillSheetGroup.replaced(updatedPillSheet1);

        expect(updatedGroup.pillSheets.length, 3);
        expect(updatedGroup.pillSheets[0].id, sheetId1);
        expect(
          updatedGroup.pillSheets[0].lastTakenDate,
          DateTime.parse("2020-09-10"),
        );
        // 他のピルシートは変更されていない
        expect(updatedGroup.pillSheets[1].id, sheetId2);
        expect(updatedGroup.pillSheets[1].lastTakenDate, isNull);
        expect(updatedGroup.pillSheets[2].id, sheetId3);
        expect(updatedGroup.pillSheets[2].lastTakenDate, isNull);
      });

      test("中間（2枚目）のピルシートを置き換える", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId1 = firestoreIDGenerator();
        final sheetId2 = firestoreIDGenerator();
        final sheetId3 = firestoreIDGenerator();

        final pillSheet1 = PillSheet.v1(
          id: sheetId1,
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: sheetId2,
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: sheetId3,
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId1, sheetId2, sheetId3],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );

        final updatedPillSheet2 = (pillSheet2 as PillSheetV1).copyWith(
          lastTakenDate: DateTime.parse("2020-10-05"),
        );
        final updatedGroup = pillSheetGroup.replaced(updatedPillSheet2);

        expect(updatedGroup.pillSheets.length, 3);
        // 1枚目は変更されていない
        expect(updatedGroup.pillSheets[0].id, sheetId1);
        expect(
          updatedGroup.pillSheets[0].lastTakenDate,
          DateTime.parse("2020-09-28"),
        );
        // 2枚目が更新されている
        expect(updatedGroup.pillSheets[1].id, sheetId2);
        expect(
          updatedGroup.pillSheets[1].lastTakenDate,
          DateTime.parse("2020-10-05"),
        );
        // 3枚目は変更されていない
        expect(updatedGroup.pillSheets[2].id, sheetId3);
        expect(updatedGroup.pillSheets[2].lastTakenDate, isNull);
      });

      test("最後（3枚目）のピルシートを置き換える", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId1 = firestoreIDGenerator();
        final sheetId2 = firestoreIDGenerator();
        final sheetId3 = firestoreIDGenerator();

        final pillSheet1 = PillSheet.v1(
          id: sheetId1,
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: sheetId2,
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: sheetId3,
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId1, sheetId2, sheetId3],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );

        final updatedPillSheet3 = (pillSheet3 as PillSheetV1).copyWith(
          lastTakenDate: DateTime.parse("2020-11-05"),
        );
        final updatedGroup = pillSheetGroup.replaced(updatedPillSheet3);

        expect(updatedGroup.pillSheets.length, 3);
        // 1枚目は変更されていない
        expect(updatedGroup.pillSheets[0].id, sheetId1);
        expect(
          updatedGroup.pillSheets[0].lastTakenDate,
          DateTime.parse("2020-09-28"),
        );
        // 2枚目は変更されていない
        expect(updatedGroup.pillSheets[1].id, sheetId2);
        expect(
          updatedGroup.pillSheets[1].lastTakenDate,
          DateTime.parse("2020-10-26"),
        );
        // 3枚目が更新されている
        expect(updatedGroup.pillSheets[2].id, sheetId3);
        expect(
          updatedGroup.pillSheets[2].lastTakenDate,
          DateTime.parse("2020-11-05"),
        );
      });
    });

    group("置き換えでピルシートの他のプロパティも更新される", () {
      test("restDurationsが更新される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final sheetId = firestoreIDGenerator();
        final pillSheet = PillSheet.v1(
          id: sheetId,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-10"),
          createdAt: now(),
          restDurations: [],
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: [sheetId],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        final restDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-11"),
          createdDate: DateTime.parse("2020-09-11"),
        );
        final updatedPillSheet = pillSheet.copyWith(
          restDurations: [restDuration],
        );
        final updatedGroup = pillSheetGroup.replaced(updatedPillSheet);

        expect(updatedGroup.pillSheets[0].restDurations.length, 1);
        expect(
          updatedGroup.pillSheets[0].restDurations[0].beginDate,
          DateTime.parse("2020-09-11"),
        );
      });
    });
  });

  group("#pillNumberWithoutDateOrZeroFromDate", () {
    group("PillSheetAppearanceMode.number の場合", () {
      group("ピルシートが1つの場合", () {
        test("1日目のtargetDateで番号1を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-01"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result, 1);
        });

        test("中間日のtargetDateで対応する番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-09-15は15日目
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-15"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result, 15);
        });

        test("最終日のtargetDateで番号28を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-09-28は28日目
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-28"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result, 28);
        });

        test("RestDurationがある場合、休薬期間分ずれた日付で番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-09-15は、休薬期間（2日）があるため、13番目になる
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-15"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 13);
        });
      });

      group("ピルシートが複数の場合", () {
        test("1枚目の最終日で番号28を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-09-28は1枚目の28日目
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-28"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result, 28);
        });

        test("2枚目の1日目で番号1を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-09-29は2枚目の1日目
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-09-29"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result, 1);
        });

        test("3枚目の中間日で番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-11-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-26"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse("2020-10-27"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
            pillSheets: [pillSheet1, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 2020-11-10は3枚目の15日目
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-11-10"),
            estimatedEventCausingDate: DateTime.parse("2020-11-15"),
          );
          expect(result, 15);
        });
      });
    });

    group("PillSheetAppearanceMode.date の場合", () {
      test("number モードと同様の番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.date,
        );

        final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          targetDate: DateTime.parse("2020-09-15"),
          estimatedEventCausingDate: DateTime.parse("2020-09-14"),
        );
        expect(result, 15);
      });
    });

    group("PillSheetAppearanceMode.sequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            targetDate: DateTime.parse("2020-09-15"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result, 15);
        });
      });

      group("ピルシートが複数の場合", () {
        test("2枚目の1日目で連続番号29を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 2020-09-29は2枚目の1日目 = 連続番号で29
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            targetDate: DateTime.parse("2020-09-29"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result, 29);
        });

        test("1枚目の最終日で連続番号28を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 2020-09-28は1枚目の最終日 = 連続番号で28
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            targetDate: DateTime.parse("2020-09-28"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result, 28);
        });
      });

      group("RestDurationがある場合", () {
        test("休薬期間終了後は1番から再開される", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 2020-09-12は休薬期間終了日なので番号1
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            targetDate: DateTime.parse("2020-09-12"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 1);
        });

        test("休薬期間前の番号は通常通り連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 2020-09-09は休薬期間前なので番号9
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            targetDate: DateTime.parse("2020-09-09"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 9);
        });
      });
    });

    group("PillSheetAppearanceMode.cyclicSequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-15"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result, 15);
        });
      });

      group("displayNumberSettingがある場合", () {
        test("beginPillNumberが設定されていると開始番号がずれる", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
            ),
          );

          // 1日目は開始番号5
          final result1 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-01"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result1, 5);

          // 10日目は番号14（5 + 9）
          final result2 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-10"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          );
          expect(result2, 14);
        });

        test("endPillNumberが設定されていると終了番号で1に戻る", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              endPillNumber: 28,
            ),
          );

          // 28番を超えると1に戻る。29日目（2枚目の1日目）は番号1
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-29"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result, 1);
        });

        test("beginPillNumberとendPillNumberの両方が設定されている場合", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
              endPillNumber: 32, // beginPillNumber(5) + 28 - 1 = 32
            ),
          );

          // 1日目は開始番号5
          final result1 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-01"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result1, 5);

          // 28日目は番号32（5 + 27）
          final result2 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-28"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result2, 32);

          // 29日目（2枚目の1日目）は番号1に戻る（endPillNumberを超えたら常に1に戻る、beginPillNumberには戻らない）
          final result3 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-29"),
            estimatedEventCausingDate: DateTime.parse("2020-10-15"),
          );
          expect(result3, 1);
        });
      });

      group("RestDurationがある場合", () {
        test("休薬期間終了後は1番から再開される", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          // 2020-09-12は休薬期間終了日なので番号1
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-12"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 1);
        });

        test("休薬期間前の番号は通常通り連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          // 2020-09-09は休薬期間前なので番号9
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-09"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 9);
        });

        test("displayNumberSettingとRestDurationの両方がある場合", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-10"),
                createdDate: DateTime.parse("2020-09-10"),
                endDate: DateTime.parse("2020-09-12"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
            ),
          );

          // 休薬期間終了後は1番から再開（beginPillNumberは最初のサイクルにのみ影響）
          final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            targetDate: DateTime.parse("2020-09-12"),
            estimatedEventCausingDate: DateTime.parse("2020-09-20"),
          );
          expect(result, 1);
        });
      });
    });

    group("targetDateが見つからない場合", () {
      test("StateErrorが発生する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // ピルシートの期間外の日付を指定するとStateErrorが発生
        expect(
          () => pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            targetDate: DateTime.parse("2020-08-01"),
            estimatedEventCausingDate: DateTime.parse("2020-09-14"),
          ),
          throwsStateError,
        );
      });
    });

    group("estimatedEventCausingDateが異なる場合", () {
      test("estimatedEventCausingDateにより日付計算が変わる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-10"),
              createdDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-15"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // estimatedEventCausingDateが休薬期間終了後の場合、targetDateに休薬期間分のズレが反映される
        final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-20"),
          estimatedEventCausingDate: DateTime.parse("2020-09-20"),
        );
        // 2020-09-20は休薬期間（5日）があるため、15番目になる
        expect(result, 15);
      });
    });

    group("pillSheetAppearanceMode引数が異なる場合", () {
      test("PillSheetGroupのモードと異なるモードを引数に指定できる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // PillSheetGroupはnumberモードだが
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 引数でcyclicSequentialを指定すると連続番号が返る
        final resultSequential =
            pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          targetDate: DateTime.parse("2020-09-29"),
          estimatedEventCausingDate: DateTime.parse("2020-10-15"),
        );
        expect(resultSequential, 29);

        // 引数でnumberを指定するとピルシート内番号が返る
        final resultNumber = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-29"),
          estimatedEventCausingDate: DateTime.parse("2020-10-15"),
        );
        expect(resultNumber, 1);
      });
    });

    group("複数のRestDurationがある場合", () {
      test("numberモードで複数の休薬期間分ずれた番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            // 1回目の休薬期間: 9/5-9/7（3日間）
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              createdDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-08"),
            ),
            // 2回目の休薬期間: 9/15-9/17（3日間）
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2020-09-25は、2回の休薬期間（合計6日）があるため、19番目になる
        // 通常: 9/25は25日目、休薬6日分を引くと19日目
        final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-25"),
          estimatedEventCausingDate: DateTime.parse("2020-09-30"),
        );
        expect(result, 19);
      });

      test("sequentialモードで複数の休薬期間後に番号がリセットされる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            // 1回目の休薬期間: 9/5-9/7
            RestDuration(
              id: "rest_duration_id_1",
              beginDate: DateTime.parse("2020-09-05"),
              createdDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-09-08"),
            ),
            // 2回目の休薬期間: 9/15-9/17
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
        );

        // 2回目の休薬期間終了日（9/18）は番号1から再開
        final resultAfterSecondRest =
            pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          targetDate: DateTime.parse("2020-09-18"),
          estimatedEventCausingDate: DateTime.parse("2020-09-25"),
        );
        expect(resultAfterSecondRest, 1);

        // 1回目の休薬期間終了日（9/8）も番号1から再開
        final resultAfterFirstRest =
            pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          targetDate: DateTime.parse("2020-09-08"),
          estimatedEventCausingDate: DateTime.parse("2020-09-25"),
        );
        expect(resultAfterFirstRest, 1);
      });
    });

    group("異なるPillSheetTypeの場合", () {
      test("pillsheet_21_0（21錠タイプ）で最終日の番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 21錠タイプの最終日（21日目）
        final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-21"),
          estimatedEventCausingDate: DateTime.parse("2020-09-25"),
        );
        expect(result, 21);
      });

      test("pillsheet_28_4（偽薬4錠）で偽薬期間の番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_28_4;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 25日目（dosingPeriod=24なので偽薬期間の1日目）
        final result = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-25"),
          estimatedEventCausingDate: DateTime.parse("2020-09-30"),
        );
        expect(result, 25);

        // 28日目（偽薬期間の最終日）
        final resultLast = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-28"),
          estimatedEventCausingDate: DateTime.parse("2020-09-30"),
        );
        expect(resultLast, 28);
      });

      test("pillsheet_24_0（24錠タイプ）で境界値の番号を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-30"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 1日目
        final result1 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-01"),
          estimatedEventCausingDate: DateTime.parse("2020-09-30"),
        );
        expect(result1, 1);

        // 24日目（最終日）
        final result24 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-24"),
          estimatedEventCausingDate: DateTime.parse("2020-09-30"),
        );
        expect(result24, 24);
      });

      test("異なるPillSheetTypeの複数シートで境界値を確認", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType1 = PillSheetType.pillsheet_21_0;
        const sheetType2 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 1枚目の最終日（21日目）
        final result1 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-21"),
          estimatedEventCausingDate: DateTime.parse("2020-10-15"),
        );
        expect(result1, 21);

        // 2枚目の1日目
        final result2 = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          targetDate: DateTime.parse("2020-09-22"),
          estimatedEventCausingDate: DateTime.parse("2020-10-15"),
        );
        expect(result2, 1);

        // sequentialモードでは連続番号
        final resultSeq = pillSheetGroup.pillNumberWithoutDateOrZeroFromDate(
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          targetDate: DateTime.parse("2020-09-22"),
          estimatedEventCausingDate: DateTime.parse("2020-10-15"),
        );
        expect(resultSeq, 22);
      });
    });
  });

  group("#pillNumberWithoutDateOrZero", () {
    group("pillNumberInPillSheet == 0 の場合", () {
      for (final mode in PillSheetAppearanceMode.values) {
        test("${mode.name} モードで 0 を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: mode,
          );

          final result = pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: mode,
            pageIndex: 0,
            pillNumberInPillSheet: 0,
          );
          expect(result, 0);
        });
      }
    });

    group(
        "pillNumberInPillSheet == 0 で displayNumberSetting.beginPillNumber が 10 の場合",
        () {
      // 未服用の番号は「最初の表示番号の 1 つ前」なので、開始番号を使う sequential / cyclicSequential では 9、物理番号を使う number / date では 0 になる

      /// 開始番号 10 で未服用の 28 錠 v1 ピルシート 1 枚のグループを、指定した表示モードで作る
      PillSheetGroup pillSheetGroup({required PillSheetAppearanceMode mode}) {
        const sheetType = PillSheetType.pillsheet_28_0;
        return PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [
            PillSheet.v1(
              id: firestoreIDGenerator(),
              groupIndex: 0,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: null,
              createdAt: now(),
              typeInfo: PillSheetTypeInfo(
                dosingPeriod: sheetType.dosingPeriod,
                name: sheetType.fullName,
                totalCount: sheetType.totalCount,
                pillSheetTypeReferencePath: sheetType.rawPath,
              ),
            ),
          ],
          createdAt: now(),
          pillSheetAppearanceMode: mode,
          displayNumberSetting:
              const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
        );
      }

      for (final mode in [
        PillSheetAppearanceMode.sequential,
        PillSheetAppearanceMode.cyclicSequential
      ]) {
        test("${mode.name} モードで開始番号の 1 つ前の 9 を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          expect(
            pillSheetGroup(mode: mode).pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: mode,
              pageIndex: 0,
              pillNumberInPillSheet: 0,
            ),
            9,
          );
        });
      }

      for (final mode in [
        PillSheetAppearanceMode.number,
        PillSheetAppearanceMode.date
      ]) {
        test("${mode.name} モードでは開始番号に関わらず 0 を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          expect(
            pillSheetGroup(mode: mode).pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: mode,
              pageIndex: 0,
              pillNumberInPillSheet: 0,
            ),
            0,
          );
        });
      }

      test("ピルシートが空のグループでは sequential モードでも例外を投げずに 0 を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        expect(
          PillSheetGroup(
            pillSheetIDs: [],
            pillSheets: [],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
          ).pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 0,
            pillNumberInPillSheet: 0,
          ),
          0,
        );
      });

      test(
          "beginPillNumber が 1 の場合は sequential モードでも 0 を返す (開始番号 1 のグループの表示は変わらない)",
          () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        expect(
          pillSheetGroup(mode: PillSheetAppearanceMode.sequential)
              .copyWith(
                  displayNumberSetting:
                      const PillSheetGroupDisplayNumberSetting(
                          beginPillNumber: 1))
              .pillNumberWithoutDateOrZero(
                pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
                pageIndex: 0,
                pillNumberInPillSheet: 0,
              ),
          0,
        );
      });
    });

    group("PillSheetAppearanceMode.number の場合", () {
      group("ピルシートが1つの場合", () {
        test("pillNumberInPillSheet をそのまま返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            1,
          );
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 0,
              pillNumberInPillSheet: 15,
            ),
            15,
          );
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            28,
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("各ページで pillNumberInPillSheet をそのまま返す（pageIndex は無視される）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 1枚目の28番目（境界値）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            28,
          );
          // 2枚目の1番目（境界値）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            1,
          );
          // 2枚目の15番目
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 1,
              pillNumberInPillSheet: 15,
            ),
            15,
          );
        });
      });
    });

    group("PillSheetAppearanceMode.date の場合", () {
      test("number モードと同様に pillNumberInPillSheet をそのまま返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.date,
        );

        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
            pageIndex: 0,
            pillNumberInPillSheet: 15,
          ),
          15,
        );
      });
    });

    group("PillSheetAppearanceMode.sequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
              pageIndex: 0,
              pillNumberInPillSheet: 15,
            ),
            15,
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("1枚目の最終日で番号28を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            28,
          );
        });

        test("2枚目の1日目で連続番号29を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            29,
          );
        });

        test("2枚目の28日目で連続番号56を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-30"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-26"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            56,
          );
        });

        test("3枚目の1日目で連続番号57を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-11-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-10-26"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse("2020-10-27"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
            pillSheets: [pillSheet1, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
              pageIndex: 2,
              pillNumberInPillSheet: 1,
            ),
            57,
          );
        });
      });
    });

    group("PillSheetAppearanceMode.cyclicSequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 15,
            ),
            15,
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("2枚目の1日目で連続番号29を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            29,
          );
        });
      });

      group("displayNumberSettingがある場合", () {
        test("beginPillNumberが設定されていると開始番号がずれる", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
            ),
          );

          // 1番目のピルは開始番号5
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            5,
          );
          // 10番目のピルは番号14（5 + 9）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 10,
            ),
            14,
          );
        });

        test("endPillNumberが設定されていると終了番号で1に戻る", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              endPillNumber: 28,
            ),
          );

          // 1枚目の28番目は28（境界値）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            28,
          );
          // 2枚目の1番目は1（28を超えると1に戻る）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            1,
          );
        });

        test("beginPillNumber と endPillNumber の両方が設定されている場合", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
              endPillNumber: 28,
            ),
          );

          // 1枚目の1番目は5（開始番号）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            5,
          );
          // 1枚目の24番目は28（5 + 23 = 28、endPillNumber）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 24,
            ),
            28,
          );
          // 1枚目の25番目は1（28を超えると1に戻る）
          // NOTE: endPillNumberを超えた場合は1に戻る実装。beginPillNumberには戻らない
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
              pageIndex: 0,
              pillNumberInPillSheet: 25,
            ),
            1,
          );
        });
      });
    });

    group("pillSheetAppearanceMode引数がPillSheetGroupのモードと異なる場合", () {
      test("引数で指定したモードで計算される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // PillSheetGroupはnumberモードだが
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 引数でcyclicSequentialを指定すると連続番号が返る
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 1,
            pillNumberInPillSheet: 1,
          ),
          29,
        );

        // 引数でnumberを指定するとピルシート内番号が返る
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            pageIndex: 1,
            pillNumberInPillSheet: 1,
          ),
          1,
        );
      });
    });

    group("RestDurationがある場合", () {
      // NOTE: RestDuration がある場合、buildDates で日付がシフトする
      // 休薬期間の endDate と一致する日付のピルで番号が1にリセットされる
      // pillNumberInPillSheet は1から始まるインデックスで、日付のシフトを考慮して計算される
      test("sequential モードで休薬期間終了後に番号が1にリセットされる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_28_0;
        // 休薬期間: 2020-09-10 から 2020-09-15（5日間）
        // buildDates により、10番目以降のピルの日付が5日ずれる
        // 10番目のピルの日付: 2020-09-10 + 5日 = 2020-09-15（endDateと一致するので番号リセット）
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: 'rest_duration_1',
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
        );

        // 休薬期間前のピル（9番目、日付2020-09-09）は9
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 0,
            pillNumberInPillSheet: 9,
          ),
          9,
        );
        // 10番目のピル（日付がシフトして2020-09-15 = endDate）は1にリセット
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 0,
            pillNumberInPillSheet: 10,
          ),
          1,
        );
        // 11番目のピル（リセット後）は2
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 0,
            pillNumberInPillSheet: 11,
          ),
          2,
        );
      });

      test("cyclicSequential モードで休薬期間終了後に番号が1にリセットされる", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: 'rest_duration_1',
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        // 10番目のピル（日付がシフトして2020-09-15 = endDate）は1にリセット
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 0,
            pillNumberInPillSheet: 10,
          ),
          1,
        );
      });

      test("number/date モードでは RestDuration の影響を受けない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-15"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: 'rest_duration_1',
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // number モードでは pillNumberInPillSheet がそのまま返る
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            pageIndex: 0,
            pillNumberInPillSheet: 15,
          ),
          15,
        );
        // date モードでも pillNumberInPillSheet がそのまま返る
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
            pageIndex: 0,
            pillNumberInPillSheet: 15,
          ),
          15,
        );
      });
    });

    group("異なるPillSheetTypeの組み合わせの場合", () {
      // NOTE: pillsheet_21_0 は純粋に21錠（totalCount=21）
      // pillsheet_21 は 21錠+7日偽薬（totalCount=28）なので異なる
      test("21錠タイプ（pillsheet_21_0）と28錠タイプの組み合わせで連続番号が正しく計算される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType21 = PillSheetType.pillsheet_21_0;
        const sheetType28 = PillSheetType.pillsheet_28_0;
        // 1枚目: 21錠タイプ（純粋に21錠、偽薬なし）
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType21.dosingPeriod,
            name: sheetType21.fullName,
            totalCount: sheetType21.totalCount,
            pillSheetTypeReferencePath: sheetType21.rawPath,
          ),
        );
        // 2枚目: 28錠タイプ
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType28.dosingPeriod,
            name: sheetType28.fullName,
            totalCount: sheetType28.totalCount,
            pillSheetTypeReferencePath: sheetType28.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
        );

        // 1枚目の最終日（21番目）は21
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 0,
            pillNumberInPillSheet: 21,
          ),
          21,
        );
        // 2枚目の1番目は22（21 + 1）
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 1,
            pillNumberInPillSheet: 1,
          ),
          22,
        );
        // 2枚目の28番目は49（21 + 28）
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            pageIndex: 1,
            pillNumberInPillSheet: 28,
          ),
          49,
        );
      });

      test(
        "number モードでは PillSheetType に関係なく pillNumberInPillSheet がそのまま返る",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType21 = PillSheetType.pillsheet_21_0;
          const sheetType28 = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-21"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType21.dosingPeriod,
              name: sheetType21.fullName,
              totalCount: sheetType21.totalCount,
              pillSheetTypeReferencePath: sheetType21.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-22"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType28.dosingPeriod,
              name: sheetType28.fullName,
              totalCount: sheetType28.totalCount,
              pillSheetTypeReferencePath: sheetType28.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 1枚目（21錠）の21番目は21
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 0,
              pillNumberInPillSheet: 21,
            ),
            21,
          );
          // 2枚目（28錠）の1番目は1（pageIndexは無視）
          expect(
            pillSheetGroup.pillNumberWithoutDateOrZero(
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            1,
          );
        },
      );
    });

    group("cyclicSequentialモードでピルシートが3枚以上の場合", () {
      test("3枚目の1日目で連続番号57を返す（境界値）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
        );

        // 2枚目の最終日（28番目）は56
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 1,
            pillNumberInPillSheet: 28,
          ),
          56,
        );
        // 3枚目の1日目は57
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 2,
            pillNumberInPillSheet: 1,
          ),
          57,
        );
        // 3枚目の28日目は84
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 2,
            pillNumberInPillSheet: 28,
          ),
          84,
        );
      });

      test("displayNumberSettingのendPillNumberを超えると1にリセット（3枚目）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
            endPillNumber: 56,
          ),
        );

        // 2枚目の28日目は56（endPillNumber）
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 1,
            pillNumberInPillSheet: 28,
          ),
          56,
        );
        // 3枚目の1日目は1にリセット
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 2,
            pillNumberInPillSheet: 1,
          ),
          1,
        );
        // 3枚目の28日目は28
        expect(
          pillSheetGroup.pillNumberWithoutDateOrZero(
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            pageIndex: 2,
            pillNumberInPillSheet: 28,
          ),
          28,
        );
      });
    });
  });

  group("#displayPillNumberOrDate", () {
    group("PillSheetAppearanceMode.number の場合", () {
      group("ピルシートが1つの場合", () {
        test("pillNumberInPillSheet をそのまま文字列で返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // premiumOrTrial は number モードでは影響しない
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "1",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 15,
            ),
            "15",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("各ページで pillNumberInPillSheet をそのまま返す（pageIndex は無視される）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          // 1枚目の28番目（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
          // 2枚目の1番目（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "1",
          );
        });
      });
    });

    group("PillSheetAppearanceMode.date の場合", () {
      group("premiumOrTrial == true の場合", () {
        test("日付を文字列で返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );

          // 1番目 = 2020-09-01 → "9/1"
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "9/1",
          );
          // 14番目 = 2020-09-14 → "9/14"
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 14,
            ),
            "9/14",
          );
          // 28番目 = 2020-09-28 → "9/28"
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "9/28",
          );
        });

        group("ピルシートが複数の場合", () {
          test("各ページで正しい日付を返す（境界値）", () {
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-10-15"));

            const sheetType = PillSheetType.pillsheet_28_0;
            final pillSheet1 = PillSheet.v1(
              id: firestoreIDGenerator(),
              groupIndex: 0,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-28"),
              createdAt: now(),
              typeInfo: PillSheetTypeInfo(
                dosingPeriod: sheetType.dosingPeriod,
                name: sheetType.fullName,
                totalCount: sheetType.totalCount,
                pillSheetTypeReferencePath: sheetType.rawPath,
              ),
            );
            final pillSheet2 = PillSheet.v1(
              id: firestoreIDGenerator(),
              groupIndex: 1,
              beginDate: DateTime.parse("2020-09-29"),
              lastTakenDate: null,
              createdAt: now(),
              typeInfo: PillSheetTypeInfo(
                dosingPeriod: sheetType.dosingPeriod,
                name: sheetType.fullName,
                totalCount: sheetType.totalCount,
                pillSheetTypeReferencePath: sheetType.rawPath,
              ),
            );
            final pillSheetGroup = PillSheetGroup(
              pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
              pillSheets: [pillSheet1, pillSheet2],
              createdAt: now(),
              pillSheetAppearanceMode: PillSheetAppearanceMode.date,
            );

            // 1枚目の28番目 = 2020-09-28 → "9/28"（境界値）
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 0,
                pillNumberInPillSheet: 28,
              ),
              "9/28",
            );
            // 2枚目の1番目 = 2020-09-29 → "9/29"（境界値）
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 1,
                pillNumberInPillSheet: 1,
              ),
              "9/29",
            );
            // 2枚目の28番目 = 2020-10-26 → "10/26"
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 1,
                pillNumberInPillSheet: 28,
              ),
              "10/26",
            );
          });
        });

        group("服用お休み期間がある場合", () {
          test("休薬期間を考慮した日付を返す", () {
            final mockTodayRepository = MockTodayService();
            todayRepository = mockTodayRepository;
            when(
              mockTodayRepository.now(),
            ).thenReturn(DateTime.parse("2020-09-20"));

            const sheetType = PillSheetType.pillsheet_28_0;
            final pillSheet = PillSheet.v1(
              id: firestoreIDGenerator(),
              groupIndex: 0,
              beginDate: DateTime.parse("2020-09-01"),
              lastTakenDate: DateTime.parse("2020-09-10"),
              createdAt: now(),
              typeInfo: PillSheetTypeInfo(
                dosingPeriod: sheetType.dosingPeriod,
                name: sheetType.fullName,
                totalCount: sheetType.totalCount,
                pillSheetTypeReferencePath: sheetType.rawPath,
              ),
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2020-09-11"),
                  createdDate: DateTime.parse("2020-09-11"),
                  endDate: DateTime.parse("2020-09-13"),
                ),
              ],
            );
            final pillSheetGroup = PillSheetGroup(
              pillSheetIDs: ["sheet_id"],
              pillSheets: [pillSheet],
              createdAt: now(),
              pillSheetAppearanceMode: PillSheetAppearanceMode.date,
            );

            // 1番目 = 2020-09-01 → "9/1"
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 0,
                pillNumberInPillSheet: 1,
              ),
              "9/1",
            );
            // 10番目 = 2020-09-10 → "9/10"（休薬開始前日）
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 0,
                pillNumberInPillSheet: 10,
              ),
              "9/10",
            );
            // 11番目 = 2020-09-11 + 2日(休薬期間) = 2020-09-13 → "9/13"
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 0,
                pillNumberInPillSheet: 11,
              ),
              "9/13",
            );
            // 28番目 = 2020-09-28 + 2日(休薬期間) = 2020-09-30 → "9/30"
            expect(
              pillSheetGroup.displayPillNumberOrDate(
                premiumOrTrial: true,
                pageIndex: 0,
                pillNumberInPillSheet: 28,
              ),
              "9/30",
            );
          });
        });
      });

      group("premiumOrTrial == false の場合", () {
        test("pillNumberInPillSheet をそのまま文字列で返す（日付ではない）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );

          // premiumOrTrial == false の場合、number モードと同じ動作
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "1",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 14,
            ),
            "14",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
        });
      });
    });

    group("PillSheetAppearanceMode.sequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を文字列で返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // premiumOrTrial は sequential モードでは影響しない
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "1",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 15,
            ),
            "15",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("連続番号を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 1枚目の28番目（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
          // 2枚目の1番目 = 連続番号29（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "29",
          );
          // 2枚目の28番目 = 連続番号56
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            "56",
          );
        });
      });

      group("displayNumberSetting がある場合", () {
        test("beginPillNumber が設定されている場合、その番号から開始する", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 10,
            ),
          );

          // 1番目 = 開始番号10
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "10",
          );
          // 2番目 = 11
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 2,
            ),
            "11",
          );
          // 28番目 = 37
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "37",
          );
        });

        test("endPillNumber が設定されている場合、その番号を超えると1に戻る", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              endPillNumber: 24,
            ),
          );

          // 24番目 = 24（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 24,
            ),
            "24",
          );
          // 25番目 = 1（24を超えると1に戻る）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 25,
            ),
            "1",
          );
          // 28番目 = 4
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "4",
          );
        });
      });

      group("服用お休み期間がある場合", () {
        test("休薬期間終了後は1番から再開する", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-11"),
                createdDate: DateTime.parse("2020-09-11"),
                endDate: DateTime.parse("2020-09-13"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 10番目 = 10（休薬開始前日）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 10,
            ),
            "10",
          );
          // 11番目 = 1（休薬期間終了後は1から再開）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 11,
            ),
            "1",
          );
          // 12番目 = 2
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 12,
            ),
            "2",
          );
        });
      });
    });

    group("PillSheetAppearanceMode.cyclicSequential の場合", () {
      group("ピルシートが1つの場合", () {
        test("連続番号を文字列で返す（sequential と同じ動作）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "1",
          );
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: false,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
        });
      });

      group("ピルシートが複数の場合", () {
        test("連続番号を返す（境界値）", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheet3 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 2,
            beginDate: DateTime.parse("2020-10-27"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
            pillSheets: [pillSheet1, pillSheet2, pillSheet3],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          // 1枚目の28番目（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
          // 2枚目の1番目 = 連続番号29（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "29",
          );
          // 2枚目の28番目 = 連続番号56（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            "56",
          );
          // 3枚目の1番目 = 連続番号57（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 2,
              pillNumberInPillSheet: 1,
            ),
            "57",
          );
          // 3枚目の28番目 = 連続番号84
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 2,
              pillNumberInPillSheet: 28,
            ),
            "84",
          );
        });
      });

      group("displayNumberSetting がある場合", () {
        test("beginPillNumber と endPillNumber の両方が設定されている場合", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 5,
              endPillNumber: 28,
            ),
          );

          // 1番目 = 開始番号5
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "5",
          );
          // 24番目 = 28（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 24,
            ),
            "28",
          );
          // 25番目 = 1（28を超えると1に戻る）
          // NOTE: endPillNumberを超えた場合は1に戻る実装。beginPillNumberには戻らない
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 25,
            ),
            "1",
          );
        });

        test("beginPillNumber のみ設定されている場合、その番号から開始する", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              beginPillNumber: 10,
            ),
          );

          // 1番目 = 開始番号10
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 1,
            ),
            "10",
          );
          // 2番目 = 11
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 2,
            ),
            "11",
          );
          // 28番目 = 37
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "37",
          );
        });

        test("endPillNumber のみ設定されている場合、その番号を超えると1に戻る", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
            displayNumberSetting: const PillSheetGroupDisplayNumberSetting(
              endPillNumber: 24,
            ),
          );

          // 24番目 = 24（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 24,
            ),
            "24",
          );
          // 25番目 = 1（24を超えると1に戻る）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 25,
            ),
            "1",
          );
          // 28番目 = 4
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "4",
          );
        });
      });

      group("服用お休み期間がある場合", () {
        test("休薬期間終了後は1番から再開する", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-20"));

          const sheetType = PillSheetType.pillsheet_28_0;
          final pillSheet = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-10"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [
              RestDuration(
                id: "rest_duration_id",
                beginDate: DateTime.parse("2020-09-11"),
                createdDate: DateTime.parse("2020-09-11"),
                endDate: DateTime.parse("2020-09-13"),
              ),
            ],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id"],
            pillSheets: [pillSheet],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          // 10番目 = 10（休薬開始前日）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 10,
            ),
            "10",
          );
          // 11番目 = 1（休薬期間終了後は1から再開）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 11,
            ),
            "1",
          );
          // 12番目 = 2
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 12,
            ),
            "2",
          );
        });
      });
    });

    group("異なる PillSheetType の場合", () {
      test("pillsheet_21（21錠+休薬7日）の場合も正しく動作する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.date,
        );

        // 21番目 = 2020-09-21 → "9/21"（実薬最後）
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: true,
            pageIndex: 0,
            pillNumberInPillSheet: 21,
          ),
          "9/21",
        );
        // 28番目 = 2020-09-28 → "9/28"（休薬期間最後）
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: true,
            pageIndex: 0,
            pillNumberInPillSheet: 28,
          ),
          "9/28",
        );
      });

      test("pillsheet_24_0（24錠タイプ）の場合も正しく動作する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
        );

        // 1番目
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: true,
            pageIndex: 0,
            pillNumberInPillSheet: 1,
          ),
          "1",
        );
        // 24番目（totalCount）
        expect(
          pillSheetGroup.displayPillNumberOrDate(
            premiumOrTrial: true,
            pageIndex: 0,
            pillNumberInPillSheet: 24,
          ),
          "24",
        );
      });

      group("異なる PillSheetType が混在する場合", () {
        test("sequential モードで21錠と28錠が混在する場合の境界値テスト", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType21 = PillSheetType.pillsheet_21;
          const sheetType28 = PillSheetType.pillsheet_28_0;

          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType21.dosingPeriod,
              name: sheetType21.fullName,
              totalCount: sheetType21.totalCount,
              pillSheetTypeReferencePath: sheetType21.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType28.dosingPeriod,
              name: sheetType28.fullName,
              totalCount: sheetType28.totalCount,
              pillSheetTypeReferencePath: sheetType28.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          );

          // 1枚目（21錠）の最後 = 28（21錠 + 休薬7日）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "28",
          );
          // 2枚目（28錠）の1番目 = 連続番号29（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "29",
          );
          // 2枚目（28錠）の28番目 = 連続番号56
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            "56",
          );
        });

        test("cyclicSequential モードで24錠と28錠が混在する場合の境界値テスト", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType24 = PillSheetType.pillsheet_24_0;
          const sheetType28 = PillSheetType.pillsheet_28_0;

          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-24"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType24.dosingPeriod,
              name: sheetType24.fullName,
              totalCount: sheetType24.totalCount,
              pillSheetTypeReferencePath: sheetType24.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-25"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType28.dosingPeriod,
              name: sheetType28.fullName,
              totalCount: sheetType28.totalCount,
              pillSheetTypeReferencePath: sheetType28.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

          // 1枚目（24錠）の最後 = 24
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 24,
            ),
            "24",
          );
          // 2枚目（28錠）の1番目 = 連続番号25（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "25",
          );
          // 2枚目（28錠）の28番目 = 連続番号52
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            "52",
          );
        });

        test("date モードで21錠と28錠が混在する場合の境界値テスト", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-10-15"));

          const sheetType21 = PillSheetType.pillsheet_21;
          const sheetType28 = PillSheetType.pillsheet_28_0;

          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType21.dosingPeriod,
              name: sheetType21.fullName,
              totalCount: sheetType21.totalCount,
              pillSheetTypeReferencePath: sheetType21.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType28.dosingPeriod,
              name: sheetType28.fullName,
              totalCount: sheetType28.totalCount,
              pillSheetTypeReferencePath: sheetType28.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.date,
          );

          // 1枚目（21錠）の最後 = 2020-09-28（21錠 + 休薬7日）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 0,
              pillNumberInPillSheet: 28,
            ),
            "9/28",
          );
          // 2枚目（28錠）の1番目 = 2020-09-29（境界値）
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 1,
            ),
            "9/29",
          );
          // 2枚目（28錠）の28番目 = 2020-10-26
          expect(
            pillSheetGroup.displayPillNumberOrDate(
              premiumOrTrial: true,
              pageIndex: 1,
              pillNumberInPillSheet: 28,
            ),
            "10/26",
          );
        });
      });
    });
  });

  group("#restDurations", () {
    group("ピルシートが1枚の場合", () {
      test("RestDurationがない場合は空のリストを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations, isEmpty);
      });

      test("RestDurationが1つある場合はそれを含むリストを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-10"),
          createdDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 1);
        expect(pillSheetGroup.restDurations[0], restDuration);
      });

      test("RestDurationが複数ある場合はすべてを含むリストを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21;
        final restDuration1 = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-05"),
          createdDate: DateTime.parse("2020-09-05"),
          endDate: DateTime.parse("2020-09-06"),
        );
        final restDuration2 = RestDuration(
          id: "rest_duration_id_2",
          beginDate: DateTime.parse("2020-09-10"),
          createdDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration1, restDuration2],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 2);
        expect(pillSheetGroup.restDurations[0], restDuration1);
        expect(pillSheetGroup.restDurations[1], restDuration2);
      });
    });

    group("ピルシートが複数枚の場合", () {
      test("どのピルシートにもRestDurationがない場合は空のリストを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-01"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations, isEmpty);
      });

      test("1枚目のピルシートにのみRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-01"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-10"),
          createdDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-01"),
          lastTakenDate: DateTime.parse("2020-10-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 1);
        expect(pillSheetGroup.restDurations[0], restDuration);
      });

      test("2枚目のピルシートにのみRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-10-05"),
          createdDate: DateTime.parse("2020-10-05"),
          endDate: DateTime.parse("2020-10-07"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 1);
        expect(pillSheetGroup.restDurations[0], restDuration);
      });

      test("両方のピルシートにRestDurationがある場合、順序を保持して統合される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration1 = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-10"),
          createdDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
        );
        final restDuration2 = RestDuration(
          id: "rest_duration_id_2",
          beginDate: DateTime.parse("2020-10-05"),
          createdDate: DateTime.parse("2020-10-05"),
          endDate: DateTime.parse("2020-10-07"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration1],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-01"),
          lastTakenDate: DateTime.parse("2020-10-10"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration2],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 2);
        // 1枚目のRestDurationが先にくる
        expect(pillSheetGroup.restDurations[0], restDuration1);
        // 2枚目のRestDurationが後にくる
        expect(pillSheetGroup.restDurations[1], restDuration2);
      });

      test("1枚のピルシートに複数のRestDurationがあり、もう1枚にも1つある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration1 = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-05"),
          createdDate: DateTime.parse("2020-09-05"),
          endDate: DateTime.parse("2020-09-06"),
        );
        final restDuration2 = RestDuration(
          id: "rest_duration_id_2",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-17"),
        );
        final restDuration3 = RestDuration(
          id: "rest_duration_id_3",
          beginDate: DateTime.parse("2020-10-10"),
          createdDate: DateTime.parse("2020-10-10"),
          endDate: DateTime.parse("2020-10-12"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-10-02"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration1, restDuration2],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-03"),
          lastTakenDate: DateTime.parse("2020-10-15"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration3],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 3);
        expect(pillSheetGroup.restDurations[0], restDuration1);
        expect(pillSheetGroup.restDurations[1], restDuration2);
        expect(pillSheetGroup.restDurations[2], restDuration3);
      });
    });

    group("ピルシートが3枚の場合", () {
      test("各ピルシートにRestDurationがある場合、すべて順序を保持して統合される", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration1 = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-10"),
          createdDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
        );
        final restDuration2 = RestDuration(
          id: "rest_duration_id_2",
          beginDate: DateTime.parse("2020-10-10"),
          createdDate: DateTime.parse("2020-10-10"),
          endDate: DateTime.parse("2020-10-12"),
        );
        final restDuration3 = RestDuration(
          id: "rest_duration_id_3",
          beginDate: DateTime.parse("2020-11-10"),
          createdDate: DateTime.parse("2020-11-10"),
          endDate: DateTime.parse("2020-11-12"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration1],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-01"),
          lastTakenDate: DateTime.parse("2020-10-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration2],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-11-01"),
          lastTakenDate: DateTime.parse("2020-11-15"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration3],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 3);
        expect(pillSheetGroup.restDurations[0], restDuration1);
        expect(pillSheetGroup.restDurations[1], restDuration2);
        expect(pillSheetGroup.restDurations[2], restDuration3);
      });

      test("中間のピルシートにのみRestDurationがある場合", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-10-10"),
          createdDate: DateTime.parse("2020-10-10"),
          endDate: DateTime.parse("2020-10-12"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-29"),
          lastTakenDate: DateTime.parse("2020-11-15"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
        );

        expect(pillSheetGroup.restDurations.length, 1);
        expect(pillSheetGroup.restDurations[0], restDuration);
      });
    });
  });

  group("#lastActiveRestDuration", () {
    group("ピルシートが1つの場合", () {
      test("RestDuration がない場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });

      test("終了済みの RestDuration のみの場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: firestoreIDGenerator(),
              beginDate: DateTime.parse("2020-09-10"),
              endDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-10"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });

      test("active な RestDuration がある場合はその RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-10"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-10"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });
    });

    group("境界値テスト（today() との関係）", () {
      test("beginDate が today() と同じ日の場合は active として扱う", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-14"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-13"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });

      test("beginDate が today() より1日後の場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final futureRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-15"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-14"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [futureRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });
    });

    group("ピルシートが複数の場合", () {
      test("1枚目に active な RestDuration がある場合は 1枚目の RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-10"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-10"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-09"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });

      test("2枚目に active な RestDuration がある場合は 2枚目の RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-10-01"),
          endDate: null,
          createdDate: DateTime.parse("2020-10-01"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });

      test(
        "両方の枚目に active な RestDuration がある場合は 最初に見つかった 1枚目の RestDuration を返す",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-14"));

          const sheetType = PillSheetType.pillsheet_21;
          final activeRestDuration1 = RestDuration(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-10"),
            endDate: null,
            createdDate: DateTime.parse("2020-09-10"),
          );
          final activeRestDuration2 = RestDuration(
            id: firestoreIDGenerator(),
            beginDate: DateTime.parse("2020-09-12"),
            endDate: null,
            createdDate: DateTime.parse("2020-09-12"),
          );
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-09"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [activeRestDuration1],
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: DateTime.parse("2020-09-11"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: [activeRestDuration2],
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration1);
        },
      );

      test("どちらにも active な RestDuration がない場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });

      test("1枚目が終了済み、2枚目が active の場合は 2枚目の RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final completedRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-10"),
        );
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-10-01"),
          endDate: null,
          createdDate: DateTime.parse("2020-10-01"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [completedRestDuration],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });
    });

    group("複数の RestDuration が同一ピルシートにある場合", () {
      test("最後の RestDuration が active の場合はそれを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_21;
        final completedRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-10"),
        );
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-20"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-20"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-19"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [completedRestDuration, activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });

      test("すべて終了済みの場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_21;
        final completedRestDuration1 = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-10"),
          endDate: DateTime.parse("2020-09-12"),
          createdDate: DateTime.parse("2020-09-10"),
        );
        final completedRestDuration2 = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-18"),
          createdDate: DateTime.parse("2020-09-15"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-25"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [completedRestDuration1, completedRestDuration2],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });
    });

    group("ピルシートが3枚の場合", () {
      test("3枚目に active な RestDuration がある場合は 3枚目の RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-10-28"),
          endDate: null,
          createdDate: DateTime.parse("2020-10-28"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-10-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration);
      });

      test("1枚目と3枚目に active な RestDuration がある場合は 1枚目の RestDuration を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final activeRestDuration1 = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-14"),
        );
        final activeRestDuration3 = RestDuration(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-14"),
          endDate: null,
          createdDate: DateTime.parse("2020-09-14"),
        );
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-13"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration1],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [activeRestDuration3],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, activeRestDuration1);
      });

      test("すべてのピルシートに RestDuration がない場合は null を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: DateTime.parse("2020-11-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.lastActiveRestDuration, isNull);
      });
    });
  });

  group("#targetBeginRestDurationPillSheet", () {
    group("ピルシートが1つの場合", () {
      test("まだ1錠も服用していない場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });

      test("途中まで服用している場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });

      test("境界値: totalCount-1錠目まで服用している場合はそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28
        // 27錠目まで服用(2020-09-01から27日後=2020-09-27)
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });

      test("全て服用完了の場合は次のピルシートがないためRangeErrorにならず最後のピルシートを返す", () {
        // 次のピルシートが存在しない場合は pillSheets[groupIndex + 1] にアクセスせず、防御的に最後のシートを返す
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28
        // 28錠目まで服用(2020-09-01から28日後=2020-09-28)
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });
    });

    group("ピルシートが複数の場合", () {
      test("1枚目がまだ服用中（未完了）の場合は1枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test("1枚目が全て服用完了の場合は2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28
        // 28錠目まで服用(2020-09-01から28日後=2020-09-28)
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });

      test("2枚目がまだ服用中（未完了）の場合は2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-05"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });

      test("2枚目も全て服用完了の場合で3枚目がある場合は3枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-27"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2", "sheet_id_3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet3);
      });

      test("最後のピルシートが全て服用完了の場合はRangeErrorにならず最後のピルシートを返す", () {
        // 次のピルシートが存在しない場合は pillSheets[groupIndex + 1] にアクセスせず、防御的に最後のシートを返す
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-26"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });
    });

    group("境界値テスト（服用完了判定）", () {
      test("pillsheet_28タイプで27錠目まで服用（未完了境界）の場合は現在のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_28はtotalCount=28で全て実錠
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-27"));

        const sheetType = PillSheetType.pillsheet_28_4;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test("pillsheet_28タイプで28錠目まで服用（完了境界）の場合は次のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_28はtotalCount=28で全て実錠
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_28_4;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });

      test("pillsheet_24タイプで23錠目まで服用（未完了境界）の場合は現在のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_24_4はtotalCount=28 (24錠 + 偽薬4錠)
        // 23日目まで服用
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-27"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test("pillsheet_24_0タイプで24錠目まで服用（完了境界）の場合は次のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_24_0はtotalCount=24で全て実錠
        // 24錠目まで服用（完了境界）
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-24"));

        const sheetType = PillSheetType.pillsheet_24_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-24"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-25"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });

      test("pillsheet_21_0タイプで20錠目まで服用（未完了境界）の場合は現在のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21_0はtotalCount=21で全て実錠
        // 20錠目まで服用（未完了境界）
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test("pillsheet_21_0タイプで21錠目まで服用（完了境界）の場合は次のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21_0はtotalCount=21で全て実錠
        // 21錠目まで服用（完了境界）
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-21"));

        const sheetType = PillSheetType.pillsheet_21_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-22"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });
    });

    group("異なるPillSheetTypeが混在する場合", () {
      test("1枚目がpillsheet_21で全錠服用完了の場合、2枚目のpillsheet_28_0を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_21はtotalCount=28、28日目まで服用
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType1 = PillSheetType.pillsheet_21;
        const sheetType2 = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });

      test("1枚目がpillsheet_24_0で未完了の場合、1枚目を返す（2枚目はpillsheet_21）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // pillsheet_24_0はtotalCount=24、20日目まで服用（未完了）
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType1 = PillSheetType.pillsheet_24_0;
        const sheetType2 = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType1.dosingPeriod,
            name: sheetType1.fullName,
            totalCount: sheetType1.totalCount,
            pillSheetTypeReferencePath: sheetType1.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-25"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType2.dosingPeriod,
            name: sheetType2.fullName,
            totalCount: sheetType2.totalCount,
            pillSheetTypeReferencePath: sheetType2.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test(
        "1枚目がpillsheet_21_0で全錠服用完了、2枚目がpillsheet_24_rest_4で未服用の場合は2枚目を返す",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          // pillsheet_21_0はtotalCount=21、21日目まで服用
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-22"));

          const sheetType1 = PillSheetType.pillsheet_21_0;
          const sheetType2 = PillSheetType.pillsheet_24_rest_4;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-21"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType1.dosingPeriod,
              name: sheetType1.fullName,
              totalCount: sheetType1.totalCount,
              pillSheetTypeReferencePath: sheetType1.rawPath,
            ),
          );
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-22"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType2.dosingPeriod,
              name: sheetType2.fullName,
              totalCount: sheetType2.totalCount,
              pillSheetTypeReferencePath: sheetType2.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
        },
      );
    });

    group("服用お休み期間がある場合", () {
      test("服用お休み期間中でも、まだ全錠服用完了していなければ現在のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: null,
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet1);
      });

      test("服用お休み期間が過去にあっても、全錠服用完了していれば次のシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          // pillsheet_21はtotalCount=28、28日目=2020-09-28に全錠服用完了
          // 但し、服用お休みによりシート期間は延長されている
          lastTakenDate: DateTime.parse("2020-10-01"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-18"),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-02"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });
    });

    group("v2", () {
      test("ピルシートが1つで最終ピルを2回中1回だけ服用した場合、RangeErrorにならずそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2022-05-28"));

        const sheetType = PillSheetType.pillsheet_28_7;
        // 27日目まで完全服用、28日目(最終ピル)は2回中1回のみ服用
        final pills = Pill.testGenerateAndIterateTo(
          pillSheetType: sheetType,
          fromDate: DateTime.parse("2022-05-01"),
          lastTakenDate: DateTime.parse("2022-05-27"),
          pillTakenCount: 2,
        );
        pills[pills.length - 1] = pills.last.copyWith(
          pillTakens: [
            PillTaken(
              recordedTakenDateTime: DateTime.parse("2022-05-28"),
              createdDateTime: now(),
              updatedDateTime: now(),
            ),
          ],
        );
        final pillSheet = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2022-05-01"),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: pills,
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 最終ピルが部分服用(2回中1回)の場合は全服用済みではないため、現在のシートが対象になる
        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });

      test("ピルシートが1つで全て服用完了した場合、次のシートが存在しないためRangeErrorにならずそのピルシートを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2022-05-28"));

        const sheetType = PillSheetType.pillsheet_28_7;
        final pillSheet = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2022-05-01"),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: Pill.testGenerateAndIterateTo(
            pillSheetType: sheetType,
            fromDate: DateTime.parse("2022-05-01"),
            lastTakenDate: DateTime.parse("2022-05-28"),
            pillTakenCount: 2,
          ),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet);
      });

      test("ピルシートが2つで1枚目が全て服用完了した場合は2枚目を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2022-05-29"));

        const sheetType = PillSheetType.pillsheet_28_7;
        final pillSheet1 = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2022-05-01"),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: Pill.testGenerateAndIterateTo(
            pillSheetType: sheetType,
            fromDate: DateTime.parse("2022-05-01"),
            lastTakenDate: DateTime.parse("2022-05-28"),
            pillTakenCount: 2,
          ),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2022-05-29"),
          createdAt: now(),
          groupIndex: 1,
          restDurations: [],
          pills: Pill.testGenerateAndIterateTo(
            pillSheetType: sheetType,
            fromDate: DateTime.parse("2022-05-29"),
            lastTakenDate: null,
            pillTakenCount: 2,
          ),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id_1", "sheet_id_2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.targetBeginRestDurationPillSheet, pillSheet2);
      });
    });
  });

  group("#availableRestDurationBeginDate", () {
    group("ピルシートが1つの場合", () {
      test("まだ1錠も服用していない場合はtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-09-01");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("途中まで服用している場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_21;
        final lastTakenDate = DateTime.parse("2020-09-14");
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("全錠服用完了の場合は次のピルシートがないため最後のシートの最終服用日の翌日を返す", () {
        // targetBeginRestDurationPillSheet が防御的に最後のシートを返すため、RangeErrorにはならない
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-28"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          DateTime.parse("2020-09-29"),
        );
      });
    });

    group("ピルシートが複数の場合", () {
      test("1枚目がまだ服用開始していない場合はtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-09-01");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("1枚目が途中まで服用している場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-14"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate = DateTime.parse("2020-09-14");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("1枚目が全て服用完了、2枚目がまだ服用開始していない場合はtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-09-29");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("1枚目が全て服用完了、2枚目が途中まで服用している場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate = DateTime.parse("2020-10-10");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("最後のピルシートが全て服用完了の場合は最後のシートの最終服用日の翌日を返す", () {
        // targetBeginRestDurationPillSheet が防御的に最後のシートを返すため、RangeErrorにはならない
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-26"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          DateTime.parse("2020-10-27"),
        );
      });
    });

    group("境界値テスト", () {
      test("pillsheet_28タイプで27錠目まで服用（未完了境界）の場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-27"));

        const sheetType = PillSheetType.pillsheet_28_0;
        // 27錠目 = beginDate + 26日 = 2020-09-27
        final lastTakenDate = DateTime.parse("2020-09-27");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("pillsheet_28タイプで28錠目まで服用（完了境界）の場合は2枚目の状態に応じた値を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-09-29");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_28_0;
        // 28錠目 = beginDate + 27日 = 2020-09-28
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        // 2枚目がまだ服用開始していない場合
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("pillsheet_21タイプで20錠目まで服用（未完了境界）の場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_21;
        // 20錠目 = beginDate + 19日 = 2020-09-20
        final lastTakenDate = DateTime.parse("2020-09-20");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("pillsheet_24タイプで24錠目まで服用（完了境界）の場合は2枚目のlastTakenDateに依存する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_24_rest_4;
        // 28錠目（24+4休薬） = beginDate + 27日 = 2020-09-28
        final lastTakenDate2 = DateTime.parse("2020-10-05");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: lastTakenDate2,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate2.addDays(1),
        );
      });
    });

    group("服用お休み期間がある場合", () {
      test("終了済みの服用お休み期間の後に服用記録が無ければ、lastTakenDateの翌日ではなく服用お休み期間の終了日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate = DateTime.parse("2020-09-14");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // lastTakenDateの翌日(9/15)から始めると、9/15〜9/17の服用お休み期間と重なる
        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          DateTime.parse("2020-09-17"),
        );
      });

      test("服用お休み期間の後に服用記録があれば、lastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate = DateTime.parse("2020-09-18");
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: sheetType.typeInfo,
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("服用お休み期間の終了日とlastTakenDateの翌日が同じ日なら、その日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-16"),
          createdAt: now(),
          typeInfo: sheetType.typeInfo,
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          DateTime.parse("2020-09-17"),
        );
      });

      test("服用再開予定日が今日より後の服用お休み期間 (服用お休み中) は終了日を返さず、lastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-16"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate = DateTime.parse("2020-09-14");
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: sheetType.typeInfo,
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-20"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("服用お休み期間が過去にあっても、全錠服用完了していれば2枚目の状態に依存する", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final lastTakenDate2 = DateTime.parse("2020-10-05");
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          // 服用お休み期間があるので、元々の28錠目より後ろにずれる
          lastTakenDate: DateTime.parse("2020-09-30"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: DateTime.parse("2020-09-17"),
            ),
          ],
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-10-01"),
          lastTakenDate: lastTakenDate2,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate2.addDays(1),
        );
      });

      group("服用記録の無いピルシートの場合", () {
        final finishedRestDuration = RestDuration(
          id: "finished_rest_duration_id",
          beginDate: DateTime.parse("2026-11-07"),
          endDate: DateTime.parse("2026-11-08"),
          createdDate: DateTime.parse("2026-11-07"),
        );

        /// 2026-11-07 開始で服用記録の無い、[restDurations] を持つ pillsheet_28_0 のピルシート 1 枚のグループを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
        PillSheetGroup notTakenPillSheetGroup(
            {required bool isV2, required List<RestDuration> restDurations}) {
          final beginDate = DateTime.parse("2026-11-07");
          return PillSheetGroup(
            pillSheetIDs: ["sheet_id1"],
            pillSheets: [
              if (isV2)
                PillSheet.v2(
                  id: "sheet_id1",
                  groupIndex: 0,
                  beginDate: beginDate,
                  createdAt: beginDate,
                  typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                  restDurations: restDurations,
                  pills: Pill.testGenerateAndIterateTo(
                    pillSheetType: PillSheetType.pillsheet_28_0,
                    fromDate: beginDate,
                    lastTakenDate: null,
                    pillTakenCount: 2,
                  ),
                )
              else
                PillSheet.v1(
                  id: "sheet_id1",
                  groupIndex: 0,
                  beginDate: beginDate,
                  lastTakenDate: null,
                  createdAt: beginDate,
                  typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                  restDurations: restDurations,
                ),
            ],
            createdAt: beginDate,
          );
        }

        for (final isV2 in [false, true]) {
          group(isV2 ? "v2" : "v1", () {
            test("終了済みの服用お休みの終了日が今日より前なら、今日ではなく服用お休みの終了日を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-09"));

              final pillSheetGroup = notTakenPillSheetGroup(
                  isV2: isV2, restDurations: [finishedRestDuration]);
              // 今日 (11/9) から始めると、終了日 (11/8) との間に服用記録も服用お休みも無い日ができる
              expect(pillSheetGroup.availableRestDurationBeginDate,
                  DateTime.parse("2026-11-08"));
              expect(
                pillSheetGroup.overlapsOtherRestDuration(
                    beginDate: pillSheetGroup.availableRestDurationBeginDate,
                    endDate: null,
                    excludingRestDuration: null),
                isFalse,
              );
            });

            test("終了済みの服用お休みの終了日が今日なら、今日を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-08"));

              expect(
                notTakenPillSheetGroup(
                        isV2: isV2, restDurations: [finishedRestDuration])
                    .availableRestDurationBeginDate,
                DateTime.parse("2026-11-08"),
              );
            });

            test("終了済みの服用お休みが無ければ、今日を返す", () {
              final mockTodayRepository = MockTodayService();
              todayRepository = mockTodayRepository;
              when(mockTodayRepository.now())
                  .thenReturn(DateTime.parse("2026-11-09"));

              expect(
                notTakenPillSheetGroup(isV2: isV2, restDurations: [])
                    .availableRestDurationBeginDate,
                DateTime.parse("2026-11-09"),
              );
            });
          });
        }
      });

      group("全錠服用完了したピルシートの次の、服用記録の無いピルシートの場合", () {
        /// 2026-10-01 開始で 10/28 まで全錠服用した 1 枚目と、10/29 開始で服用記録の無い、[restDurations] を持つ 2 枚目の pillsheet_28_0 のグループを返す
        PillSheetGroup pillSheetGroup(
            {required List<RestDuration> restDurations}) {
          return PillSheetGroup(
            pillSheetIDs: ["sheet_id1", "sheet_id2"],
            pillSheets: [
              PillSheet.v1(
                id: "sheet_id1",
                groupIndex: 0,
                beginDate: DateTime.parse("2026-10-01"),
                lastTakenDate: DateTime.parse("2026-10-28"),
                createdAt: DateTime.parse("2026-10-01"),
                typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              ),
              PillSheet.v1(
                id: "sheet_id2",
                groupIndex: 1,
                beginDate: DateTime.parse("2026-10-29"),
                lastTakenDate: null,
                createdAt: DateTime.parse("2026-10-01"),
                typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
                restDurations: restDurations,
              ),
            ],
            createdAt: DateTime.parse("2026-10-01"),
          );
        }

        test("1枚目の最終服用日より後に終了した服用お休みがあれば、今日ではなく服用お休みの終了日を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-11-09"));

          expect(
            pillSheetGroup(
              restDurations: [
                RestDuration(
                  id: "rest_duration_id",
                  beginDate: DateTime.parse("2026-10-29"),
                  endDate: DateTime.parse("2026-11-02"),
                  createdDate: DateTime.parse("2026-10-29"),
                ),
              ],
            ).availableRestDurationBeginDate,
            DateTime.parse("2026-11-02"),
          );
        });

        test("終了済みの服用お休みが無ければ、今日を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-11-09"));

          expect(
              pillSheetGroup(restDurations: []).availableRestDurationBeginDate,
              DateTime.parse("2026-11-09"));
        });
      });
    });

    group("3枚以上のピルシートがある場合", () {
      test("1枚目が全て服用完了、2枚目も全て服用完了、3枚目がまだ服用開始していない場合はtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-10-27");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("1枚目が全て服用完了、2枚目も全て服用完了、3枚目が途中まで服用している場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-11-05"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final lastTakenDate = DateTime.parse("2020-11-05");
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });

      test("2枚目と3枚目の境界: 2枚目最終日(28錠目)まで服用完了、3枚目がまだ服用開始していない場合はtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        final todayDate = DateTime.parse("2020-10-27");
        when(mockTodayRepository.now()).thenReturn(todayDate);

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-26"), // 2枚目最終日まで服用完了
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null, // まだ服用開始していない
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2枚目が全て服用完了 → targetBeginRestDurationPillSheetは3枚目
        // 3枚目のlastTakenDateはnull → today()を返す
        expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
      });

      test("2枚目と3枚目の境界: 2枚目27錠目まで服用(未完了)の場合は2枚目のlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-25"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final lastTakenDate = DateTime.parse("2020-10-25"); // 27錠目
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet3 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 2,
          beginDate: DateTime.parse("2020-10-27"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2", "sheet_id3"],
          pillSheets: [pillSheet1, pillSheet2, pillSheet3],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2枚目が未完了 → targetBeginRestDurationPillSheetは2枚目
        // 2枚目のlastTakenDateの翌日を返す
        expect(
          pillSheetGroup.availableRestDurationBeginDate,
          lastTakenDate.addDays(1),
        );
      });
    });

    group("異なるPillSheetTypeの組み合わせ", () {
      test(
        "pillsheet_21とpillsheet_28_0の組み合わせ: 21錠タイプが全て服用完了、28錠タイプがまだ服用開始していない場合",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          final todayDate = DateTime.parse("2020-09-29");
          when(mockTodayRepository.now()).thenReturn(todayDate);

          const sheetType1 = PillSheetType.pillsheet_21;
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-28"), // 28日目(休薬期間含む全て)まで服用完了
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType1.dosingPeriod,
              name: sheetType1.fullName,
              totalCount: sheetType1.totalCount,
              pillSheetTypeReferencePath: sheetType1.rawPath,
            ),
          );
          const sheetType2 = PillSheetType.pillsheet_28_0;
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType2.dosingPeriod,
              name: sheetType2.fullName,
              totalCount: sheetType2.totalCount,
              pillSheetTypeReferencePath: sheetType2.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id1", "sheet_id2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(pillSheetGroup.availableRestDurationBeginDate, todayDate);
        },
      );

      test(
        "pillsheet_24_0とpillsheet_21の組み合わせ: 24錠タイプが途中まで服用の場合はlastTakenDateの翌日を返す",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-15"));

          const sheetType1 = PillSheetType.pillsheet_24_0;
          final lastTakenDate = DateTime.parse("2020-09-15");
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: lastTakenDate,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType1.dosingPeriod,
              name: sheetType1.fullName,
              totalCount: sheetType1.totalCount,
              pillSheetTypeReferencePath: sheetType1.rawPath,
            ),
          );
          const sheetType2 = PillSheetType.pillsheet_21;
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType2.dosingPeriod,
              name: sheetType2.fullName,
              totalCount: sheetType2.totalCount,
              pillSheetTypeReferencePath: sheetType2.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id1", "sheet_id2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(
            pillSheetGroup.availableRestDurationBeginDate,
            lastTakenDate.addDays(1),
          );
        },
      );

      test(
        "pillsheet_28_4とpillsheet_21の組み合わせ: 28_4タイプの24日目まで服用(未完了)の場合はlastTakenDateの翌日を返す",
        () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(
            mockTodayRepository.now(),
          ).thenReturn(DateTime.parse("2020-09-24"));

          const sheetType1 = PillSheetType.pillsheet_28_4;
          final lastTakenDate = DateTime.parse("2020-09-24"); // 24日目まで服用
          final pillSheet1 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: lastTakenDate,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType1.dosingPeriod,
              name: sheetType1.fullName,
              totalCount: sheetType1.totalCount,
              pillSheetTypeReferencePath: sheetType1.rawPath,
            ),
          );
          const sheetType2 = PillSheetType.pillsheet_21;
          final pillSheet2 = PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 1,
            beginDate: DateTime.parse("2020-09-29"),
            lastTakenDate: null,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType2.dosingPeriod,
              name: sheetType2.fullName,
              totalCount: sheetType2.totalCount,
              pillSheetTypeReferencePath: sheetType2.rawPath,
            ),
          );
          final pillSheetGroup = PillSheetGroup(
            pillSheetIDs: ["sheet_id1", "sheet_id2"],
            pillSheets: [pillSheet1, pillSheet2],
            createdAt: now(),
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

          expect(
            pillSheetGroup.availableRestDurationBeginDate,
            lastTakenDate.addDays(1),
          );
        },
      );
    });
  });

  group("#availableRestDurationEndDate", () {
    group("服用お休み期間が終了している場合", () {
      test("服用再開後にまだ服用記録がない場合はtoday()を返す", () {
        // 不具合の再現ケース: lastTakenDateが休薬開始の前日のまま止まっていても、終了日は今日まで選択できる
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-17"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-20"),
        );
      });

      test("既存の終了日が今日より後（服用再開予定日がある服用お休み中）の場合は今日の上限を適用せず、開始日の365日後を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-25"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        // 2020/9/15 + 365日 = 2021/9/15
        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2021-09-15"),
        );
      });

      test("境界値テスト：既存の終了日が今日と同日の場合は終了済みなので今日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-20"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-20"),
        );
      });

      test("服用再開後に服用記録がある場合はlastTakenDateの翌日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-17"),
        );
        final lastTakenDate = DateTime.parse("2020-09-20");
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: lastTakenDate,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          lastTakenDate.addDays(1),
        );
      });

      test("年をまたぐ服用お休み期間の場合も今日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2021-01-03"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-12-28"),
          createdDate: DateTime.parse("2020-12-28"),
          endDate: DateTime.parse("2021-01-02"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-12-10"),
          lastTakenDate: DateTime.parse("2020-12-27"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2021-01-03"),
        );
      });
    });

    group("変更対象より後に開始する服用お休み期間がある場合", () {
      test("後続の休薬期間と重複しないよう、後続の開始日を返す", () {
        // 過去の休薬期間(9/5-9/7)を編集する時、休薬中(9/15開始)の後続期間があると
        // today()まで上限を広げると後続期間と重複するため、後続の開始日で打ち切る
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-05"),
          createdDate: DateTime.parse("2020-09-05"),
          endDate: DateTime.parse("2020-09-07"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            restDuration,
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-15"),
              createdDate: DateTime.parse("2020-09-15"),
              endDate: null,
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-15"),
        );
      });

      test("後続の開始日がtoday()より後の場合は打ち切られずtoday()を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-05"),
          createdDate: DateTime.parse("2020-09-05"),
          endDate: DateTime.parse("2020-09-07"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            restDuration,
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-25"),
              createdDate: DateTime.parse("2020-09-25"),
              endDate: null,
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-20"),
        );
      });
    });

    group("服用お休み期間中（endDateがnull）の場合", () {
      test("今日の上限を適用せず、開始日の365日後を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: null,
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2021-09-15"),
        );
      });

      test("後続の服用お休み期間の開始日で打ち切る", () {
        // 変更対象(9/5-9/25の予定)が服用お休み中でも、後続(9/30開始)と重ならない日までにする
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-20"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id_1",
          beginDate: DateTime.parse("2020-09-05"),
          createdDate: DateTime.parse("2020-09-05"),
          endDate: DateTime.parse("2020-09-25"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-04"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            restDuration,
            RestDuration(
              id: "rest_duration_id_2",
              beginDate: DateTime.parse("2020-09-30"),
              createdDate: DateTime.parse("2020-09-05"),
              endDate: DateTime.parse("2020-10-02"),
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-30"),
        );
      });
    });

    group("境界値テスト", () {
      test("休薬開始可能日・既存の終了日・今日がすべて同じ日の場合はその日を返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse("2020-09-15"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final restDuration = RestDuration(
          id: "rest_duration_id",
          beginDate: DateTime.parse("2020-09-15"),
          createdDate: DateTime.parse("2020-09-15"),
          endDate: DateTime.parse("2020-09-15"),
        );
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-14"),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [restDuration],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );

        expect(
          pillSheetGroup.availableRestDurationEndDate(
              restDuration: restDuration),
          DateTime.parse("2020-09-15"),
        );
      });
    });
  });

  group("#availableRestDurationLastPauseDateLimitText", () {
    PillSheetGroup pillSheetGroupWith({
      required DateTime lastTakenDate,
      required List<RestDuration> restDurations,
    }) {
      const sheetType = PillSheetType.pillsheet_28_0;
      return PillSheetGroup(
        pillSheetIDs: ["sheet_id"],
        pillSheets: [
          PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: lastTakenDate,
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
            restDurations: restDurations,
          ),
        ],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );
    }

    final finishedRestDuration = RestDuration(
      id: "rest_duration_id_1",
      beginDate: DateTime.parse("2020-09-05"),
      createdDate: DateTime.parse("2020-09-05"),
      endDate: DateTime.parse("2020-09-07"),
    );

    test("後続の服用お休み期間で打ち切られる場合は服用お休み最終日が次のお休みの開始日の前日までの文言を返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-14"),
        restDurations: [
          finishedRestDuration,
          RestDuration(
            id: "rest_duration_id_2",
            beginDate: DateTime.parse("2020-09-15"),
            createdDate: DateTime.parse("2020-09-15"),
          ),
        ],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: finishedRestDuration),
        "服用お休み最終日は次のお休み（9/15〜）の前日まで",
      );
    });

    test("服用再開予定日がある服用お休み中でも後続の服用お休み期間で打ち切られる場合は服用お休み最終日が次のお休みの開始日の前日までの文言を返す",
        () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final plannedRestDuration = RestDuration(
        id: "rest_duration_id_1",
        beginDate: DateTime.parse("2020-09-15"),
        createdDate: DateTime.parse("2020-09-15"),
        endDate: DateTime.parse("2020-09-25"),
      );
      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-14"),
        restDurations: [
          plannedRestDuration,
          RestDuration(
            id: "rest_duration_id_2",
            beginDate: DateTime.parse("2020-12-01"),
            createdDate: DateTime.parse("2020-09-15"),
            endDate: DateTime.parse("2020-12-05"),
          ),
        ],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: plannedRestDuration),
        "服用お休み最終日は次のお休み（12/1〜）の前日まで",
      );
    });

    test("終了済みの期間で今日が上限の場合は服用お休み最終日は昨日までの文言を返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-14"),
        restDurations: [finishedRestDuration],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: finishedRestDuration),
        "服用お休み最終日は昨日まで",
      );
    });

    test("後続の服用お休み期間の開始日が今日より後の場合は打ち切られないので服用お休み最終日は昨日までの文言を返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-14"),
        restDurations: [
          finishedRestDuration,
          RestDuration(
            id: "rest_duration_id_2",
            beginDate: DateTime.parse("2020-09-25"),
            createdDate: DateTime.parse("2020-09-15"),
          ),
        ],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: finishedRestDuration),
        "服用お休み最終日は昨日まで",
      );
    });

    test("終了済みの期間で最終服用日の翌日が今日より後の場合は今日が上限ではないので理由は無くnullを返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-20"),
        restDurations: [finishedRestDuration],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: finishedRestDuration),
        isNull,
      );
    });

    test("服用再開予定日がある服用お休み中で開始日の365日後が上限の場合は理由は無くnullを返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      final plannedRestDuration = RestDuration(
        id: "rest_duration_id_1",
        beginDate: DateTime.parse("2020-09-15"),
        createdDate: DateTime.parse("2020-09-15"),
        endDate: DateTime.parse("2020-09-25"),
      );
      final pillSheetGroup = pillSheetGroupWith(
        lastTakenDate: DateTime.parse("2020-09-14"),
        restDurations: [plannedRestDuration],
      );

      expect(
        pillSheetGroup.availableRestDurationLastPauseDateLimitText(
            restDuration: plannedRestDuration),
        isNull,
      );
    });
  });

  group("#availableRestDurationBeginDateHelpText", () {
    test("開始日に選べる最終日（最終服用日の翌日）までの文言を返す", () {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(DateTime.parse("2020-09-20"));

      const sheetType = PillSheetType.pillsheet_28_0;
      final pillSheetGroup = PillSheetGroup(
        pillSheetIDs: ["sheet_id"],
        pillSheets: [
          PillSheet.v1(
            id: firestoreIDGenerator(),
            groupIndex: 0,
            beginDate: DateTime.parse("2020-09-01"),
            lastTakenDate: DateTime.parse("2020-09-14"),
            createdAt: now(),
            typeInfo: PillSheetTypeInfo(
              dosingPeriod: sheetType.dosingPeriod,
              name: sheetType.fullName,
              totalCount: sheetType.totalCount,
              pillSheetTypeReferencePath: sheetType.rawPath,
            ),
          ),
        ],
        createdAt: now(),
        pillSheetAppearanceMode: PillSheetAppearanceMode.number,
      );

      // 曜日は端末のロケールで変わるため、日付の部分だけを固定して確認する
      expect(
        pillSheetGroup.availableRestDurationBeginDateHelpText(
          restDuration: RestDuration(
            id: "active_rest_duration_id",
            beginDate: DateTime.parse("2020-09-15"),
            endDate: null,
            createdDate: DateTime.parse("2020-09-15"),
          ),
        ),
        matches(r'^開始日は9/15\(.+\)まで$'),
      );
    });
  });

  group("#pillMarkFor", () {
    group("PillSheetTypeによる偽薬・休薬期間の判定", () {
      test("pillsheet_21の場合、dosingPeriod超過でPillMarkType.restを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-22"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"), // 21錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(21) + 1 = 22番目は休薬期間
        expect(
          pillMarkFor(pillNumberInPillSheet: 22, pillSheet: pillSheet),
          PillMarkType.rest,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 28, pillSheet: pillSheet),
          PillMarkType.rest,
        );
      });

      test("pillsheet_24_rest_4の場合、dosingPeriod超過でPillMarkType.restを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_24_rest_4;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-24"), // 24錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(24) + 1 = 25番目は休薬期間
        expect(
          pillMarkFor(pillNumberInPillSheet: 25, pillSheet: pillSheet),
          PillMarkType.rest,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 28, pillSheet: pillSheet),
          PillMarkType.rest,
        );
      });

      test("pillsheet_28_0の場合、dosingPeriod超過でPillMarkType.fakeを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-29"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"), // 28錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // pillsheet_28_0はdosingPeriod=28でtotalCount=28なので、すべて実薬
        // このケースはdosingPeriod超過にならない
        expect(
          pillMarkFor(pillNumberInPillSheet: 28, pillSheet: pillSheet),
          PillMarkType.done,
        );
      });

      test("pillsheet_28_7の場合、dosingPeriod超過でPillMarkType.fakeを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-22"));

        const sheetType = PillSheetType.pillsheet_28_7;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"), // 21錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(21) + 1 = 22番目は偽薬期間
        expect(
          pillMarkFor(pillNumberInPillSheet: 22, pillSheet: pillSheet),
          PillMarkType.fake,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 28, pillSheet: pillSheet),
          PillMarkType.fake,
        );
      });

      test("pillsheet_28_4の場合、dosingPeriod超過でPillMarkType.fakeを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-25"));

        const sheetType = PillSheetType.pillsheet_28_4;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-24"), // 24錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(24) + 1 = 25番目は偽薬期間
        expect(
          pillMarkFor(pillNumberInPillSheet: 25, pillSheet: pillSheet),
          PillMarkType.fake,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 28, pillSheet: pillSheet),
          PillMarkType.fake,
        );
      });
    });

    group("服用状態による判定", () {
      test("服用済みのピル番号はPillMarkType.doneを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        expect(
          pillMarkFor(pillNumberInPillSheet: 1, pillSheet: pillSheet),
          PillMarkType.done,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 3, pillSheet: pillSheet),
          PillMarkType.done,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 5, pillSheet: pillSheet),
          PillMarkType.done,
        );
      });

      test("未服用のピル番号はPillMarkType.normalを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        expect(
          pillMarkFor(pillNumberInPillSheet: 6, pillSheet: pillSheet),
          PillMarkType.normal,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 10, pillSheet: pillSheet),
          PillMarkType.normal,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 21, pillSheet: pillSheet),
          PillMarkType.normal,
        );
      });

      test("まだ1錠も服用していない場合、すべてPillMarkType.normalを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-01"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        expect(
          pillMarkFor(pillNumberInPillSheet: 1, pillSheet: pillSheet),
          PillMarkType.normal,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 10, pillSheet: pillSheet),
          PillMarkType.normal,
        );
        expect(
          pillMarkFor(pillNumberInPillSheet: 21, pillSheet: pillSheet),
          PillMarkType.normal,
        );
      });
    });

    group("境界値テスト", () {
      test("dosingPeriodぴったりのピル番号はPillMarkType.normalまたはdoneを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-21"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-20"), // 20錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(21)番目はまだ休薬ではない
        expect(
          pillMarkFor(pillNumberInPillSheet: 21, pillSheet: pillSheet),
          PillMarkType.normal,
        );
      });

      test("dosingPeriod+1のピル番号はPillMarkType.restまたはfakeを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-22"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-21"), // 21錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // dosingPeriod(21) + 1 = 22番目は休薬期間
        expect(
          pillMarkFor(pillNumberInPillSheet: 22, pillSheet: pillSheet),
          PillMarkType.rest,
        );
      });

      test("lastTakenPillNumber境界: 服用済み/未服用の境目", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        // 5番目は服用済み
        expect(
          pillMarkFor(pillNumberInPillSheet: 5, pillSheet: pillSheet),
          PillMarkType.done,
        );
        // 6番目は未服用
        expect(
          pillMarkFor(pillNumberInPillSheet: 6, pillSheet: pillSheet),
          PillMarkType.normal,
        );
      });
    });
  });

  group("#shouldPillMarkAnimation", () {
    group("服用お休み期間がアクティブな場合", () {
      test("RestDurationがアクティブな場合は常にfalseを返す", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-15"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-10"), // 10錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
          restDurations: [
            RestDuration(
              id: "rest_duration_id",
              beginDate: DateTime.parse("2020-09-11"),
              createdDate: DateTime.parse("2020-09-11"),
              endDate: null, // アクティブ（終了していない）
            ),
          ],
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // 服用お休み期間中はアニメーションしない
        for (int i = 1; i <= sheetType.totalCount; i++) {
          expect(
            shouldPillMarkAnimation(
              pillNumberInPillSheet: i,
              pillSheet: pillSheet,
              pillSheetGroup: pillSheetGroup,
            ),
            isFalse,
          );
        }
      });
    });

    group("activePillSheetがnullの場合", () {
      test("FormatExceptionをスローする", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        // ピルシートの期間外の日付
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-30"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"), // 全錠服用済み
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        expect(
          () => shouldPillMarkAnimation(
            pillNumberInPillSheet: 1,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          throwsA(isA<FormatException>()),
        );
      });
    });

    group("今日のピル番号が未服用の場合", () {
      test("今日のピル番号より前の未服用ピルはアニメーションする", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // 今日は10日目、5番目まで服用済み
        // 6〜10番目はアニメーション対象
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 6,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 10,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );

        // 服用済みはアニメーションしない
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 5,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isFalse,
        );

        // 未来のピルはアニメーションしない
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 11,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isFalse,
        );
      });

      test("今日のピルまで全て服用済みの場合はアニメーションしない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-10"), // 今日のピルまで服用済み
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        for (int i = 1; i <= sheetType.totalCount; i++) {
          expect(
            shouldPillMarkAnimation(
              pillNumberInPillSheet: i,
              pillSheet: pillSheet,
              pillSheetGroup: pillSheetGroup,
            ),
            isFalse,
          );
        }
      });
    });

    group("複数のピルシートがある場合", () {
      test("アクティブピルシートより前のピルシートのピルはアニメーションしない（服用済み）", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-10-05"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-28"), // 全錠服用済み
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: DateTime.parse("2020-10-03"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        // 1枚目は全て服用済みなのでアニメーションしない
        for (int i = 1; i <= sheetType.totalCount; i++) {
          expect(
            shouldPillMarkAnimation(
              pillNumberInPillSheet: i,
              pillSheet: pillSheet1,
              pillSheetGroup: pillSheetGroup,
            ),
            isFalse,
          );
        }

        // 2枚目の6番目以降はアニメーション対象
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 6,
            pillSheet: pillSheet2,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 7,
            pillSheet: pillSheet2,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );
      });

      test("アクティブピルシートより後のピルシートはアニメーションしない", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_28_0;
        final pillSheet1 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 0,
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheet2 = PillSheet.v1(
          id: firestoreIDGenerator(),
          groupIndex: 1,
          beginDate: DateTime.parse("2020-09-29"),
          lastTakenDate: null,
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id1", "sheet_id2"],
          pillSheets: [pillSheet1, pillSheet2],
          createdAt: now(),
        );

        // 2枚目はまだアクティブではないのでアニメーションしない
        for (int i = 1; i <= sheetType.totalCount; i++) {
          expect(
            shouldPillMarkAnimation(
              pillNumberInPillSheet: i,
              pillSheet: pillSheet2,
              pillSheetGroup: pillSheetGroup,
            ),
            isFalse,
          );
        }
      });
    });

    group("境界値テスト", () {
      test("lastTakenPillNumber境界: 服用済み直後のピルがアニメーション対象", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // 5番目は服用済み
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 5,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isFalse,
        );
        // 6番目はアニメーション対象
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 6,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );
      });

      test("todayPillNumber境界: 今日のピル番号まではアニメーション対象", () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(
          mockTodayRepository.now(),
        ).thenReturn(DateTime.parse("2020-09-10"));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse("2020-09-01"),
          lastTakenDate: DateTime.parse("2020-09-05"), // 5錠目まで服用
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );
        final pillSheetGroup = PillSheetGroup(
          pillSheetIDs: ["sheet_id"],
          pillSheets: [pillSheet],
          createdAt: now(),
        );

        // 今日は10日目
        // 10番目まではアニメーション対象
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 10,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isTrue,
        );
        // 11番目以降はアニメーション対象外
        expect(
          shouldPillMarkAnimation(
            pillNumberInPillSheet: 11,
            pillSheet: pillSheet,
            pillSheetGroup: pillSheetGroup,
          ),
          isFalse,
        );
      });
    });
  });

  group("#overlapsOtherRestDuration", () {
    /// [restDurations] を持つ v1 のピルシート 1 枚だけのピルシートグループを返す
    PillSheetGroup pillSheetGroup({required List<RestDuration> restDurations}) {
      return PillSheetGroup(
        pillSheetIDs: ["sheet_id1"],
        pillSheets: [
          PillSheet.v1(
            id: "sheet_id1",
            groupIndex: 0,
            beginDate: DateTime.parse("2026-10-13"),
            lastTakenDate: DateTime.parse("2026-10-25"),
            createdAt: DateTime.parse("2026-10-13"),
            typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
            restDurations: restDurations,
          ),
        ],
        createdAt: DateTime.parse("2026-10-13"),
      );
    }

    final finishedRestDuration = RestDuration(
      id: "finished_rest_duration_id",
      beginDate: DateTime.parse("2026-10-26"),
      endDate: DateTime.parse("2026-10-29"),
      createdDate: DateTime.parse("2026-10-26"),
    );

    test("終了日の無い期間が、終了済みの服用お休み期間の終了日より前に始まると重なる", () {
      expect(
        pillSheetGroup(restDurations: [finishedRestDuration])
            .overlapsOtherRestDuration(
          beginDate: DateTime.parse("2026-10-28"),
          endDate: null,
          excludingRestDuration: null,
        ),
        isTrue,
      );
    });

    test("終了日の無い期間が、終了済みの服用お休み期間の終了日と同じ日に始まると重ならない", () {
      expect(
        pillSheetGroup(restDurations: [finishedRestDuration])
            .overlapsOtherRestDuration(
          beginDate: DateTime.parse("2026-10-29"),
          endDate: null,
          excludingRestDuration: null,
        ),
        isFalse,
      );
    });

    test("終了日の無い服用お休み期間より前に始まり、その開始日と同じ日に終わる期間は重ならない", () {
      final activeRestDuration = RestDuration(
        id: "active_rest_duration_id",
        beginDate: DateTime.parse("2026-10-29"),
        endDate: null,
        createdDate: DateTime.parse("2026-10-29"),
      );
      expect(
        pillSheetGroup(restDurations: [activeRestDuration])
            .overlapsOtherRestDuration(
          beginDate: DateTime.parse("2026-10-26"),
          endDate: DateTime.parse("2026-10-29"),
          excludingRestDuration: null,
        ),
        isFalse,
      );
    });

    test("変更対象として除外した服用お休み期間とは重ならない", () {
      expect(
        pillSheetGroup(restDurations: [finishedRestDuration])
            .overlapsOtherRestDuration(
          beginDate: DateTime.parse("2026-10-26"),
          endDate: DateTime.parse("2026-10-30"),
          excludingRestDuration: finishedRestDuration,
        ),
        isFalse,
      );
    });

    test("開始日と終了日が同じ日 (0日) の服用お休み期間とは重ならない", () {
      final zeroDayRestDuration = RestDuration(
        id: "zero_day_rest_duration_id",
        beginDate: DateTime.parse("2026-10-27"),
        endDate: DateTime.parse("2026-10-27"),
        createdDate: DateTime.parse("2026-10-27"),
      );
      expect(
        pillSheetGroup(restDurations: [zeroDayRestDuration])
            .overlapsOtherRestDuration(
          beginDate: DateTime.parse("2026-10-26"),
          endDate: null,
          excludingRestDuration: null,
        ),
        isFalse,
      );
    });
  });

  group("#availableRestDurationBeginDateExcluding", () {
    final finishedRestDuration = RestDuration(
      id: "finished_rest_duration_id",
      beginDate: DateTime.parse("2026-10-26"),
      endDate: DateTime.parse("2026-10-29"),
      createdDate: DateTime.parse("2026-10-26"),
    );
    final laterFinishedRestDuration = RestDuration(
      id: "later_finished_rest_duration_id",
      beginDate: DateTime.parse("2026-11-10"),
      endDate: DateTime.parse("2026-11-12"),
      createdDate: DateTime.parse("2026-11-10"),
    );
    final adjacentFinishedRestDuration = RestDuration(
      id: "adjacent_finished_rest_duration_id",
      beginDate: DateTime.parse("2026-10-29"),
      endDate: DateTime.parse("2026-11-01"),
      createdDate: DateTime.parse("2026-10-29"),
    );

    /// 2026-10-13 開始で 10/25 まで服用済みの、[restDurations] を持つ pillsheet_28_0 のピルシート 1 枚のグループを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
    PillSheetGroup pillSheetGroup(
        {required bool isV2, required List<RestDuration> restDurations}) {
      final beginDate = DateTime.parse("2026-10-13");
      final lastTakenDate = DateTime.parse("2026-10-25");
      return PillSheetGroup(
        pillSheetIDs: ["sheet_id1"],
        pillSheets: [
          if (isV2)
            PillSheet.v2(
              id: "sheet_id1",
              groupIndex: 0,
              beginDate: beginDate,
              createdAt: beginDate,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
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
              id: "sheet_id1",
              groupIndex: 0,
              beginDate: beginDate,
              lastTakenDate: lastTakenDate,
              createdAt: beginDate,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              restDurations: restDurations,
            ),
        ],
        createdAt: beginDate,
      );
    }

    for (final isV2 in [false, true]) {
      group(isV2 ? "v2" : "v1", () {
        test("変更対象の終了済みの服用お休みを除外すると、その終了日ではなくlastTakenDateの翌日を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-10-30"));

          expect(
            pillSheetGroup(isV2: isV2, restDurations: [finishedRestDuration])
                .availableRestDurationBeginDateExcluding(
                    excludingRestDuration: finishedRestDuration),
            DateTime.parse("2026-10-26"),
          );
        });

        test("変更対象より前に間に服用記録の無い日がある後続の終了済みの服用お休みがあっても、その終了日までは進めない", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-11-13"));

          expect(
            pillSheetGroup(isV2: isV2, restDurations: [
              finishedRestDuration,
              laterFinishedRestDuration
            ]).availableRestDurationBeginDateExcluding(
                excludingRestDuration: finishedRestDuration),
            DateTime.parse("2026-10-26"),
          );
        });

        test("最後の服用日の翌日を含む服用お休みの終了日と次の服用お休みの開始日が同じ日なら、次の服用お休みの終了日まで進める", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-11-13"));

          expect(
            pillSheetGroup(isV2: isV2, restDurations: [
              finishedRestDuration,
              adjacentFinishedRestDuration,
              laterFinishedRestDuration
            ]).availableRestDurationBeginDateExcluding(
                excludingRestDuration: laterFinishedRestDuration),
            DateTime.parse("2026-11-01"),
          );
        });
      });
    }
  });

  group("#availableRestDurationBeginDate 複数の終了済みの服用お休み", () {
    final finishedRestDuration = RestDuration(
      id: "finished_rest_duration_id",
      beginDate: DateTime.parse("2026-10-26"),
      endDate: DateTime.parse("2026-10-29"),
      createdDate: DateTime.parse("2026-10-26"),
    );
    final laterFinishedRestDuration = RestDuration(
      id: "later_finished_rest_duration_id",
      beginDate: DateTime.parse("2026-11-10"),
      endDate: DateTime.parse("2026-11-12"),
      createdDate: DateTime.parse("2026-11-10"),
    );

    /// 2026-10-13 開始で 10/25 まで服用済みの、2 つの終了済みの服用お休みを持つ pillsheet_28_0 のピルシート 1 枚のグループを返す。[isV2] が true なら PillSheet.v2 (2錠飲み) で作る
    PillSheetGroup pillSheetGroup({required bool isV2}) {
      final beginDate = DateTime.parse("2026-10-13");
      final lastTakenDate = DateTime.parse("2026-10-25");
      return PillSheetGroup(
        pillSheetIDs: ["sheet_id1"],
        pillSheets: [
          if (isV2)
            PillSheet.v2(
              id: "sheet_id1",
              groupIndex: 0,
              beginDate: beginDate,
              createdAt: beginDate,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              restDurations: [finishedRestDuration, laterFinishedRestDuration],
              pills: Pill.testGenerateAndIterateTo(
                pillSheetType: PillSheetType.pillsheet_28_0,
                fromDate: beginDate,
                lastTakenDate: lastTakenDate,
                pillTakenCount: 2,
              ),
            )
          else
            PillSheet.v1(
              id: "sheet_id1",
              groupIndex: 0,
              beginDate: beginDate,
              lastTakenDate: lastTakenDate,
              createdAt: beginDate,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              restDurations: [finishedRestDuration, laterFinishedRestDuration],
            ),
        ],
        createdAt: beginDate,
      );
    }

    for (final isV2 in [false, true]) {
      group(isV2 ? "v2" : "v1", () {
        test("終了日の無い服用お休みを追加しても後続の服用お休みと重ならないように、最も遅い終了日を返す", () {
          final mockTodayRepository = MockTodayService();
          todayRepository = mockTodayRepository;
          when(mockTodayRepository.now())
              .thenReturn(DateTime.parse("2026-11-13"));

          final group = pillSheetGroup(isV2: isV2);
          expect(group.availableRestDurationBeginDate,
              DateTime.parse("2026-11-12"));
          expect(
            group.overlapsOtherRestDuration(
                beginDate: group.availableRestDurationBeginDate,
                endDate: null,
                excludingRestDuration: null),
            isFalse,
          );
        });
      });
    }
  });

  group("#firstCyclicSequentialPillNumber", () {
    test("表示番号の設定が無い時は 1", () {
      expect(firstCyclicSequentialPillNumber(displayNumberSetting: null), 1);
    });
    test("始まりの番号が無い設定の時は 1", () {
      expect(
        firstCyclicSequentialPillNumber(
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(endPillNumber: 7)),
        1,
      );
    });
    test("始まりの番号が 10 の時は 10", () {
      expect(
        firstCyclicSequentialPillNumber(
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10)),
        10,
      );
    });
  });

  group("#nextCyclicSequentialPillNumber", () {
    test("表示番号の設定が無い時は 28 の次が 29 になり、1 に戻らない", () {
      expect(
          nextCyclicSequentialPillNumber(
              previousPillNumber: 28, displayNumberSetting: null),
          29);
    });
    test("終わりの番号が無い設定の時は 1 に戻らない", () {
      expect(
        nextCyclicSequentialPillNumber(
            previousPillNumber: 37,
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10)),
        38,
      );
    });
    test("終わりの番号 28 の 1 つ前の 27 の次は 28", () {
      expect(
        nextCyclicSequentialPillNumber(
            previousPillNumber: 27,
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(endPillNumber: 28)),
        28,
      );
    });
    test("終わりの番号 28 の次は 1 に戻る", () {
      expect(
        nextCyclicSequentialPillNumber(
            previousPillNumber: 28,
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(endPillNumber: 28)),
        1,
      );
    });
  });
}
