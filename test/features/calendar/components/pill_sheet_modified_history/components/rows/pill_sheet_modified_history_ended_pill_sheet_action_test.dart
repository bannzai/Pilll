import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/molecules/dotted_line.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/rows/pill_sheet_modified_history_ended_pill_sheet_action.dart';

import '../../../../../../helper/iphone_duo.dart';

void main() {
  group('#PillSheetModifiedHistoryEndedPillSheetAction', () {
    testWidgets('画面幅より狭い幅に置いた時、左右の点線が縮んで行がはみ出さない', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              // 点線 2 本 (画面幅の 1/4 ずつ) と文字の合計より狭い幅
              child: SizedBox(
                  width: 200,
                  child: PillSheetModifiedHistoryEndedPillSheetAction(
                      value: null)),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(DottedLine).last).right,
          lessThanOrEqualTo(200));
    });

    testWidgets('幅に余裕がある時、点線は今までどおり画面幅の 1/4 から 1 を引いた長さになる', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(
              body:
                  PillSheetModifiedHistoryEndedPillSheetAction(value: null))));

      expect(tester.getSize(find.byType(DottedLine).first).width, 199);
    });
  });
}
