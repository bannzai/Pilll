import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_page_view.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/record/components/pill_sheet/record_page_pill_sheet.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RecordPagePillSheetList extends HookConsumerWidget {
  final PillSheetGroup pillSheetGroup;
  final PillSheet activePillSheet;
  final Setting setting;
  final User user;

  const RecordPagePillSheetList({
    super.key,
    required this.pillSheetGroup,
    required this.activePillSheet,
    required this.setting,
    required this.user,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PillSheetPageView(
      currentPage: useValueNotifier(activePillSheet.groupIndex),
      height: PillSheetViewLayout.calcHeight(
          PillSheetViewLayout.mostLargePillSheetType(pillSheetGroup.pillSheets.map((e) => e.pillSheetType).toList()).numberOfLineInPillSheet, false),
      pillSheets: [
        for (final pillSheet in pillSheetGroup.pillSheets)
          RecordPagePillSheet(
            pillSheetGroup: pillSheetGroup,
            pillSheet: pillSheet,
            setting: setting,
            user: user,
          ),
      ],
    );
  }
}
