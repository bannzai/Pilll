import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_multiple_reminder_screen.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';

import '../helper/pump_ignoring_overflow.dart';

/// [page] を [device] の出力寸法で描画する。
Future<void> pumpScreenshotPage(WidgetTester tester, {required int page, required ScreenshotDevice device}) {
  return pumpIgnoringOverflow(
    tester,
    screen: screenshotPage(lang: 'ja', page: page, device: device),
    size: Size(device.outputWidth, device.outputHeight),
  );
}

void main() {
  group('#screenshotPage', () {
    testWidgets('横長の複数回リマインド（4 ページ目）は、通知バナー 3 枚を端末の手前に重ね、最新の 1 枚が端末の左右へはみ出す', (tester) async {
      const device = ScreenshotDevice.iPhone65Landscape;
      await pumpScreenshotPage(tester, page: 4, device: device);

      expect(find.byType(MockReminderBannersPopOut), findsOneWidget);
      expect(find.byType(NotificationBanner), findsNWidgets(3));
      expect(find.byType(NotificationBanner).hitTestable(), findsNWidgets(3));
      final latest = tester.getRect(find.byType(NotificationBanner).last);
      expect(latest.left, lessThan(device.frameLeft));
      expect(latest.right, greaterThan(device.frameLeft + device.frameWidth));
      expect(latest.left, greaterThan(device.textBandLeft + device.textBandWidth));
      expect(latest.bottom, lessThan(device.outputHeight));
    });

    testWidgets('縦長の複数回リマインド（4 ページ目）は、通知バナー 3 枚を画面の中に描き、手前に重ねない', (tester) async {
      await pumpScreenshotPage(tester, page: 4, device: ScreenshotDevice.iPhone67);

      expect(find.byType(MockReminderBannersPopOut), findsNothing);
      expect(find.byType(NotificationBanner), findsNWidgets(3));
    });

    testWidgets('横長でも伏せた通知（3 ページ目）には、手前に重ねるバナーを出さない', (tester) async {
      await pumpScreenshotPage(tester, page: 3, device: ScreenshotDevice.iPhone65Landscape);

      expect(find.byType(MockReminderBannersPopOut), findsNothing);
      expect(find.byType(NotificationBanner), findsOneWidget);
    });

    testWidgets('縦長の伏せた通知（3 ページ目）には、手前に重ねるバナーを出さない', (tester) async {
      await pumpScreenshotPage(tester, page: 3, device: ScreenshotDevice.iPhone67);

      expect(find.byType(MockReminderBannersPopOut), findsNothing);
      expect(find.byType(NotificationBanner), findsOneWidget);
    });
  });
}
