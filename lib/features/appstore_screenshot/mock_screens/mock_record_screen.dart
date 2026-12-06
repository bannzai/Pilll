import 'package:flutter/material.dart';
import 'package:pilll/entity/firestore_id_generator.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_record_page_body.dart';

/// スクリーンショット用のピルシート画面 Mock（5-A の #2）。論理サイズ 430×932。
///
/// 実機の記録ページ（tmp/real_app/11_home.png）に寄せて固定データで再現する。画面の組み立ては
/// [MockRecordPageBody] が行い、ここではピルシートのデータ（日付表示モード・3 枚のシート）を組む。
///
/// [DotsIndicator] は `PageController.page` の参照に実際の `PageView` へのアタッチを要求するため
/// （アタッチ前に参照すると `positions.isNotEmpty` の assertion で例外になる）、単独では使えない。
/// そのため実機同様に 3 ドット出すには、実機のように次以降のピルシートが実在する
/// [PillSheetGroup]（pillSheets 3 枚）を組んで [RecordPagePillSheetList] に委ね、本番の
/// PageView + DotsIndicator の組み合わせをそのまま利用する。
///
/// 日付書式は Intl.defaultLocale 由来で、撮影する言語への切り替えは
/// applyCatalogLanguage（カタログ）と generate_screenshots_test.dart（widget test）が L と一緒に行う
/// (ロケールの日付データは main.dev.dart のカタログ分岐で initializeDateFormatting 済み)。
class MockRecordScreen extends StatelessWidget {
  const MockRecordScreen({super.key, required this.lang});

  /// 日付・曜日・番号単位の言語切替に使う arb 言語コード。
  final String lang;

  /// 今日服用する錠番号。実機（tmp/real_app/11_home.png）の「今日飲むピル 16番」に合わせる。
  static const int todayPillNumber = 16;

  @override
  Widget build(BuildContext context) {
    // RecordPagePillSheet は today()/now()（lib/utils/datetime/day.dart）に依存するため固定する。
    applyFixedToday(mockRecordPageFixedToday);

    final pillSheetID = firestoreIDGenerator();
    // 28錠タイプ・today=16番になるよう15日前に開始・15番まで服用済み（=前日まで服用）。
    final pillSheet = PillSheet.v1(
      id: pillSheetID,
      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
      beginDate: mockRecordPageFixedToday.subtract(const Duration(days: todayPillNumber - 1)),
      lastTakenDate: mockRecordPageFixedToday.subtract(const Duration(days: 1)),
      createdAt: mockRecordPageFixedToday,
    );
    // 実機（tmp/real_app/11_home.png）のページインジケータは3ドット。自動作成設定で次の
    // ピルシートが先読み作成された状態を再現するため、未服用の次シート2枚を続けて生成する。
    final nextPillSheetID = firestoreIDGenerator();
    final nextPillSheet = PillSheet.v1(
      id: nextPillSheetID,
      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
      beginDate: pillSheet.beginDate.add(Duration(days: PillSheetType.pillsheet_28_0.typeInfo.totalCount)),
      lastTakenDate: null,
      createdAt: mockRecordPageFixedToday,
      groupIndex: 1,
    );
    final secondNextPillSheetID = firestoreIDGenerator();
    final secondNextPillSheet = PillSheet.v1(
      id: secondNextPillSheetID,
      typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
      beginDate: nextPillSheet.beginDate.add(Duration(days: PillSheetType.pillsheet_28_0.typeInfo.totalCount)),
      lastTakenDate: null,
      createdAt: mockRecordPageFixedToday,
      groupIndex: 2,
    );
    final pillSheetGroup = PillSheetGroup(
      pillSheets: [pillSheet, nextPillSheet, secondNextPillSheet],
      createdAt: mockRecordPageFixedToday,
      pillSheetIDs: [pillSheetID, nextPillSheetID, secondNextPillSheetID],
      // 実機（tmp/real_app/11_home.png）はピルマークの上に日付（7/3, 7/4…）を表示するモード。
      pillSheetAppearanceMode: PillSheetAppearanceMode.date,
    );
    return MockRecordPageBody(
      today: mockRecordPageFixedToday,
      pillSheetGroup: pillSheetGroup,
      activePillSheet: pillSheet,
      showsMenstruationAnnouncementBar: true,
    );
  }
}
