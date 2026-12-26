import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_page_view.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

class SettingMenstruationPillSheetList extends HookConsumerWidget {
  final List<PillSheetType> pillSheetTypes;
  final int? Function(int pageIndex) selectedPillNumber;
  final PillSheetAppearanceMode appearanceMode;
  final Function(int pageIndex, int pillNumber) markSelected;

  const SettingMenstruationPillSheetList({
    super.key,
    required this.pillSheetTypes,
    required this.selectedPillNumber,
    required this.appearanceMode,
    required this.markSelected,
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
              appearanceMode: appearanceMode,
              pillSheetTypes: pillSheetTypes,
              // 生理の設定で選ぶ番号は、ピルシートグループの先頭から数えた錠数 (Setting.pillNumberForFromMenstruation) で、記録画面の表示番号ではない。
              // 表示番号の設定で数え直すと、選んだピルに出る番号と保存される値が食い違うため使わない
              displayNumberSetting: null,
              selectedPillNumberIntoPillSheet: selectedPillNumber(
                pageIndex,
              ),
              markSelected: (pageIndex, number) => markSelected(pageIndex, number),
            ),
            const Spacer(),
          ],
        );
      }).toList(),
    );
  }
}
