import 'dart:async';

import 'package:collection/collection.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/purchase.dart';
import 'package:pilll/utils/datetime/date_add.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/functions/firebase_functions.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:riverpod/riverpod.dart';

/// RevenueCat の Promotional Entitlement (トライアル) の productIdentifier の接頭辞。
/// RevenueCat は Promotional Entitlement の productIdentifier を "rc_promo" で始め、entitlement 名と期間を続ける。
/// 出典: RevenueCat REST API v1 の Grant an Entitlement の応答例 (entitlement pro_cat・期間 monthly の付与が subscriptions の "rc_promo_pro_cat_monthly"、store "promotional" で返る) https://www.revenuecat.com/docs/api-v1/entitlements.md 、
/// 同じ前提で動いている bannzai/Focus の DigitalDetox/Features/CustomerInfo/CustomerInfo+.swift
const promotionalPremiumProductIdentifierPrefix = 'rc_promo_$premiumEntitlements';

/// ログイン中のユーザーの RevenueCat の CustomerInfo。プレミアム・トライアルの判定の正。
/// Purchases.configure の後に読む。UserSetup が configure を待ってからこの Provider を読み込み、読み込みが終わるまで画面を出さない
final customerInfoProvider = AsyncNotifierProvider<CustomerInfoNotifier, CustomerInfo>(CustomerInfoNotifier.new);

/// 開発者オプションの「トライアル解除」を押した Firebase のユーザーの ID。押していなければ null。
/// このユーザーでログインしている間は CustomerInfoNotifier が [debugEndedTrialCustomerInfo] を返す。
/// ユーザーの ID で持つのは、押した後にアカウントを替えた時に、新しいアカウントへ偽の CustomerInfo を持ち越さないため (持ち越すとトライアルを開始済みと判定され、初期設定でトライアルが付与されない)。
/// RevenueCat と Firestore には書かないため、アプリを起動し直すと元の課金状態に戻る
final debugEndTrialUserIDProvider = StateProvider<String?>((ref) => null);

/// トライアルが昨日で終わった無料ユーザーの CustomerInfo。開発者オプションの「トライアル解除」を押したユーザーでログインしている間に、無料ユーザー向けの表示を確かめるために返す。
/// 課金も有効な entitlement も持たず、Promotional Entitlement の期限だけを過去に持つ。
/// 期限を持たせるのは、users ドキュメントの期限 (既存ユーザー向けの読み取り) よりこちらを優先させてトライアル中と判定させないためと、割引価格で購入できる期限をこの期限から数えるため
CustomerInfo debugEndedTrialCustomerInfo() => CustomerInfo(
      const EntitlementInfos({}, {}),
      const {},
      const [],
      const [],
      const [],
      '',
      '',
      {
        // 昨日にするのは、削除前の「トライアル解除」と同じく、トライアルが終わった直後 (割引価格で購入できる期間の中) の状態を作るため
        '${promotionalPremiumProductIdentifierPrefix}_custom': now().subtract(const Duration(days: 1)).toUtc().toIso8601String(),
      },
      '',
    );

/// RevenueCat SDK から CustomerInfo を取得し、SDK が通知する更新を反映する。
/// StreamProvider ではなく AsyncNotifier にしているのは、開発者オプション・スクリーンショット・テストで [FixedCustomerInfoNotifier] に差し替えた時に、最初のフレームから値を持たせる (requireValue で読める) ため
class CustomerInfoNotifier extends AsyncNotifier<CustomerInfo> {
  @override
  FutureOr<CustomerInfo> build() {
    // SDK の更新の通知を受けると実際の課金状態に戻るため、通知を登録する前に返す。
    // 押していない時 (本番を含む) は Firebase のユーザーを購読せず、取得し直すきっかけを増やさない
    final debugEndTrialUserID = ref.watch(debugEndTrialUserIDProvider);
    if (debugEndTrialUserID != null && ref.watch(firebaseUserStateProvider).valueOrNull?.uid == debugEndTrialUserID) {
      return debugEndedTrialCustomerInfo();
    }
    void customerInfoUpdateListener(CustomerInfo customerInfo) => state = AsyncData(customerInfo);
    Purchases.addCustomerInfoUpdateListener(customerInfoUpdateListener);
    ref.onDispose(() => Purchases.removeCustomerInfoUpdateListener(customerInfoUpdateListener));
    return Purchases.getCustomerInfo();
  }
}

/// [customerInfo] を返し続ける CustomerInfoNotifier。開発者オプション・スクリーンショット・テストで課金状態を固定するために customerInfoProvider を差し替える
class FixedCustomerInfoNotifier extends CustomerInfoNotifier {
  FixedCustomerInfoNotifier({required this.customerInfo});

  /// 返し続ける CustomerInfo
  final CustomerInfo customerInfo;

  @override
  FutureOr<CustomerInfo> build() => customerInfo;
}

/// 画面の外 (通知のアクション・ネイティブからの呼び出し) で CustomerInfo を取得する。
/// この経路は UserSetup を通らず RevenueCat SDK が未設定のことがあるため、未設定なら [uid] で設定してから取得する。
/// 設定済みでも別のユーザー (アカウントの切り替えの直後) のことがあるため、[uid] のユーザーに切り替えてから取得し、別のユーザーの CustomerInfo を返さない。
/// 切り替えは logInPurchasesUser で行い、待っている間に今の Firebase Auth のユーザー ([currentFirebaseUserID]) が [uid] でなくなっていれば例外を投げる
Future<CustomerInfo> fetchCustomerInfoOutsideUI({required String uid, required String? Function() currentFirebaseUserID}) async {
  if (!await Purchases.isConfigured) {
    await configurePurchases(uid: uid);
  } else if (await Purchases.appUserID != uid) {
    return logInPurchasesUser(uid: uid, currentFirebaseUserID: currentFirebaseUserID);
  }
  return Purchases.getCustomerInfo();
}

