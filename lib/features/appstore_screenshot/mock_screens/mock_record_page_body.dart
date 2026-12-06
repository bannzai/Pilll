import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/record/components/button/record_page_button.dart';
import 'package:pilll/features/record/components/header/today_taken_pill_number.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet_list.dart';
import 'package:pilll/features/record/components/setting/button.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/utils/formatter/date_time_formatter.dart';

/// 記録ページ（lib/features/record/page.dart）を、渡された [pillSheetGroup] で再現する Mock の本体。論理サイズ 430×932。
///
/// 服用の仕方が違う利用者（1日2回服用・ヤーズフレックス）の記録ページを、ピルシートのデータだけを差し替えて
/// 見せるために使う。ヘッダーの番号（本番の [TodayTakenPillNumber]）・ピルシート（本番の
/// [RecordPagePillSheetList]）・ボタン（本番の [RecordPageButton]）は、どれも [pillSheetGroup] から
/// 本番と同じ導出で表示が決まるため、Mock 側では表示する文言・番号を持たない。
///
/// 呼び出し側は、[pillSheetGroup] を組む前に [applyFixedToday] で今日を [today] に固定しておく
/// （本番部品が today()/now() を参照するため）。
class MockRecordPageBody extends StatelessWidget {
  const MockRecordPageBody({
    super.key,
    required this.today,
    required this.pillSheetGroup,
    required this.activePillSheet,
  });

  /// ヘッダーに表示する今日の日付。[applyFixedToday] に渡した日付と同じ。
  final DateTime today;

  /// 表示するピルシートグループ。
  final PillSheetGroup pillSheetGroup;

  /// 今日服用するピルシート。[pillSheetGroup] の pillSheets のうちの 1 枚。
  final PillSheet activePillSheet;

  @override
  Widget build(BuildContext context) {
    const setting = Setting(
      pillNumberForFromMenstruation: 1,
      durationMenstruation: 4,
      reminderTimes: [],
      timezoneDatabaseName: null,
      isOnReminder: true,
    );
    const user = User(isPremium: true);

    // RecordPagePillSheet / RecordPageButton 等は databaseProvider 経由で FirebaseAuth に触れる provider を
    // watch するため差し替える。Firestore へのアクセスはタップ時だけで、撮影ではタップしない。
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWith(
          (ref) => DatabaseConnection('catalog-user'),
        ),
      ],
      child: Container(
        color: AppColors.background,
        child: Column(
          children: [
            Container(
              color: AppColors.white,
              child: Column(
                children: [
                  const MockStatusBar(),
                  // 寸法は本番 RecordPageInformationHeader（高さ 130・上余白 34・縦線 64×10 と左右 28）に合わせる。
                  SizedBox(
                    height: 130,
                    child: Column(
                      children: [
                        const SizedBox(height: 34),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${DateTimeFormatter.monthAndDay(today)} (${DateTimeFormatter.shortWeekday(today)})',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: TextColor.gray,
                              ),
                            ),
                            const SizedBox(width: 28),
                            const SizedBox(
                              height: 64,
                              child: VerticalDivider(
                                width: 10,
                                color: AppColors.divider,
                              ),
                            ),
                            const SizedBox(width: 28),
                            TodayTakenPillNumber(
                              pillSheetGroup: pillSheetGroup,
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // 本番（lib/features/record/page.dart）の ListView 先頭の余白と同じ 37。
            const SizedBox(height: 37),
            SizedBox(
              width: PillSheetViewLayout.width,
              child: Row(
                children: [
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RecordPagePillSheetSettingButton(
                        pillSheetGroup: pillSheetGroup,
                        activePillSheet: activePillSheet,
                        setting: setting,
                        user: user,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            RecordPagePillSheetList(
              pillSheetGroup: pillSheetGroup,
              activePillSheet: activePillSheet,
              setting: setting,
              user: user,
            ),
            const Spacer(),
            RecordPageButton(
              pillSheetGroup: pillSheetGroup,
              currentPillSheet: activePillSheet,
              userIsPremiumOtTrial: user.premiumOrTrial,
              user: user,
              setting: setting,
            ),
            // 本番（lib/features/record/page.dart）のボタン下余白と同じ 40。
            const SizedBox(height: 40),
            const MockBottomTabBar(activeIndex: 0),
          ],
        ),
      ),
    );
  }
}
