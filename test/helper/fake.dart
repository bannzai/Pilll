import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:in_app_review/in_app_review.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/record/components/setting/components/rest_duration/provider.dart';
import 'package:pilll/provider/change_pill_number.dart';
import 'package:pilll/provider/tick.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/local_notification.dart';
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

class FakeRevenueCatPackage extends Fake implements Package {
  @override
  StoreProduct get storeProduct => FakeStoreProduct();
}

class FakeStoreProduct extends Fake implements StoreProduct {
  @override
  double get price => Random().nextDouble();

  @override
  String get priceString => '';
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

/// 今日飲むピル番号の変更ページの表示だけを確かめるテストで使う差し替え。保存は行わないため、呼ばれない前提
class FakeChangePillNumber extends Fake implements ChangePillNumber {}

/// 今日飲むピル番号の変更ページの表示だけを確かめるテストで使う差し替え。通知の登録は行わないため、呼ばれない前提
class FakeRegisterReminderLocalNotification extends Fake
    implements RegisterReminderLocalNotification {}

/// 受け取ったピルの位置を記録する [ChangePillNumber]
class RecordingChangePillNumber extends Fake implements ChangePillNumber {
  /// 呼ばれるたびに受け取った、ピルシートグループの中の index とピルシートの中の番号
  final pillPositions = <({int pillSheetPageIndex, int pillNumberInPillSheet})>[];

  @override
  Future<void> call({
    required PillSheetGroup pillSheetGroup,
    required PillSheet activePillSheet,
    required int pillSheetPageIndex,
    required int pillNumberInPillSheet,
  }) async {
    pillPositions.add((pillSheetPageIndex: pillSheetPageIndex, pillNumberInPillSheet: pillNumberInPillSheet));
  }
}

/// 受け取った服用お休みを記録する [EndRestDuration]。[completer] がある時はそれが終わるまで、[error] がある時はそれを投げて保存を終える
class RecordingEndRestDuration extends Fake implements EndRestDuration {
  /// 呼ばれるたびに受け取った、終える服用お休み
  final restDurations = <RestDuration>[];

  /// 呼ばれた回数
  int get callCount => restDurations.length;

  /// 保存を終える時点を決める。null の時はすぐに終える
  Completer<void>? completer;

  /// 保存の失敗として投げる値。null の時は成功する
  Object? error;

  @override
  Future<PillSheetGroup> call({
    required RestDuration restDuration,
    required PillSheet activePillSheet,
    required PillSheetGroup pillSheetGroup,
  }) async {
    restDurations.add(restDuration);
    await completer?.future;
    if (error != null) {
      throw error!;
    }
    return pillSheetGroup;
  }
}

/// 呼ばれた回数を記録する [RegisterReminderLocalNotification]
class RecordingRegisterReminderLocalNotification extends Fake
    implements RegisterReminderLocalNotification {
  /// 呼ばれた回数
  int callCount = 0;

  @override
  Future<void> call() async {
    callCount++;
  }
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
