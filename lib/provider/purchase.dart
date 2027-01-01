import 'dart:io';

import 'package:flutter/cupertino.dart';

import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/secret/secret.dart';
import 'package:pilll/features/premium_introduction/paywall_source.dart';
import 'package:pilll/features/premium_introduction/util/discount_deadline.dart';
import 'package:pilll/features/premium_introduction/util/map_to_error.dart';
import 'package:pilll/features/premium_introduction/util/purchase_event_parameters.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/utils/environment.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/app_is_released.dart';

enum OfferingType { discount, specialOffering, premium }

extension OfferingTypeFunction on OfferingType {
  String get identifier {
    switch (this) {
      case OfferingType.discount:
        return 'Discount';
      case OfferingType.specialOffering:
        return 'Premium';
      case OfferingType.premium:
        return 'Premium3';
    }
  }
}

final _purchaseServiceProvider = Provider((ref) => PurchaseService());
final purchaseOfferingsProvider = FutureProvider(
  (ref) => ref.watch(_purchaseServiceProvider).fetchOfferings(),
);
final currentOfferingTypeProvider = Provider.family.autoDispose((
  ref,
  User user,
) {
  final isOverDiscountDeadline = ref.watch(
    isOverDiscountDeadlineProvider(
      discountEntitlementDeadlineDate: user.discountEntitlementDeadlineDate,
    ),
  );
  if (!user.hasDiscountEntitlement) {
    return OfferingType.premium;
  }
  if (isOverDiscountDeadline) {
    return OfferingType.premium;
  } else {
    return OfferingType.discount;
  }
});
final currentOfferingPackagesProvider = Provider.family.autoDispose<List<Package>, User>((ref, User user) {
  final currentOfferingType = ref.watch(currentOfferingTypeProvider(user));
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[currentOfferingType.identifier];
  if (offering != null) {
    return offering.availablePackages;
  }
  return [];
});
final annualPackageProvider = Provider.family.autoDispose((ref, User user) {
  final currentOfferingPackages = ref.watch(
    currentOfferingPackagesProvider(user),
  );
  return currentOfferingPackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.annual,
  );
});
final monthlyPackageProvider = Provider.family.autoDispose((ref, User user) {
  final currentOfferingPackages = ref.watch(
    currentOfferingPackagesProvider(user),
  );
  return currentOfferingPackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.monthly,
  );
});
final lifetimePackageProvider = Provider.family.autoDispose((ref, User user) {
  final currentOfferingPackages = ref.watch(
    currentOfferingPackagesProvider(user),
  );
  return currentOfferingPackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.lifetime,
  );
});
final monthlyPremiumPackageProvider = Provider.autoDispose((ref) {
  const premiumPackageOfferingType = OfferingType.premium;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[premiumPackageOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.monthly,
  );
});

/// 割引も特別価格も付かない、通常の年額プランを返すProvider。取得中・取得に失敗した時・Offeringに年額プランが無い時はnullを返す
final annualPremiumPackageProvider = Provider.autoDispose((ref) {
  return ref
      .watch(purchaseOfferingsProvider)
      .valueOrNull
      ?.all[OfferingType.premium.identifier]
      ?.availablePackages
      .firstWhereOrNull((element) => element.packageType == PackageType.annual);
});
final annualSpecialOfferingPackageProvider = Provider.autoDispose((ref) {
  const specialOfferingPackageOfferingType = OfferingType.specialOffering;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[specialOfferingPackageOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.annual,
  );
});
final monthlySpecialOfferingPackageProvider = Provider.autoDispose((ref) {
  const specialOfferingPackageOfferingType = OfferingType.specialOffering;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[specialOfferingPackageOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.monthly,
  );
});

/// 特別価格の年額が、通常の年額より安いかどうかを返すProvider。同じ値段の時と、どちらかの値段が取れない時はfalseを返す
///
/// ストアの値段は国ごとに決まり、特別価格の方が高い国もあるため、特別オファーを案内する前に比べる (https://github.com/bannzai/Pilll/issues/2387)
final isAnnualSpecialOfferingCheaperProvider = Provider.autoDispose<bool>((ref) {
  final annualSpecialOfferingPackage = ref.watch(annualSpecialOfferingPackageProvider);
  final annualPremiumPackage = ref.watch(annualPremiumPackageProvider);
  if (annualSpecialOfferingPackage == null || annualPremiumPackage == null) {
    return false;
  }
  return annualSpecialOfferingPackage.storeProduct.price < annualPremiumPackage.storeProduct.price;
});

