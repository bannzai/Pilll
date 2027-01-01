#!/usr/bin/env python3
"""ウィジェットが Dart の L を使えない場面で出す文言を、arb の訳から iOS と Android のネイティブの文言に書き出す。

対象は、OS がアプリを起動せずに出す追加画面の説明文と、アップデートの後にアプリを一度も開いておらず
lib/native/widget.dart からまだ文言が渡されていない間のウィジェットの文言。訳の正は lib/l10n/app_*.arb で、
出力の 2 種類のファイルは手で編集しない。arb の訳を変えた時に実行し直す
(ずれは test/l10n/widget_strings_test.dart が検出する)。何度実行しても結果は同じ。

使い方: python3 scripts/generate_widget_strings.py
出力:
  ios/Widget/Localizable.xcstrings
  android/app/src/main/res/values/widget_strings.xml (en。訳の無い言語の端末で出る)
  android/app/src/main/res/values-<言語>/widget_strings.xml
"""

import json
import pathlib
from xml.sax.saxutils import escape

# 書き出す文言。arb のキー (iOS の文言のキーにも同じ名前を使う) と、Android の文字列リソースの名前の対応
ANDROID_NAMES = {
    "homeWidgetGalleryDescription": "app_widget_description",
    "withNumber": "widget_pill_number_format",
    "withDay": "widget_day_number_format",
    "alreadyTaken": "widget_already_taken_label",
    "homeWidgetPillSheetNotFound": "widget_pill_sheet_not_found_label",
    "homeWidgetPremiumOnly": "widget_premium_only_label",
}
# Android のリソースのディレクトリは、ヘブライ語とインドネシア語を ISO 639-1 の旧コードで表す
# (https://developer.android.com/reference/java/util/Locale の「Legacy language codes」)
# 文字体系の指定は BCP 47 の形 (b+) で表す
ANDROID_LANGUAGE_QUALIFIERS = {"he": "iw", "id": "in", "zh-Hant": "b+zh+Hant"}

# 追加画面の見本と、置いた直後のウィジェットに出す「何日目」の文言の、リソースの名前と番号
ANDROID_DAY_NUMBER_SAMPLE_NAME = "widget_day_number_sample"
# 18 は、訳を分ける前からレイアウトに直接書かれていた見本の番号。日本語の見本を前と同じ「18日目」に保つ
ANDROID_DAY_NUMBER_SAMPLE = 18

ROOT = pathlib.Path(__file__).resolve().parent.parent


def escape_android(text: str) -> str:
    """Android の文字列リソースに書ける形にした [text] を返す。XML の記号に加えて、' と " と \\ を \\ でエスケープする。"""
    return escape(text.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"'))


def main() -> None:
    """lib/l10n の全言語の arb を読み、iOS と Android の文言のファイルを上書きする。無い values-<言語> のディレクトリは作る。"""
    translations = {
        # ネイティブ側は番号の入る場所を {number} で探すため、withDay の {word} をそろえる
        arb["@@locale"]: {key: arb[key].replace("{word}", "{number}") for key in ANDROID_NAMES}
        for arb in (json.loads(path.read_text(encoding="utf-8")) for path in sorted((ROOT / "lib/l10n").glob("app_*.arb")))
    }

    # 繁体字の端末は iOS でも Android でも zh の訳を使わず en に落ちる
    # (Android: https://developer.android.com/guide/topics/resources/multilingual-support 。
    # iOS: Foundation の Bundle.preferredLocalizations に zh-Hant-TW を渡した結果)。
    # アプリは繁体字の端末にも zh の訳を出すため、同じ訳を繁体字の指定でも置く
    translations["zh-Hant"] = translations["zh"]

    (ROOT / "ios/Widget/Localizable.xcstrings").write_text(
        json.dumps(
            {
                "sourceLanguage": "ja",
                "strings": {
                    key: {
                        "extractionState": "manual",
                        "localizations": {
                            language: {"stringUnit": {"state": "translated", "value": texts[key]}}
                            for language, texts in translations.items()
                        },
                    }
                    for key in ANDROID_NAMES
                },
                "version": "1.0",
            },
            ensure_ascii=False,
            indent=2,
            separators=(",", " : "),
        )
        + "\n",
        encoding="utf-8",
    )

    for language, texts in translations.items():
        directory = ROOT / "android/app/src/main/res" / (
            "values" if language == "en" else f"values-{ANDROID_LANGUAGE_QUALIFIERS.get(language, language)}"
        )
        directory.mkdir(exist_ok=True)
        (directory / "widget_strings.xml").write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            "<!-- scripts/generate_widget_strings.py が lib/l10n の訳から書き出す。手で編集しない -->\n"
            "<resources>\n"
            + "".join(f'    <string name="{name}">{escape_android(texts[key])}</string>\n' for key, name in ANDROID_NAMES.items())
            + f'    <string name="{ANDROID_DAY_NUMBER_SAMPLE_NAME}">{escape_android(texts["withDay"].replace("{number}", str(ANDROID_DAY_NUMBER_SAMPLE)))}</string>\n'
            + "</resources>\n",
            encoding="utf-8",
        )


if __name__ == "__main__":
    main()
