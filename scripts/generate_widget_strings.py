#!/usr/bin/env python3
"""ウィジェットを追加する OS の画面に出る説明文を、arb の訳から iOS と Android のネイティブの文言に書き出す。

OS はアプリを起動せずにこの説明文を表示するため、Dart の L から渡せない。訳の正は lib/l10n/app_*.arb の
homeWidgetGalleryDescription で、出力の 2 種類のファイルは手で編集しない。arb の訳を変えた時に実行し直す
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

# arb のキー。iOS の文言のキーにも同じ名前を使う
ARB_KEY = "homeWidgetGalleryDescription"
# Android のリソースのディレクトリは、ヘブライ語とインドネシア語を ISO 639-1 の旧コードで表す
# (https://developer.android.com/reference/java/util/Locale の「Legacy language codes」)
ANDROID_LEGACY_LANGUAGE_CODES = {"he": "iw", "id": "in"}

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main() -> None:
    translations = {
        arb["@@locale"]: arb[ARB_KEY]
        for arb in (json.loads(path.read_text(encoding="utf-8")) for path in sorted((ROOT / "lib/l10n").glob("app_*.arb")))
    }

    (ROOT / "ios/Widget/Localizable.xcstrings").write_text(
        json.dumps(
            {
                "sourceLanguage": "ja",
                "strings": {
                    ARB_KEY: {
                        "extractionState": "manual",
                        "localizations": {
                            language: {"stringUnit": {"state": "translated", "value": text}}
                            for language, text in translations.items()
                        },
                    }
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

    for language, text in translations.items():
        directory = ROOT / "android/app/src/main/res" / (
            "values" if language == "en" else f"values-{ANDROID_LEGACY_LANGUAGE_CODES.get(language, language)}"
        )
        directory.mkdir(exist_ok=True)
        # Android の文字列リソースでは ' と " と \ を \ でエスケープする
        android_text = escape(text.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"'))
        (directory / "widget_strings.xml").write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            "<!-- scripts/generate_widget_strings.py が lib/l10n の訳から書き出す。手で編集しない -->\n"
            "<resources>\n"
            f'    <string name="app_widget_description">{android_text}</string>\n'
            "</resources>\n",
            encoding="utf-8",
        )


if __name__ == "__main__":
    main()
