import 'package:flutter/material.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill.codegen.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_record_page_body.dart';

/// 1日に 2 回服用するピルの記録ページの Mock（#8）。論理サイズ 430×932。
///
/// 今日の 2 回のうち 1 回だけ服用した状態を見せる。今日のピルのマークに残りの回数「1」が出て、
/// ボタンは「飲んだ」のまま残る（どちらも本番部品が [mockTwiceDailyPillSheetGroup] のデータから導出する）。
class MockTwiceDailyScreen extends StatelessWidget {
  const MockTwiceDailyScreen({super.key, required this.lang});

  /// 日付・曜日・番号単位の言語切替に使う arb 言語コード。
  final String lang;

  /// 固定サンプルデータの基準日。ピルシートの Mock（#2）と同じ日にして、並べた時に日付が食い違わないようにする。
  static final DateTime fixedToday = DateTime(2026, 7, 18);

  @override
  Widget build(BuildContext context) {
    applyFixedToday(fixedToday);
    final pillSheetGroup = mockTwiceDailyPillSheetGroup(today: fixedToday);
    return MockRecordPageBody(
      today: fixedToday,
      pillSheetGroup: pillSheetGroup,
      activePillSheet: pillSheetGroup.pillSheets.first,
    );
  }
}

/// 1日に 2 回服用する 28 錠（すべて実薬）のピルシート 1 枚のグループを返す。
///
/// [today] は 16 番のピルを飲む日で、15 番までは 2 回とも服用済み、16 番は朝の 1 回だけ服用済みにする。
/// 呼び出し前に [applyFixedToday] で今日を [today] に固定しておく（ピルの生成が now() を参照するため）。
PillSheetGroup mockTwiceDailyPillSheetGroup({required DateTime today}) {
  const todayPillNumber = 16;
  const pillTakenCount = 2;
  final beginDate = today.subtract(const Duration(days: todayPillNumber - 1));
  final morning = DateTime(today.year, today.month, today.day, 8);
  final pillSheetID = firestoreIDGenerator();
  return PillSheetGroup(
    pillSheets: [
      PillSheet.v2(
        id: pillSheetID,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: beginDate,
        createdAt: today,
        groupIndex: 0,
        restDurations: [],
        pills: [
          for (final pill in Pill.generateAndFillTo(
            pillSheetType: PillSheetType.pillsheet_28_0,
            fromDate: beginDate,
            lastTakenDate: today.subtract(const Duration(days: 1)),
            pillTakenCount: pillTakenCount,
          ))
            if (pill.index == todayPillNumber - 1)
              pill.copyWith(
                pillTakens: [
                  PillTaken(
                    recordedTakenDateTime: morning,
                    createdDateTime: morning,
                    updatedDateTime: morning,
                  ),
                ],
              )
            else
              pill,
        ],
      ),
    ],
    pillSheetIDs: [pillSheetID],
    createdAt: today,
    pillSheetAppearanceMode: PillSheetAppearanceMode.number,
    version: 'v2',
    pillTakenCount: pillTakenCount,
  );
}
