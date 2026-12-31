import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 本人の意思で自動更新を止めて、期限がまだ残っているかどうかを返す。
///
/// 買い切りは期限が無いため false。支払いの失敗による停止は本人の意思ではないため false。
/// 各項目の値の入り方の出典: purchases_flutter の EntitlementInfo の説明 (https://github.com/RevenueCat/purchases-flutter/blob/main/lib/models/entitlement_info_wrapper.dart)
bool isUnsubscribedBeforeExpiration({required EntitlementInfo entitlementInfo, required DateTime now}) {
  final entitlementInfoExpirationDate = entitlementInfo.expirationDate;
  return entitlementInfo.isActive &&
      entitlementInfoExpirationDate != null &&
      DateTime.parse(entitlementInfoExpirationDate).isAfter(now) &&
      entitlementInfo.unsubscribeDetectedAt != null &&
      entitlementInfo.billingIssueDetectedAt == null;
}

/// RevenueCat の Premium の entitlement を返す。購入したことが無い時は null。
/// 取得に失敗した時は AsyncError になり、参照側は理由を聞く画面を出さない。
final premiumEntitlementInfoProvider = FutureProvider.autoDispose<EntitlementInfo?>((ref) async {
  try {
    return (await Purchases.getCustomerInfo()).entitlements.all[premiumEntitlements];
  } catch (e, stack) {
    errorLogger.recordError(e, stack);
    rethrow;
  }
});

/// 契約したストアの、定期購入の管理画面の URL を返す。別の OS で契約した人にも、契約した側のストアの画面を返す
/// (出典: purchases_flutter の CustomerInfo.managementURL の説明
/// https://github.com/RevenueCat/purchases-flutter/blob/main/lib/models/customer_info_wrapper.dart )。
/// 取得できない時は例外を投げる。今の端末のストアが契約したストアとは限らないため、別の URL では代わりにしない。
Future<String> fetchSubscriptionManagementURL() async {
  final customerInfoManagementURL = (await Purchases.getCustomerInfo()).managementURL;
  if (customerInfoManagementURL == null) {
    throw const FormatException('managementURL is null');
  }
  return customerInfoManagementURL;
}

/// [entitlementInfo] の自動更新の停止を検知した日時を、端末に保存する形 (ミリ秒) で返す。停止を検知していない時は null
int? unsubscribeDetectedAtMilliseconds({required EntitlementInfo entitlementInfo}) {
  final entitlementInfoUnsubscribeDetectedAt = entitlementInfo.unsubscribeDetectedAt;
  return entitlementInfoUnsubscribeDetectedAt == null ? null : DateTime.parse(entitlementInfoUnsubscribeDetectedAt).millisecondsSinceEpoch;
}

/// 自動更新を止めた理由を聞く対象の entitlement を返す。聞かない時は null。
///
/// 同じ停止で既に聞いた時も null を返す。自動更新が続いている間は停止の日時が null になるため (出典は isUnsubscribedBeforeExpiration)、再開した後にもう一度止めた時は別の日時になり、再び対象になる。
final unsubscribeSurveyEntitlementInfoProvider = Provider.autoDispose<EntitlementInfo?>((ref) {
  if (!ref.watch(remoteConfigParameterProvider).unsubscribeSurveyEnabled) {
    return null;
  }
  final entitlementInfo = ref.watch(premiumEntitlementInfoProvider).valueOrNull;
  if (entitlementInfo == null || !isUnsubscribedBeforeExpiration(entitlementInfo: entitlementInfo, now: now())) {
    return null;
  }
  if (ref.watch(intSharedPreferencesProvider(IntKey.unsubscribeSurveyShownUnsubscribeDetectedAt)).value ==
      unsubscribeDetectedAtMilliseconds(entitlementInfo: entitlementInfo)) {
    return null;
  }
  return entitlementInfo;
});
