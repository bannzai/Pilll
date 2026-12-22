import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pilll/features/record/components/announcement_bar/components/admob_native_advanced.dart';

import '../../../../../helper/google_mobile_ads.dart';
import '../../../../../helper/iphone_duo.dart';

void main() {
  group('#AdMobNativeAdvance', () {
    testWidgets(
        'iPhone Duo の外側の画面で SafeArea の内側に置いた時、広告は時刻・電波の列の手前で止まり、幅に対する高さの比を保つ',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      final nativeAdIDs = <int>[];
      mockGoogleMobileAdsChannel(tester,
          adSizeHeight: Future.value(null), nativeAdIDs: nativeAdIDs);
      mockPlatformViewsChannel(tester);

      await tester.pumpWidget(
        const MaterialApp(
            home: SafeArea(
                child: Align(
                    alignment: Alignment.topLeft,
                    child: AdMobNativeAdvance()))),
      );
      await tester.pump();
      await sendGoogleMobileAdsAdLoadedEvent(tester, adID: nativeAdIDs.single);
      await tester.pump();

      expect(tester.getRect(find.byType(AdWidget)).right,
          iPhoneDuoOuterSafeAreaRight);
      // 小さいテンプレートの縦横比 (355x91)
      expect(
          tester.getSize(find.byType(AdWidget)).height,
          moreOrLessEquals(iPhoneDuoOuterSafeAreaRight * 91 / 355,
              epsilon: 0.5));

      // 破棄時の disposeAd の呼び出しを、チャネルの差し替えを戻す前に済ませる
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
        // AdWidget は Android では PlatformViewLink を使いテストで作れないため、UiKitView を使う iOS にする
        variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
