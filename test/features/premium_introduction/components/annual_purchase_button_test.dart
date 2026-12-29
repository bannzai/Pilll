import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/purchase.dart';

import '../../../helper/fake.dart';

void main() {
  group('#AnnualPurchaseButton', () {
    testWidgets('表示言語が ja で商品の通貨が USD の場合、1 日あたりの金額がドルの記号で表示される', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AnnualPurchaseButton(
              monthlyPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 2.99, fakePriceString: '\$2.99', fakeCurrencyCode: 'USD'),
              ),
              annualPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 27.49, fakePriceString: '\$27.49', fakeCurrencyCode: 'USD'),
              ),
              monthlyPremiumPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 2.99, fakePriceString: '\$2.99', fakeCurrencyCode: 'USD'),
              ),
              offeringType: OfferingType.premium,
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('\$27.49/年'), findsOneWidget);
      expect(find.text('(\$0.08/日)'), findsOneWidget);
    });

    testWidgets('表示言語が ja で商品の通貨が JPY の場合、1 日あたりの金額が円の記号で表示される', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AnnualPurchaseButton(
              monthlyPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 480, fakePriceString: '¥480', fakeCurrencyCode: 'JPY'),
              ),
              annualPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 3600, fakePriceString: '¥3,600', fakeCurrencyCode: 'JPY'),
              ),
              monthlyPremiumPackage: FakeRevenueCatPackage(
                fakeStoreProduct: FakeStoreProduct(fakePrice: 480, fakePriceString: '¥480', fakeCurrencyCode: 'JPY'),
              ),
              offeringType: OfferingType.premium,
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('¥3,600/年'), findsOneWidget);
      expect(find.text('(¥9.86/日)'), findsOneWidget);
    });
  });
}
