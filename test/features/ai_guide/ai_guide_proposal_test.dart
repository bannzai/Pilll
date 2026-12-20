import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/ai_guide/ai_guide_proposal.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../helper/mock.mocks.dart';

/// 1 枚目が 28 錠・2 枚目が 24 錠のピルシートグループ。1 枚目は 2020-09-01 に始まり [lastTakenDate] まで服用済み。
/// [restDurations] は 1 枚目の服用お休み
PillSheetGroup buildPillSheetGroup({
  required PillSheetAppearanceMode pillSheetAppearanceMode,
  required DateTime? lastTakenDate,
  required List<RestDuration> restDurations,
}) {
  return PillSheetGroup(
    id: 'group_id',
    pillSheetIDs: ['pill_sheet_id_1', 'pill_sheet_id_2'],
    pillSheets: [
      PillSheet.v1(
        id: 'pill_sheet_id_1',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: DateTime.parse('2020-09-01'),
        lastTakenDate: lastTakenDate,
        createdAt: DateTime.parse('2020-09-01'),
        restDurations: restDurations,
      ),
      PillSheet.v1(
        id: 'pill_sheet_id_2',
        groupIndex: 1,
        typeInfo: PillSheetType.pillsheet_24_0.typeInfo,
        beginDate: DateTime.parse('2020-09-29'),
        lastTakenDate: null,
        createdAt: DateTime.parse('2020-09-01'),
      ),
    ],
    createdAt: DateTime.parse('2020-09-01'),
    pillSheetAppearanceMode: pillSheetAppearanceMode,
  );
}

/// [answer] を、2020-09-18 まで服用済みで服用お休みの無い [buildPillSheetGroup] に当てはめた結果
AIGuideProposal proposal({
  required Map<String, dynamic> answer,
  required PillSheetAppearanceMode pillSheetAppearanceMode,
}) {
  final pillSheetGroup = buildPillSheetGroup(
    pillSheetAppearanceMode: pillSheetAppearanceMode,
    lastTakenDate: DateTime.parse('2020-09-18'),
    restDurations: [],
  );
  return aiGuideProposal(
    answer: answer,
    pillSheetGroup: pillSheetGroup,
    activePillSheet: pillSheetGroup.pillSheets[0],
  );
}

