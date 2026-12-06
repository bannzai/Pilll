import 'package:collection/collection.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/day.dart';

/// 端末内の言語モデルが文章から読み取った操作を、今のピルシートに照らして検証した結果。
/// 保存はせず、既存の入力画面・確認ダイアログに初期値として渡す
sealed class AIGuideProposal {
  const AIGuideProposal();
}

/// 今日飲むピル番号の変更。SettingTodayPillNumberPage で選択済みにする位置を持つ
class AIGuideProposalChangeTodayPillNumber extends AIGuideProposal {
  /// 選択済みにするピルシートの、ピルシートグループの中の index (0 始まり)
  final int pillSheetPageIndex;

  /// 選択済みにするピルの、ピルシートの中の番号 (1 始まり)
  final int pillNumberInPillSheet;

  const AIGuideProposalChangeTodayPillNumber({
    required this.pillSheetPageIndex,
    required this.pillNumberInPillSheet,
  });
}

/// 服用お休みの開始。RecordPageRestDurationDialog で選択済みにする服用再開予定日を持つ
class AIGuideProposalBeginRestDuration extends AIGuideProposal {
  /// 服用再開予定日 (お休みの日数に含まない)。文章に終わりが書かれていない時は null
  final DateTime? endDate;

  const AIGuideProposalBeginRestDuration({required this.endDate});
}

/// 服用お休みを終えて服用を再開する
class AIGuideProposalEndRestDuration extends AIGuideProposal {
  /// 終える対象の、今続いている服用お休み
  final RestDuration restDuration;

  const AIGuideProposalEndRestDuration({required this.restDuration});
}

/// 読み取った操作を今のピルシートに当てはめられない
class AIGuideProposalInvalid extends AIGuideProposal {
  /// 利用者に見せる、当てはめられない理由
  final String message;

  const AIGuideProposalInvalid({required this.message});
}

