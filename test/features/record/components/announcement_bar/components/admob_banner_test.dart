import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pilll/features/record/components/announcement_bar/components/admob_banner.dart';

import '../../../../../helper/google_mobile_ads.dart';

void main() {
  group('#AdMobBanner', () {
    testWidgets('広告サイズを取得できたら、バナー広告をリクエストし、読み込みが終わるまでは広告の枠を出さない',
        (tester) async {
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
      expect(find.byType(AdWidget), findsNothing);

      // 破棄時の disposeAd の呼び出しを、チャネルの差し替えを戻す前に済ませる
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('バナー広告の読み込みが終わったら、広告を表示する', (tester) async {
      // AdWidget は Android では PlatformViewLink を使いテストで作れないため、UiKitView を使う iOS にする
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final bannerAdIDs = <int>[];
      mockGoogleMobileAdsChannel(
        tester,
        adSizeHeight: Future.value(50),
        bannerAdIDs: bannerAdIDs,
      );
      mockPlatformViewsChannel(tester);

      await tester.pumpWidget(
        const MaterialApp(home: Material(child: AdMobBanner())),
      );
      await tester.pump();
      await tester.pump();
      await sendGoogleMobileAdsAdLoadedEvent(tester, adID: bannerAdIDs.single);
      await tester.pump();

      expect(find.byType(AdWidget), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('バナー広告の読み込みが終わる前に画面から外れたら、リクエストした広告を破棄する', (tester) async {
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

      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(calledMethods, contains('disposeAd'));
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
