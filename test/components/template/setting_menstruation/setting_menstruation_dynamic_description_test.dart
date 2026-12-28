import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/template/setting_menstruation/setting_menstruation_dynamic_description.dart';
import 'package:pilll/entity/pill_sheet_type.dart';

import '../../../helper/iphone_duo.dart';

void main() {
  group('#SettingMenstruationDynamicDescription', () {
    // ピッカーを出す関数は非公開で、表示中の番号 (24) と日数 (4) の欄からしか開けないため、欄のタップで開く
    for (final fieldText in ['24', '4']) {
      testWidgets(
          'iPhone Duo の外側の画面で「$fieldText」の欄のピッカーを出した時、ピッカーは時刻・電波の列の手前で止まる',
          (tester) async {
        bindIPhoneDuoOuterView(tester);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SettingMenstruationDynamicDescription(
                pillSheetTypes: const [PillSheetType.pillsheet_28_7],
                fromMenstruation: 24,
                durationMenstruation: 4,
                fromMenstructionDidDecide: (_) {},
                durationMenstructionDidDecide: (_) {},
              ),
            ),
          ),
        );
        await tester.tap(find.text(fieldText));
        await tester.pumpAndSettle();

        expect(tester.getRect(find.byType(CupertinoPicker)).right,
            iPhoneDuoOuterSafeAreaRight);
      });
    }
  });
}
