import 'package:mockito/mockito.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// テスト用のプランに共通の、表示元の offering
const _presentedOfferingContext =
    PresentedOfferingContext('offering', null, null);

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

/// ストアの確認画面を出さずに、[results] を先頭から順に購入の結果にする Fake
class FakePurchase extends Fake implements Purchase {
  FakePurchase({required this.results});

  /// 購入 1 回ごとの結果。bool なら購入の結果として返し、それ以外なら例外として投げる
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
    throw result;
  }
}
