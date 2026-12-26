import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_page_view.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

class SettingTodayPillNumberPillSheetList extends HookConsumerWidget {
  final List<PillSheetType> pillSheetTypes;
  final int? Function(int pageIndex) selectedTodayPillNumberIntoPillSheet;
  final Function(int pageIndex, int pillNumberInPillSheet) markSelected;
  final PillSheetAppearanceMode pillSheetAppearanceMode;

  /// 連番の表示の番号を記録画面と揃えるための、ピルシートグループの表示番号の設定
  final PillSheetGroupDisplayNumberSetting? displayNumberSetting;

  const SettingTodayPillNumberPillSheetList({
    super.key,
    required this.pillSheetTypes,
    required this.selectedTodayPillNumberIntoPillSheet,
    required this.markSelected,
    required this.pillSheetAppearanceMode,
    required this.displayNumberSetting,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PillSheetPageView(
      currentPage: useValueNotifier(0),
      height: PillSheetViewLayout.calcHeight(PillSheetViewLayout.mostLargePillSheetType(pillSheetTypes).numberOfLineInPillSheet, true),
      pillSheets: List.generate(pillSheetTypes.length, (pageIndex) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SettingPillSheetView(
              pageIndex: pageIndex,
              appearanceMode: pillSheetAppearanceMode,
              pillSheetTypes: pillSheetTypes,
              displayNumberSetting: displayNumberSetting,
              selectedPillNumberIntoPillSheet: selectedTodayPillNumberIntoPillSheet(pageIndex),
              markSelected: (pageIndex, number) {
                analytics.logEvent(
                  name: 'selected_today_number_setting',
                  parameters: {
                    'pill_number': number,
                    'page': pageIndex,
                  },
                );
                markSelected(pageIndex, number);
              },
            ),
            const Spacer(),
          ],
        );
      }).toList(),
    );
  }
}
