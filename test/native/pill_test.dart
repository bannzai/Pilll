import 'dart:async';
import 'dart:io';

import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/native/pill.dart';
import 'package:pilll/provider/take_pill.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helper/fake.dart';

import '../helper/mock.mocks.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('#shouldSkipQuickRecord', () {
    group('PillSheetV1 (1錠飲み)', () {
      test('今日のピルを飲んでいない場合はfalse', () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-01-15'));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse('2024-01-10'),
          lastTakenDate: DateTime.parse('2024-01-14'),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        expect(shouldSkipQuickRecord(pillSheet), false);
      });

      test('今日のピルを飲んでいる場合はtrue', () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-01-15'));

        const sheetType = PillSheetType.pillsheet_21;
        final pillSheet = PillSheet.v1(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse('2024-01-10'),
          lastTakenDate: DateTime.parse('2024-01-15'),
          createdAt: now(),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        );

        expect(shouldSkipQuickRecord(pillSheet), true);
      });
    });

    group('PillSheetV2 (2錠飲み)', () {
      test('今日のピルを1錠も飲んでいない場合はfalse', () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-01-15'));

        const sheetType = PillSheetType.pillsheet_28_7;
        final pillSheet = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse('2024-01-10'),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: List.generate(sheetType.totalCount, (index) {
            return Pill(
              takenCount: 2,
              index: index,
              createdDateTime: now(),
              updatedDateTime: now(),
              pillTakens: [],
            );
          }),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        ) as PillSheetV2;

        expect(shouldSkipQuickRecord(pillSheet), false);
      });

      test('今日のピルを1錠だけ飲んでいる場合はfalse（バグ修正のコアケース）', () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-01-15'));

        const sheetType = PillSheetType.pillsheet_28_7;
        // 今日は6番目のピル（index=5）
        final pillSheet = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse('2024-01-10'),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: List.generate(sheetType.totalCount, (index) {
            if (index == 5) {
              // 今日のピル（1錠目だけ服用）
              return Pill(
                takenCount: 2,
                index: index,
                createdDateTime: now(),
                updatedDateTime: now(),
                pillTakens: [
                  PillTaken(
                    recordedTakenDateTime: DateTime.parse('2024-01-15'),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                ],
              );
            } else if (index < 5) {
              // 過去のピル（2錠とも服用完了）
              return Pill(
                takenCount: 2,
                index: index,
                createdDateTime: now(),
                updatedDateTime: now(),
                pillTakens: [
                  PillTaken(
                    recordedTakenDateTime:
                        DateTime.parse('2024-01-10').add(Duration(days: index)),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                  PillTaken(
                    recordedTakenDateTime:
                        DateTime.parse('2024-01-10').add(Duration(days: index)),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                ],
              );
            }
            return Pill(
              takenCount: 2,
              index: index,
              createdDateTime: now(),
              updatedDateTime: now(),
              pillTakens: [],
            );
          }),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        ) as PillSheetV2;

        // 1錠目服用後は2錠目を飲めるべき（falseを返す）
        expect(shouldSkipQuickRecord(pillSheet), false);
      });

      test('今日のピルを2錠とも飲んでいる場合はtrue', () {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-01-15'));

        const sheetType = PillSheetType.pillsheet_28_7;
        // 今日は6番目のピル（index=5）
        final pillSheet = PillSheet.v2(
          id: firestoreIDGenerator(),
          beginDate: DateTime.parse('2024-01-10'),
          createdAt: now(),
          groupIndex: 0,
          restDurations: [],
          pills: List.generate(sheetType.totalCount, (index) {
            if (index == 5) {
              // 今日のピル（2錠とも服用完了）
              return Pill(
                takenCount: 2,
                index: index,
                createdDateTime: now(),
                updatedDateTime: now(),
                pillTakens: [
                  PillTaken(
                    recordedTakenDateTime: DateTime.parse('2024-01-15'),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                  PillTaken(
                    recordedTakenDateTime: DateTime.parse('2024-01-15'),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                ],
              );
            } else if (index < 5) {
              // 過去のピル（2錠とも服用完了）
              return Pill(
                takenCount: 2,
                index: index,
                createdDateTime: now(),
                updatedDateTime: now(),
                pillTakens: [
                  PillTaken(
                    recordedTakenDateTime:
                        DateTime.parse('2024-01-10').add(Duration(days: index)),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                  PillTaken(
                    recordedTakenDateTime:
                        DateTime.parse('2024-01-10').add(Duration(days: index)),
                    createdDateTime: now(),
                    updatedDateTime: now(),
                  ),
                ],
              );
            }
            return Pill(
              takenCount: 2,
              index: index,
              createdDateTime: now(),
              updatedDateTime: now(),
              pillTakens: [],
            );
          }),
          typeInfo: PillSheetTypeInfo(
            dosingPeriod: sheetType.dosingPeriod,
            name: sheetType.fullName,
            totalCount: sheetType.totalCount,
            pillSheetTypeReferencePath: sheetType.rawPath,
          ),
        ) as PillSheetV2;

        expect(shouldSkipQuickRecord(pillSheet), true);
      });
    });
  });

  group('#recordPillFromAppIntent', () {
    // 今日 (2024-01-15) は 2024-01-10 に始めたシートの 6 番目
    final mockNow = DateTime.parse('2024-01-15T09:00:00');
    final beginDate = DateTime.parse('2024-01-10');
    final typeInfo = PillSheetTypeInfo(
      dosingPeriod: PillSheetType.pillsheet_28_7.dosingPeriod,
      name: PillSheetType.pillsheet_28_7.fullName,
      totalCount: PillSheetType.pillsheet_28_7.totalCount,
      pillSheetTypeReferencePath: PillSheetType.pillsheet_28_7.rawPath,
    );
    // quick record がバッジを消す時に呼ぶ plugin の MethodChannel
    const appBadgePlusChannel = MethodChannel('app_badge_plus');

    setUp(() {
      final mockTodayRepository = MockTodayService();
      todayRepository = mockTodayRepository;
      when(mockTodayRepository.now()).thenReturn(mockNow);
      analytics = FakeAnalytics();
      errorLogger = FakeErrorLogger();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(appBadgePlusChannel, (call) async => null);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(appBadgePlusChannel, null);
    });

    PillSheetGroup v1PillSheetGroup({required DateTime? lastTakenDate}) {
      return PillSheetGroup(
        id: 'group_id',
        pillSheetIDs: ['pill_sheet_id'],
        pillSheets: [
          PillSheet.v1(
            id: 'pill_sheet_id',
            beginDate: beginDate,
            lastTakenDate: lastTakenDate,
            createdAt: mockNow,
            typeInfo: typeInfo,
          ),
        ],
        createdAt: mockNow,
      );
    }

    // 1 日 2 回服用するシート。昨日までの分は 2 回とも記録済みで、今日の分は todayTakenCount 回だけ記録済み
    PillSheetGroup v2PillSheetGroup({required int todayTakenCount}) {
      return PillSheetGroup(
        id: 'group_id',
        pillSheetIDs: ['pill_sheet_id'],
        pillSheets: [
          PillSheet.v2(
            id: 'pill_sheet_id',
            beginDate: beginDate,
            createdAt: mockNow,
            groupIndex: 0,
            restDurations: [],
            typeInfo: typeInfo,
            pills: List.generate(typeInfo.totalCount, (index) {
              return Pill(
                takenCount: 2,
                index: index,
                createdDateTime: mockNow,
                updatedDateTime: mockNow,
                pillTakens: List.generate(
                  index < 5
                      ? 2
                      : index == 5
                          ? todayTakenCount
                          : 0,
                  (_) => PillTaken(
                    recordedTakenDateTime: beginDate.add(Duration(days: index)),
                    createdDateTime: mockNow,
                    updatedDateTime: mockNow,
                  ),
                ),
              );
            }),
          ),
        ],
        createdAt: mockNow,
      );
    }

    // Firestore へ書き込む batch だけを Mock にした実物の TakePill。書き込みの有無は batch.commit で確かめる
    (TakePill, MockWriteBatch) takePillWithMockBatch() {
      final batchFactory = MockBatchFactory();
      final batch = MockWriteBatch();
      when(batchFactory.batch()).thenReturn(batch);
      final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
      when(batchSetPillSheetGroup(any, any)).thenAnswer(
        (invocation) => invocation.positionalArguments[1] as PillSheetGroup,
      );
      final batchSetPillSheetModifiedHistory =
          MockBatchSetPillSheetModifiedHistory();
      when(batchSetPillSheetModifiedHistory(any, any)).thenReturn(null);
      return (
        TakePill(
          batchFactory: batchFactory,
          batchSetPillSheetModifiedHistory: batchSetPillSheetModifiedHistory,
          batchSetPillSheetGroup: batchSetPillSheetGroup,
        ),
        batch,
      );
    }

    // recordPillFromAppIntent を呼び、結果と、記録後の更新 (syncAfterRecord) に渡った PillSheetGroup を返す
    Future<(AppIntentRecordPillResult, List<PillSheetGroup>)> record({
      required User? user,
      required CustomerInfo customerInfo,
      required PillSheetGroup? pillSheetGroup,
      required TakePill takePill,
    }) async {
      final syncedPillSheetGroups = <PillSheetGroup>[];
      return (
        await recordPillFromAppIntent(
          fetchUser: () async => user,
          fetchCustomerInfo: () async => customerInfo,
          fetchPillSheetGroup: () async => pillSheetGroup,
          takePill: takePill,
          takePillTimeout: const Duration(seconds: 5),
          syncAfterRecord: (pillSheetGroup) async =>
              syncedPillSheetGroups.add(pillSheetGroup),
        ),
        syncedPillSheetGroups,
      );
    }

    group('プレミアムとトライアルの判定', () {
      test(
          'Promotional Entitlement が無い既存ユーザーが users のトライアルの期限内なら、トライアル中なので記録する',
          () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: User(trialDeadlineDate: mockNow.add(const Duration(days: 1))),
          customerInfo: freeCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        verify(batch.commit()).called(1);
      });

      test('プレミアムでもトライアル中でもない場合は記録せず notPremiumOrTrial を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: freeCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.notPremiumOrTrial);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });

      test('トライアルの期限ちょうどの時刻は、トライアル中ではないので記録しない', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: trialCustomerInfo(trialDeadlineDate: mockNow),
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.notPremiumOrTrial);
        verifyNever(batch.commit());
      });

      test('トライアルの期限の 1 秒前は、トライアル中なので記録する', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: trialCustomerInfo(
            trialDeadlineDate: mockNow.add(const Duration(seconds: 1)),
          ),
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        expect(
          syncedPillSheetGroups.single.activePillSheet?.lastTakenDate,
          mockNow,
        );
        verify(batch.commit()).called(1);
      });

      test('トライアルの期限を過ぎていてもプレミアムなら記録する', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: User(
            trialDeadlineDate: mockNow.subtract(const Duration(days: 1)),
          ),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        verify(batch.commit()).called(1);
      });
    });

    group('v1', () {
      test(
          '今日の分が未服用の場合は、今の時刻を最後の服用日時にして recorded を返し、記録後の PillSheetGroup で更新する',
          () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        expect(
          syncedPillSheetGroups.single.activePillSheet?.lastTakenDate,
          mockNow,
        );
        verify(batch.commit()).called(1);
      });

      test('まだ 1 度も服用していないシートでも記録する', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(lastTakenDate: null),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        expect(
          syncedPillSheetGroups.single.activePillSheet?.lastTakenDate,
          mockNow,
        );
        verify(batch.commit()).called(1);
      });

      test('今日の分が服用済みの場合は記録も更新もせず alreadyTaken を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-15'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.alreadyTaken);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });
    });

    group('v2', () {
      test('今日の分を 1 回も記録していない場合は 1 回分だけ記録し、今日の分は服用済みにならない', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v2PillSheetGroup(todayTakenCount: 0),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        final resultPillSheet =
            syncedPillSheetGroups.single.activePillSheet as PillSheetV2;
        expect(resultPillSheet.pills[5].pillTakens.length, 1);
        expect(resultPillSheet.todayPillAllTaken, false);
        verify(batch.commit()).called(1);
      });

      test('今日の分を 1 回だけ記録している場合は残りの 1 回を記録し、今日の分が服用済みになる', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v2PillSheetGroup(todayTakenCount: 1),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        final resultPillSheet =
            syncedPillSheetGroups.single.activePillSheet as PillSheetV2;
        expect(resultPillSheet.pills[5].pillTakens.length, 2);
        expect(resultPillSheet.todayPillAllTaken, true);
        verify(batch.commit()).called(1);
      });

      test('今日の分を 2 回とも記録している場合は記録せず alreadyTaken を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v2PillSheetGroup(todayTakenCount: 2),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.alreadyTaken);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });
    });

    group('記録する先が無い', () {
      test('user が無い場合は記録せず notSignedIn を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: null,
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.notSignedIn);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });

      test('ピルシートグループが無い場合は noActivePillSheet を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: null,
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.noActivePillSheet);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });

      test('シートの最終日 (28 番目) の翌日は有効なピルシートが無いので noActivePillSheet を返す', () async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-02-07T09:00:00'));
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-02-06'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.noActivePillSheet);
        verifyNever(batch.commit());
      });

      test('シートの最終日 (28 番目) で未服用の場合は記録する', () async {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now())
            .thenReturn(DateTime.parse('2024-02-06T09:00:00'));
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-02-05'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        verify(batch.commit()).called(1);
      });
    });

    group('服用お休み', () {
      // 今日の分が未服用の v1 のシートに、服用お休みを 1 つ持たせる
      PillSheetGroup v1PillSheetGroupWithRestDuration({
        required DateTime restDurationBeginDate,
        required DateTime? restDurationEndDate,
      }) {
        final pillSheetGroup = v1PillSheetGroup(
          lastTakenDate: DateTime.parse('2024-01-14'),
        );
        return pillSheetGroup.copyWith(
          pillSheets: [
            pillSheetGroup.pillSheets.single.copyWith(
              restDurations: [
                RestDuration(
                  id: 'rest_duration_id',
                  beginDate: restDurationBeginDate,
                  endDate: restDurationEndDate,
                  createdDate: restDurationBeginDate,
                ),
              ],
            ),
          ],
        );
      }

      test('今日から終了日の無い服用お休み中の場合は記録も更新もせず restDuration を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroupWithRestDuration(
            restDurationBeginDate: DateTime.parse('2024-01-15'),
            restDurationEndDate: null,
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.restDuration);
        expect(syncedPillSheetGroups, isEmpty);
        verifyNever(batch.commit());
      });

      test('服用お休みの終了日が明日の場合は、今日はお休み中なので記録しない', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroupWithRestDuration(
            restDurationBeginDate: DateTime.parse('2024-01-13'),
            restDurationEndDate: DateTime.parse('2024-01-16'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.restDuration);
        verifyNever(batch.commit());
      });

      test('服用お休みの終了日が今日の場合は、お休みが終わっているので記録する', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroupWithRestDuration(
            restDurationBeginDate: DateTime.parse('2024-01-13'),
            restDurationEndDate: DateTime.parse('2024-01-15'),
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        verify(batch.commit()).called(1);
      });

      test('服用お休みの開始日が明日の場合は、まだお休み中ではないので記録する', () async {
        final (takePill, batch) = takePillWithMockBatch();

        final (result, _) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroupWithRestDuration(
            restDurationBeginDate: DateTime.parse('2024-01-16'),
            restDurationEndDate: null,
          ),
          takePill: takePill,
        );

        expect(result, AppIntentRecordPillResult.recorded);
        verify(batch.commit()).called(1);
      });
    });

    group('失敗', () {
      // 引数を問わず同じ応答を返す TakePill
      MockTakePill takePillAnswering(
        Future<PillSheetGroup?> Function() answer,
      ) {
        final takePill = MockTakePill();
        when(
          takePill(
            takenDate: anyNamed('takenDate'),
            pillSheetGroup: anyNamed('pillSheetGroup'),
            activePillSheet: anyNamed('activePillSheet'),
            isQuickRecord: anyNamed('isQuickRecord'),
          ),
        ).thenAnswer((_) => answer());
        return takePill;
      }

      test('TakePill が記録せずに null を返した場合は更新せず failed を返す', () async {
        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePillAnswering(() async => null),
        );

        expect(result, AppIntentRecordPillResult.failed);
        expect(syncedPillSheetGroups, isEmpty);
      });

      test('TakePill が例外を投げた場合は例外を外に出さず、更新せず failed を返す', () async {
        final (result, syncedPillSheetGroups) = await record(
          user: const User(),
          customerInfo: premiumCustomerInfo,
          pillSheetGroup: v1PillSheetGroup(
            lastTakenDate: DateTime.parse('2024-01-14'),
          ),
          takePill: takePillAnswering(() async => throw Exception('commit')),
        );

        expect(result, AppIntentRecordPillResult.failed);
        expect(syncedPillSheetGroups, isEmpty);
      });

      test('TakePill が待ち時間の上限の内に終わらない場合は、更新せず pendingSync を返す', () async {
        final syncedPillSheetGroups = <PillSheetGroup>[];

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            // オフラインの Firestore の書き込みと同じく、終わらない TakePill
            takePill: takePillAnswering(
              () => Completer<PillSheetGroup?>().future,
            ),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (pillSheetGroup) async =>
                syncedPillSheetGroups.add(pillSheetGroup),
          ),
          AppIntentRecordPillResult.pendingSync,
        );
        expect(syncedPillSheetGroups, isEmpty);
      });

      test('pendingSync を返した後に TakePill が失敗した場合は、その例外を errorLogger に記録する',
          () async {
        final mockErrorLogger = MockErrorLogger();
        errorLogger = mockErrorLogger;
        final takingPillSheetGroup = Completer<PillSheetGroup?>();
        final exception = Exception('commit');

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePillAnswering(() => takingPillSheetGroup.future),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (_) async {},
          ),
          AppIntentRecordPillResult.pendingSync,
        );
        verifyNever(mockErrorLogger.recordError(any, any));

        takingPillSheetGroup.completeError(exception, StackTrace.empty);
        await pumpEventQueue();

        verify(mockErrorLogger.recordError(exception, StackTrace.empty))
            .called(1);
      });

      test('pendingSync を返した後に TakePill が失敗した場合は、記録後の更新を呼ばない', () async {
        final syncedPillSheetGroups = <PillSheetGroup>[];
        final takingPillSheetGroup = Completer<PillSheetGroup?>();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePillAnswering(() => takingPillSheetGroup.future),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (pillSheetGroup) async =>
                syncedPillSheetGroups.add(pillSheetGroup),
          ),
          AppIntentRecordPillResult.pendingSync,
        );

        takingPillSheetGroup.completeError(
          Exception('commit'),
          StackTrace.empty,
        );
        await pumpEventQueue();

        expect(syncedPillSheetGroups, isEmpty);
      });

      test(
          'pendingSync を返した後に TakePill が記録を終えた場合は、記録後の PillSheetGroup で記録後の更新を呼ぶ',
          () async {
        final syncedPillSheetGroups = <PillSheetGroup>[];
        final takingPillSheetGroup = Completer<PillSheetGroup?>();
        final recordedPillSheetGroup = v1PillSheetGroup(
          lastTakenDate: DateTime.parse('2024-01-15'),
        );

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePillAnswering(() => takingPillSheetGroup.future),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (pillSheetGroup) async =>
                syncedPillSheetGroups.add(pillSheetGroup),
          ),
          AppIntentRecordPillResult.pendingSync,
        );
        expect(syncedPillSheetGroups, isEmpty);

        takingPillSheetGroup.complete(recordedPillSheetGroup);
        await pumpEventQueue();

        expect(syncedPillSheetGroups, [recordedPillSheetGroup]);
      });

      test('pendingSync を返した後に TakePill が記録せずに null を返した場合は、記録後の更新を呼ばない',
          () async {
        final syncedPillSheetGroups = <PillSheetGroup>[];
        final takingPillSheetGroup = Completer<PillSheetGroup?>();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePillAnswering(() => takingPillSheetGroup.future),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (pillSheetGroup) async =>
                syncedPillSheetGroups.add(pillSheetGroup),
          ),
          AppIntentRecordPillResult.pendingSync,
        );

        takingPillSheetGroup.complete(null);
        await pumpEventQueue();

        expect(syncedPillSheetGroups, isEmpty);
      });

      test('pendingSync を返した後の記録後の更新が例外を投げた場合は、その例外を errorLogger に記録する',
          () async {
        final mockErrorLogger = MockErrorLogger();
        errorLogger = mockErrorLogger;
        final takingPillSheetGroup = Completer<PillSheetGroup?>();
        final exception = Exception('sync');

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePillAnswering(() => takingPillSheetGroup.future),
            takePillTimeout: const Duration(milliseconds: 10),
            syncAfterRecord: (_) => Future.error(exception, StackTrace.empty),
          ),
          AppIntentRecordPillResult.pendingSync,
        );

        takingPillSheetGroup.complete(
          v1PillSheetGroup(lastTakenDate: DateTime.parse('2024-01-15')),
        );
        await pumpEventQueue();

        verify(mockErrorLogger.recordError(exception, StackTrace.empty))
            .called(1);
      });

      test('user の取得が例外を投げた場合は記録せず failed を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => throw Exception('user'),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePill,
            takePillTimeout: const Duration(seconds: 5),
            syncAfterRecord: (_) async {},
          ),
          AppIntentRecordPillResult.failed,
        );
        verifyNever(batch.commit());
      });

      test(
          'user の取得が TimeoutException を投げた場合は、何も書き込んでいないので pendingSync ではなく failed を返す',
          () async {
        final (takePill, batch) = takePillWithMockBatch();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => throw TimeoutException('user'),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePill,
            takePillTimeout: const Duration(seconds: 5),
            syncAfterRecord: (_) async {},
          ),
          AppIntentRecordPillResult.failed,
        );
        verifyNever(batch.commit());
      });

      test('CustomerInfo の取得が例外を投げた場合は、課金していない状態を作らずに記録せず failed を返す',
          () async {
        final (takePill, batch) = takePillWithMockBatch();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => throw Exception('customer info'),
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePill,
            takePillTimeout: const Duration(seconds: 5),
            syncAfterRecord: (_) async {},
          ),
          AppIntentRecordPillResult.failed,
        );
        verifyNever(batch.commit());
      });

      test('ピルシートグループの取得が例外を投げた場合は記録せず failed を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => throw Exception('pillSheetGroup'),
            takePill: takePill,
            takePillTimeout: const Duration(seconds: 5),
            syncAfterRecord: (_) async {},
          ),
          AppIntentRecordPillResult.failed,
        );
        verifyNever(batch.commit());
      });

      test('記録後の更新が例外を投げても、記録は済んでいるので recorded を返す', () async {
        final (takePill, batch) = takePillWithMockBatch();

        expect(
          await recordPillFromAppIntent(
            fetchUser: () async => const User(),
            fetchCustomerInfo: () async => premiumCustomerInfo,
            fetchPillSheetGroup: () async => v1PillSheetGroup(
              lastTakenDate: DateTime.parse('2024-01-14'),
            ),
            takePill: takePill,
            takePillTimeout: const Duration(seconds: 5),
            syncAfterRecord: (_) async => throw Exception('sync'),
          ),
          AppIntentRecordPillResult.recorded,
        );
        verify(batch.commit()).called(1);
      });
    });
  });

  group('#AppIntentRecordPillResult', () {
    test(
        'name の一覧が iOS 側 (ios/Runner/RecordPillIntent.swift) の RecordPillIntentResult の case と一致する',
        () {
      // Dart が返した name を iOS 側が rawValue として読むため、片方だけ増やす・改名すると返答が「失敗」になる
      expect(
        RegExp(r'case (\w+)')
            .allMatches(
              RegExp(r'enum RecordPillIntentResult: String \{([^}]*)\}')
                  .firstMatch(
                    File('ios/Runner/RecordPillIntent.swift')
                        .readAsStringSync(),
                  )!
                  .group(1)!,
            )
            .map((match) => match.group(1))
            .toSet(),
        AppIntentRecordPillResult.values.map((value) => value.name).toSet(),
      );
    });
  });
}
