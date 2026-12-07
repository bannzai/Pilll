import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_background.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';

/// [background] を 2688×1242 で描き、RGBA の画素列を返す。
Future<ByteData> renderBackground(
  WidgetTester tester, {
  required Widget background,
}) async {
  tester.view.physicalSize = const Size(2688, 1242);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: SizedBox.expand(child: background),
    ),
  );
  return (await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return byteData;
  }))!;
}

/// [renderBackground] の画素列から、座標 ([x], [y]) の色を返す。
Color pixelColor(ByteData pixels, {required int x, required int y}) {
  final offset = (y * 2688 + x) * 4;
  return Color.fromARGB(
    pixels.getUint8(offset + 3),
    pixels.getUint8(offset),
    pixels.getUint8(offset + 1),
    pixels.getUint8(offset + 2),
  );
}

void main() {
  group('#ScreenshotBackground.of', () {
    test('全ページに、ほかのページと違う配色が定義されている', () {
      expect(
        {
          for (var page = 1; page <= allScreenshotPageCount; page++)
            '${ScreenshotBackground.of(page: page).topColor}-${ScreenshotBackground.of(page: page).bottomColor}',
        }.length,
        allScreenshotPageCount,
      );
    });

    test('定義の無いページは 1 ページ目の配色', () {
      expect(
        ScreenshotBackground.of(page: 99).topColor,
        ScreenshotBackground.of(page: 1).topColor,
      );
      expect(
        ScreenshotBackground.of(page: 99).bottomColor,
        ScreenshotBackground.of(page: 1).bottomColor,
      );
    });
  });

  group('#ScreenshotGradientBackground', () {
    testWidgets('左上は上端の色、右下は下端の色で塗られる', (tester) async {
      final pixels = await renderBackground(
        tester,
        background: const ScreenshotGradientBackground(
          background: ScreenshotBackground(
            topColor: Color(0xFFFF0000),
            bottomColor: Color(0xFF0000FF),
          ),
        ),
      );

      expect(pixelColor(pixels, x: 0, y: 0).r, greaterThan(0.95));
      expect(pixelColor(pixels, x: 0, y: 0).b, lessThan(0.05));
      expect(pixelColor(pixels, x: 2687, y: 1241).b, greaterThan(0.95));
      expect(pixelColor(pixels, x: 2687, y: 1241).r, lessThan(0.05));
    });
  });

  group('#ScreenshotLegacyLandscapeBackground', () {
    // 座標と色は掲載中の画像 cpp/assets/ja-appstore-202607/4.png の画素を採った値（ImageMagick の %[pixel:p{x,y}]）:
    // 地 (100,600)・(2600,100) = srgb(78,98,135)、円 (1300,100)・(100,1200)・(2650,1200) = srgb(95,117,152)
    testWidgets('掲載中の画像で地の色だった位置は、同じネイビーで塗られる', (tester) async {
      final pixels = await renderBackground(
        tester,
        background: const ScreenshotLegacyLandscapeBackground(),
      );

      expect(pixelColor(pixels, x: 100, y: 600), const Color(0xFF4E6287));
      expect(pixelColor(pixels, x: 2600, y: 100), const Color(0xFF4E6287));
    });

    testWidgets('掲載中の画像で円だった上中央・左下・右下の位置は、同じ明るいネイビーで塗られる', (tester) async {
      final pixels = await renderBackground(
        tester,
        background: const ScreenshotLegacyLandscapeBackground(),
      );

      expect(pixelColor(pixels, x: 1300, y: 100), const Color(0xFF5F7598));
      expect(pixelColor(pixels, x: 100, y: 1200), const Color(0xFF5F7598));
      expect(pixelColor(pixels, x: 2650, y: 1200), const Color(0xFF5F7598));
    });
  });
}
