import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/features/initial_setting/yaz_flex/pill_sheet_group_preview.dart';

import '../../../helper/iphone_duo.dart';
import '../../../helper/pill_sheet_page_fixture.dart';

void main() {
  setUp(setUpPillSheetPageTest);

  // [initialPageIndex] のピルシートを開いた状態のプレビューを、今の画面の safe area の内側に描く。描いた後に呼ぶと、initialPageIndex を変えた再描画になる
  Future<void> pumpPreview(WidgetTester tester,
      {required int initialPageIndex}) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Material(
            child: SafeArea(
              child: SingleChildScrollView(
                child: YazFlexPillSheetGroupPreview(
                  pillSheetGroup: twoPillSheetsGroup,
                  markedPill: null,
                  onPillTap: null,
                  initialPageIndex: initialPageIndex,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('#YazFlexPillSheetGroupPreview', () {
    testWidgets('描いた後に initialPageIndex が 1 枚目から 2 枚目に変わると、2 枚目のピルシートが中央に出る',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await pumpPreview(tester, initialPageIndex: 0);
      expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page, 0);

      await pumpPreview(tester, initialPageIndex: 1);

      expect(tester.takeException(), isNull);
      expect(
          tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
      expect(tester.getCenter(find.byType(PillSheetViewLayout).last).dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
    });
  });
}
