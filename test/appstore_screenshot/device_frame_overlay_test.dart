import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/device_frame_overlay.dart';

/// 白い 1000×1400 の面の (100, 100) に、幅 760・高さ 1100 の [RaisedDeviceFrame] を描き、RGBA の画素列を返す。
Future<ByteData> renderRaisedFrame(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: const ColoredBox(
          color: Colors.white,
          child: Stack(
            children: [
              Positioned(
                left: 100,
                top: 100,
                child: RaisedDeviceFrame(
                  deviceFrame: DeviceFrameOverlay(frameWidth: 760, frameHeight: 1100, bezel: 20, child: SizedBox(width: 720, height: 1060)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return (await tester.runAsync(() async {
    final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return byteData;
  }))!;
}

/// [renderRaisedFrame] の画素列から、端末の外形の左上を原点とする座標 ([x], [y]) の明るさ（相対輝度）を返す。
double luminanceAt(ByteData pixels, {required int x, required int y}) {
  final offset = ((y + 100) * 1000 + x + 100) * 4;
  return Color.fromARGB(255, pixels.getUint8(offset), pixels.getUint8(offset + 1), pixels.getUint8(offset + 2)).computeLuminance();
}

void main() {
  group('#RaisedDeviceFrame', () {
    testWidgets('影は端末の右へ落ち、左の同じ距離には落ちない', (tester) async {
      final pixels = await renderRaisedFrame(tester);

      expect(luminanceAt(pixels, x: 760 + 50, y: 900), lessThan(0.7));
      expect(luminanceAt(pixels, x: -50, y: 900), greaterThan(0.9));
    });

    testWidgets('縁は黒い枠より明るく、左が右より明るい', (tester) async {
      final pixels = await renderRaisedFrame(tester);

      // 縁は外形の線を中心に幅 15.2 なので、外形の内側 3px は縁、14px は黒い枠に当たる。
      final rightRimLuminance = luminanceAt(pixels, x: 757, y: 900);
      expect(luminanceAt(pixels, x: 3, y: 250), greaterThan(rightRimLuminance * 1.3));
      expect(rightRimLuminance, greaterThan(luminanceAt(pixels, x: 746, y: 900) * 3));
    });

    testWidgets('側面のボタンは左に 3 つ、右に 1 つ、外形の外へ出る', (tester) async {
      final pixels = await renderRaisedFrame(tester);

      /// 端末の側面を縦にたどり、明るさが [luminance] の区間が続く数（ボタンの数）を返す。
      ///
      /// [x] は外形の左上を原点とする横の位置で、縁に当たらない外側を渡す。
      int buttonCount({required int x, required double luminance}) {
        var count = 0;
        var isInButton = false;
        for (var y = 260; y < 950; y++) {
          final matches = (luminanceAt(pixels, x: x, y: y) - luminance).abs() < 0.01;
          if (matches && !isInButton) {
            count++;
          }
          isInButton = matches;
        }
        return count;
      }

      expect(buttonCount(x: -12, luminance: const Color(0xFFDCE3EE).computeLuminance()), 3);
      expect(buttonCount(x: 760 + 12, luminance: const Color(0xFF8D99AE).computeLuminance()), 1);
    });
  });
}
