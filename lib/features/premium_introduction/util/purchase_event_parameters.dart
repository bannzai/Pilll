import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 購入に関わる Analytics のイベントに共通で付ける、プラン ([package]) と課金画面の入口 ([source]) のパラメータ
Map<String, String> purchaseEventParameters({required Package package, required PaywallSource source}) => {
      'paywall_source': source.value,
      'package_type': package.packageType.name,
      'product_identifier': package.storeProduct.identifier,
    };
