import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/organisms/pill_mark/pill_mark_with_number_layout.dart';
import 'package:pilll/components/organisms/pill_sheet/setting_pill_sheet_view.dart';
import 'package:pilll/entity/pill_mark_type.dart';

/// 描かれている [SettingPillSheetView] のうち、先頭から [pageIndex] 番目 (0 始まり) のページのピル。ピルの並び順
List<PillMarkWithNumberLayout> settingPillSheetPills(WidgetTester tester, {required int pageIndex}) {
  return tester
      .widgetList<PillMarkWithNumberLayout>(
        find.descendant(
          of: find.byType(SettingPillSheetView).at(pageIndex),
          matching: find.byType(PillMarkWithNumberLayout),
        ),
      )
      .toList();
}

/// [pageIndex] 番目のページのピルに表示されている番号。ピルの並び順
List<String?> settingPillSheetPillNumberTexts(WidgetTester tester, {required int pageIndex}) {
  return [
    for (final pill in settingPillSheetPills(tester, pageIndex: pageIndex)) (pill.pillNumber as Text).data,
  ];
}

/// [pageIndex] 番目のページで選択中の印が付いているピルの、ピルシートの中の番号 (1 始まり)
List<int> settingPillSheetSelectedPillNumbers(WidgetTester tester, {required int pageIndex}) {
  return [
    for (final (index, pill) in settingPillSheetPills(tester, pageIndex: pageIndex).indexed)
      if (pill.pillMark.pillMarkType == PillMarkType.selected) index + 1,
  ];
}
