import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_variant.dart';

void main() {
  group('#screenshotVariants', () {
    // 同じページが 2 回並ぶと、ストアで同じスクリーンショットが繰り返される（Issue #2207 の問題 1）
    test('どのバリアントも、全ページを 1 回ずつ並べている', () {
      for (final entry in screenshotVariants.entries) {
        expect(entry.value.length, allScreenshotPageCount, reason: entry.key);
        expect(
            entry.value.toSet(),
            {
              for (var page = 1; page <= allScreenshotPageCount; page++) page,
            },
            reason: entry.key);
      }
    });

    // App Store の 1 つの枠に登録できるスクリーンショットは最大 10 枚
    // https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
    test('どのバリアントも 10 枚以内に収まる', () {
      for (final entry in screenshotVariants.entries) {
        expect(entry.value.length, lessThanOrEqualTo(10), reason: entry.key);
      }
    });

    test('main は生理管理（5）の次に、1日2回服用（8）とヤーズフレックス（9）を並べ、その後ろに機能訴求（6・7）を続ける', () {
      expect(screenshotVariantOrder(variant: 'main'), [
        1,
        2,
        3,
        4,
        5,
        8,
        9,
        6,
        7,
      ]);
    });

    test('CPP のバリアントは主役のページの並びを変えず、1日2回服用（8）とヤーズフレックス（9）を末尾に足している', () {
      expect(screenshotVariantOrder(variant: 'cpp-reminder'), [
        4,
        7,
        2,
        1,
        3,
        5,
        6,
        8,
        9,
      ]);
      expect(screenshotVariantOrder(variant: 'cpp-privacy'), [
        3,
        1,
        2,
        4,
        5,
        6,
        7,
        8,
        9,
      ]);
      expect(screenshotVariantOrder(variant: 'cpp-menstruation'), [
        5,
        6,
        2,
        1,
        4,
        3,
        7,
        8,
        9,
      ]);
      expect(screenshotVariantOrder(variant: 'cpp-beginner'), [
        2,
        4,
        1,
        3,
        5,
        6,
        7,
        8,
        9,
      ]);
      expect(screenshotVariantOrder(variant: 'cpp-birthcontrol'), [
        1,
        3,
        2,
        4,
        5,
        6,
        7,
        8,
        9,
      ]);
    });
  });

  group('#screenshotVariantOrder', () {
    test('未知のバリアントは null', () {
      expect(screenshotVariantOrder(variant: 'unknown'), isNull);
    });
  });

  group('#iPhoneDuoPages', () {
    // capture_duo_screenshots.sh が撮るのは 1〜7 ページ。撮っていないページを並べると配置が失敗する
    test('iPhone Duo で撮る 1〜7 ページだけを、番号順に並べている', () {
      expect(iPhoneDuoPages, [1, 2, 3, 4, 5, 6, 7]);
    });

    test('1日2回服用（8）とヤーズフレックス（9）を含まない', () {
      expect(iPhoneDuoPages.toSet().intersection({8, 9}), isEmpty);
    });
  });

  group('#japaneseLandscapePages', () {
    // 先頭の 4 ページは、2026-12 時点で掲載していた横長の画像（cpp/assets/ja-appstore-202607 の 1.png〜4.png）と同じ訴求の順
    test(
        '複数回リマインド（4）・ロック画面のウィジェット・伏せた通知（3）・生理管理（5）の後に、1日2回服用（8）・ヤーズフレックス（9）・カレンダー（6）・服用履歴（7）を並べる',
        () {
      expect(japaneseLandscapePages, [
        4,
        lockScreenWidgetPage,
        3,
        5,
        8,
        9,
        6,
        7,
      ]);
    });

    test('同じページを 2 回並べていない', () {
      expect(
        japaneseLandscapePages.toSet().length,
        japaneseLandscapePages.length,
      );
    });

    // App Store の 1 つの枠に登録できるスクリーンショットは最大 10 枚
    // https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
    test('10 枚以内に収まる', () {
      expect(japaneseLandscapePages.length, lessThanOrEqualTo(10));
    });
  });

  group('#lockScreenWidgetPage', () {
    // iOS のウィジェットは番号を端末の言語に関わらず日本語で出すため、ほかの言語のストアに並べない
    test('縦長のどのバリアントにも並べていない', () {
      for (final entry in screenshotVariants.entries) {
        expect(
          entry.value.contains(lockScreenWidgetPage),
          isFalse,
          reason: entry.key,
        );
      }
    });

    test('縦長のページ番号（1〜allScreenshotPageCount）と重ならない', () {
      expect(lockScreenWidgetPage, greaterThan(allScreenshotPageCount));
    });
  });
}
