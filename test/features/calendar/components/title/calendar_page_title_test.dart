import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/calendar/components/title/calendar_page_title.dart';

void main() {
  group("IconButton", () {
    for (final (page, isPreviousEnabled, isNextEnabled) in [(0, false, true), (1, true, true), (2, true, true), (3, true, false)]) {
      testWidgets('4 か月分のうち ${page + 1} か月目を表示している時、前の月のボタンは${isPreviousEnabled ? "有効" : "無効"}、次の月のボタンは${isNextEnabled ? "有効" : "無効"}', (
        WidgetTester tester,
      ) async {
        final pageController = PageController(initialPage: page);
        addTearDown(pageController.dispose);
        final pageNotifier = ValueNotifier(page);
        addTearDown(pageNotifier.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: CalendarPageTitle(displayedMonth: DateTime(2020, 9), page: pageNotifier, pageController: pageController, pageCount: 4),
            ),
          ),
        );

        expect(tester.widgetList<IconButton>(find.byType(IconButton)).map((iconButton) => iconButton.onPressed != null).toList(), [
          isPreviousEnabled,
          isNextEnabled,
        ]);
      });
    }
  });
}
