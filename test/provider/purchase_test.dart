import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

void main() {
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
