import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/record/components/announcement_bar/components/admob_banner.dart';

import '../../../../../helper/google_mobile_ads.dart';

void main() {
  group('#AdMobBanner', () {
    testWidgets('広告サイズを取得できたら、バナー広告をリクエストする', (tester) async {
      final calledMethods = mockGoogleMobileAdsChannel(
        tester,
        adSizeHeight: Future.value(50),
      );

      await tester.pumpWidget(
        const MaterialApp(home: Material(child: AdMobBanner())),
      );
      await tester.pump();
      await tester.pump();

      expect(calledMethods, contains('loadBannerAd'));

      // 破棄時の disposeAd の呼び出しを、チャネルの差し替えを戻す前に済ませる
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('広告サイズの取得中に画面から外れたら、バナー広告をリクエストしない', (tester) async {
      final adSizeHeight = Completer<int?>();
      final calledMethods = mockGoogleMobileAdsChannel(
        tester,
        adSizeHeight: adSizeHeight.future,
      );

      await tester.pumpWidget(
        const MaterialApp(home: Material(child: AdMobBanner())),
      );
      await tester.pump();
      expect(calledMethods, ['AdSize#getLargeAnchoredAdaptiveBannerAdSize']);

      await tester.pumpWidget(
        const MaterialApp(home: Material(child: SizedBox())),
      );
      adSizeHeight.complete(50);
      await tester.pump();
      await tester.pump();

      expect(calledMethods, isNot(contains('loadBannerAd')));
    });

    testWidgets('広告サイズを取得できなかったら、バナー広告をリクエストしない', (tester) async {
      final calledMethods = mockGoogleMobileAdsChannel(
        tester,
        adSizeHeight: Future.value(null),
      );

      await tester.pumpWidget(
        const MaterialApp(home: Material(child: AdMobBanner())),
      );
      await tester.pump();
      await tester.pump();

      expect(calledMethods, ['AdSize#getLargeAnchoredAdaptiveBannerAdSize']);
    });
  });
}