/// トライアルの付与 (サーバーの callable startPromotion) を提供する
final startPromotionProvider = Provider((ref) => StartPromotion());

/// サーバーの callable `startPromotion` でトライアル (RevenueCat の Promotional Entitlement) を付与し、端末の CustomerInfo のキャッシュを捨てて取得し直す。
/// 付与の可否 (1 アカウント 1 回) と期限はサーバーが決める。
/// キャッシュを捨てるのは、SDK の invalidateCustomerInfoCache の document コメントが、アプリの外で更新された時 (ダッシュボードで promotional を付与した時) の用途として挙げているため
class StartPromotion {
  Future<void> call() async {
    await functions.startPromotion();
    await Purchases.invalidateCustomerInfoCache();
    await Purchases.getCustomerInfo();
  }
}

/// プレミアム・トライアル・割引期限の判定。
/// 権限の正は RevenueCat の CustomerInfo。Promotional Entitlement でトライアルを付与する前の版でトライアルを始めた既存ユーザーだけ、
/// users ドキュメントの trialDeadlineDate・discountEntitlementDeadlineDate・beginTrialDate を読み取り専用で使う
extension CustomerInfoPremium on CustomerInfo {
  /// 課金 (サブスクリプション・買い切り) か、期限の無い Promotional Entitlement で Premium を持っているか。期限のある Promotional Entitlement (トライアル) は含めない。
  /// トライアルは必ず期限付きで付与する (bannzai/PilllBackend#581 の end_time_ms) ため、期限の無い Promotional Entitlement はダッシュボード等で恒久的に付与した Premium として扱う。
  /// Promotional Entitlement の期限が課金より後の時は entitlements.active の productIdentifier が Promotional Entitlement の方になるため、activeSubscriptions も見る。
  /// Pilll の商品は全て Premium entitlement に紐づくため、activeSubscriptions は Premium の商品だけを含む
  bool get isPremium =>
      switch (entitlements.active[premiumEntitlements]) {
        null => false,
        final premiumEntitlement =>
          !premiumEntitlement.productIdentifier.startsWith(promotionalPremiumProductIdentifierPrefix) || premiumEntitlement.expirationDate == null,
      } ||
      activeSubscriptions.any((productIdentifier) => !productIdentifier.startsWith(promotionalPremiumProductIdentifierPrefix));

  /// トライアルの Promotional Entitlement の期限。期限切れも含み、付与されていなければ null
  DateTime? get promotionalPremiumExpirationDate => allExpirationDates.entries
      .where((entry) => entry.key.startsWith(promotionalPremiumProductIdentifierPrefix))
      .map((entry) => entry.value)
      .nonNulls
      .map((expirationDate) => DateTime.parse(expirationDate).toLocal())
      .maxOrNull;

  /// トライアルの期限。Promotional Entitlement が無い既存ユーザーは users ドキュメントの期限を使う
  DateTime? trialDeadlineDate({required User user}) => promotionalPremiumExpirationDate ?? user.trialDeadlineDate;

  /// トライアルの期限と比べる時刻。端末の時刻と、この CustomerInfo を RevenueCat のサーバーが返した時刻 (requestDate) の遅い方。
  /// 端末の時計を戻してもトライアルの期限を延ばせないようにするため (サーバーから期限後に取得していれば、戻しても期限切れのまま)
  DateTime get trialComparisonDate {
    final customerInfoRequestDate = DateTime.tryParse(requestDate)?.toLocal();
    return customerInfoRequestDate != null && customerInfoRequestDate.isAfter(now()) ? customerInfoRequestDate : now();
  }

  /// トライアル中か。期限は [trialComparisonDate] と比べる
  bool isTrial({required User user}) {
    final trialDeadlineDate = this.trialDeadlineDate(user: user);
    return trialDeadlineDate != null && trialComparisonDate.isBefore(trialDeadlineDate);
  }

  /// プレミアム会員またはトライアル中か
  // NOTE: [SyncData:Widget] この値はWidgetに同期されてる
  bool premiumOrTrial({required User user}) => isPremium || isTrial(user: user);

  /// トライアルを開始済みか
  bool trialIsAlreadyBegin({required User user}) => promotionalPremiumExpirationDate != null || user.beginTrialDate != null;

  /// トライアル終了後に割引価格で購入できる期限。トライアルの期限の [discountEntitlementOffsetDay] 日後。
  /// トライアルを始めていないユーザーは null
  DateTime? discountEntitlementDeadlineDate({required User user, required int discountEntitlementOffsetDay}) =>
      promotionalPremiumExpirationDate?.addDays(discountEntitlementOffsetDay) ?? user.discountEntitlementDeadlineDate;

  /// 割引価格で購入できるか。期限が決まっていない (トライアル前・トライアルの期限を持たない古いデータ) 時も購入できる
  bool hasDiscountEntitlement({required User user, required int discountEntitlementOffsetDay}) {
    final discountEntitlementDeadlineDate =
        this.discountEntitlementDeadlineDate(user: user, discountEntitlementOffsetDay: discountEntitlementOffsetDay);
    return discountEntitlementDeadlineDate == null || now().isBefore(discountEntitlementDeadlineDate);
  }
}
