import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/template/setting_pill_sheet_group/pill_sheet_group_select_pill_sheet_type_page.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

import '../../../helper/iphone_duo.dart';

void main() {
  group('#PillSheetGroupSelectPillSheetTypePage', () {
    testWidgets('iPhone Duo の外側の画面で、種類の一覧は時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PillSheetGroupSelectPillSheetTypePage(
                pillSheetType: PillSheetType.pillsheet_28_7, onSelect: (_) {}),
          ),
        ),
      );

      expect(tester.getRect(find.byType(ListView)).right,
          lessThanOrEqualTo(iPhoneDuoOuterSafeAreaRight));
    });
  });
}
