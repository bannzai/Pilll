import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/features/premium_introduction/components/annual_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/monthly_purchase_button.dart';
import 'package:pilll/features/premium_introduction/components/purchase_buttons.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/purchase.dart';

import '../../../helper/fake.dart';

void main() {
  group('#PurchaseButtons', () {
    /// 表示言語を [locale] にして、幅 [width] の画面に購入ボタンを並べる。
    ///
    /// flutter_test の既定のフォントは 1 文字の幅が文字の大きさと同じで、実機のフォントより広い。はみ出しには実機より厳しい条件になる
    Future<void> pumpPurchaseButtons(WidgetTester tester, {required Locale locale, required double width, required OfferingType offeringType}) async {
      final originalL = L;
      addTearDown(() => L = originalL);
      L = lookupAppLocalizations(locale);
      tester.view.physicalSize = Size(width, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final isLoading = ValueNotifier(false);
      addTearDown(isLoading.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              // MaterialApp の locale に渡すと、Flutter が翻訳を持たない言語 (ps) で警告の例外が出て、はみ出しの例外と区別できない
              body: Builder(
                builder: (context) => Localizations.override(
                  context: context,
                  locale: locale,
                  child: PurchaseButtons(
                    source: PaywallSource.appLaunch,
                    offeringType: offeringType,
                    monthlyPackage: FakeRevenueCatPackage(
                      fakeStoreProduct: FakeStoreProduct(fakePrice: 2.99, fakePriceString: '\$2.99', fakeCurrencyCode: 'USD'),
                    ),
                    annualPackage: FakeRevenueCatPackage(
                      fakeStoreProduct: FakeStoreProduct(fakePrice: 27.49, fakePriceString: '\$27.49', fakeCurrencyCode: 'USD'),
                    ),
                    lifetimePackage: null,
                    monthlyPremiumPackage: FakeRevenueCatPackage(
                      fakeStoreProduct: FakeStoreProduct(fakePrice: 3.99, fakePriceString: '\$3.99', fakeCurrencyCode: 'USD'),
                    ),
                    isLoading: isLoading,
                    lifetimeDiscountRate: null,
                    lifetimePremiumPackage: null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 402 は iPhone 16 Pro、320 は iPhone で最も狭い画面の幅
    for (final width in [402.0, 320.0]) {
      for (final locale in AppLocalizations.supportedLocales) {
        testWidgets('表示言語が $locale で幅 $width の画面の場合、月額と年額のボタンと割引の札が画面の幅に収まる', (tester) async {
          await pumpPurchaseButtons(tester, locale: locale, width: width, offeringType: OfferingType.premium);

          expect(tester.takeException(), isNull);
          // 27.49 / (2.99 * 12) = 0.766... なので 23% の割引
          for (final finder in [find.byType(MonthlyPurchaseButton), find.byType(AnnualPurchaseButton), find.text('23％OFF')]) {
            expect(tester.getRect(finder).left, greaterThanOrEqualTo(0));
            expect(tester.getRect(finder).right, lessThanOrEqualTo(width));
          }
        });

        testWidgets('表示言語が $locale で幅 $width の画面で割引の期限内の場合、通常の月額と比べた長い割引の札も画面の幅に収まる', (tester) async {
          await pumpPurchaseButtons(tester, locale: locale, width: width, offeringType: OfferingType.discount);

          expect(tester.takeException(), isNull);
          // 27.49 / (3.99 * 12) = 0.574... なので 42% の割引
          for (final finder in [
            find.byType(MonthlyPurchaseButton),
            find.byType(AnnualPurchaseButton),
            find.ancestor(of: find.text(L.offPercentForMonthlyPremiumPackage(42)), matching: find.byType(Container)).first,
          ]) {
            expect(tester.getRect(finder).left, greaterThanOrEqualTo(0));
            expect(tester.getRect(finder).right, lessThanOrEqualTo(width));
          }
        });
      }
    }

    testWidgets('表示言語が ja で自然な幅のまま画面に収まる場合、ボタンは縮まない', (tester) async {
      // flutter_test の既定のフォントでは、行の自然な幅は 396 になる
      await pumpPurchaseButtons(tester, locale: const Locale('ja'), width: 402, offeringType: OfferingType.premium);

      for (final finder in [find.byType(MonthlyPurchaseButton), find.byType(AnnualPurchaseButton)]) {
        // getRect は縮めた後の画面上の大きさ、getSize は縮める前の大きさ
        expect(tester.getRect(finder).width, moreOrLessEquals(tester.getSize(finder).width));
      }
    });

    testWidgets('表示言語が kk で自然な幅では画面に収まらない場合、ボタンは縮み、左右に余白が付く', (tester) async {
      await pumpPurchaseButtons(tester, locale: const Locale('kk'), width: 402, offeringType: OfferingType.premium);

      expect(tester.getRect(find.byType(MonthlyPurchaseButton)).width, lessThan(tester.getSize(find.byType(MonthlyPurchaseButton)).width));
      expect(tester.getRect(find.byType(MonthlyPurchaseButton)).left, moreOrLessEquals(22));
      expect(tester.getRect(find.byType(AnnualPurchaseButton)).right, moreOrLessEquals(402 - 22));
    });

    testWidgets('画面の幅が行の自然な幅と同じ場合は縮まず、1 狭い場合は左右に余白が付いて縮む', (tester) async {
      await pumpPurchaseButtons(tester, locale: const Locale('ja'), width: 402, offeringType: OfferingType.premium);
      final naturalWidth = tester.getRect(find.byType(AnnualPurchaseButton)).right - tester.getRect(find.byType(MonthlyPurchaseButton)).left;

      await pumpPurchaseButtons(tester, locale: const Locale('ja'), width: naturalWidth, offeringType: OfferingType.premium);
      expect(tester.getRect(find.byType(MonthlyPurchaseButton)).left, moreOrLessEquals(0));
      expect(tester.getRect(find.byType(AnnualPurchaseButton)).right, moreOrLessEquals(naturalWidth));

      await pumpPurchaseButtons(tester, locale: const Locale('ja'), width: naturalWidth - 1, offeringType: OfferingType.premium);
      expect(tester.getRect(find.byType(MonthlyPurchaseButton)).left, moreOrLessEquals(22));
      expect(tester.getRect(find.byType(AnnualPurchaseButton)).right, moreOrLessEquals(naturalWidth - 1 - 22));
    });

    // 縮まない ja と縮む kk
    for (final lang in ['ja', 'kk']) {
      testWidgets('表示言語が $lang の場合、配置の前に見積もる大きさが実際の大きさと一致する', (tester) async {
        await pumpPurchaseButtons(tester, locale: Locale(lang), width: 402, offeringType: OfferingType.premium);

        final renderBox = tester.renderObject<RenderBox>(find.byWidgetPredicate((widget) => widget.runtimeType.toString() == '_MarginWhenShrunk'));
        expect(renderBox.getDryLayout(renderBox.constraints), renderBox.size);
      });
    }
  });
}
