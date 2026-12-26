import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_locale.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_page.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_variant.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/utils/environment.dart';

/// App Store スクリーンショットを widget test で撮影して PNG 出力するハーネス。
///
/// シミュレータ・実機ビルド不要。`tester.view` に SCREENSHOT_DEVICE のデバイスの物理サイズを設定し、
/// RepaintBoundary を toImage → PNG bytes → File 書き出しする。
///
/// 環境変数:
/// - SCREENSHOT_LANGS: カンマ区切りの arb 言語コード（未指定は全対象言語）
/// - SCREENSHOT_PAGES: カンマ区切りのページ番号で生成対象を絞り込む（未指定はバリアントの全ページ）
/// - SCREENSHOT_VARIANT: バリアント名（未指定は main）。ページの並び順を決める
/// - SCREENSHOT_DEVICE: 出力デバイス（未指定は iphone67。duo-outer / duo-inner で iPhone Duo の
///   外側・内側のレイアウトをプレビューする。Duo の正式な生成経路は Simulator 実撮影の
///   capture_duo_screenshots.sh で、ここは organize_screenshots.dart の対象外の _preview-{device} へ出す。
///   iphone65-landscape は日本語のメイン商品ページ用の横長 2688×1242 で、この寸法の Simulator が無いため
///   このハーネスが正式な生成経路。ページの並びは SCREENSHOT_VARIANT ではなく japaneseLandscapePages で決まり、
///   1 枚目からの番号（1.png〜）で artifacts/ja-landscape へ出す。言語は SCREENSHOT_LANGS に関わらず ja だけを描く）
///
/// バリアントごとにページの表示順が異なる（CPP 対応）。出力ファイル名の index は
/// バリアントの並び順における位置（0 始まり）にする。
///
/// フォントは scripts/generate_screenshots/fonts/ 配下の ttf/otf を全て読み込む。
/// 1 つも無ければ fetch_fonts.sh の実行を促して fail する。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final device = _deviceFromEnv();
  final variant = (Platform.environment['SCREENSHOT_VARIANT'] ?? '').trim().isEmpty ? 'main' : Platform.environment['SCREENSHOT_VARIANT']!.trim();
  final order = device == ScreenshotDevice.iPhone65Landscape ? japaneseLandscapePages : screenshotVariantOrder(variant: variant);
  // 横長は日本語のメイン商品ページ専用で、出力先のパスに言語を含まない。ほかの言語を描くと同じファイルを上書きするため ja に固定する。
  final langs = device == ScreenshotDevice.iPhone65Landscape ? const ['ja'] : _langsFromEnv();
  final pageFilter = _pageFilterFromEnv();

  // 読み込んだフォントのファミリー名。テーマの fontFamilyFallback に使う。
  final loadedFamilies = <String>[];

  setUpAll(() async {
    // PillMark 等の本番部品がテスト中にアニメーションを回さないようにする。
    Environment.isTest = true;
    // フォント未取得の環境では生成テスト自体が skip されるが、テストランナーの実装差で
    // setUpAll だけ走っても fail しないようにここでもガードする。
    if (_fontsAvailable()) {
      await _loadFonts(loadedFamilies);
    }
  });

  // 全32言語×全ページの生成は flutter test 既定の10分タイムアウトを超えるため無効化する。
  // これはロジック検証ではなく PNG 生成ハーネス（縦長の高速プレビューと、日本語の横長の正式な生成）のため、フォント
  // (gitignore 対象の scripts/generate_screenshots/fonts/)が無い環境(CI 等)では skip する。
  // ロケール・枚数のロジック回帰はフォント不要の screenshot_locale_test.dart が担う。
  // 実行するには先に `bash scripts/generate_screenshots/fetch_fonts.sh` でフォントを取得する。
  testWidgets('App Store スクリーンショットを生成する', timeout: Timeout.none, skip: !_fontsAvailable(), (tester) async {
    if (order == null) {
      fail('未知のバリアントです: $variant（定義は lib/features/appstore_screenshot/screenshot_variant.dart）');
    }

    tester.view.physicalSize = Size(device.outputWidth, device.outputHeight);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // グローバル L と Intl.defaultLocale (モック画面の日付書式の言語) を差し替えるので、テスト終了時に必ず元へ戻す。
    final originalL = L;
    final originalDefaultLocale = Intl.defaultLocale;
    addTearDown(() {
      L = originalL;
      Intl.defaultLocale = originalDefaultLocale;
    });

    // flutter_test は BoxShadow のぼかしを既定で切り、影をくっきりした塗りで描く（flutter_test の binding の disableShadows）。
    // 横長は影で奥行きを見せるため、実機と同じぼけた影で描く。ほかの端末の画像は見た目を変えないため既定のままにする。
    // flutter_test はテスト本体の終了時に既定値へ戻っているかを検査するため、addTearDown ではなく本体の中で戻す。
    debugDisableShadows = device != ScreenshotDevice.iPhone65Landscape;
    try {
      for (final lang in langs) {
        L = lookupAppLocalizations(Locale(lang));
        Intl.defaultLocale = lang;
        for (var position = 0; position < order.length; position++) {
          final page = order[position];
          if (pageFilter != null && !pageFilter.contains(page)) {
            continue;
          }
          await _renderAndCapture(
            tester,
            lang: lang,
            page: page,
            index: position,
            variant: variant,
            device: device,
            fontFamily: _primaryFamily(lang),
            fontFamilyFallback: loadedFamilies,
          );
        }
      }
    } finally {
      debugDisableShadows = true;
    }
  });
}

