import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/l10n/app_localizations.dart';

import '../../../helper/fake.dart';

void main() {
  group('#MonthlyPurchaseButton', () {
    testWidgets('表示言語が ja で商品の通貨が USD の場合、1 日あたりの金額がドルの記号で表示される', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MonthlyPurchaseButton(
              monthlyPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 2.99, fakePriceString: '\$2.99', fakeCurrencyCode: 'USD'),
              ),
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('\$2.99/月'), findsOneWidget);
      expect(find.text('\$0.10/日'), findsOneWidget);
    });

    testWidgets('表示言語が ja で商品の通貨が JPY の場合、1 日あたりの金額が円の記号で表示される', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MonthlyPurchaseButton(
              monthlyPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 480, fakePriceString: '¥480', fakeCurrencyCode: 'JPY'),
              ),
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('¥480/月'), findsOneWidget);
      expect(find.text('¥16.00/日'), findsOneWidget);
    });
  });
}
