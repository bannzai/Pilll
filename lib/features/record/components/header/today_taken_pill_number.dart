import 'package:flutter/cupertino.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/localizations/formatted_pill_number_text_span.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:flutter/material.dart';

/// 記録画面の上部で「今日飲むピル」の番号を出すピルシートを返す。
/// 番号を出さず「-」にする時 (今日に当たるピルシートが無い・ピルシートグループが終わっている・服用お休み中) は null を返す
PillSheet? todayPillNumberPillSheet({required PillSheetGroup? pillSheetGroup}) {
  if (pillSheetGroup == null || pillSheetGroup.isDeactived || pillSheetGroup.lastActiveRestDuration != null) {
    return null;
  }
  return pillSheetGroup.activePillSheet;
}

/// 今日が休薬・偽薬期間の日の時に、番号の代わりに出す「休薬◯日目」「偽薬◯日目」の表示を返す
String todayNotTakenDayLabel({required PillSheet pillSheet}) {
  return L.withDay('${pillSheet.pillSheetType.notTakenWord}${pillSheet.todayPillNumber - pillSheet.typeInfo.dosingPeriod}');
}

class TodayTakenPillNumber extends StatelessWidget {
  final PillSheetGroup? pillSheetGroup;
  final VoidCallback onPressed;

  const TodayTakenPillNumber({
    super.key,
    required this.pillSheetGroup,
    required this.onPressed,
  });

  PillSheetAppearanceMode get _appearanceMode => pillSheetGroup?.pillSheetAppearanceMode ?? PillSheetAppearanceMode.number;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          // TODO: [Localizations]
          if (_appearanceMode.isSequential)
            Text(
              L.todayIsTaking,
              style: const TextStyle(
                fontFamily: FontFamily.japanese,
                fontWeight: FontWeight.w300,
                fontSize: 14,
                color: TextColor.noshime,
              ),
            ),
          if (!_appearanceMode.isSequential)
            Text(
              L.todayPillToTake,
              style: const TextStyle(
                fontFamily: FontFamily.japanese,
                fontWeight: FontWeight.w300,
                fontSize: 14,
                color: TextColor.noshime,
              ),
            ),
          _content(),
        ],
      ),
      onTap: () {
        analytics.logEvent(name: 'tapped_record_page_today_pill');
        if (pillSheetGroup?.activePillSheet == null) {
          return;
        }
        onPressed();
      },
    );
  }

  Widget _content() {
    final pillSheetGroup = this.pillSheetGroup;
    final activePillSheet = todayPillNumberPillSheet(pillSheetGroup: pillSheetGroup);
    if (pillSheetGroup == null || activePillSheet == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          '-',
          style: TextStyle(
            fontFamily: FontFamily.japanese,
            fontWeight: FontWeight.w300,
            fontSize: 14,
            color: TextColor.noshime,
          ),
        ),
      );
    }
    if (activePillSheet.inNotTakenDuration) {
      return Text(
        todayNotTakenDayLabel(pillSheet: activePillSheet),
        style: const TextStyle(
          fontFamily: FontFamily.japanese,
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: TextColor.main,
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.ideographic,
      children: <Widget>[
        if (_appearanceMode == PillSheetAppearanceMode.number)
          Text.rich(
            formattedPillNumberTextSpan(
              pillNumber: '${activePillSheet.todayPillNumber}',
              numberStyle: const TextStyle(
                fontFamily: FontFamily.number,
                fontWeight: FontWeight.w500,
                fontSize: 40,
                color: TextColor.main,
              ),
              labelStyle: const TextStyle(
                fontFamily: FontFamily.japanese,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: TextColor.noshime,
              ),
            ),
          ),
        if (_appearanceMode == PillSheetAppearanceMode.date)
          Text.rich(
            formattedPillNumberTextSpan(
              pillNumber: '${activePillSheet.todayPillNumber}',
              numberStyle: const TextStyle(
                fontFamily: FontFamily.number,
                fontWeight: FontWeight.w500,
                fontSize: 40,
                color: TextColor.main,
              ),
              labelStyle: const TextStyle(
                fontFamily: FontFamily.japanese,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: TextColor.noshime,
              ),
            ),
          ),
        if (_appearanceMode.isSequential) ...[
          Text(
            '${pillSheetGroup.sequentialTodayPillNumber}',
            style: const TextStyle(
              fontFamily: FontFamily.number,
              fontWeight: FontWeight.w500,
              fontSize: 40,
              color: TextColor.main,
            ),
          ),
          Text(
            L.dayNumber,
            style: const TextStyle(
              fontFamily: FontFamily.japanese,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: TextColor.noshime,
            ),
          ),
        ],
      ],
    );
  }
}
