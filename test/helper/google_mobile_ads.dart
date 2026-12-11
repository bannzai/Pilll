import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// google_mobile_ads が使うプラットフォームチャネルの名前。プラグイン内部 (AdInstanceManager) の定数で公開されていないため書き写す
const _googleMobileAdsChannelName = 'plugins.flutter.io/google_mobile_ads';

/// google_mobile_ads のプラットフォームチャネルへの呼び出しを差し替え、呼ばれたメソッド名を記録する。
/// 広告サイズの取得 (AdSize#getLargeAnchoredAdaptiveBannerAdSize) には [adSizeHeight] を返し、ほかのメソッドには null を返す
List<String> mockGoogleMobileAdsChannel(
  WidgetTester tester, {
  required Future<int?> adSizeHeight,
}) {
  final calledMethods = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    _googleMobileAdsChannelName,
    (message) async {
      // 引数にはプラグイン独自の型 (AdSize・AdRequest) が入り StandardMessageCodec で読めないため、先頭のメソッド名だけを読む
      final method = const StandardMessageCodec().readValue(
        ReadBuffer(message!),
      ) as String;
      calledMethods.add(method);
      if (method == 'AdSize#getLargeAnchoredAdaptiveBannerAdSize') {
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
