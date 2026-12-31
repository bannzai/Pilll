import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:in_app_review/in_app_review.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class FakeUser extends Mock implements User {
  FakeUser({
    // ignore: unused_element
    this.fakeIsPremium = false,
    // ignore: unused_element
    this.fakeIsTrial = false,
    // ignore: unused_element
    this.fakeTrialDeadlineDate,
    // ignore: unused_element
    this.fakeDiscountEntitlementDeadlineDate,
    // ignore: unused_element
    this.fakeIsExpiredDiscountEntitlements = false,
  });
  final DateTime? fakeTrialDeadlineDate;
  final DateTime? fakeDiscountEntitlementDeadlineDate;
  final bool fakeIsPremium;
  final bool fakeIsTrial;
  final bool fakeIsExpiredDiscountEntitlements;

  @override
  bool get isPremium => fakeIsPremium;
  @override
  bool get isTrial => fakeIsTrial;
  @override
  bool get hasDiscountEntitlement => fakeIsExpiredDiscountEntitlements;
  @override
  DateTime? get trialDeadlineDate => fakeTrialDeadlineDate;
  @override
  DateTime? get discountEntitlementDeadlineDate =>
      fakeDiscountEntitlementDeadlineDate;

  @override
  bool get premiumOrTrial => isPremium || isTrial;
}

class FakeAnalytics extends Fake implements Analytics {
  /// 記録されたイベントの名前とパラメータ (記録された順)
  final loggedEvents = <({String name, Map<String, dynamic>? parameters})>[];

  @override
  void logEvent({required String name, Map<String, dynamic>? parameters}) =>
      loggedEvents.add((name: name, parameters: parameters));

  @override
  void logScreenView({
    required String screenName,
    String screenClass = 'Flutter',
  }) {}

  @override
  Future<void> setUserProperties(String name, value) async {}
}

class FakeErrorLogger extends Fake implements ErrorLogger {
  /// 記録された例外 (記録された順)
  final recordedErrors = <Object?>[];

  @override
  void log(String message) {}

  @override
  void recordError(exception, StackTrace? stack) =>
      recordedErrors.add(exception);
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

/// FirebaseAuth の currentUser（ログイン中の利用者）を差し替えるためのFake
class FakeFirebaseAuth extends Fake implements firebase_auth.FirebaseAuth {
  FakeFirebaseAuth({required this.fakeCurrentUser});

  /// currentUser が返す利用者。未ログインは null
  final firebase_auth.User? fakeCurrentUser;

  @override
  firebase_auth.User? get currentUser => fakeCurrentUser;
}

/// FirebaseAuth の User のうち、uid（利用者の ID）と metadata.creationTime（利用開始日）を差し替えるためのFake
class FakeFirebaseAuthUser extends Fake implements firebase_auth.User {
  FakeFirebaseAuthUser({this.fakeCreationTime, this.fakeUID});
  final DateTime? fakeCreationTime;

  /// uid が返す利用者の ID。渡さずに uid を読むと例外になる
  final String? fakeUID;

  @override
  String get uid => fakeUID!;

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

  /// 表示中のWidgetで時刻の経過（期限の到来など）を再現するため、現在時刻を差し替えて依存先へ通知する
  void setFakeDateTime({required DateTime dateTime}) {
    state = dateTime;
  }
}

/// InAppReview の Fake。端末のストアのレビュー依頼を出さずに、requestReview が呼ばれた回数を数える
class FakeInAppReview extends Fake implements InAppReview {
  FakeInAppReview(
      {required this.fakeIsAvailable, required this.fakeRequestReviewError});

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
