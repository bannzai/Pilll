import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// scripts/generate_widget_strings.py が書き出すネイティブの文言が、arb の訳とずれていないことを確かめる。
// 落ちた時は python3 scripts/generate_widget_strings.py を実行し直す
void main() {
  // arb のキーと、Android の文字列リソースの名前の対応
  for (final (arbKey, androidName) in [
    ('homeWidgetGalleryDescription', 'app_widget_description'),
    ('withNumber', 'widget_pill_number_format'),
    ('withDay', 'widget_day_number_format'),
    ('alreadyTaken', 'widget_already_taken_label'),
    ('homeWidgetPillSheetNotFound', 'widget_pill_sheet_not_found_label'),
    ('homeWidgetPremiumOnly', 'widget_premium_only_label'),
  ]) {
    group('#$arbKey', () {
      test('iOS のウィジェットの Localizable.xcstrings が、全言語で arb の訳と一致する', () {
        expect(
          (((jsonDecode(File('ios/Widget/Localizable.xcstrings')
                      .readAsStringSync()) as Map)['strings'] as Map)[arbKey]
                  ['localizations'] as Map)
              .map((language, localization) =>
                  MapEntry(language, localization['stringUnit']['value'])),
          _arbTranslations(arbKey: arbKey),
        );
      });

      test(
          'Android の widget_strings.xml が、全言語で arb の訳と一致し、言語の指定が無い values は en になる',
          () {
        expect(
          _androidStrings(name: androidName),
          _androidTranslations(_arbTranslations(arbKey: arbKey)),
        );
      });
    });
  }

  group('#widget_day_number_sample', () {
    test('Android の見本の文言が、全言語で 18 を入れた「何日目」の訳と一致する', () {
      expect(
        _androidStrings(name: 'widget_day_number_sample'),
        _androidTranslations(_arbTranslations(arbKey: 'withDay')).map(
            (directoryName, translation) => MapEntry(
                directoryName, translation.replaceAll('{number}', '18'))),
      );
    });
  });

  group('#escape_android', () {
    test('XML の記号と、Android の文字列リソースで特別な意味を持つ引用符とバックスラッシュをエスケープする', () {
      expect(
        Process.runSync('python3', [
          '-I',
          '-B',
          '-c',
          'import sys; sys.path.insert(0, "scripts"); from generate_widget_strings import escape_android; print(escape_android(sys.argv[1]), end="")',
          r'''l'eau "x" \ & <''',
        ]).stdout,
        r'''l\'eau \"x\" \\ &amp; &lt;''',
      );
    });
  });

  group('#app_widget_description', () {
    test('dev と prod の strings.xml が app_widget_description を上書きしない', () {
      // flavor の values は main の values より優先されるため、残っていると en の代わりにその文言が出る
      for (final flavor in ['dev', 'prod']) {
        expect(
          File('android/app/src/$flavor/res/values/strings.xml')
              .readAsStringSync(),
          isNot(contains('app_widget_description')),
          reason: flavor,
        );
      }
    });
  });

  group('#pilll_app_invalid_widget', () {
    // 製品版のビルドは prod のレイアウトで main を上書きするため、片方だけ直すと製品版に日本語が残る
    for (final flavor in ['main', 'prod']) {
      test('$flavor のレイアウトは、文言を訳のリソースから出す', () {
        expect(
          RegExp('android:text="([^"]*)"')
              .allMatches(File(
                      'android/app/src/$flavor/res/layout/pilll_app_invalid_widget.xml')
                  .readAsStringSync())
              .map((match) => match.group(1)),
          ['@string/widget_premium_only_label'],
        );
      });
    }
  });

  group('#ウィジェットの文言の受け渡し', () {
    // ネイティブのウィジェットのテストのターゲットが無いため、キーの綴りと読み出しがずれて端末の言語の訳が出続けることを、ソースの照合で防ぐ。
    // 渡す側のキーは test/native/widget_test.dart が確かめる
    for (final (key, arbKey, entryProperty) in [
      (
        'widgetPillSheetNotFoundLabel',
        'homeWidgetPillSheetNotFound',
        'pillSheetNotFoundLabel',
      ),
      ('widgetPremiumOnlyLabel', 'homeWidgetPremiumOnly', 'premiumOnlyLabel'),
    ]) {
      test('iOS のソースに、$key を読む行、$arbKey の訳で補う行、その文言を表示する行がある', () {
        expect(
          File('ios/Shared/Const.swift').readAsStringSync(),
          contains('static let $key = "$key"\n'),
        );
        expect(
          File('ios/Widget/Entry.swift').readAsStringSync(),
          contains(
            'self.$entryProperty = UserDefaults(suiteName: Plist.appGroupKey)?.string(forKey: Const.$key) ?? NSLocalizedString("$arbKey", comment: "")\n',
          ),
        );
        expect(
          File('ios/Widget/SmallWidget.swift').readAsStringSync(),
          contains('Text(entry.$entryProperty)\n'),
        );
      });
    }

    test('Android のソースに、widgetPremiumOnlyLabel を読んでレイアウトの文言に入れる行がある',
        () {
      expect(
        File('android/app/src/main/kotlin/com/example/Pilll/Const.kt')
            .readAsStringSync(),
        contains(
          'const val widgetPremiumOnlyLabel = "widgetPremiumOnlyLabel"\n',
        ),
      );
      expect(
        File(
          'android/app/src/main/java/com/mizuki/Ohashi/Pilll/PilllAppWidget.kt',
        ).readAsStringSync(),
        contains(
          'sharedPreferences.getString(Const.widgetPremiumOnlyLabel, null)?.let { setTextViewText(R.id.widget_premium_only, it) }\n',
        ),
      );
      for (final flavor in ['main', 'prod']) {
        expect(
          File(
            'android/app/src/$flavor/res/layout/pilll_app_invalid_widget.xml',
          ).readAsStringSync(),
          contains('android:id="@+id/widget_premium_only"'),
          reason: flavor,
        );
      }
    });

    test('SmallWidget.swift の文字列に日本語を直接書かない', () {
      expect(
        RegExp('"[^"\\n]*[ぁ-んァ-ヶ一-龠][^"\\n]*"')
            .allMatches(File('ios/Widget/SmallWidget.swift').readAsStringSync())
            .map((match) => match.group(0)),
        isEmpty,
      );
    });
  });

  group('#copySources', () {
    // android/app/build.gradle の copySources が、ビルドの前に flavor の res を main の res へ上書きでコピーする
    for (final flavor in ['dev', 'prod']) {
      test('$flavor の res を上書きしても、main の values で定義したリソースが消えない', () {
        for (final flavorFile in Directory('android/app/src/$flavor/res/values')
            .listSync()
            .whereType<File>()) {
          final mainFile =
              File(flavorFile.path.replaceFirst('/$flavor/', '/main/'));
          if (!mainFile.existsSync()) {
            continue;
          }
          expect(
            _resourceNames(flavorFile),
            containsAll(_resourceNames(mainFile)),
            reason: flavorFile.path,
          );
        }
      });
    }
  });
}