/// 特別価格の月額が、通常の月額より安いかどうかを返すProvider。falseを返す条件と比べる理由は [isAnnualSpecialOfferingCheaperProvider] と同じ
final isMonthlySpecialOfferingCheaperProvider = Provider.autoDispose<bool>((ref) {
  final monthlySpecialOfferingPackage = ref.watch(monthlySpecialOfferingPackageProvider);
  final monthlyPremiumPackage = ref.watch(monthlyPremiumPackageProvider);
  if (monthlySpecialOfferingPackage == null || monthlyPremiumPackage == null) {
    return false;
  }
  return monthlySpecialOfferingPackage.storeProduct.price < monthlyPremiumPackage.storeProduct.price;
});
final monthlyDiscountPackageProvider = Provider.autoDispose((ref) {
  const discountOfferingType = OfferingType.discount;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[discountOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.monthly,
  );
});
final lifetimeDiscountPackageProvider = Provider.autoDispose((ref) {
  const limitedPackageOfferingType = OfferingType.discount;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[limitedPackageOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.lifetime,
  );
});
final lifetimePremiumPackageProvider = Provider.autoDispose((ref) {
  const premiumPackageOfferingType = OfferingType.premium;
  final offering = ref.watch(purchaseOfferingsProvider).valueOrNull?.all[premiumPackageOfferingType.identifier];
  if (offering == null) {
    return null;
  }
  return offering.availablePackages.firstWhereOrNull(
    (element) => element.packageType == PackageType.lifetime,
  );
});
final lifetimeDiscountRateProvider = Provider.autoDispose<double?>((ref) {
  final appIsReleased = ref.watch(appIsReleasedProvider).valueOrNull ?? false;
  if (!appIsReleased) {
    return null;
  }

  final lifetimeDiscount = ref.watch(lifetimeDiscountPackageProvider);
  final lifetimePremium = ref.watch(lifetimePremiumPackageProvider);

  if (lifetimeDiscount == null || lifetimePremium == null) {
    return null;
  }

  final discountePrice = lifetimeDiscount.storeProduct.price;
  final premiumPrice = lifetimePremium.storeProduct.price;

  if (premiumPrice <= 0) {
    return null;
  }

  final discountRate = ((premiumPrice - discountePrice) / premiumPrice) * 100;
  return discountRate;
});

final purchaseProvider = Provider((ref) => Purchase());

class Purchase {
  /// 購入が完了したら true、利用者が購入の確認画面で取り消したら false を返す。
  /// ストアのエラー・通信の失敗など、取り消し以外の失敗は例外を投げる。
  Future<bool> call(Package package, {required PaywallSource source}) async {
    try {
      // purchases_flutter v9から購入APIの戻り値がCustomerInfoではなくPurchaseResultになった。
      // v10でpurchasePackageがdeprecatedになったためpurchase(PurchaseParams)を使う
      final purchaseResult = await Purchases.purchase(PurchaseParams.package(package));
      final purchaserInfo = purchaseResult.customerInfo;
      final premiumEntitlement = purchaserInfo.entitlements.all[premiumEntitlements];
      if (premiumEntitlement == null) {
        throw AssertionError(L.unexpectedPremiumEntitlementsIsNotExists);
      }
      if (!premiumEntitlement.isActive) {
        throw AlertError(L.purchaseErrorPurchasePendingError);
      }
      analytics.logEvent(
        name: 'purchase_succeeded',
        parameters: purchaseEventParameters(package: package, source: source),
      );
      await callUpdatePurchaseInfo(purchaserInfo);
      return true;
    } on PlatformException catch (exception, stack) {
      analytics.logEvent(
        name: 'catched_purchase_exception',
        parameters: {
          'code': exception.code,
          'details': exception.details.toString(),
          'message': exception.message,
          ...purchaseEventParameters(package: package, source: source),
        },
      );
      final newException = mapToDisplayedException(exception);
      if (newException == null) {
        return Future.value(false);
      }
      errorLogger.recordError(exception, stack);
      throw newException;
    } catch (exception, stack) {
      analytics.logEvent(
        name: 'catched_purchase_anonymous',
        parameters: {'exception_type': exception.runtimeType.toString()},
      );
      errorLogger.recordError(exception, stack);
      rethrow;
    }
  }
}

class PurchaseService {
  Future<Offerings> fetchOfferings() async {
    try {
      Offerings offerings = await Purchases.getOfferings();
      debugPrint('[bannzai] ${offerings.all}');
      return offerings;
    } catch (exception, stack) {
      errorLogger.recordError(exception, stack);
      debugPrint(exception.toString());
      rethrow;
    }
  }
}

const premiumEntitlements = 'Premium';

Future<void> callUpdatePurchaseInfo(CustomerInfo info) async {
  analytics.logEvent(name: 'start_update_purchase_info');
  final uid = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    errorLogger.recordError(
      'unexpected uid is not found when purchase info is update',
      StackTrace.current,
    );
    return;
  }

  final updatePurchaseInfo = UpdatePurchaseInfo(DatabaseConnection(uid));
  final premiumEntitlement = info.entitlements.all[premiumEntitlements];
  try {
    analytics.logEvent(name: 'call_update_purchase_info');
    await updatePurchaseInfo(
      // Premium entitlement が無い CustomerInfo (解約・返金で消えた後の更新) では isPremium を false に戻す
      isActivated: premiumEntitlement?.isActive ?? false,
      entitlementIdentifier: premiumEntitlement?.identifier,
      premiumPlanIdentifier: premiumEntitlement?.productIdentifier,
      purchaseAppID: info.originalAppUserId,
      activeSubscriptions: info.activeSubscriptions,
      originalPurchaseDate: info.originalPurchaseDate,
    );
    analytics.logEvent(name: 'end_update_purchase_info');
  } catch (exception, stack) {
    errorLogger.recordError(exception, stack);
  }
}

