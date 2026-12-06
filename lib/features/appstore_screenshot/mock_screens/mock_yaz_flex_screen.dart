import 'package:flutter/material.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_record_page_body.dart';

/// ヤーズフレックス（休薬をはさまず連続して服用するピル）の記録ページの Mock（#9）。論理サイズ 430×932。
///
/// ピルシートの番号ではなく「休薬明けから何日目か」を、ヘッダーとピルマークの上の番号に表示する
/// （どちらも本番部品が [mockYazFlexPillSheetGroup] の cyclicSequential の設定から導出する）。
class MockYazFlexScreen extends StatelessWidget {
  const MockYazFlexScreen({super.key, required this.lang});

  /// 日付・曜日・番号単位の言語切替に使う arb 言語コード。
  final String lang;

  /// 固定サンプルデータの基準日。ピルシートの Mock（#2）と同じ日にして、並べた時に日付が食い違わないようにする。
  static final DateTime fixedToday = DateTime(2026, 7, 18);

  @override
  Widget build(BuildContext context) {
    applyFixedToday(fixedToday);
    final pillSheetGroup = mockYazFlexPillSheetGroup(today: fixedToday);
    return MockRecordPageBody(
      today: fixedToday,
      pillSheetGroup: pillSheetGroup,
      activePillSheet: pillSheetGroup.pillSheets[mockYazFlexActivePillSheetIndex],
    );
  }
}

/// [mockYazFlexPillSheetGroup] のうち、今日服用するピルシートの位置（0 始まり）。2 枚目。
const int mockYazFlexActivePillSheetIndex = 1;

/// 28 錠（すべて実薬）のピルシートを休薬なしで 5 枚続ける、ヤーズフレックスの服用のグループを返す。
///
/// 5 枚にするのは、ヤーズフレックスの連続服用の上限が 120 日で、28 錠のシートでは 5 枚目の途中まで続くため
/// （添付文書「用法及び用量」: https://www.pmda.go.jp/PmdaSearch/iyakuDetail/GeneralList/2482011F2 ）。
/// [today] は 2 枚目の 17 番を飲む日（休薬明けから 45 日目）で、前日までは服用済みにする。
PillSheetGroup mockYazFlexPillSheetGroup({required DateTime today}) {
  final totalCount = PillSheetType.pillsheet_28_0.typeInfo.totalCount;
  // 17 は今日飲むピルの、2 枚目のシートの中での番号。ヘッダーの通し番号が 2 桁（45）になり、
  // ピルシートの 3 行目の途中まで服用済みのチェックが並ぶ位置として選んだ。
  final groupBeginDate = today.subtract(Duration(days: totalCount * mockYazFlexActivePillSheetIndex + 17 - 1));
  final yesterday = today.subtract(const Duration(days: 1));
  final pillSheets = [
    // 5 枚にする根拠は、この関数の document コメントの連続服用の上限。
    for (var groupIndex = 0; groupIndex < 5; groupIndex++)
      PillSheet.v1(
        id: firestoreIDGenerator(),
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: groupBeginDate.add(Duration(days: totalCount * groupIndex)),
        lastTakenDate: groupIndex < mockYazFlexActivePillSheetIndex
            ? groupBeginDate.add(
                Duration(days: totalCount * (groupIndex + 1) - 1),
              )
            : groupIndex == mockYazFlexActivePillSheetIndex
                ? yesterday
                : null,
        createdAt: today,
        groupIndex: groupIndex,
      ),
  ];
  return PillSheetGroup(
    pillSheets: pillSheets,
    pillSheetIDs: [for (final pillSheet in pillSheets) pillSheet.id!],
    createdAt: today,
    pillSheetAppearanceMode: PillSheetAppearanceMode.cyclicSequential,
  );
}