void main() {
  setUp(() {
    final mockTodayRepository = MockTodayService();
    todayRepository = mockTodayRepository;
    when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-19'));
  });

  group('#aiGuideProposal', () {
    group('今日飲むピル番号の変更 (番号の表示)', () {
      /// 番号の表示のピルシートグループに、今日飲むピル番号の変更の答えを当てはめた結果。null の値は答えのキーごと省く
      AIGuideProposal changeTodayPillNumber({
        required Object? pillSheetNumber,
        required Object? pillNumberInPillSheet,
      }) =>
          proposal(
            answer: {
              'operation': 'changeTodayPillNumber',
              if (pillSheetNumber != null) 'pillSheetNumber': pillSheetNumber,
              if (pillNumberInPillSheet != null)
                'pillNumberInPillSheet': pillNumberInPillSheet,
            },
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

      test('何枚目かが無い時は、今のピルシートの番号として読む', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: null,
          pillNumberInPillSheet: 15,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 15);
      });
      test('今のピルシートの最初の番号 1 は選べる', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: 1,
            ) as AIGuideProposalChangeTodayPillNumber)
                .pillNumberInPillSheet,
            1);
      });
      test('番号 0 は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: 0,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('今のピルシートの最後の番号 28 は選べる', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: null,
          pillNumberInPillSheet: 28,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 28);
      });
      test('今のピルシートの錠数を超える 29 は、次のピルシートに繰り越さず存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: 29,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('2 枚目の最後の番号 24 は選べる', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: 2,
          pillNumberInPillSheet: 24,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 24);
      });
      test('2 枚目の錠数を超える 25 は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: 2,
              pillNumberInPillSheet: 25,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('ピルシートの枚数を超える 3 枚目は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: 3,
              pillNumberInPillSheet: 1,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('0 枚目は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: 0,
              pillNumberInPillSheet: 1,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('番号が無い時は読み取れなかったとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('番号が整数でない時は読み取れなかったとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: '15',
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('何枚目かが整数でない時は読み取れなかったとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: '2',
              pillNumberInPillSheet: 3,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
    });

    group('今日飲むピル番号の変更 (連番の表示)', () {
      /// 連番の表示のピルシートグループに、今日飲むピル番号の変更の答えを当てはめた結果。pillSheetNumber が null の時は答えのキーごと省く
      AIGuideProposal changeTodayPillNumber({
        required int? pillSheetNumber,
        required int pillNumberInPillSheet,
      }) =>
          proposal(
            answer: {
              'operation': 'changeTodayPillNumber',
              if (pillSheetNumber != null) 'pillSheetNumber': pillSheetNumber,
              'pillNumberInPillSheet': pillNumberInPillSheet,
            },
            pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          );

      test('1 枚目の最後の連番 28 は、1 枚目の 28 番になる', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: null,
          pillNumberInPillSheet: 28,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 28);
      });
      test('1 枚目の錠数を超える連番 29 は、2 枚目の 1 番になる', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: null,
          pillNumberInPillSheet: 29,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 1);
      });
      test('最後の連番 52 は、2 枚目の 24 番になる', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: null,
          pillNumberInPillSheet: 52,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 24);
      });
      test('全ピルシートの錠数を超える連番 53 は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: 53,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('連番 0 は存在しないピルとして返す', () {
        expect(
            (changeTodayPillNumber(
              pillSheetNumber: null,
              pillNumberInPillSheet: 0,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuidePillNumberNotFound);
      });
      test('何枚目かがある時は、連番ではなくそのピルシートの中の番号として読む', () {
        final result = changeTodayPillNumber(
          pillSheetNumber: 2,
          pillNumberInPillSheet: 3,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 3);
      });
    });

    group('今日飲むピル番号の変更 (連番の表示で表示番号の設定がある時)', () {
      /// 連番の表示で [displayNumberSetting] を持つピルシートグループ (2020-09-18 まで服用済み、28 錠と 24 錠) に、何枚目かの無い番号 [pillNumber] を当てはめた結果
      AIGuideProposal changeTodayPillNumber({
        required PillSheetGroupDisplayNumberSetting displayNumberSetting,
        required int pillNumber,
      }) {
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
          lastTakenDate: DateTime.parse('2020-09-18'),
          restDurations: [],
        ).copyWith(displayNumberSetting: displayNumberSetting);
        return aiGuideProposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': pillNumber
          },
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        );
      }

      test('始まりの番号が 10 の時、記録画面の 10 番は 1 枚目の 1 番になる', () {
        final result = changeTodayPillNumber(
          displayNumberSetting:
              const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
          pillNumber: 10,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 1);
      });
      test('始まりの番号が 10 の時、記録画面の 15 番は 1 枚目の 6 番になる', () {
        final result = changeTodayPillNumber(
          displayNumberSetting:
              const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
          pillNumber: 15,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 6);
      });
      test('始まりの番号が 10 の時、始まりより小さい 9 番は存在しないピルとして返す', () {
        expect(
          (changeTodayPillNumber(
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
            pillNumber: 9,
          ) as AIGuideProposalInvalid)
              .message,
          L.aiGuidePillNumberNotFound,
        );
      });
      test('始まりの番号が 10 の時、最後のピルの 61 番は 2 枚目の 24 番になり、62 番は存在しない', () {
        final result = changeTodayPillNumber(
          displayNumberSetting:
              const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
          pillNumber: 61,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 24);
        expect(
          changeTodayPillNumber(
            displayNumberSetting:
                const PillSheetGroupDisplayNumberSetting(beginPillNumber: 10),
            pillNumber: 62,
          ),
          isA<AIGuideProposalInvalid>(),
        );
      });
      test('終わりの番号が 28 で同じ番号が 2 回出る時は、今日 (9/19) に近い日のピルにする', () {
        // 1 番は 1 枚目の 1 番 (9/1、今日の 18 日前) と 2 枚目の 1 番 (9/29、今日の 10 日後) の 2 つ
        final result = changeTodayPillNumber(
          displayNumberSetting:
              const PillSheetGroupDisplayNumberSetting(endPillNumber: 28),
          pillNumber: 1,
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 1);
      });
    });

    group('今日飲むピル番号の変更 (連番の表示で服用お休みがある時)', () {
      /// 連番の表示で 1 枚目に [restDurations] を持つピルシートグループに、何枚目かの無い番号 15 を当てはめた結果
      AIGuideProposalChangeTodayPillNumber changeTodayPillNumberTo15(
          {required List<RestDuration> restDurations}) {
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          lastTakenDate: DateTime.parse('2020-09-18'),
          restDurations: restDurations,
        );
        return aiGuideProposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': 15
          },
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        ) as AIGuideProposalChangeTodayPillNumber;
      }

      test('終わった服用お休み (9/6〜9/11) がある時も、確定した後に今日が 15 番になる 1 枚目の 15 番を選ぶ', () {
        // 番号の変更の保存は服用お休みを消すため、服用お休みで番号が 1 に戻る今の記録画面の 15 番 (ピルシートの 20 番目) ではなく、15 番目のピルにする
        final result = changeTodayPillNumberTo15(
          restDurations: [
            RestDuration(
                id: 'rest_duration_id',
                beginDate: DateTime.parse('2020-09-06'),
                endDate: DateTime.parse('2020-09-11'),
                createdDate: DateTime.parse('2020-09-06')),
          ],
        );
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 15);
      });
      test('服用お休みが無い時は、1 枚目の 15 番を選ぶ', () {
        final result = changeTodayPillNumberTo15(restDurations: []);
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 15);
      });
    });

    group('服用お休みの開始', () {
      // 最後に飲んだ日が 2020-09-18 のため、服用お休みの開始日は 2020-09-19
      /// 服用お休みの開始の答えを当てはめた結果。null の値は答えのキーごと省く
      AIGuideProposal beginRestDuration({
        required String? endKind,
        required int? dayCount,
        required String? date,
      }) =>
          proposal(
            answer: {
              'operation': 'beginRestDuration',
              if (endKind != null) 'endKind': endKind,
              if (dayCount != null) 'dayCount': dayCount,
              if (date != null) 'date': date,
            },
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

      test('終わりが書かれていない時は、服用再開予定日なしになる', () {
        expect(
            (beginRestDuration(
              endKind: 'notSpecified',
              dayCount: null,
              date: null,
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            null);
      });
      test('5 日間は、今日から 5 日後が服用再開予定日になる', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: 5,
              date: null,
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-24'));
      });
      test('1 日間は、開始日の翌日が服用再開予定日になる', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: 1,
              date: null,
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-20'));
      });
      test('0 日間は、服用再開予定日が開始日と同じ日になるため選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: 0,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('365 日間は選べる上限の日になる', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: 365,
              date: null,
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2021-09-19'));
      });
      test('366 日間は上限を超えるため選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: 366,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('日数が負の時は選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: -1,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('日付の計算ができないほど大きな日数でも、例外にならず選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              // DateTime(year, month, day + 日数) が ArgumentError を投げる大きさ。これより大きい 100000000000 は
              // 内部の計算があふれて例外にならないため、範囲の検証が無い時に落ちることを確かめられない
              dayCount: 100000000,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('飲み忘れが続いて開始日が今日より前の時も、日数は今日から数える', () {
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          lastTakenDate: DateTime.parse('2020-09-15'),
          restDurations: [],
        );
        expect(
            (aiGuideProposal(
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'dayCount',
                'dayCount': 5,
              },
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-24'));
      });
      test('最後に休む日が今日の時は、明日が服用再開予定日になる', () {
        expect(
            (beginRestDuration(
              endKind: 'lastRestDate',
              dayCount: null,
              date: '2020-09-19',
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-20'));
      });
      test('最後に休む日が開始日の前日の時は、服用再開予定日が開始日と同じ日になるため選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'lastRestDate',
              dayCount: null,
              date: '2020-09-18',
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('再開する日が開始日の翌日の時は、その日が服用再開予定日になる', () {
        expect(
            (beginRestDuration(
              endKind: 'resumeDate',
              dayCount: null,
              date: '2020-09-20',
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-20'));
      });
      test('再開する日が開始日と同じ日の時は選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'resumeDate',
              dayCount: null,
              date: '2020-09-19',
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('再開する日が開始日の 365 日後の時は選べる', () {
        expect(
            (beginRestDuration(
              endKind: 'resumeDate',
              dayCount: null,
              date: '2021-09-19',
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2021-09-19'));
      });
      test('再開する日が開始日の 366 日後の時は選べない日付として返す', () {
        expect(
            (beginRestDuration(
              endKind: 'resumeDate',
              dayCount: null,
              date: '2021-09-20',
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('日付として読めない文字列の時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration(
              endKind: 'resumeDate',
              dayCount: null,
              date: '来週',
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('日数で書かれたのに日数が無い時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration(
              endKind: 'dayCount',
              dayCount: null,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('終わりの書き方が無い時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration(
              endKind: null,
              dayCount: 5,
              date: null,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('すでに服用お休み中の時は、服用お休み中であることを返す', () {
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          lastTakenDate: DateTime.parse('2020-09-17'),
          restDurations: [
            RestDuration(
              id: 'rest_duration_id',
              beginDate: DateTime.parse('2020-09-18'),
              createdDate: DateTime.parse('2020-09-18'),
            ),
          ],
        );
        expect(
            (aiGuideProposal(
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'notSpecified'
              },
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideAlreadyPausingTaking);
      });
    });

    group('服用の再開', () {
      test('服用お休み中の時は、続いている服用お休みを返す', () {
        final restDuration = RestDuration(
          id: 'rest_duration_id',
          beginDate: DateTime.parse('2020-09-18'),
          createdDate: DateTime.parse('2020-09-18'),
        );
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          lastTakenDate: DateTime.parse('2020-09-17'),
          restDurations: [restDuration],
        );
        expect(
            (aiGuideProposal(
              answer: {'operation': 'endRestDuration'},
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[0],
            ) as AIGuideProposalEndRestDuration)
                .restDuration,
            restDuration);
      });
      test('服用お休み中でない時は、服用お休み中でないことを返す', () {
        expect(
            (proposal(
              answer: {'operation': 'endRestDuration'},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideNotPausingTaking);
      });
    });

    group('対応していない操作', () {
      test('unsupported の時は読み取れなかったとして返す', () {
        expect(
            (proposal(
              answer: {'operation': 'unsupported'},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('操作が無い時は読み取れなかったとして返す', () {
        expect(
            (proposal(
              answer: {},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('操作が文字列でない時は読み取れなかったとして返す', () {
        expect(
            (proposal(
              answer: {'operation': 1},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
    });

    group('服用お休みの開始 (答えの値の組み合わせ)', () {
      /// [answer] に服用お休みの開始の操作を足して当てはめた結果
      AIGuideProposal beginRestDuration(Map<String, dynamic> answer) => proposal(
            answer: {'operation': 'beginRestDuration', ...answer},
            pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          );

      test('日数が文字列の時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'dayCount', 'dayCount': '5'})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('日数が小数の時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'dayCount', 'dayCount': 5.0})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('最後に休む日で書かれたのに日付が無い時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'lastRestDate', 'dayCount': 5})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('再開する日で書かれたのに日付が無い時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'resumeDate', 'dayCount': 5})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('日付が文字列でない時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'resumeDate', 'date': 20200920})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
      test('終わりが書かれていない時は、日数や日付が入っていても服用再開予定日なしになる', () {
        expect(
            (beginRestDuration({
              'endKind': 'notSpecified',
              'dayCount': 5,
              'date': '2020-09-24',
            }) as AIGuideProposalBeginRestDuration)
                .endDate,
            null);
      });
      test('日数で書かれた時は、日付が入っていても日数から服用再開予定日を決める', () {
        expect(
            (beginRestDuration({
              'endKind': 'dayCount',
              'dayCount': 5,
              'date': '2020-10-01',
            }) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-24'));
      });
      test('最後に休む日で書かれた時は、日数が入っていても日付から服用再開予定日を決める', () {
        expect(
            (beginRestDuration({
              'endKind': 'lastRestDate',
              'dayCount': 10,
              'date': '2020-09-23',
            }) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-24'));
      });
      test('知らない終わりの書き方の時は読み取れなかったとして返す', () {
        expect(
            (beginRestDuration({'endKind': 'weekCount', 'dayCount': 1})
                    as AIGuideProposalInvalid)
                .message,
            L.aiGuideUnsupportedRequest);
      });
    });

    group('服用お休みの開始 (月末・年末・うるう年)', () {
      /// 今日を [todayDate] にし、昨日まで服用済み (服用お休みの開始日が今日) の 28 錠のピルシートに [answer] を当てはめた結果
      AIGuideProposal beginRestDurationOn({
        required String todayDate,
        required Map<String, dynamic> answer,
      }) {
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse(todayDate));
        final pillSheetGroup = PillSheetGroup(
          id: 'group_id',
          pillSheetIDs: ['pill_sheet_id'],
          pillSheets: [
            PillSheet.v1(
              id: 'pill_sheet_id',
              groupIndex: 0,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              beginDate: DateTime.parse(todayDate).subtract(const Duration(days: 10)),
              lastTakenDate: DateTime.parse(todayDate).subtract(const Duration(days: 1)),
              createdAt: DateTime.parse(todayDate).subtract(const Duration(days: 10)),
            ),
          ],
          createdAt: DateTime.parse(todayDate).subtract(const Duration(days: 10)),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        return aiGuideProposal(
          answer: {'operation': 'beginRestDuration', ...answer},
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        );
      }

      test('うるう年の 2/28 から 1 日間は、2/29 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2024-02-28',
              answer: {'endKind': 'dayCount', 'dayCount': 1},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2024-02-29'));
      });
      test('うるう年ではない年の 2/28 から 1 日間は、3/1 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2023-02-28',
              answer: {'endKind': 'dayCount', 'dayCount': 1},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2023-03-01'));
      });
      test('最後に休む日が 2/29 の時は、3/1 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2024-02-27',
              answer: {'endKind': 'lastRestDate', 'date': '2024-02-29'},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2024-03-01'));
      });
      test('12/31 から 1 日間は、翌年の 1/1 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2026-12-31',
              answer: {'endKind': 'dayCount', 'dayCount': 1},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2027-01-01'));
      });
      test('1/31 から 1 日間は、2/1 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2026-01-31',
              answer: {'endKind': 'dayCount', 'dayCount': 1},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2026-02-01'));
      });
      test('最後に休む日が 12/31 の時は、翌年の 1/1 が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2026-12-20',
              answer: {'endKind': 'lastRestDate', 'date': '2026-12-31'},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2027-01-01'));
      });
      test('2/29 をまたぐ 365 日間は、2/29 も 1 日と数えた日が服用再開予定日になる', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2024-02-28',
              answer: {'endKind': 'dayCount', 'dayCount': 365},
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2025-02-27'));
      });
      test('2/29 をまたぐ時、開始日の 365 日後より後の再開する日は選べない日付として返す', () {
        expect(
            (beginRestDurationOn(
              todayDate: '2024-02-28',
              answer: {'endKind': 'resumeDate', 'date': '2025-02-28'},
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
    });

    group('服用お休みの状態の境界', () {
      /// 2020-09-17 まで服用し、2020-09-18 に始めた服用お休みの服用再開予定日が [endDate] のピルシートグループに [answer] を当てはめた結果
      AIGuideProposal proposalWithRestDurationEndingOn({
        required String? endDate,
        required Map<String, dynamic> answer,
      }) {
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          lastTakenDate: DateTime.parse('2020-09-17'),
          restDurations: [
            RestDuration(
              id: 'rest_duration_id',
              beginDate: DateTime.parse('2020-09-18'),
              endDate: endDate == null ? null : DateTime.parse(endDate),
              createdDate: DateTime.parse('2020-09-18'),
            ),
          ],
        );
        return aiGuideProposal(
          answer: answer,
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        );
      }

      test('服用再開予定日が明日の服用お休みは続いているため、服用お休みの開始はできない', () {
        expect(
            (proposalWithRestDurationEndingOn(
              endDate: '2020-09-20',
              answer: {'operation': 'beginRestDuration', 'endKind': 'notSpecified'},
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideAlreadyPausingTaking);
      });
      test('服用再開予定日が明日の服用お休みは続いているため、服用の再開でその服用お休みを返す', () {
        expect(
            (proposalWithRestDurationEndingOn(
              endDate: '2020-09-20',
              answer: {'operation': 'endRestDuration'},
            ) as AIGuideProposalEndRestDuration)
                .restDuration
                .endDate,
            DateTime.parse('2020-09-20'));
      });
      test('服用再開予定日が今日の服用お休みは終わっているため、服用の再開はできない', () {
        expect(
            (proposalWithRestDurationEndingOn(
              endDate: '2020-09-19',
              answer: {'operation': 'endRestDuration'},
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideNotPausingTaking);
      });
      test('今日終わった服用お休みの直後に始める時は、今日が開始日になり明日を服用再開予定日に選べる', () {
        expect(
            (proposalWithRestDurationEndingOn(
              endDate: '2020-09-19',
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'dayCount',
                'dayCount': 1,
              },
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-20'));
      });
      test('今日終わった服用お休みの直後に始める時は、今日を服用再開予定日に選べない', () {
        expect(
            (proposalWithRestDurationEndingOn(
              endDate: '2020-09-19',
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'resumeDate',
                'date': '2020-09-19',
              },
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
      test('1 枚目を飲み終えた後は、2 枚目の最初の日から服用お休みを始める', () {
        // 1 枚目 (28 錠) は 2020-09-28 まで。今日を 2 枚目の最初の日 2020-09-29 にする
        final mockTodayRepository = MockTodayService();
        todayRepository = mockTodayRepository;
        when(mockTodayRepository.now()).thenReturn(DateTime.parse('2020-09-29'));
        final pillSheetGroup = buildPillSheetGroup(
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          lastTakenDate: DateTime.parse('2020-09-28'),
          restDurations: [],
        );
        expect(
            (aiGuideProposal(
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'resumeDate',
                'date': '2020-09-30',
              },
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[1],
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-30'));
        expect(
            (aiGuideProposal(
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'resumeDate',
                'date': '2020-09-29',
              },
              pillSheetGroup: pillSheetGroup,
              activePillSheet: pillSheetGroup.pillSheets[1],
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideResumeDateOutOfRange);
      });
    });

    group('今日飲むピル番号の変更 (ピルシートの種類)', () {
      /// 2020-09-01 に始まる [pillSheetType] のピルシート 1 枚 (番号の表示) に、番号 [pillNumber] を当てはめた結果
      AIGuideProposal changeTodayPillNumber({
        required PillSheetType pillSheetType,
        required int pillNumber,
      }) {
        final pillSheetGroup = PillSheetGroup(
          id: 'group_id',
          pillSheetIDs: ['pill_sheet_id'],
          pillSheets: [
            PillSheet.v1(
              id: 'pill_sheet_id',
              groupIndex: 0,
              typeInfo: pillSheetType.typeInfo,
              beginDate: DateTime.parse('2020-09-01'),
              lastTakenDate: DateTime.parse('2020-09-18'),
              createdAt: DateTime.parse('2020-09-01'),
            ),
          ],
          createdAt: DateTime.parse('2020-09-01'),
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
        );
        return aiGuideProposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': pillNumber,
          },
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        );
      }

      for (final (pillSheetType, lastPillNumber) in [
        (PillSheetType.pillsheet_21_0, 21),
        (PillSheetType.pillsheet_21, 28),
        (PillSheetType.pillsheet_24_rest_4, 28),
        (PillSheetType.pillsheet_28_4, 28),
        (PillSheetType.pillsheet_28_7, 28),
      ]) {
        test('${pillSheetType.name} は休薬・偽薬を含む最後の番号 $lastPillNumber まで選べる', () {
          expect(
              (changeTodayPillNumber(
                pillSheetType: pillSheetType,
                pillNumber: lastPillNumber,
              ) as AIGuideProposalChangeTodayPillNumber)
                  .pillNumberInPillSheet,
              lastPillNumber);
        });
        test('${pillSheetType.name} の ${lastPillNumber + 1} 番は存在しないピルとして返す', () {
          expect(
              (changeTodayPillNumber(
                pillSheetType: pillSheetType,
                pillNumber: lastPillNumber + 1,
              ) as AIGuideProposalInvalid)
                  .message,
              L.aiGuidePillNumberNotFound);
        });
      }
      test('pillsheet_21 (実薬 21 錠と休薬 7 日) の休薬の最初の 22 番も選べる', () {
        expect(
            (changeTodayPillNumber(
              pillSheetType: PillSheetType.pillsheet_21,
              pillNumber: 22,
            ) as AIGuideProposalChangeTodayPillNumber)
                .pillNumberInPillSheet,
            22);
      });
    });

    group('v2 (2 錠飲み) のピルシート', () {
      /// 1 枚目が 28 錠・2 枚目が 24 錠の v2 のピルシートグループ。1 枚目は 2020-09-01 に始まり 2020-09-18 まで毎日 2 錠服用済み
      PillSheetGroup buildV2PillSheetGroup({
        required PillSheetAppearanceMode pillSheetAppearanceMode,
        required List<RestDuration> restDurations,
      }) {
        return PillSheetGroup(
          id: 'group_id',
          pillSheetIDs: ['pill_sheet_id_1', 'pill_sheet_id_2'],
          pillSheets: [
            PillSheet.v2(
              id: 'pill_sheet_id_1',
              groupIndex: 0,
              typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
              beginDate: DateTime.parse('2020-09-01'),
              createdAt: DateTime.parse('2020-09-01'),
              restDurations: restDurations,
              pills: Pill.testGenerateAndIterateTo(
                pillSheetType: PillSheetType.pillsheet_28_0,
                fromDate: DateTime.parse('2020-09-01'),
                lastTakenDate: DateTime.parse('2020-09-18'),
                pillTakenCount: 2,
              ),
            ),
            PillSheet.v2(
              id: 'pill_sheet_id_2',
              groupIndex: 1,
              typeInfo: PillSheetType.pillsheet_24_0.typeInfo,
              beginDate: DateTime.parse('2020-09-29'),
              createdAt: DateTime.parse('2020-09-01'),
              restDurations: [],
              pills: Pill.testGenerateAndIterateTo(
                pillSheetType: PillSheetType.pillsheet_24_0,
                fromDate: DateTime.parse('2020-09-29'),
                lastTakenDate: null,
                pillTakenCount: 2,
              ),
            ),
          ],
          createdAt: DateTime.parse('2020-09-01'),
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
      }

      /// v2 のピルシートグループに [answer] を当てはめた結果
      AIGuideProposal v2Proposal({
        required Map<String, dynamic> answer,
        required PillSheetAppearanceMode pillSheetAppearanceMode,
        required List<RestDuration> restDurations,
      }) {
        final pillSheetGroup = buildV2PillSheetGroup(
          pillSheetAppearanceMode: pillSheetAppearanceMode,
          restDurations: restDurations,
        );
        return aiGuideProposal(
          answer: answer,
          pillSheetGroup: pillSheetGroup,
          activePillSheet: pillSheetGroup.pillSheets[0],
        );
      }

      test('番号の表示で 2 枚目の 24 番は選べる', () {
        final result = v2Proposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillSheetNumber': 2,
            'pillNumberInPillSheet': 24,
          },
          pillSheetAppearanceMode: PillSheetAppearanceMode.number,
          restDurations: [],
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 24);
      });
      test('連番の表示で 1 枚目の錠数を超える連番 29 は、2 枚目の 1 番になる', () {
        final result = v2Proposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': 29,
          },
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          restDurations: [],
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 1);
        expect(result.pillNumberInPillSheet, 1);
      });
      test('連番の表示で終わった服用お休みがある時も、確定した後に今日が 15 番になる 1 枚目の 15 番を選ぶ', () {
        final result = v2Proposal(
          answer: {
            'operation': 'changeTodayPillNumber',
            'pillNumberInPillSheet': 15,
          },
          pillSheetAppearanceMode: PillSheetAppearanceMode.sequential,
          restDurations: [
            RestDuration(
              id: 'rest_duration_id',
              beginDate: DateTime.parse('2020-09-06'),
              endDate: DateTime.parse('2020-09-11'),
              createdDate: DateTime.parse('2020-09-06'),
            ),
          ],
        ) as AIGuideProposalChangeTodayPillNumber;
        expect(result.pillSheetPageIndex, 0);
        expect(result.pillNumberInPillSheet, 15);
      });
      test('服用お休みが無い時は、服用お休みを始められ、服用の再開はできない', () {
        expect(
            (v2Proposal(
              answer: {
                'operation': 'beginRestDuration',
                'endKind': 'dayCount',
                'dayCount': 5,
              },
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              restDurations: [],
            ) as AIGuideProposalBeginRestDuration)
                .endDate,
            DateTime.parse('2020-09-24'));
        expect(
            (v2Proposal(
              answer: {'operation': 'endRestDuration'},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              restDurations: [],
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideNotPausingTaking);
      });
      test('服用再開予定日が明日の服用お休み中は、服用の再開でその服用お休みを返し、服用お休みの開始はできない', () {
        final restDuration = RestDuration(
          id: 'rest_duration_id',
          beginDate: DateTime.parse('2020-09-19'),
          endDate: DateTime.parse('2020-09-20'),
          createdDate: DateTime.parse('2020-09-19'),
        );
        expect(
            (v2Proposal(
              answer: {'operation': 'endRestDuration'},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              restDurations: [restDuration],
            ) as AIGuideProposalEndRestDuration)
                .restDuration,
            restDuration);
        expect(
            (v2Proposal(
              answer: {'operation': 'beginRestDuration', 'endKind': 'notSpecified'},
              pillSheetAppearanceMode: PillSheetAppearanceMode.number,
              restDurations: [restDuration],
            ) as AIGuideProposalInvalid)
                .message,
            L.aiGuideAlreadyPausingTaking);
      });
    });
  });
}