/// ネイティブの文言が持つ言語コードと、その言語の [arbKey] の訳の対応。番号の入る場所はネイティブ側が探す {number} にそろえる。
/// 繁体字の中国語の端末は zh の文言を使わないため、zh の訳を zh-Hant にも対応させる
Map<String, String> _arbTranslations({required String arbKey}) => {
      for (final file in Directory('lib/l10n')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.arb')))
        for (final language in switch ((jsonDecode(file.readAsStringSync())
            as Map)['@@locale'] as String) {
          'zh' => ['zh', 'zh-Hant'],
          final language => [language],
        })
          language:
              ((jsonDecode(file.readAsStringSync()) as Map)[arbKey] as String)
                  .replaceAll('{word}', '{number}'),
    };

/// 言語コードごとの訳を、Android のリソースのディレクトリの名前ごとの訳に並べ替えて返す。
Map<String, String> _androidTranslations(Map<String, String> translations) => {
      for (final MapEntry(key: language, value: translation)
          in translations.entries)
        switch (language) {
          'en' => 'values',
          // Android のリソースはヘブライ語とインドネシア語を旧コードで表す
          'he' => 'values-iw',
          'id' => 'values-in',
          'zh-Hant' => 'values-b+zh+Hant',
          _ => 'values-$language',
        }: translation,
    };

/// 各言語の widget_strings.xml にある [name] の文言を、ディレクトリの名前ごとに、エスケープを戻して返す。
Map<String, String> _androidStrings({required String name}) => {
      for (final directory in Directory('android/app/src/main/res')
          .listSync()
          .whereType<Directory>())
        if (File('${directory.path}/widget_strings.xml').existsSync())
          directory.path.split('/').last:
              RegExp('<string name="$name">(.*)</string>')
                  .firstMatch(File('${directory.path}/widget_strings.xml')
                      .readAsStringSync())!
                  .group(1)!
                  .replaceAllMapped(
                      RegExp(r'\\(.)'), (match) => match.group(1)!)
                  .replaceAll('&lt;', '<')
                  .replaceAll('&gt;', '>')
                  .replaceAll('&amp;', '&'),
    };

/// Android の values の XML ファイルが定義しているリソースの名前の一覧を返す。
Set<String> _resourceNames(File valuesFile) => RegExp(
        r'<(?:string|dimen|integer|color|style|bool|attr|declare-styleable) name="([^"]+)"')
    .allMatches(valuesFile.readAsStringSync())
    .map((match) => match.group(1)!)
    .toSet();
