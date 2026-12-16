import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/provider/purchase.dart';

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
}
