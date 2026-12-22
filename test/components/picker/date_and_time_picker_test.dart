import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/picker/date_and_time_picker.dart';
import 'package:pilll/components/picker/picker_toolbar.dart';

import '../../helper/iphone_duo.dart';

void main() {
  group('#DateAndTimePicker', () {
    testWidgets('iPhone Duo の外側の画面で下から出した時、ツールバーと時刻の列は時刻・電波の列の手前で止まる',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      showModalBottomSheet<void>(
        context: tester.element(find.byType(Scaffold)),
        builder: (_) => DateAndTimePicker(
            initialDateTime: DateTime(2022, 3, 2, 10),
            maximumDate: DateTime(2022, 3, 3),
            done: (_) {}),
      );
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(PickerToolbar)).right,
          iPhoneDuoOuterSafeAreaRight);
      expect(tester.getRect(find.byType(CupertinoDatePicker)).right,
          iPhoneDuoOuterSafeAreaRight);
    });
  });
}