/// SCREENSHOT_LANGS を解釈する。未指定なら全対象言語。
List<String> _langsFromEnv() {
  final value = Platform.environment['SCREENSHOT_LANGS'];
  if (value == null || value.trim().isEmpty) {
    return allScreenshotLanguages;
  }
  return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
}

/// SCREENSHOT_DEVICE を解釈する。未指定なら iPhone 6.7"（既存の fastlane 配信対象）。
ScreenshotDevice _deviceFromEnv() {
  switch ((Platform.environment['SCREENSHOT_DEVICE'] ?? '').trim()) {
    case '':
    case 'iphone67':
      return ScreenshotDevice.iPhone67;
    case 'duo-outer':
      return ScreenshotDevice.iPhoneDuoOuter;
    case 'duo-inner':
      return ScreenshotDevice.iPhoneDuoInner;
    case 'iphone65-landscape':
      return ScreenshotDevice.iPhone65Landscape;
    default:
      fail('未知の SCREENSHOT_DEVICE です: ${Platform.environment['SCREENSHOT_DEVICE']}（iphone67 / duo-outer / duo-inner / iphone65-landscape）');
  }
}

/// SCREENSHOT_PAGES を解釈する。未指定なら null（バリアントの全ページを生成）。
/// 指定時はそのページ番号だけを生成する（index はバリアント内の位置を保つ）。
Set<int>? _pageFilterFromEnv() {
  final value = Platform.environment['SCREENSHOT_PAGES'];
  if (value == null || value.trim().isEmpty) {
    return null;
  }
  return value.split(',').map((e) => int.parse(e.trim())).toSet();
}

/// 言語ごとのテーマ主フォント。CJK は Han の字形が言語で異なるため、
/// 主フォントを言語で切り替える。それ以外の言語は Latin を主フォントにし、
/// 不足する文字は [fontFamilyFallback] で補う。
String _primaryFamily(String lang) {
  switch (lang) {
    case 'ja':
      return 'NotoSansJP';
    case 'ko':
      return 'NotoSansKR';
    case 'zh':
      return 'NotoSansSC';
    default:
      return 'NotoSans';
  }
}

/// フォントディレクトリ（scripts/generate_screenshots/fonts）の ttf/otf 一覧を返す。
List<File> _fontFiles() {
  final dir = Directory('scripts/generate_screenshots/fonts');
  return dir.existsSync() ? dir.listSync().whereType<File>().where((f) => f.path.endsWith('.ttf') || f.path.endsWith('.otf')).toList() : <File>[];
}

/// フォントが取得済みか（生成ハーネスを実行できる環境か）。
bool _fontsAvailable() => _fontFiles().isNotEmpty;

