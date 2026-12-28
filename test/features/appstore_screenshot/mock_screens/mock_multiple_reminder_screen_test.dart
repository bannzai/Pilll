import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_multiple_reminder_screen.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';

import '../../../helper/pump_ignoring_overflow.dart';

/// [screen] を Mock の論理サイズ 430×932 で描画する。
Future<void> pumpReminderMock(WidgetTester tester, {required Widget screen}) {
  return pumpIgnoringOverflow(tester, screen: screen, size: const Size(430, 932));
}

void main() {
  group("#MockMultipleReminderScreen", () {
    testWidgets("縦長の時は、画面の中に通知バナーが 3 枚並ぶ", (tester) async {
      await pumpReminderMock(tester, screen: const MockMultipleReminderScreen(lang: 'ja', device: ScreenshotDevice.iPhone67));

      expect(find.byType(NotificationBanner), findsNWidgets(3));
    });

    testWidgets("横長の時は、手前に重ねるバナーと二重にならないよう、画面の中に通知バナーを描かない", (tester) async {
      await pumpReminderMock(tester, screen: const MockMultipleReminderScreen(lang: 'ja', device: ScreenshotDevice.iPhone65Landscape));

      expect(find.byType(NotificationBanner), findsNothing);
    });
  });

  group("#MockReminderBannersPopOut", () {
    testWidgets("新しい通知ほど大きく、最新の 1 枚は端末の外形より幅が広い", (tester) async {
      await pumpReminderMock(tester, screen: const MockReminderBannersPopOut());

      const device = ScreenshotDevice.iPhone65Landscape;
      final widths = [for (var index = 0; index < 3; index++) tester.getRect(find.byType(NotificationBanner).at(index)).width];
      expect(widths[1], greaterThan(widths[0]));
      expect(widths[2], greaterThan(widths[1]));
      expect(widths[2] * device.screenScale, greaterThan(device.frameWidth));
    });

    testWidgets("バナーは互いに重ならず、横長の画像に写る範囲に収まり、キャッチコピー帯に掛からない", (tester) async {
      await pumpReminderMock(tester, screen: const MockReminderBannersPopOut());

      const device = ScreenshotDevice.iPhone65Landscape;
      final rects = [for (var index = 0; index < 3; index++) tester.getRect(find.byType(NotificationBanner).at(index))];
      expect(rects[0].bottom, lessThan(rects[1].top));
      expect(rects[1].bottom, lessThan(rects[2].top));
      expect(device.frameTop + device.frameBezel + rects[2].bottom * device.screenScale, lessThan(device.outputHeight));
      expect(
        device.frameLeft + device.frameBezel + rects[2].left * device.screenScale,
        greaterThan(device.textBandLeft + device.textBandWidth),
      );
    });

    testWidgets("古い通知ほど暗く、最新の 1 枚は暗くせず、どのバナーにも影が付く", (tester) async {
      await pumpReminderMock(tester, screen: const MockReminderBannersPopOut());

      final cards =
          tester.widgetList<Container>(find.byWidgetPredicate((widget) => widget is Container && widget.child is NotificationBanner)).toList();
      final dimmings = [for (final card in cards) (card.foregroundDecoration! as BoxDecoration).color!.a];
      expect(dimmings, hasLength(3));
      expect(dimmings[0], greaterThan(dimmings[1]));
      expect(dimmings[1], greaterThan(dimmings[2]));
      expect(dimmings[2], 0);
      for (final card in cards) {
        expect((card.decoration! as BoxDecoration).boxShadow, isNotEmpty);
      }
    });
  });
}
