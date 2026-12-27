import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// google_mobile_ads が使うプラットフォームチャネルの名前。プラグイン内部 (AdInstanceManager) の定数で公開されていないため書き写す
const _googleMobileAdsChannelName = 'plugins.flutter.io/google_mobile_ads';

/// google_mobile_ads のプラットフォームチャネルへの呼び出しを差し替え、呼ばれたメソッド名を記録する。
/// 広告サイズの取得 (AdSize#getLargeAnchoredAdaptiveBannerAdSize) には [adSizeHeight] を返し、ほかのメソッドには null を返す。
/// [bannerAdIDs] を渡すと、バナー広告のリクエスト (loadBannerAd) でプラグインが振った広告の ID をその順に足す。
/// [nativeAdIDs] を渡すと、ネイティブ広告のリクエスト (loadNativeAd) の広告の ID を同じように足す。
/// [adSizeWidths] を渡すと、広告サイズの取得で渡された幅をその順に足す
List<String> mockGoogleMobileAdsChannel(
  WidgetTester tester, {
  required Future<int?> adSizeHeight,
  List<int>? bannerAdIDs,
  List<int>? nativeAdIDs,
  List<int>? adSizeWidths,
}) {
  final calledMethods = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    _googleMobileAdsChannelName,
    (message) async {
      // 引数にはプラグイン独自の型 (AdSize・AdRequest) が入り StandardMessageCodec で全体を読めないため、
      // 先頭のメソッド名と、loadBannerAd・loadNativeAd の引数の Map の先頭の要素 (プラグインが最初に書く adId) だけを読む
      const codec = StandardMessageCodec();
      final buffer = ReadBuffer(message!);
      final method = codec.readValue(buffer) as String;
      calledMethods.add(method);
      final adIDs = switch (method) {
        'loadBannerAd' => bannerAdIDs,
        'loadNativeAd' => nativeAdIDs,
        _ => null,
      };
      if (adIDs != null) {
        codec.readSize(buffer..getUint8());
        expect(codec.readValue(buffer), 'adId');
        adIDs.add(codec.readValue(buffer) as int);
      }
      if (method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize') {
        adSizeWidths?.add((codec.readValue(buffer) as Map)['width'] as int);
        return const StandardMethodCodec().encodeSuccessEnvelope(
          await adSizeHeight,
        );
      }
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      _googleMobileAdsChannelName,
      null,
    ),
  );
  return calledMethods;
}

/// ネイティブ側から google_mobile_ads へ、[adID] の広告の読み込みが完了した (onAdLoaded) ことを伝える
Future<void> sendGoogleMobileAdsAdLoadedEvent(
  WidgetTester tester, {
  required int adID,
}) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _googleMobileAdsChannelName,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onAdEvent', {'adId': adID, 'eventName': 'onAdLoaded'}),
      ),
      (_) {},
    );

/// AdWidget が作るプラットフォームビュー (iOS の UiKitView) の作成・破棄の呼び出しを、テストの中で成功させる
void mockPlatformViewsChannel(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform_views,
    (call) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      null,
    ),
  );
}
