import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// ストアの商品のうち、購入ボタンの表示に使う価格と通貨だけを差し替えた Fake
class _FakeStoreProduct extends Fake implements StoreProduct {
  _FakeStoreProduct(
      {required this.fakePrice,
      required this.fakePriceString,
      required this.fakeCurrencyCode});

  /// 商品の価格の数値。1 日あたりの金額の計算元
  final double fakePrice;

  /// ストアが返す、通貨の記号が付いた価格の文字列
  final String fakePriceString;

  /// 商品の通貨の ISO 4217 コード (例: USD)
  final String fakeCurrencyCode;

  @override
  double get price => fakePrice;

  @override
  String get priceString => fakePriceString;

  @override
  String get currencyCode => fakeCurrencyCode;
}

/// 購入ボタンに渡す Package のうち、商品だけを差し替えた Fake
class _FakePackage extends Fake implements Package {
  _FakePackage({required this.fakeStoreProduct});

  /// この Package が売る商品
  final StoreProduct fakeStoreProduct;

  @override
  StoreProduct get storeProduct => fakeStoreProduct;
}

void main() {
  group('#AnnualPurchaseButton', () {
    testWidgets('表示言語が ja で商品の通貨が USD の場合、1 日あたりの金額がドルの記号で表示される',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AnnualPurchaseButton(
              monthlyPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 2.99,
                    fakePriceString: '\$2.99',
                    fakeCurrencyCode: 'USD'),
              ),
              annualPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 27.49,
                    fakePriceString: '\$27.49',
                    fakeCurrencyCode: 'USD'),
              ),
              monthlyPremiumPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 2.99,
                    fakePriceString: '\$2.99',
                    fakeCurrencyCode: 'USD'),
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

    testWidgets('表示言語が ja で商品の通貨が JPY の場合、1 日あたりの金額が円の記号で表示される',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AnnualPurchaseButton(
              monthlyPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 480,
                    fakePriceString: '¥480',
                    fakeCurrencyCode: 'JPY'),
              ),
              annualPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 3600,
                    fakePriceString: '¥3,600',
                    fakeCurrencyCode: 'JPY'),
              ),
              monthlyPremiumPackage: _FakePackage(
                fakeStoreProduct: _FakeStoreProduct(
                    fakePrice: 480,
                    fakePriceString: '¥480',
                    fakeCurrencyCode: 'JPY'),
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
