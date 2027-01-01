import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart' hide Fake;
import 'package:mockito/mockito.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// テスト用のプランに共通の、表示元の offering
const _presentedOfferingContext = PresentedOfferingContext('offering', null, null);

/// テスト用の月額プラン
const monthlyPackage = Package(
  'monthly',
  PackageType.monthly,
  StoreProduct('monthly_id', '', '', 480, '¥480', 'JPY'),
  _presentedOfferingContext,
);

/// テスト用の年額プラン
const annualPackage = Package(
  'annual',
  PackageType.annual,
  StoreProduct('annual_id', '', '', 3600, '¥3,600', 'JPY'),
  _presentedOfferingContext,
);

/// テスト用の買い切りプラン
const lifetimePackage = Package(
  'lifetime',
  PackageType.lifetime,
  StoreProduct('lifetime_id', '', '', 12000, '¥12,000', 'JPY'),
  _presentedOfferingContext,
);

/// 特別価格の Offering と通常の価格の Offering に、渡した値段のプランを入れた Offerings を返す。null の値段のプランは入れない
Offerings specialAndPremiumOfferings({
  required double? annualSpecialPrice,
  required double? annualPremiumPrice,
  required double? monthlySpecialPrice,
  required double? monthlyPremiumPrice,
}) {
  /// [offeringType] の Offering に、null でない値段の年額と月額のプランを入れて返す
  Offering buildOffering({required OfferingType offeringType, required double? annualPrice, required double? monthlyPrice}) => Offering(
        offeringType.identifier,
        '',
        const {},
        [
          if (annualPrice != null)
            Package('annual', PackageType.annual, StoreProduct('annual_id', '', '', annualPrice, '$annualPrice', 'USD'), _presentedOfferingContext),
          if (monthlyPrice != null)
            Package('monthly', PackageType.monthly, StoreProduct('monthly_id', '', '', monthlyPrice, '$monthlyPrice', 'USD'), _presentedOfferingContext),
        ],
      );
  return Offerings({
    for (final offering in [
      buildOffering(offeringType: OfferingType.specialOffering, annualPrice: annualSpecialPrice, monthlyPrice: monthlySpecialPrice),
      buildOffering(offeringType: OfferingType.premium, annualPrice: annualPremiumPrice, monthlyPrice: monthlyPremiumPrice),
    ])
      offering.identifier: offering,
  });
}

/// 自動更新を止めて期限が残っているテスト用の契約
const unsubscribedEntitlementInfo = EntitlementInfo(
  'Premium',
  true,
  false,
  '2026-12-01T00:00:00Z',
  '2026-12-01T00:00:00Z',
  'monthly_id',
  false,
  expirationDate: '2026-12-31T00:00:00Z',
  unsubscribeDetectedAt: '2026-12-20T00:00:00Z',
);

/// ストアの確認画面を出さずに、[results] を先頭から順に購入の結果にする Fake
class FakePurchase extends Fake implements Purchase {
  FakePurchase({required this.results});

  /// 購入 1 回ごとの結果。bool なら購入の結果として返し、Future なら完了を待って返し、それ以外なら例外として投げる
  final List<Object> results;

  /// 購入を始めたプラン (始めた順)
  final purchasedPackages = <Package>[];

  @override
  Future<bool> call(Package package, {required PaywallSource source}) async {
    purchasedPackages.add(package);
    final result = results[purchasedPackages.length - 1];
    if (result is bool) {
      return result;
    }
    if (result is Future<bool>) {
      return result;
    }
    throw result;
  }
}

/// purchases_flutter の platform channel が getCustomerInfo で返す値。entitlements と managementURL 以外は判定に使わない値
Map<String, dynamic> customerInfoJSON({required Map<String, dynamic> entitlements, required String? managementURL}) => {
      'entitlements': {'all': entitlements, 'active': <String, dynamic>{}, 'verification': 'NOT_REQUESTED'},
      'allPurchaseDates': <String, dynamic>{},
      'activeSubscriptions': <String>[],
      'allPurchasedProductIdentifiers': <String>[],
      'nonSubscriptionTransactions': <Map<String, dynamic>>[],
      'firstSeen': '2026-12-01T00:00:00Z',
      'originalAppUserId': 'user_id',
      'allExpirationDates': <String, dynamic>{},
      'requestDate': '2026-12-25T00:00:00Z',
      'managementURL': managementURL,
    };

/// RevenueCat の SDK がネイティブに送る呼び出しの応答を、テストの間だけ [handler] の結果に差し替える
void mockPurchasesMethodChannel(Future<Object?> Function() handler) {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('purchases_flutter');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) => handler());
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}
