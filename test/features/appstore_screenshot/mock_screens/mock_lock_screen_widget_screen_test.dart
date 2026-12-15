import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_lock_screen_widget_screen.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';
import 'package:pilll/features/appstore_screenshot/frame_layout.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_variant.dart';

void main() {
  group("#MockLockScreenWidgetScreen", () {
    // iOS のウィジェットは端末の言語に関わらず「N番」を出す (ios/Widget/Global.swift の displayTodayPillNumber)
    testWidgets("ロック画面の丸いウィジェットに今日の番号が「18番」で表示される", (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Material(child: MockLockScreenWidgetScreen())));

      expect(find.text('18番'), findsOneWidget);
      expect(find.byType(SvgPicture), findsOneWidget);
    });

    // pubspec.yaml の assets に登録していないと、SvgPicture.asset が読めず撮影時にアイコンが欠ける
    test("ウィジェットのアイコンの SVG がアセットとして読める", () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      expect(
        await rootBundle.loadString('ios/Widget/Assets.xcassets/pilll-widget-icon.imageset/pilll-widget-icon.svg'),
        contains('<svg'),
      );
    });
  });

  group("#screenshotPage", () {
    test("ロック画面のウィジェットのページでは、MockLockScreenWidgetScreen を描く", () {
      expect(
        (screenshotPage(lang: 'ja', page: lockScreenWidgetPage, device: ScreenshotDevice.iPhone65Landscape) as AppStoreScreenshotFrameLayout).child,
        isA<MockLockScreenWidgetScreen>(),
      );
    });
  });
}
