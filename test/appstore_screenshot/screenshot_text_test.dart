import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_locale.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_text.dart';

void main() {
  group('#ScreenshotCopy.definedLanguages', () {
    // 定義の無い言語は en のコピーへフォールバックし、その言語のストアに英語のスクリーンショットが載る
    test('撮影する全言語にコピーが定義されている', () {
      expect(
        ScreenshotCopy.definedLanguages.toSet().containsAll(
              allScreenshotLanguages,
            ),
        isTrue,
      );
    });
  });

  group('#ScreenshotCopy.definedPages', () {
    test('撮影する全言語で、全ページのコピーが定義されている', () {
      for (final lang in allScreenshotLanguages) {
        expect(
            ScreenshotCopy.definedPages(lang: lang).toSet(),
            {
              for (var page = 1; page <= allScreenshotPageCount; page++) page,
            },
            reason: lang);
      }
    });

    test('コピーを定義していない言語は空', () {
      expect(ScreenshotCopy.definedPages(lang: 'xx'), isEmpty);
    });
  });

  group('#ScreenshotCopy.of', () {
    test('ja の 8 ページ目は 1日2回服用のコピー', () {
      expect(
        ScreenshotCopy.of(lang: 'ja', page: 8).title,
        '1日2回飲むピルも\nこれで管理できる',
      );
      expect(ScreenshotCopy.of(lang: 'ja', page: 8).titleAccentWord, '1日2回');
    });

    test('ja の 9 ページ目はヤーズフレックスのコピー', () {
      expect(
        ScreenshotCopy.of(lang: 'ja', page: 9).title,
        'ヤーズフレックスの\n連続服用にも対応',
      );
      expect(
        ScreenshotCopy.of(lang: 'ja', page: 9).titleAccentWord,
        'ヤーズフレックス',
      );
    });

    test('コピーを定義していない言語は en のコピーへフォールバックする', () {
      expect(
        ScreenshotCopy.of(lang: 'xx', page: 8).title,
        ScreenshotCopy.of(lang: 'en', page: 8).title,
      );
    });

    // アクセント語がタイトルに含まれないと着色されず、全体が白で描かれる
    test('全言語の 8・9 ページ目で、アクセント語がタイトルに含まれている', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in [8, 9]) {
          final copy = ScreenshotCopy.of(lang: lang, page: page);
          expect(
            copy.title.contains(copy.titleAccentWord!),
            isTrue,
            reason: '$lang p$page',
          );
        }
      }
    });

    // タイトルは明示改行だけで折り返すため、改行が無いと 1 行が長くなり帯の幅に合わせて小さく縮む
    test('全言語の 8・9 ページ目で、タイトルは 2 行になっている', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in [8, 9]) {
          expect(
            ScreenshotCopy.of(lang: lang, page: page).title.split('\n').length,
            2,
            reason: '$lang p$page',
          );
        }
      }
    });
  });
}
