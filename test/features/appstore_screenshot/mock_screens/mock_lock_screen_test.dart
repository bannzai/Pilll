import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_lock_screen.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';

/// [MockLockScreen] を Mock の論理サイズ 430×932 で描画する。
///
/// テスト用フォント（Ahem）は字幅が広く、通知バナーの本文が数 px はみ出す
/// （test/appstore_screenshot/generate_screenshots_test.dart の _loadFonts のコメント参照）。
/// はみ出しの報告だけを無視し、それ以外の例外はそのまま失敗させる。
Future<void> pumpMockLockScreen(
  WidgetTester tester, {
  required ScreenshotDevice device,
}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) {
      originalOnError?.call(details);
    }
  };
  try {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(child: MockLockScreen(lang: 'ja', device: device)),
      ),
    );
  } finally {
    FlutterError.onError = originalOnError;
  }
}

void main() {
  group("#MockLockScreen", () {
    // 横長は iPhone フレームの下側が画像の下端で切れるため、通知バナーが写る範囲に入っていないと「伏せた通知」の訴求が消える (Issue #2210)
    testWidgets("横長の時は、通知バナーの下端が横長の画像に写る範囲に収まる", (tester) async {
      const device = ScreenshotDevice.iPhone65Landscape;
      await pumpMockLockScreen(tester, device: device);

      expect(
        tester.getBottomLeft(find.byType(NotificationBanner)).dy,
        lessThan((device.outputHeight - device.frameTop - device.frameBezel) * device.logicalWidth / (device.frameWidth - device.frameBezel * 2)),
      );
    });

    testWidgets("縦長の時は、通知バナーが画面の下半分に置かれる", (tester) async {
      await pumpMockLockScreen(tester, device: ScreenshotDevice.iPhone67);

      expect(tester.getTopLeft(find.byType(NotificationBanner)).dy, greaterThan(932 / 2));
    });
  });
}
