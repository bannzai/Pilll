import 'package:flutter/material.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_line.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_with_number_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/entity/pill_mark_type.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/weekday.dart';

class SettingPillSheetView extends StatelessWidget {
  final int pageIndex;
  final PillSheetAppearanceMode appearanceMode;
  final List<PillSheetType> pillSheetTypes;

  /// 連番の表示 (sequential / cyclicSequential) の番号の始まりと終わりを決める、ピルシートグループの表示番号の設定。null の時は 1 から数え、終わりの番号で 1 に戻らない
  final PillSheetGroupDisplayNumberSetting? displayNumberSetting;
  final int? selectedPillNumberIntoPillSheet;
  final Function(int pageIndex, int pillNumberInPillSheet) markSelected;

  PillSheetType get pillSheetType => pillSheetTypes[pageIndex];

  const SettingPillSheetView({
    super.key,
    required this.pageIndex,
    required this.pillSheetTypes,
    required this.appearanceMode,
    required this.displayNumberSetting,
    required this.selectedPillNumberIntoPillSheet,
    required this.markSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PillSheetViewLayout(
      weekdayLines: null,
      pillMarkLines: List.generate(pillSheetType.numberOfLineInPillSheet, (
        index,
      ) {
        return PillMarkLine(pillMarks: _pillMarks(context, lineIndex: index));
      }),
    );
  }

  List<Widget> _pillMarks(BuildContext context, {required int lineIndex}) {
    final lineNumber = lineIndex + 1;
    int countOfPillMarksInLine = Weekday.values.length;
    if (lineNumber * Weekday.values.length > pillSheetType.totalCount) {
      int diff = pillSheetType.totalCount - lineIndex * Weekday.values.length;
      countOfPillMarksInLine = diff;
    }
    return List.generate(Weekday.values.length, (index) {
      if (index >= countOfPillMarksInLine) {
        return Container(width: PillSheetViewLayout.componentWidth);
      }

      final pillNumberInPillSheet = PillMarkWithNumberLayoutHelper.calcPillNumberIntoPillSheet(
        index,
        lineIndex,
      );
      final offset = summarizedPillCountWithPillSheetTypesToIndex(
        pillSheetTypes: pillSheetTypes,
        toIndex: pageIndex,
      );

      return SizedBox(
        width: PillSheetViewLayout.componentWidth,
        child: PillMarkWithNumberLayout(
          pillNumber: Text(
            () {
              if (appearanceMode.isSequential) {
                return '${_sequentialPillNumber(serializedPillNumber: offset + pillNumberInPillSheet)}';
              } else {
                return '$pillNumberInPillSheet';
              }
            }(),
            style: const TextStyle(color: AppColors.weekday),
            textScaleFactor: 1,
          ),
          pillMark: PillMark(
            showsRippleAnimation: false,
            showsCheckmark: false,
            pillMarkType: _pillMarkTypeFor(
              pillNumberInPillSheet: pillNumberInPillSheet,
            ),
            remainingPillTakenCount: null,
          ),
          onTap: () {
            analytics.logEvent(
              name: 'setting_pill_mark_tapped',
              parameters: {'number': pillNumberInPillSheet, 'page': pageIndex},
            );
            markSelected(pageIndex, pillNumberInPillSheet);
          },
        ),
      );
    });
  }

  /// ピルシートグループの先頭から数えて [serializedPillNumber] 番目 (1 始まり) のピルの、連番の表示の番号を返す。
  /// 記録画面の番号 (PillSheetGroup.pillNumbersForCyclicSequential) と同じく、表示番号の設定の始まりから数え、終わりの番号を超えたら 1 に戻す。
  /// 服用お休みでは 1 に戻さない。番号の変更を保存すると服用お休みが消える (ChangePillNumber が restDurations を空にする) ため、保存した後の記録画面の番号と揃う
  int _sequentialPillNumber({required int serializedPillNumber}) {
    final endPillNumber = displayNumberSetting?.endPillNumber;
    // 始まりの番号が無い時の 1 は、記録画面の番号を出す PillSheetGroup._pillNumbersForCyclicSequential の既定と揃えるため
    var pillNumber = displayNumberSetting?.beginPillNumber ?? 1;
    for (var i = 1; i < serializedPillNumber; i++) {
      pillNumber += 1;
      if (endPillNumber != null && pillNumber > endPillNumber + 1000) {
        pillNumber = 1;
      }
    }
    return pillNumber;
  }

  PillMarkType _pillMarkTypeFor({required int pillNumberInPillSheet}) {
    if (selectedPillNumberIntoPillSheet == pillNumberInPillSheet) {
      return PillMarkType.selected;
    }

    if (pillSheetType.dosingPeriod < pillNumberInPillSheet) {
      return (pillSheetType == PillSheetType.pillsheet_21 || pillSheetType == PillSheetType.pillsheet_24_rest_4)
          ? PillMarkType.rest
          : PillMarkType.fake;
    }
    return PillMarkType.normal;
  }
}
