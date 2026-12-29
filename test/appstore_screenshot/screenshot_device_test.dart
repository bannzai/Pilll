import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/device_frame_overlay.dart';
import 'package:pilll/features/appstore_screenshot/frame_layout.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_background.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('#ScreenshotDevice', () {
    // 寸法の出典: Apple「Screenshot specifications」
    // https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
    test('iPhone 6.7" の出力寸法は 1290×2796', () {
      expect(ScreenshotDevice.iPhone67.outputWidth, 1290);
      expect(ScreenshotDevice.iPhone67.outputHeight, 2796);
    });

    test('iPhone Duo 外側の出力寸法は 1398×2034（縦）', () {
      expect(ScreenshotDevice.iPhoneDuoOuter.outputWidth, 1398);
      expect(ScreenshotDevice.iPhoneDuoOuter.outputHeight, 2034);
    });

    test('iPhone Duo 内側の出力寸法は 2853×2007（横）', () {
      expect(ScreenshotDevice.iPhoneDuoInner.outputWidth, 2853);
      expect(ScreenshotDevice.iPhoneDuoInner.outputHeight, 2007);
    });

    // 日本語のメイン商品ページに以前に掲載していた横長スクリーンショット（cpp/assets/ja-appstore-202607）と同じ寸法
    test('iPhone 6.5" 横の出力寸法は 2688×1242', () {
      expect(ScreenshotDevice.iPhone65Landscape.outputWidth, 2688);
      expect(ScreenshotDevice.iPhone65Landscape.outputHeight, 1242);
    });

    test('iPhone 6.5" 横は Simulator に載せて撮る寸法ではないため、画面の縦横比から選ぶ候補に入らない', () {
      expect(
        ScreenshotDevice.all.contains(ScreenshotDevice.iPhone65Landscape),
        isFalse,
      );
    });

    test('iPhone 6.5" 横はキャッチコピー帯が左、iPhone フレームが右で、どちらも出力画像の横幅に収まり重ならない', () {
      const device = ScreenshotDevice.iPhone65Landscape;
      expect(device.textBandLeft, greaterThanOrEqualTo(0));
      expect(
        device.textBandLeft + device.textBandWidth,
        lessThanOrEqualTo(device.frameLeft),
      );
      expect(
        device.frameLeft + device.frameWidth,
        lessThanOrEqualTo(device.outputWidth),
      );
      expect(
        device.textBandTop + device.textBandHeight,
        lessThanOrEqualTo(device.outputHeight),
      );
    });

    // 記録ページの Mock はヘッダー（ステータスバー 54 + 見出し 130）とピルシート（〜論理 600 付近）までが主役。
    // 端末の下側は切ってよいが、論理高さ 932 のうち上から 650 までは画像の中に見えるようにする。
    test('iPhone 6.5" 横は Mock 画面の上から論理 650 までが出力画像の中に見える', () {
      const device = ScreenshotDevice.iPhone65Landscape;
      expect(device.frameTop, greaterThanOrEqualTo(0));
      expect(
        (device.outputHeight - device.frameTop - device.frameBezel) / device.screenScale,
        greaterThanOrEqualTo(650),
      );
    });

    test('全デバイスで iPhone フレームが出力画像の横幅に収まる', () {
      for (final device in ScreenshotDevice.all) {
        expect(device.frameLeft + device.frameWidth, lessThanOrEqualTo(device.outputWidth), reason: device.fastlaneLabel);
        expect(device.frameLeft, greaterThanOrEqualTo(0), reason: device.fastlaneLabel);
      }
    });

    test('全デバイスでキャッチコピー帯が出力画像に収まる', () {
      for (final device in ScreenshotDevice.all) {
        expect(device.textBandLeft + device.textBandWidth, lessThanOrEqualTo(device.outputWidth), reason: device.fastlaneLabel);
        expect(device.textBandTop + device.textBandHeight, lessThanOrEqualTo(device.outputHeight), reason: device.fastlaneLabel);
      }
    });

    test('全デバイスでキャッチコピー帯と iPhone フレームが重ならない', () {
      for (final device in ScreenshotDevice.all) {
        // 縦は帯の下端がフレームの上端より上、横は帯の右端がフレームの左端より左のどちらかを満たす
        expect(
          device.textBandTop + device.textBandHeight <= device.frameTop || device.textBandLeft + device.textBandWidth <= device.frameLeft,
          isTrue,
          reason: device.fastlaneLabel,
        );
      }
    });

    test('Duo 外側は Mock 画面の主要部（下端の約 66px を除く）がフレーム内に見える', () {
      // frameTop + frameHeight が出力高さを超える量は、Mock のホームインジケータ相当の帯に収まる 100px 未満にする。
      expect(ScreenshotDevice.iPhoneDuoOuter.frameTop + ScreenshotDevice.iPhoneDuoOuter.frameHeight - ScreenshotDevice.iPhoneDuoOuter.outputHeight,
          lessThan(100));
    });

    test('Duo 内側は Mock 画面の主要部（下端の約 57px を除く）がフレーム内に見える', () {
      expect(ScreenshotDevice.iPhoneDuoInner.frameTop + ScreenshotDevice.iPhoneDuoInner.frameHeight - ScreenshotDevice.iPhoneDuoInner.outputHeight,
          lessThan(100));
    });
  });

  group('#screenshotDeviceForScreen', () {
    test('iPhone 15 Pro Max の論理サイズ 430×932 なら iPhone 6.7"', () {
      expect(screenshotDeviceForScreen(screenSize: const Size(430, 932)), ScreenshotDevice.iPhone67);
    });

    test('iPhone Duo 外側の論理サイズ 466×678 なら Duo 外側', () {
      expect(screenshotDeviceForScreen(screenSize: const Size(466, 678)), ScreenshotDevice.iPhoneDuoOuter);
    });

    test('iPhone Duo 内側の論理サイズ 951×669（横）なら Duo 内側', () {
      expect(screenshotDeviceForScreen(screenSize: const Size(951, 669)), ScreenshotDevice.iPhoneDuoInner);
    });

    test('出力寸法そのもの（ピクセル）を渡しても同じデバイスを選ぶ', () {
      for (final device in ScreenshotDevice.all) {
        expect(screenshotDeviceForScreen(screenSize: Size(device.outputWidth, device.outputHeight)), device, reason: device.fastlaneLabel);
      }
    });
  });

  group('#AppStoreScreenshotFrameLayout', () {
    // Mock 画面（ピルシート等）はテスト用フォント（Ahem）だと本番部品の固定レイアウトが数 px はみ出すため
    // （generate_screenshots_test.dart の _loadFonts のコメント参照）、ここでは帯とフレームの配置だけを
    // 単色の child で検証する。Mock 込みの見た目は generate_screenshots_test.dart（フォント取得後）と
    // Simulator 実撮影で確認する。
    for (final device in ScreenshotDevice.all) {
      testWidgets('${device.fastlaneLabel} の ${device.outputWidth.toInt()}×${device.outputHeight.toInt()} で帯とフレームが例外なく描画される', (tester) async {
        tester.view.physicalSize = Size(device.outputWidth, device.outputHeight);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: false),
            home: AppStoreScreenshotFrameLayout(
              device: device,
              background: ScreenshotGradientBackground(background: ScreenshotBackground.of(page: 1)),
              title: 'ピルの服用を\nかんたん管理',
              subtitle: '飲み忘れを防ぐリマインダー',
              titleAccentWord: 'かんたん',
              child: const ColoredBox(color: Colors.white),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // フレーム内の Mock 領域（child）が出力画像の横幅に収まり、帯のテキストが描画されている。
        final childRect = tester.getRect(find.byType(ColoredBox).last);
        expect(childRect.left, greaterThanOrEqualTo(device.frameLeft));
        expect(childRect.right, lessThanOrEqualTo(device.frameLeft + device.frameWidth));
        expect(find.byType(Text), findsAtLeast(2));
        // 立体の枠と左揃えは日本語の横長だけで、掲載中のほかの画像の見た目は変えない。
        expect(find.byType(RaisedDeviceFrame), findsNothing);
        for (final element in find.byType(Text).evaluate()) {
          expect((element.widget as Text).textAlign, TextAlign.center);
        }
      });
    }

    testWidgets(
      'iPhone 6.5" 横の 2688×1242 で、横長用の背景の上に左揃えの見出しと立体の枠が例外なく描画される',
      (tester) async {
        const device = ScreenshotDevice.iPhone65Landscape;
        tester.view.physicalSize = Size(
          device.outputWidth,
          device.outputHeight,
        );
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: false),
            home: const AppStoreScreenshotFrameLayout(
              device: device,
              background: ScreenshotLandscapeBackground(),
              title: '1日2回飲むピルも\nこれで管理できる',
              subtitle: '残りの回数がピルごとにわかる',
              titleAccentWord: '1日2回',
              child: ColoredBox(color: Colors.white),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final childRect = tester.getRect(find.byType(ColoredBox).last);
        expect(childRect.left, greaterThanOrEqualTo(device.frameLeft));
        expect(
          childRect.right,
          lessThanOrEqualTo(device.frameLeft + device.frameWidth),
        );
        expect(
          tester.getSize(find.byType(ScreenshotLandscapeBackground)),
          Size(device.outputWidth, device.outputHeight),
        );
        expect(find.byType(Text), findsAtLeast(2));
        expect(find.byType(RaisedDeviceFrame), findsOneWidget);
        for (final element in find.byType(Text).evaluate()) {
          expect((element.widget as Text).textAlign, TextAlign.left);
        }
      },
    );

    testWidgets('popOut は画面と同じ座標でフレームより手前に重なり、フレームの外へはみ出しても切られない', (tester) async {
      const device = ScreenshotDevice.iPhone65Landscape;
      tester.view.physicalSize = Size(device.outputWidth, device.outputHeight);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const popOutKey = Key('popOut');
      await tester.pumpWidget(
        const MaterialApp(
          home: AppStoreScreenshotFrameLayout(
            device: device,
            background: ScreenshotLandscapeBackground(),
            title: '飲み忘れても大丈夫\n通知は何度も届く',
            subtitle: '服用するまでくり返しお知らせ',
            titleAccentWord: '何度も',
            popOut: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(left: -30, top: 100, width: 490, height: 80, child: ColoredBox(key: popOutKey, color: Colors.red)),
              ],
            ),
            child: ColoredBox(color: Colors.white),
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      final rect = tester.getRect(find.byKey(popOutKey));
      expect(rect.left, moreOrLessEquals(device.frameLeft + device.frameBezel - 30 * device.screenScale, epsilon: 0.5));
      expect(rect.width, moreOrLessEquals(490 * device.screenScale, epsilon: 0.5));
      // 中心で最初に当たるのが popOut なら、フレームより手前にある。
      expect(find.byKey(popOutKey).hitTestable(), findsOneWidget);
      // 祖先に切り抜く Widget があると、フレームの外の部分が描かれない。
      expect(find.ancestor(of: find.byKey(popOutKey), matching: find.byWidgetPredicate((widget) => widget is ClipRect || widget is ClipRRect)),
          findsNothing);
    });

    group('見出しの強弱', () {
      /// [pumpCopy] が描く見出しに含まれる訴求の語。実際のストア画像に近い字数と文字種で体裁を比べるため、ja の 8 ページ目 (1日2回服用) のコピーの語にする。
      const accentWordInTitle = '1日2回';

      /// 横長だけに付ける見出しの体裁を、縦長と比べるために [device] で描き、見出しと補足文の [Text] を返す。
      Future<({Text title, Text subtitle})> pumpCopy(
        WidgetTester tester, {
        required ScreenshotDevice device,
        // 見出しに含まれない語では強弱が付かないため、体裁を比べるテストが指定を省けるように、見出しに含まれる語を既定にする。
        String? titleAccentWord = accentWordInTitle,
      }) async {
        tester.view.physicalSize = Size(device.outputWidth, device.outputHeight);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(
          MaterialApp(
            home: AppStoreScreenshotFrameLayout(
              device: device,
              background: const ColoredBox(color: Colors.black),
              title: '$accentWordInTitle飲むピルも\nこれで管理できる',
              subtitle: '残りの回数がピルごとにわかる',
              titleAccentWord: titleAccentWord,
              child: const ColoredBox(color: Colors.white),
            ),
          ),
        );
        final texts = tester.widgetList<Text>(find.byType(Text)).toList();
        return (title: texts.first, subtitle: texts.last);
      }

      /// 見出しのうち、訴求の語の字の大きさ。指定が無ければ見出しと同じ大きさ。
      double accentFontSize({required Text title}) {
        final span = title.textSpan! as TextSpan;
        return span.children!.whereType<TextSpan>().singleWhere((child) => child.text == accentWordInTitle).style!.fontSize ?? span.style!.fontSize!;
      }

      for (final (:condition, :accentWord) in const [
        (condition: '訴求の語が無い', accentWord: null),
        (condition: '訴求の語が見出しに含まれない', accentWord: 'カレンダー'),
      ]) {
        testWidgets('$condition時も、見出しは横長で左揃え、縦長で中央揃えにする', (tester) async {
          expect(
            (await pumpCopy(tester, device: ScreenshotDevice.iPhone65Landscape, titleAccentWord: accentWord)).title.textAlign,
            TextAlign.left,
          );
          expect(
            (await pumpCopy(tester, device: ScreenshotDevice.iPhone67, titleAccentWord: accentWord)).title.textAlign,
            TextAlign.center,
          );
        });
      }

      testWidgets('横長は見出しと補足文を帯の左端に揃え、縦長は帯の中央に揃える', (tester) async {
        await pumpCopy(tester, device: ScreenshotDevice.iPhone65Landscape);
        for (final text in [find.byType(Text).first, find.byType(Text).last]) {
          expect(tester.getRect(text).left, moreOrLessEquals(ScreenshotDevice.iPhone65Landscape.textBandLeft, epsilon: 0.5));
        }

        await pumpCopy(tester, device: ScreenshotDevice.iPhone67);
        for (final text in [find.byType(Text).first, find.byType(Text).last]) {
          expect(
            tester.getRect(text).center.dx,
            moreOrLessEquals(ScreenshotDevice.iPhone67.textBandLeft + ScreenshotDevice.iPhone67.textBandWidth / 2, epsilon: 0.5),
          );
        }
      });

      testWidgets('横長は見出しと補足文に影を付け、縦長は付けない', (tester) async {
        final landscape = await pumpCopy(tester, device: ScreenshotDevice.iPhone65Landscape);
        expect(landscape.title.textSpan!.style!.shadows, isNotEmpty);
        expect(landscape.subtitle.style!.shadows, isNotEmpty);

        final portrait = await pumpCopy(tester, device: ScreenshotDevice.iPhone67);
        expect(portrait.title.textSpan!.style!.shadows, isNull);
        expect(portrait.subtitle.style!.shadows, isNull);
      });

      testWidgets('横長は訴求の語をほかの字より大きくし、縦長は同じ大きさにする', (tester) async {
        expect(accentFontSize(title: (await pumpCopy(tester, device: ScreenshotDevice.iPhone65Landscape)).title),
            greaterThan(ScreenshotDevice.iPhone65Landscape.titleFontSize));

        expect(accentFontSize(title: (await pumpCopy(tester, device: ScreenshotDevice.iPhone67)).title), ScreenshotDevice.iPhone67.titleFontSize);
      });

      testWidgets('横長は見出しの行間を縦長より広く取る', (tester) async {
        expect(
          (await pumpCopy(tester, device: ScreenshotDevice.iPhone65Landscape)).title.textSpan!.style!.height,
          greaterThan((await pumpCopy(tester, device: ScreenshotDevice.iPhone67)).title.textSpan!.style!.height!),
        );
      });
    });
  });
}
