import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/features/before_pill_sheet_group_history/component/pill_sheet.dart';
import 'package:pilll/features/before_pill_sheet_group_history/page.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/user.dart';

import '../../helper/iphone_duo.dart';
import '../../helper/mock.mocks.dart';
import '../../helper/fake.dart';
import '../../helper/pill_sheet_page_fixture.dart';

void main() {
  setUp(setUpPillSheetPageTest);

  group('#BeforePillSheetGroupHistoryPage', () {
    testWidgets('iPhone Duo の外側の画面で、ヘッダーとピルシートの横スクロールは時刻・電波の列の手前で止まる',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            userProvider.overrideWith((ref) => Stream.value(premiumUser)),
            customerInfoProviderOverride(premiumCustomerInfo),
            settingProvider
                .overrideWith((ref) => Stream.value(settingWithoutReminder)),
            beforePillSheetGroupProvider
                .overrideWith((ref) async => twoPillSheetsGroup),
            latestPillSheetGroupProvider.overrideWith((ref) => Stream.value(
                twoPillSheetsGroup.copyWith(id: 'latest_group_id'))),
          ],
          child: const MaterialApp(home: BeforePillSheetGroupHistoryPage()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
      expect(tester.getRect(find.byType(PageView)).right,
          iPhoneDuoOuterSafeAreaRight);
      // 画面幅ではなく使える幅からページ幅を決め、ピルシートが縮まず中央に出る
      expect(
          tester
              .getSize(find.byType(HistoricalPillsheetGroupPagePillSheet).first)
              .width,
          moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
      expect(
          tester
              .getCenter(
                  find.byType(HistoricalPillsheetGroupPagePillSheet).first)
              .dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
    });

    testWidgets('前回のピルシートグループが無い時も、画面は時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProvider.overrideWith((ref) => Stream.value(premiumUser)),
            customerInfoProviderOverride(premiumCustomerInfo),
            settingProvider
                .overrideWith((ref) => Stream.value(settingWithoutReminder)),
            beforePillSheetGroupProvider.overrideWith((ref) async => null),
            latestPillSheetGroupProvider
                .overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(home: BeforePillSheetGroupHistoryPage()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);
    });

    testWidgets('2 枚目を表示している時に iPhone Duo を閉じても、2 枚目が中央に残り、期間も 2 枚目のまま',
        (tester) async {
      bindIPhoneDuoInnerView(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
            userProvider.overrideWith((ref) => Stream.value(premiumUser)),
            customerInfoProviderOverride(premiumCustomerInfo),
            settingProvider
                .overrideWith((ref) => Stream.value(settingWithoutReminder)),
            beforePillSheetGroupProvider
                .overrideWith((ref) async => twoPillSheetsGroup),
            latestPillSheetGroupProvider.overrideWith((ref) => Stream.value(
                twoPillSheetsGroup.copyWith(id: 'latest_group_id'))),
          ],
          child: const MaterialApp(home: BeforePillSheetGroupHistoryPage()),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('2022/03/01 ~ 2022/03/28'), findsOneWidget);
      tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
      await tester.pump();
      expect(find.text('2022/03/29 ~ 2022/04/25'), findsOneWidget);

      bindIPhoneDuoOuterView(tester);
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      final secondPillSheet = find.byWidgetPredicate((widget) =>
          widget is HistoricalPillsheetGroupPagePillSheet &&
          widget.pillSheet.id == 'sheet_2');
      expect(tester.getSize(secondPillSheet).width,
          moreOrLessEquals(PillSheetViewLayout.width, epsilon: 0.1));
      expect(tester.getCenter(secondPillSheet).dx,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight / 2, epsilon: 0.1));
      expect(find.text('2022/03/29 ~ 2022/04/25'), findsOneWidget);
    });
  });
}
