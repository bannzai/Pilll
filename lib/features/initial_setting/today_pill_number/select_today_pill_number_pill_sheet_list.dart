import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_page_view.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/features/initial_setting/initial_setting_state.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

class SelectTodayPillNumberPillSheetList extends HookConsumerWidget {
  final InitialSettingState state;
  final InitialSettingStateNotifier store;

  const SelectTodayPillNumberPillSheetList({
    super.key,
    required this.state,
    required this.store,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PillSheetPageView(
      currentPage: useValueNotifier(0),
      height: PillSheetViewLayout.calcHeight(PillSheetViewLayout.mostLargePillSheetType(state.pillSheetTypes).numberOfLineInPillSheet, true),
      pillSheets: List.generate(state.pillSheetTypes.length, (index) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SettingPillSheetView(
              pageIndex: index,
              appearanceMode: PillSheetAppearanceMode.number,
              pillSheetTypes: state.pillSheetTypes,
              // 初期設定では番号の表示で出すため、表示番号の設定は使わない
              displayNumberSetting: null,
              selectedPillNumberIntoPillSheet: state.selectedTodayPillNumberIntoPillSheet(
                pageIndex: index,
              ),
              markSelected: (pageIndex, number) {
                analytics.logEvent(
                  name: 'selected_today_number_initial_setting',
                  parameters: {
                    'pill_number': number,
                    'page': pageIndex,
                  },
                );
                store.setTodayPillNumber(
                  pageIndex: pageIndex,
                  pillNumberInPillSheet: number,
                );
              },
            ),
            const Spacer(),
          ],
        );
      }).toList(),
    );
  }
}
