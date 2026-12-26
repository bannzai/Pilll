import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_background.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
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
    final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.0);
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

  group('#ScreenshotLandscapeBackground', () {
    // 単色の背景は「のっぺりしている」として採られなかった (Issue #2281)
    testWidgets('地は左上から右下へ暗くなり、単色ではない', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      expect(
        pixelColor(pixels, x: 20, y: 20).computeLuminance(),
        greaterThan(pixelColor(pixels, x: 2670, y: 700).computeLuminance() * 2),
      );
    });

    testWidgets('端末の背後は、同じ高さの右端より明るい', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      expect(
        pixelColor(pixels, x: 1980, y: 600).computeLuminance(),
        greaterThan(pixelColor(pixels, x: 2670, y: 600).computeLuminance() * 2),
      );
    });

    testWidgets('左下の円は、縁のすぐ外の地より明るい', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      // x = 100 の円の上端は、中心 (-161, 1863)・半径 919 から y ≒ 982
      expect(
        pixelColor(pixels, x: 100, y: 1010).computeLuminance(),
        greaterThan(pixelColor(pixels, x: 100, y: 960).computeLuminance() * 1.1),
      );
    });

    testWidgets('上の円の縁のすぐ下には影が落ち、影から離れた地より暗い', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      // 上の円の下端は、中心 (1505, -559)・半径 894 から y ≒ 335
      expect(
        pixelColor(pixels, x: 1505, y: 345).computeLuminance(),
        lessThan(pixelColor(pixels, x: 1505, y: 520).computeLuminance() * 0.9),
      );
    });

    testWidgets('右下の円は、縁のすぐ外の地より明るい', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      // x = 2600 の円の上端は、中心 (2903, 1764)・半径 820 から y ≒ 1002
      expect(
        pixelColor(pixels, x: 2600, y: 1030).computeLuminance(),
        greaterThan(pixelColor(pixels, x: 2600, y: 975).computeLuminance() * 1.5),
      );
    });

    testWidgets('見出しを置く範囲では、白い文字とのコントラスト比が 3 以上ある（WCAG の大きな文字の基準）', (tester) async {
      final pixels = await renderBackground(tester, background: const ScreenshotLandscapeBackground());

      const device = ScreenshotDevice.iPhone65Landscape;
      for (var x = device.textBandLeft.toInt(); x <= device.textBandLeft + device.textBandWidth; x += 60) {
        // 2 行の見出しと補足文は帯の上下中央に置かれ、高さ 500px 前後に収まる。
        for (var y = 340; y <= 900; y += 40) {
          expect(1.05 / (pixelColor(pixels, x: x, y: y).computeLuminance() + 0.05), greaterThanOrEqualTo(3), reason: '($x, $y)');
        }
      }
    });
  });
}
