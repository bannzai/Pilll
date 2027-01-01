import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../helper/fake.dart';
import '../helper/purchase.dart';

void main() {
  group('#Purchase', () {
    /// ストアの確認画面が [code] のエラーで閉じた時の購入の結果
    Future<bool> purchaseWithStoreError({required PurchasesErrorCode code}) {
      analytics = FakeAnalytics();
      errorLogger = FakeErrorLogger();
      mockPurchasesMethodChannel(() async => throw PlatformException(code: '${code.index}'));
      return Purchase()(
        monthlyPackage,
        source: PaywallSource.appLaunch,
      );
    }

    test('利用者が購入の確認画面で取り消した時は false を返す', () async {
      expect(
          await purchaseWithStoreError(
              code: PurchasesErrorCode.purchaseCancelledError),
          isFalse);
    });

    test('失敗の記録に、押したプランと課金画面の入口が入る', () async {
      await purchaseWithStoreError(code: PurchasesErrorCode.purchaseCancelledError);

      final event = (analytics as FakeAnalytics).loggedEvents.singleWhere((event) => event.name == 'catched_purchase_exception');
      expect(event.parameters, containsPair('paywall_source', PaywallSource.appLaunch.value));
      expect(event.parameters, containsPair('package_type', 'monthly'));
      expect(event.parameters, containsPair('product_identifier', 'monthly_id'));
    });

    test('通信の失敗は、取り消しとして扱わず例外を投げる', () async {
      await expectLater(
          purchaseWithStoreError(code: PurchasesErrorCode.networkError),
          throwsA(anything));
    });

    test('ストアの問題は、取り消しとして扱わず例外を投げる', () async {
      await expectLater(
          purchaseWithStoreError(code: PurchasesErrorCode.storeProblemError),
          throwsA(anything));
    });
  });

  /// [purchaseOfferings] をストアから取った商品として、[provider] が返す「特別価格の方が安いか」を読む
  Future<bool> readCheaper({required ProviderListenable<bool> provider, required Offerings purchaseOfferings}) async {
    final container = ProviderContainer(overrides: [purchaseOfferingsProvider.overrideWith((ref) => purchaseOfferings)]);
    addTearDown(container.dispose);
    await container.read(purchaseOfferingsProvider.future);
    return container.read(provider);
  }

  group('#isAnnualSpecialOfferingCheaperProvider', () {
    test('特別価格の年額が通常の年額より安ければ true', () async {
      expect(
        await readCheaper(
          provider: isAnnualSpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            annualSpecialPrice: 25.99,
            annualPremiumPrice: 29.99,
            monthlySpecialPrice: 3.99,
            monthlyPremiumPrice: 3.49,
          ),
        ),
        isTrue,
      );
    });

    test('特別価格の年額が通常の年額より高ければ false', () async {
      expect(
        await readCheaper(
          provider: isAnnualSpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            annualSpecialPrice: 29.99,
            annualPremiumPrice: 25.99,
            monthlySpecialPrice: 3.49,
            monthlyPremiumPrice: 3.99,
          ),
        ),
        isFalse,
      );
    });

    test('特別価格の年額が通常の年額と同じなら false', () async {
      expect(
        await readCheaper(
          provider: isAnnualSpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            annualSpecialPrice: 29.99,
            annualPremiumPrice: 29.99,
            monthlySpecialPrice: 3.49,
            monthlyPremiumPrice: 3.99,
          ),
        ),
        isFalse,
      );
    });

    test('特別価格の年額が無ければ false', () async {
      expect(
        await readCheaper(
          provider: isAnnualSpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            annualSpecialPrice: null,
            annualPremiumPrice: 29.99,
            monthlySpecialPrice: 3.49,
            monthlyPremiumPrice: 3.99,
          ),
        ),
        isFalse,
      );
    });

    test('通常の年額が無ければ false', () async {
      expect(
        await readCheaper(
          provider: isAnnualSpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            annualSpecialPrice: 25.99,
            annualPremiumPrice: null,
            monthlySpecialPrice: 3.49,
            monthlyPremiumPrice: 3.99,
          ),
        ),
        isFalse,
      );
    });
  });

  group('#isMonthlySpecialOfferingCheaperProvider', () {
    test('特別価格の月額が通常の月額より安ければ true', () async {
      expect(
        await readCheaper(
          provider: isMonthlySpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            monthlySpecialPrice: 3.98,
            monthlyPremiumPrice: 3.99,
            annualSpecialPrice: 29.99,
            annualPremiumPrice: 25.99,
          ),
        ),
        isTrue,
      );
    });

    test('特別価格の月額が通常の月額より高ければ false', () async {
      expect(
        await readCheaper(
          provider: isMonthlySpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            monthlySpecialPrice: 3.99,
            monthlyPremiumPrice: 3.98,
            annualSpecialPrice: 25.99,
            annualPremiumPrice: 29.99,
          ),
        ),
        isFalse,
      );
    });

    test('特別価格の月額が通常の月額と同じなら false', () async {
      expect(
        await readCheaper(
          provider: isMonthlySpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            monthlySpecialPrice: 3.99,
            monthlyPremiumPrice: 3.99,
            annualSpecialPrice: 25.99,
            annualPremiumPrice: 29.99,
          ),
        ),
        isFalse,
      );
    });

    test('特別価格の月額が無ければ false', () async {
      expect(
        await readCheaper(
          provider: isMonthlySpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            monthlySpecialPrice: null,
            monthlyPremiumPrice: 3.99,
            annualSpecialPrice: 25.99,
            annualPremiumPrice: 29.99,
          ),
        ),
        isFalse,
      );
    });

    test('通常の月額が無ければ false', () async {
      expect(
        await readCheaper(
          provider: isMonthlySpecialOfferingCheaperProvider,
          purchaseOfferings: specialAndPremiumOfferings(
            monthlySpecialPrice: 3.98,
            monthlyPremiumPrice: null,
            annualSpecialPrice: 25.99,
            annualPremiumPrice: 29.99,
          ),
        ),
        isFalse,
      );
    });
  });

  group('#hasPurchasedAnyStoreProduct', () {
    test('購入履歴が無い場合はfalse', () {
      expect(hasPurchasedAnyStoreProduct(productIdentifiers: []), isFalse);
    });

    test('ストアで購入した商品がある場合はtrue', () {
      expect(
          hasPurchasedAnyStoreProduct(
              productIdentifiers: ['pilll_premium_annual']),
          isTrue);
    });

    test('運営の付与（rc_promoで始まる商品ID）だけの場合はfalse', () {
      expect(
          hasPurchasedAnyStoreProduct(
              productIdentifiers: ['rc_promo_LifetimeOffer_custom']),
          isFalse);
    });

    test('rc_promoを先頭以外に含む商品IDはストアで購入した商品として扱いtrue', () {
      expect(
          hasPurchasedAnyStoreProduct(
              productIdentifiers: ['pilll_rc_promo_annual']),
          isTrue);
    });

    test('運営の付与とストアで購入した商品の両方がある場合はtrue', () {
      expect(
          hasPurchasedAnyStoreProduct(productIdentifiers: [
            'rc_promo_LifetimeOffer_custom',
            'pilll_premium_annual'
          ]),
          isTrue);
    });
  });

  group('#lifetimeOfferEntitlementExpirationDate', () {
    // RevenueCatのSDKが返すentitlementを、期限と商品IDだけ指定して作る
    EntitlementInfo entitlementInfo(
        {required String identifier,
        required String productIdentifier,
        required String? expirationDate}) {
      return EntitlementInfo(identifier, true, false, '2026-12-16T04:14:26Z',
          '2026-12-16T04:14:26Z', productIdentifier, true,
          expirationDate: expirationDate);
    }

    test('運営が付与していない（LifetimeOffer以外のentitlementだけ）場合はnull', () {
      expect(
          lifetimeOfferEntitlementExpirationDate(
              entitlementInfos: EntitlementInfos({
            premiumEntitlements: entitlementInfo(
                identifier: premiumEntitlements,
                productIdentifier: 'pilll_premium_annual',
                expirationDate: '2027-12-16T04:14:26Z')
          }, {})),
          isNull);
    });

    test('付与の期限（UTCのISO 8601）を、同じ時刻の端末のタイムゾーンの日時として返す', () {
      final expirationDate = lifetimeOfferEntitlementExpirationDate(
          entitlementInfos: EntitlementInfos({
        lifetimeOfferEntitlements: entitlementInfo(
            identifier: lifetimeOfferEntitlements,
            productIdentifier: 'rc_promo_LifetimeOffer_custom',
            expirationDate: '2026-12-21T14:59:59Z')
      }, {}));
      expect(
          expirationDate!
              .isAtSameMomentAs(DateTime.utc(2026, 12, 21, 14, 59, 59)),
          isTrue);
      expect(expirationDate.isUtc, isFalse);
    });

    test('付与の期限にミリ秒が付いていても同じ時刻として返す', () {
      expect(
          lifetimeOfferEntitlementExpirationDate(
                  entitlementInfos: EntitlementInfos({
            lifetimeOfferEntitlements: entitlementInfo(
                identifier: lifetimeOfferEntitlements,
                productIdentifier: 'rc_promo_LifetimeOffer_custom',
                expirationDate: '2026-12-21T14:59:59.000Z')
          }, {}))!
              .isAtSameMomentAs(DateTime.utc(2026, 12, 21, 14, 59, 59)),
          isTrue);
    });

    test('LifetimeOfferのentitlementに期限が無い場合はnull', () {
      expect(
          lifetimeOfferEntitlementExpirationDate(
              entitlementInfos: EntitlementInfos({
            lifetimeOfferEntitlements: entitlementInfo(
                identifier: lifetimeOfferEntitlements,
                productIdentifier: 'rc_promo_LifetimeOffer_lifetime',
                expirationDate: null)
          }, {})),
          isNull);
    });
  });
}
