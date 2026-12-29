import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/molecules/dots_page_indicator.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_page_view.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';

import '../../../helper/iphone_duo.dart';

void main() {
  // [pillSheetCount] 枚のピルシートの代わりの箱を、今の画面の safe area の内側に描く。[currentPage] は始めに表示するページを持つ
  Future<void> pumpPillSheetPageView(
    WidgetTester tester, {
    required ValueNotifier<int> currentPage,
    required int pillSheetCount,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: SafeArea(
            child: SingleChildScrollView(
              child: PillSheetPageView(
                currentPage: currentPage,
                height: 300,
                pillSheets: [
                  for (var index = 0; index < pillSheetCount; index++)
                    SizedBox(key: ValueKey('pill_sheet_$index')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 選択中の色のドットの番号
  List<int> selectedDots(WidgetTester tester) {
    return [
      for (final (index, dot) in tester
          .widgetList<Material>(find.descendant(
              of: find.byType(DotsIndicator), matching: find.byType(Material)))
          .indexed)
        if (dot.color == AppColors.primary) index
    ];
  }

  group('#PillSheetPageView', () {
    testWidgets('ピルシートが 1 枚の時は、ドットを出さない', (tester) async {
      final currentPage = ValueNotifier(0);
      addTearDown(currentPage.dispose);
      await pumpPillSheetPageView(tester,
          currentPage: currentPage, pillSheetCount: 1);

      expect(find.byType(DotsIndicator), findsNothing);
    });

    testWidgets('ピルシートが 2 枚の時は、ドットを 2 つ出して 1 つ目を選択中にする', (tester) async {
      final currentPage = ValueNotifier(0);
      addTearDown(currentPage.dispose);
      await pumpPillSheetPageView(tester,
          currentPage: currentPage, pillSheetCount: 2);

      expect(
          find.descendant(
              of: find.byType(DotsIndicator), matching: find.byType(Material)),
          findsNWidgets(2));
      expect(selectedDots(tester), [0]);
    });

    for (final initialPage in [0, 1, 2]) {
      testWidgets('currentPage が $initialPage の時は、そのページから表示する', (tester) async {
        bindIPhoneDuoOuterView(tester);
        final currentPage = ValueNotifier(initialPage);
        addTearDown(currentPage.dispose);
        await pumpPillSheetPageView(tester,
            currentPage: currentPage, pillSheetCount: 3);

        final pillSheet = find.byKey(ValueKey('pill_sheet_$initialPage'));
        expect(tester.getSize(pillSheet).width,
            moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
        expect(tester.getCenter(pillSheet).dx,
            moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
        expect(selectedDots(tester), [initialPage]);
      });
    }

    for (final page in [1, 2]) {
      for (final (name, bindBefore, bindAfter, safeAreaRight) in [
        (
          '開いて',
          bindIPhoneDuoOuterView,
          bindIPhoneDuoInnerView,
          iPhoneDuoInnerSafeAreaRight
        ),
        (
          '閉じて',
          bindIPhoneDuoInnerView,
          bindIPhoneDuoOuterView,
          iPhoneDuoOuterSafeAreaRight
        ),
      ]) {
        testWidgets(
            '${page + 1} 枚目を表示している時に iPhone Duo を$nameも、中央のピルシート・ドット・currentPage は ${page + 1} 枚目のまま',
            (tester) async {
          bindBefore(tester);
          final currentPage = ValueNotifier(0);
          addTearDown(currentPage.dispose);
          await pumpPillSheetPageView(tester,
              currentPage: currentPage, pillSheetCount: 3);
          tester
              .widget<PageView>(find.byType(PageView))
              .controller!
              .jumpToPage(page);
          await tester.pump();
          expect(currentPage.value, page);

          bindAfter(tester);
          await tester.pump();

          expect(tester.takeException(), isNull);
          final pillSheet = find.byKey(ValueKey('pill_sheet_$page'));
          expect(tester.getSize(pillSheet).width,
              moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
          expect(tester.getCenter(pillSheet).dx,
              moreOrLessEquals(safeAreaRight / 2, epsilon: 0.1));
          expect(selectedDots(tester), [page]);
          expect(currentPage.value, page);
        });
      }
    }

    for (final (initialPage, tappedPage) in [(0, 2), (2, 0)]) {
      testWidgets(
          '${initialPage + 1} 枚目を表示している時に ${tappedPage + 1} 番目のドットを選ぶと、中央のピルシート・ドット・currentPage が ${tappedPage + 1} 枚目になる',
          (tester) async {
        bindIPhoneDuoOuterView(tester);
        final currentPage = ValueNotifier(initialPage);
        addTearDown(currentPage.dispose);
        await pumpPillSheetPageView(tester,
            currentPage: currentPage, pillSheetCount: 3);

        tester
            .widget<DotsIndicator>(find.byType(DotsIndicator))
            .onDotTapped(tappedPage);
        await tester.pumpAndSettle();

        expect(
            tester.getCenter(find.byKey(ValueKey('pill_sheet_$tappedPage'))).dx,
            moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
        expect(selectedDots(tester), [tappedPage]);
        expect(currentPage.value, tappedPage);
      });
    }
  });
}
