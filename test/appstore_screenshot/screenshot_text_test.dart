import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_locale.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_text.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_variant.dart';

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
    test('撮影する全言語で、縦長の全ページのコピーが定義されている', () {
      for (final lang in allScreenshotLanguages) {
        expect(
          ScreenshotCopy.definedPages(lang: lang).toSet(),
          containsAll({
            for (var page = 1; page <= allScreenshotPageCount; page++) page,
          }),
          reason: lang,
        );
      }
    });

    // ロック画面のウィジェットは日本語の横長だけに並べる（screenshot_variant.dart の lockScreenWidgetPage）
    test('ロック画面のウィジェットのページのコピーは ja だけに定義されている', () {
      for (final lang in allScreenshotLanguages) {
        expect(
          ScreenshotCopy.definedPages(lang: lang)
              .contains(lockScreenWidgetPage),
          lang == 'ja',
          reason: lang,
        );
      }
    });

    test('ja は縦長の全ページとロック画面のウィジェットのページだけを定義している', () {
      expect(
        ScreenshotCopy.definedPages(lang: 'ja').length,
        allScreenshotPageCount + 1,
      );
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

    test('ja のロック画面のウィジェットのページは、ロック画面で今日のピルがわかるコピー', () {
      expect(
        ScreenshotCopy.of(lang: 'ja', page: lockScreenWidgetPage).title,
        'ロック画面で\n今日飲むピルがわかる',
      );
      expect(
        ScreenshotCopy.of(
          lang: 'ja',
          page: lockScreenWidgetPage,
        ).titleAccentWord,
        'ロック画面',
      );
    });

    // アクセント語がタイトルに含まれないと着色されず、全体が白で描かれる
    test('全言語の全ページで、アクセント語がタイトルに含まれている', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in ScreenshotCopy.definedPages(lang: lang)) {
          final copy = ScreenshotCopy.of(lang: lang, page: page);
          if (copy.titleAccentWord == null) {
            continue;
          }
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

  // 短いコピーは読点・句点で区切らず改行で区切り、末尾に句点を付けない（Issue #2210）
  group('#ScreenshotCopy の句読点', () {
    test('全言語の全ページで、タイトルに読点・句点が無い', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in ScreenshotCopy.definedPages(lang: lang)) {
          final title = ScreenshotCopy.of(lang: lang, page: page).title;
          expect(
            _withoutAllowedPunctuation(
              lang: lang,
              text: title,
            ).contains(RegExp(r'[,.，、。．।،]')),
            isFalse,
            reason: '$lang p$page: $title',
          );
        }
      }
    });

    test('全言語の全ページで、補足文の末尾に句点・ピリオドが無い', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in ScreenshotCopy.definedPages(lang: lang)) {
          final subtitle = ScreenshotCopy.of(lang: lang, page: page).subtitle;
          expect(
            subtitle.contains(RegExp(r'[.。．।]$')),
            isFalse,
            reason: '$lang p$page: $subtitle',
          );
        }
      }
    });

    test('全言語の全ページで、補足文を句点・ピリオドで 2 文に区切っていない', () {
      for (final lang in allScreenshotLanguages) {
        for (final page in ScreenshotCopy.definedPages(lang: lang)) {
          final subtitle = ScreenshotCopy.of(lang: lang, page: page).subtitle;
          expect(
            _withoutAllowedPunctuation(
              lang: lang,
              text: subtitle,
            ).contains(RegExp(r'[.。．।]')),
            isFalse,
            reason: '$lang p$page: $subtitle',
          );
        }
      }
    });

    // 日本語・中国語・韓国語は読点を使わなくても語順で区切れる。ほかの言語の補足文の読点（カンマ）は、
    // 従属節の前のカンマのように文法上必要なものがあるため検査しない
    test('ja・zh・ko の全ページで、補足文に読点が無い', () {
      for (final lang in ['ja', 'zh', 'ko']) {
        for (final page in ScreenshotCopy.definedPages(lang: lang)) {
          final subtitle = ScreenshotCopy.of(lang: lang, page: page).subtitle;
          expect(
            subtitle.contains(RegExp(r'[,，、]')),
            isFalse,
            reason: '$lang p$page: $subtitle',
          );
        }
      }
    });
  });
}

/// [text] から、句読点の検査で使ってよいとする記号を除いた文字列を返す。
///
/// 除くのは、数字の桁・小数の区切り（140,000+・4,7★）と、言語ごとに句点の付く形が定着した略語。
String _withoutAllowedPunctuation({
  required String lang,
  required String text,
}) {
  // pl の「tys.」は tysięcy（千）の略語で、ピリオドを付ける形が定着している。
  // da の「pr.」は per（〜ごとに）の略語で、ピリオドを付ける形が定着している。
  return (const {
            'pl': ['tys.'],
            'da': ['pr.'],
          }[lang] ??
          const <String>[])
      .fold(
    text.replaceAll(RegExp(r'(?<=\d)[,.](?=\d)'), ''),
    (result, abbreviation) => result.replaceAll(abbreviation, ''),
  );
}
