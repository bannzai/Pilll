import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/before_pill_sheet_group_history/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/record/components/header/today_taken_pill_number.dart';
import 'package:pilll/features/settings/today_pill_number/page.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';
import 'package:flutter/material.dart';

abstract class RecordPageInformationHeaderConst {
  static const double height = 130;
}

class RecordPageInformationHeader extends StatelessWidget {
  final DateTime today;
  final PillSheetGroup? pillSheetGroup;
  final User user;
  const RecordPageInformationHeader({
    super.key,
    required this.today,
    required this.pillSheetGroup,
    required this.user,
  });

  String _formattedToday() => DateTimeFormatter.monthAndDay(today);
  String _todayWeekday() => DateTimeFormatter.shortWeekday(today);

  @override
  Widget build(BuildContext context) {
    final pillSheetGroup = this.pillSheetGroup;
    final activePillSheet = pillSheetGroup?.activePillSheet;

    return Stack(
      children: [
        SizedBox(
          height: RecordPageInformationHeaderConst.height,
          child: Column(
            children: <Widget>[
              const SizedBox(height: 34),
              // 訳の長い言語 (fr の曜日・服用日数の見出し等) では日付と服用数の合計の幅が画面幅を超えるため、1 行の並びのまま縮めて画面幅に収める。
              // 左右 16 は、縮めた時に日付と見出しの文字が画面の端に接しないための余白 (Material の画面の左右の余白の標準の値)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        _todayWidget(),
                        const SizedBox(width: 28),
                        const SizedBox(
                          height: 64,
                          child: VerticalDivider(width: 10, color: AppColors.divider),
                        ),
                        const SizedBox(width: 28),
                        TodayTakenPillNumber(
                          pillSheetGroup: pillSheetGroup,
                          onPressed: () {
                            analytics.logEvent(
                              name: 'tapped_record_information_header',
                            );
                            if (activePillSheet != null && pillSheetGroup != null && !pillSheetGroup.isDeactived) {
                              Navigator.of(context).push(
                                SettingTodayPillNumberPageRoute.route(
                                  pillSheetGroup: pillSheetGroup,
                                  activePillSheet: activePillSheet,
                                  initialSelectedPill: null,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // 前回のピルシートグループの閲覧と、その服用お休み期間の追加・変更への導線
        // 新しいピルシートグループに切り替わった後でも前回のピルシートグループの服用お休みを記録・修正できるようにする
        Align(
          alignment: Alignment.topRight,
          child: IconButton(
            icon: const Icon(Icons.history, color: AppColors.primary),
            tooltip: L.previousPillSheetGroup,
            onPressed: () {
              analytics.logEvent(name: 'tapped_record_information_header_history');
              Navigator.of(context).push(BeforePillSheetGroupHistoryPageRoute.route());
            },
          ),
        ),
      ],
    );
  }

  Center _todayWidget() {
    return Center(
      child: Text(
        '${_formattedToday()} (${_todayWeekday()})',
        style: const TextStyle(
          fontFamily: FontFamily.number,
          fontWeight: FontWeight.w600,
          fontSize: 24,
          color: TextColor.gray,
        ),
      ),
    );
  }
}