/// フォントディレクトリの ttf/otf を全てファミリー登録する。
///
/// ファミリー名はファイル名（拡張子除く）とし、[outFamilies] に集める。
/// フォントの有無は呼び出し前に [_fontsAvailable] で判定し skip 済みの前提だが、
/// 直接呼ばれた場合に備えて 1 つも無ければ fetch_fonts.sh の実行を促して fail する。
Future<void> _loadFonts(List<String> outFamilies) async {
  final fontFiles = _fontFiles();
  if (fontFiles.isEmpty) {
    fail(
        'フォントが見つかりません。先に `bash scripts/generate_screenshots/fetch_fonts.sh` を実行してください: ${Directory('scripts/generate_screenshots/fonts').absolute.path}');
  }
  for (final file in fontFiles) {
    final family = file.uri.pathSegments.last.replaceAll(RegExp(r'\.(ttf|otf)$'), '');
    await (FontLoader(family)..addFont(_readAsByteData(file))).load();
    outFamilies.add(family);
    // 本番コンポーネントはFontFamily.japanese（"Noto Sans CJK JP"）を明示する。
    // 配布ファイル名由来のNotoSansJPだけではtest rendererがAhemへ落ちるため、
    // 同じフォントを本番のfamily名でも登録して実機に近い文字メトリクスにする。
    if (family == 'NotoSansJP') {
      await (FontLoader(FontFamily.japanese)..addFont(_readAsByteData(file))).load();
      outFamilies.add(FontFamily.japanese);
    }
    if (family == 'NotoSans') {
      // flutter_testにはiOSシステムフォントのAvenir Nextが無い。未登録だとAhemの
      // 大きな行高になり、ピル番号＋マークの固定レイアウトだけがdebug overflowする。
      await (FontLoader(FontFamily.number)..addFont(_readAsByteData(file))).load();
      outFamilies.add(FontFamily.number);
    }
  }
}

/// フォントファイルを FontLoader が要求する Future<ByteData> として読み込む。
Future<ByteData> _readAsByteData(File file) async {
  final bytes = await file.readAsBytes();
  return ByteData.view(Uint8List.fromList(bytes).buffer);
}

/// 1 枚を描画して PNG を artifacts へ書き出す。
Future<void> _renderAndCapture(
  WidgetTester tester, {
  required String lang,
  required int page,
  required int index,
  required String variant,
  required ScreenshotDevice device,
  required String fontFamily,
  required List<String> fontFamilyFallback,
}) async {
  final captureKey = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        useMaterial3: false,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      ),
      home: Material(
        color: Colors.transparent,
        child: Center(
          child: RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              // Simulator正式経路では外側のFittedBox内でも端末の論理サイズ430×932が
              // MediaQueryに入る。widget testも同じ条件にし、PageViewのviewportFractionを
              // 1290px出力幅から誤計算しないようにする。
              data: MediaQueryData(size: Size(device.logicalWidth, device.logicalHeight), devicePixelRatio: 3),
              child: screenshotPage(lang: lang, page: page, device: device),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  // Image のデコードは実 async で、fake async の pump では完了しない。待たずに撮ると、
  // 画像キャッシュに乗っていない最初の言語の 1 枚だけ画像が空白になるため、撮影前に待つ。
  // context に Image 自身の Element を渡すのは、モック画面が差し込む MediaQuery の
  // devicePixelRatio で解決したキャッシュキーを描画時と一致させるため。
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump();

  // PNG エンコードは実 async が必要なため runAsync 内で行う。
  await tester.runAsync(() async {
    final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      fail('画像のエンコードに失敗しました: lang=$lang page=$page');
    }
    final outputFile = File(_outputPath(variant: variant, lang: lang, index: index, device: device));
    await outputFile.create(recursive: true);
    await outputFile.writeAsBytes(byteData.buffer.asUint8List());
    // ignore: avoid_print
    print('generated: ${outputFile.path}');
  });
}

/// 出力先パス。
///
/// scripts/generate_screenshots/artifacts/_variant-{variant}/{fastlaneLocale}/{idx}_{label}_{idx}.png
/// idx はバリアントの並び順における位置（0 始まり）。deliver は画像のピクセル寸法で
/// デバイス種別を判定するため、ファイル名のラベルは可読性のためだけに使う。
///
/// iPhone 6.7" 以外（iPhone Duo のプレビュー）は deliver が受け付けないため、
/// organize_screenshots.dart / apply_variant.sh が拾わない _preview-{label} 配下へ出す。
///
/// 日本語のメイン商品ページ用の横長（iPhone 6.5"）は、並びの 1 枚目からの番号で
/// scripts/generate_screenshots/artifacts/ja-landscape/{番号}.png へ出す。
String _outputPath({
  required String variant,
  required String lang,
  required int index,
  required ScreenshotDevice device,
}) {
  if (device == ScreenshotDevice.iPhone65Landscape) {
    return 'scripts/generate_screenshots/artifacts/ja-landscape/${index + 1}.png';
  }
  if (device != ScreenshotDevice.iPhone67) {
    return 'scripts/generate_screenshots/artifacts/_preview-${device.fastlaneLabel}/${fastlaneLocaleOf(lang: lang)}/${index}_${device.fastlaneLabel}_$index.png';
  }
  return 'scripts/generate_screenshots/artifacts/_variant-$variant/${fastlaneLocaleOf(lang: lang)}/${index}_${device.fastlaneLabel}_$index.png';
}