/// 端末内の言語モデルの答え [answer] (キーと値は ios/Runner/AIGuide.swift の AIGuide.answer が決める) を、
/// [pillSheetGroup] と今のピルシート [activePillSheet] に照らして検証し、既存の入力画面に渡せる値にして返す。
/// 値が欠けている・範囲の外・今の状態でできない操作の時は [AIGuideProposalInvalid] を返す
AIGuideProposal aiGuideProposal({
  required Map<String, dynamic> answer,
  required PillSheetGroup pillSheetGroup,
  required PillSheet activePillSheet,
}) {
  switch (answer['operation']) {
    case 'changeTodayPillNumber':
      final pillNumber = answer['pillNumberInPillSheet'];
      final pillSheetNumber = answer['pillSheetNumber'];
      if (pillNumber is! int || (pillSheetNumber != null && pillSheetNumber is! int)) {
        return AIGuideProposalInvalid(message: L.aiGuideUnsupportedRequest);
      }
      if (pillSheetNumber is! int && pillSheetGroup.pillSheetAppearanceMode.isSequential) {
        // 連番の表示では、記録画面の番号は表示番号の設定 (始まりの番号・終わりの番号) と服用お休みで決まり、ピルシートの中の番号と一致しない。
        // 書かれた番号は、確定した後に記録画面の今日の番号になる番号として読む。番号の変更の保存 (ChangePillNumber) は服用お休みを消し、
        // 表示番号の設定は残すため、服用お休みを消したピルシートグループで同じ番号のピルを探す。周期で同じ番号が何度も出る時は、今日に一番近い日のピルにする
        final pillNumbersAfterChange = pillSheetGroup
            .copyWith(
              pillSheets: pillSheetGroup.pillSheets
                  .map(
                    (pillSheet) => switch (pillSheet) {
                      PillSheetV1() => pillSheet.copyWith(restDurations: []),
                      PillSheetV2() => pillSheet.copyWith(restDurations: []),
                    },
                  )
                  .toList(),
            )
            .pillNumbersForCyclicSequential;
        final pillMark = pillNumbersAfterChange
            .where((pillMark) => pillMark.number == pillNumber)
            .sortedBy<num>((pillMark) => daysBetween(today(), pillMark.date).abs())
            .firstOrNull;
        if (pillMark == null) {
          return AIGuideProposalInvalid(message: L.aiGuidePillNumberNotFound);
        }
        return AIGuideProposalChangeTodayPillNumber(
          pillSheetPageIndex: pillMark.pillSheet.groupIndex,
          pillNumberInPillSheet: pillNumbersAfterChange
                  .takeWhile((element) => element != pillMark)
                  .where((element) => element.pillSheet.groupIndex == pillMark.pillSheet.groupIndex)
                  .length +
              1,
        );
      }
      final pillSheetPageIndex = pillSheetNumber is int ? pillSheetNumber - 1 : activePillSheet.groupIndex;
      if (pillSheetPageIndex < 0 ||
          pillSheetPageIndex >= pillSheetGroup.pillSheets.length ||
          pillNumber < 1 ||
          pillNumber > pillSheetGroup.pillSheets[pillSheetPageIndex].pillSheetType.totalCount) {
        return AIGuideProposalInvalid(message: L.aiGuidePillNumberNotFound);
      }
      return AIGuideProposalChangeTodayPillNumber(
        pillSheetPageIndex: pillSheetPageIndex,
        pillNumberInPillSheet: pillNumber,
      );
    case 'beginRestDuration':
      if (pillSheetGroup.lastActiveRestDuration != null) {
        return AIGuideProposalInvalid(message: L.aiGuideAlreadyPausingTaking);
      }
      final restDurationBeginDate = pillSheetGroup.availableRestDurationBeginDate.date();
      final dayCount = answer['dayCount'];
      final date = answer['date'] is String ? DateTime.tryParse(answer['date']) : null;
      final DateTime? endDate;
      switch (answer['endKind']) {
        case 'notSpecified':
          endDate = null;
        case 'dayCount' when dayCount is int && (dayCount < 1 || dayCount > PillSheetGroupRestDurationDomain.maxRestDurationDays):
          // モデルが返した極端な日数では日付の計算が ArgumentError になるため、計算の前に選べる範囲かを見る
          return AIGuideProposalInvalid(message: L.aiGuideResumeDateOutOfRange);
        case 'dayCount' when dayCount is int:
          // 「5日間休む」は書いた日から数えた日数として読む。服用お休みの開始日は最後に飲んだ日の翌日で、飲み忘れが続いていると今日より前になるため
          endDate = (restDurationBeginDate.isBefore(today()) ? today() : restDurationBeginDate).addDays(dayCount);
        case 'lastRestDate' when date != null:
          // 保存する終了日は服用を再開する日で、お休みの日数に含まないため、最後に休む日の翌日にする
          endDate = DateTime(date.year, date.month, date.day).addDays(1);
        case 'resumeDate' when date != null:
          endDate = DateTime(date.year, date.month, date.day);
        default:
          return AIGuideProposalInvalid(message: L.aiGuideUnsupportedRequest);
      }
      // 選べる範囲は RecordPageRestDurationDialog の服用再開予定日の DatePicker と同じ (開始日の翌日から maxRestDurationDays 日後まで)
      if (endDate != null &&
          (!endDate.isAfter(restDurationBeginDate) ||
              endDate.isAfter(
                restDurationBeginDate.addDays(
                  PillSheetGroupRestDurationDomain.maxRestDurationDays,
                ),
              ))) {
        return AIGuideProposalInvalid(message: L.aiGuideResumeDateOutOfRange);
      }
      return AIGuideProposalBeginRestDuration(endDate: endDate);
    case 'endRestDuration':
      final restDuration = pillSheetGroup.lastActiveRestDuration;
      if (restDuration == null) {
        return AIGuideProposalInvalid(message: L.aiGuideNotPausingTaking);
      }
      return AIGuideProposalEndRestDuration(restDuration: restDuration);
    default:
      return AIGuideProposalInvalid(message: L.aiGuideUnsupportedRequest);
  }
}