Future<void> syncPurchaseInfo() async {
  analytics.logEvent(name: 'start_sync_purchase_info');
  final uid = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    errorLogger.recordError(
      'unexpected uid is not found when purchase info to sync',
      StackTrace.current,
    );
    return;
  }

  try {
    analytics.logEvent(name: 'call_service_sync_purchase_info');
    await SyncPurchaseInfo(DatabaseConnection(uid))(
      isActivated: (await Purchases.getCustomerInfo()).entitlements.all[premiumEntitlements]?.isActive ?? false,
    );
    analytics.logEvent(name: 'end_sync_purchase_info');
  } catch (exception, stack) {
    errorLogger.recordError(exception, stack);
  }
}

Future<void> initializePurchase(String uid) async {
  await Purchases.setLogLevel(
    Environment.isDevelopment ? LogLevel.debug : LogLevel.info,
  );
  Purchases.configure(
    PurchasesConfiguration(
      Platform.isIOS ? Secret.revenueCatPublicAPIKeyIOS : Secret.revenueCatPublicAPIKeyAndroid,
    )..appUserID = uid,
  );
  Purchases.addCustomerInfoUpdateListener(callUpdatePurchaseInfo);
  await syncPurchaseInfo();
}

/// RevenueCatのEntitlementInfo.productIdentifierに"lifetime"が含まれるかで判定するProvider
///
/// customerInfoの取得に失敗した場合はfalse（未購入が確定）に丸めずAsyncErrorにする。
/// 購入済みかどうか判定できないため、参照側では非表示などの安全側に倒して扱うこと
final isLifetimePurchasedProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  try {
    final customerInfo = await Purchases.getCustomerInfo();
    final premiumEntitlement = customerInfo.entitlements.all[premiumEntitlements];
    if (premiumEntitlement == null || !premiumEntitlement.isActive) {
      return false;
    }
    final productIdentifier = premiumEntitlement.productIdentifier;
    return productIdentifier.toLowerCase().contains('lifetime');
  } catch (e, stack) {
    errorLogger.recordError(e, stack);
    rethrow;
  }
});

/// RevenueCatに購入済み商品が1件以上あるかを返すProvider。
///
/// 失効・解約済みを含む購入履歴で判定する。取得に失敗した場合は未購入扱いにせず、
/// 参照側でオファーを表示しない安全側へ倒せるようAsyncErrorを維持する。
final hasPurchasedAnyProductProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    final customerInfo = await Purchases.getCustomerInfo();
    return hasPurchasedAnyStoreProduct(
      productIdentifiers: customerInfo.allPurchasedProductIdentifiers,
    );
  } catch (e, stack) {
    errorLogger.recordError(e, stack);
    rethrow;
  }
});

/// ストアで購入した商品が1件以上あるかを返す。
///
/// RevenueCatが運営の付与（promotional entitlement）を表す商品IDは `rc_promo` で始まり、購入履歴と同じ一覧に入る。
/// 付与は利用者の購入ではないため、購入履歴から除く。
bool hasPurchasedAnyStoreProduct({required List<String> productIdentifiers}) {
  return productIdentifiers.any((productIdentifier) => !productIdentifier.startsWith('rc_promo'));
}

/// 運営が利用者ごとに期限付きで付与する、買い切りオファーの対象であることを表すRevenueCatのentitlement
///
/// 付与は秘密のAPIキーが要るRevenueCatのAPIからだけ行え、アプリ（公開SDKキー）からは付与できない。付与の手順は lib/features/lifetime_offer/README.md
const lifetimeOfferEntitlements = 'LifetimeOffer';

/// 運営が付与した買い切りオファーのentitlementの期限を返すProvider
///
/// 付与されていない場合はnullを返す。期限を過ぎたかどうかは参照側で現在時刻と比べる。
/// 取得に失敗した場合はAsyncErrorになり、参照側では付与なしとして通常の表示条件に戻す。
final lifetimeOfferEntitlementExpirationDateProvider = FutureProvider.autoDispose<DateTime?>((ref) async {
  try {
    return lifetimeOfferEntitlementExpirationDate(entitlementInfos: (await Purchases.getCustomerInfo()).entitlements);
  } catch (e, stack) {
    errorLogger.recordError(e, stack);
    rethrow;
  }
});

/// RevenueCatのentitlementの一覧から、運営が付与した買い切りオファー（lifetimeOfferEntitlements）の期限を端末のタイムゾーンで返す。
/// 付与されていない場合はnullを返す。
DateTime? lifetimeOfferEntitlementExpirationDate({required EntitlementInfos entitlementInfos}) {
  final expirationDate = entitlementInfos.all[lifetimeOfferEntitlements]?.expirationDate;
  if (expirationDate == null) {
    return null;
  }
  return DateTime.parse(expirationDate).toLocal();
}
