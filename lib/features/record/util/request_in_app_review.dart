import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

void requestInAppReview() async {
  await requestInAppReviewAtMostOnce(
    localeName: Platform.localeName,
    inAppReview: InAppReview.instance,
    sharedPreferences: await SharedPreferences.getInstance(),
  );
}

/// 服用の記録のたびに呼ばれ、同じ端末ではストアのレビュー依頼を最大 1 回だけ出す。
/// ja の端末では服用の記録の数を数え、事前の質問 (PreStoreReviewModal) に「良い」と答えた時だけ依頼を出す。
@visibleForTesting
Future<void> requestInAppReviewAtMostOnce({
  required String localeName,
  required InAppReview inAppReview,
  required SharedPreferences sharedPreferences,
}) async {
  if (localeName.contains('_JP')) {
    int count = sharedPreferences.getInt(IntKey.totalCountOfActionForTakenPill) ?? 0;
    sharedPreferences.setInt(IntKey.totalCountOfActionForTakenPill, count + 1);

    final isGoodAnswer = sharedPreferences.getBool(BoolKey.isPreStoreReviewGoodAnswer) ?? false;
    if (!isGoodAnswer) {
      return;
    }
  }

  // 値が無いのは、この端末でまだ一度もレビュー依頼を出していない時なので false として扱う
  if (sharedPreferences.getBool(BoolKey.isAlreadyRequestedInAppReview) ?? false) {
    return;
  }

  if (await inAppReview.isAvailable()) {
    await sharedPreferences.setBool(BoolKey.isAlreadyRequestedInAppReview, true);
    await inAppReview.requestReview();
  }
}
