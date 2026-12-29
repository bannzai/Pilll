import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:in_app_review/in_app_review.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/provider/customer_info.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:riverpod/riverpod.dart';

/// テスト用の RevenueCat の CustomerInfo を作る。
/// [activePremiumProductIdentifier] を渡すと、その商品で有効な Premium entitlement を持つ。
/// entitlement の期限は、SDK と同じく [allExpirationDates] のその商品の期限にする (無ければ期限なし)
CustomerInfo fakeCustomerInfo({
  List<String> activeSubscriptions = const [],
  Map<String, String?> allExpirationDates = const {},
  String? activePremiumProductIdentifier,
  // RevenueCat のサーバーが CustomerInfo を返した時刻。空文字は時刻を持たない (判定に端末の時刻だけを使う) 状態
  String requestDate = '',
}) {
  final premiumEntitlements = {
    if (activePremiumProductIdentifier != null)
      'Premium': EntitlementInfo(
        'Premium',
        true,
        true,
        '',
        '',
        activePremiumProductIdentifier,
        false,
        expirationDate: allExpirationDates[activePremiumProductIdentifier],
      ),
  };
  return CustomerInfo(
    EntitlementInfos(premiumEntitlements, premiumEntitlements),
    const {},
    activeSubscriptions,
    const [],
    const [],
    '',
    '',
    allExpirationDates,
    requestDate,
  );
}

/// 月額のサブスクリプションを購読中 (課金中) のユーザーの CustomerInfo。商品 ID は判定に使わないため実在しない値でよい
final premiumCustomerInfo = fakeCustomerInfo(
  activeSubscriptions: ['fake_premium_monthly'],
  activePremiumProductIdentifier: 'fake_premium_monthly',
);

/// 課金もトライアル (Promotional Entitlement) も無いユーザーの CustomerInfo
final freeCustomerInfo = fakeCustomerInfo();

/// トライアル (Promotional Entitlement) を [trialDeadlineDate] まで付与されたユーザーの CustomerInfo
CustomerInfo trialCustomerInfo({required DateTime trialDeadlineDate}) =>
    fakeCustomerInfo(
      activeSubscriptions:
          trialDeadlineDate.isAfter(now()) ? ['rc_promo_Premium_custom'] : [],
      allExpirationDates: {
        'rc_promo_Premium_custom': trialDeadlineDate.toUtc().toIso8601String()
      },
      activePremiumProductIdentifier:
          trialDeadlineDate.isAfter(now()) ? 'rc_promo_Premium_custom' : null,
    );

/// customerInfoProvider を最初のフレームから [customerInfo] を持つ状態にする override。
/// 画面は UserSetup が CustomerInfo の取得後にだけ表示され requireValue で読むため、読み込み中の状態を経由させない
Override customerInfoProviderOverride(CustomerInfo customerInfo) =>
    customerInfoProvider.overrideWith(
        () => FixedCustomerInfoNotifier(customerInfo: customerInfo));

class FakeAnalytics extends Fake implements Analytics {
  @override
  void logEvent({required String name, Map<String, dynamic>? parameters}) {}

  @override
  void logScreenView({
    required String screenName,
    String screenClass = 'Flutter',
  }) {}

  @override
  Future<void> setUserProperties(String name, value) async {}
}

class FakeErrorLogger extends Fake implements ErrorLogger {
  @override
  void log(String message) {}

  @override
  void recordError(exception, StackTrace? stack) {}
}

/// RevenueCat の Package のうち、商品だけを差し替えた Fake
class FakeRevenueCatPackage extends Fake implements Package {
  FakeRevenueCatPackage({this.fakeStoreProduct});

  /// この Package が売る商品。価格を検証しないテストでは省略する
  final StoreProduct? fakeStoreProduct;

  @override
  StoreProduct get storeProduct => fakeStoreProduct ?? FakeStoreProduct();
}

/// ストアの商品のうち、価格と通貨だけを差し替えた Fake
class FakeStoreProduct extends Fake implements StoreProduct {
  /// 既定値は、価格の表示を検証しないテストのための値。
  /// fakePriceString は画面に余計な文字を出さないための空文字、fakeCurrencyCode は、テストの表示言語の多くが日本語なのでそれに合う円にしている
  FakeStoreProduct({this.fakePrice, this.fakePriceString = '', this.fakeCurrencyCode = 'JPY'});

  /// 商品の価格の数値。省略すると読むたびに変わる乱数を返す
  final double? fakePrice;

  /// ストアが返す、通貨の記号が付いた価格の文字列
  final String fakePriceString;

  /// 商品の通貨の ISO 4217 コード (例: USD)
  final String fakeCurrencyCode;

  @override
  double get price => fakePrice ?? Random().nextDouble();

  @override
  String get priceString => fakePriceString;

  @override
  String get currencyCode => fakeCurrencyCode;
}

/// firebaseAuthUser.metadata.creationTime（利用開始日）を差し替えるためのFake
class FakeFirebaseAuthUser extends Fake implements firebase_auth.User {
  FakeFirebaseAuthUser({required this.fakeCreationTime});
  final DateTime? fakeCreationTime;

  @override
  firebase_auth.UserMetadata get metadata =>
      FakeUserMetadata(fakeCreationTime: fakeCreationTime);
}

/// creationTimeのみを返すUserMetadataのFake
class FakeUserMetadata extends Fake implements firebase_auth.UserMetadata {
  FakeUserMetadata({required this.fakeCreationTime});
  final DateTime? fakeCreationTime;

  @override
  DateTime? get creationTime => fakeCreationTime;
}

/// tickProviderのFake。Timerを作らず固定時刻を返し続ける
///
/// 本物のTickはTimer.periodicを作るため、testWidgetsでは
/// テスト終了時にpending timerとして失敗する。それを避けるために使う
class FakeTick extends Tick {
  FakeTick({required this.fakeDateTime});
  final DateTime fakeDateTime;

  @override
  DateTime build() => fakeDateTime;
}

/// InAppReview の Fake。端末のストアのレビュー依頼を出さずに、requestReview が呼ばれた回数を数える
class FakeInAppReview extends Fake implements InAppReview {
  FakeInAppReview({required this.fakeIsAvailable, required this.fakeRequestReviewError});

  /// isAvailable が返す値。端末でストアのレビュー依頼を出せるかどうか
  final bool fakeIsAvailable;

  /// requestReview が投げる例外。null の時は投げずに終わる
  final Exception? fakeRequestReviewError;

  /// requestReview が呼ばれた回数
  int requestReviewCallCount = 0;

  @override
  Future<bool> isAvailable() async => fakeIsAvailable;

  @override
  Future<void> requestReview() async {
    requestReviewCallCount += 1;
    final error = fakeRequestReviewError;
    if (error != null) {
      throw error;
    }
  }
}
