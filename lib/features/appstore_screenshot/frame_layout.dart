import 'package:flutter/material.dart';
import 'package:pilll/features/appstore_screenshot/device_frame_overlay.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_background.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';

/// App Store スクリーンショット 1 枚のレイアウトを組む共通コンテナ。
///
/// レイヤ構造は次の通り:
/// 1. 背景（ページごとのグラデーション、または日本語のメイン商品ページ用の横長の濃淡と円）
/// 2. キャッチコピー帯にタイトル（太字・白・一部単語のみアクセント色）とサブタイトル
/// 3. コード描画の iPhone フレーム
/// 4. フレーム内に論理サイズの [child] を実寸へ拡大して配置
/// 5. [popOut] があれば、フレームより手前に [child] と同じ座標で重ねる
///
/// 帯とフレームの位置は [device] の座標で決まるため、縦（帯が上・フレームが下）と
/// 横（帯が左・フレームが右。iPhone Duo の内側ディスプレイ）の両方をこの 1 つで組む。
/// [child] は [device] の logicalWidth × logicalHeight ちょうどのサイズで渡す。
class AppStoreScreenshotFrameLayout extends StatelessWidget {
  const AppStoreScreenshotFrameLayout({
    super.key,
    required this.device,
    required this.background,
    required this.title,
    required this.subtitle,
    required this.titleAccentWord,
    required this.child,
    this.popOut,
  });

  /// 出力寸法・レイアウト比率を持つデバイス定義。
  final ScreenshotDevice device;

  /// 全面に敷く背景。[ScreenshotGradientBackground] か [ScreenshotLandscapeBackground] を渡す。
  final Widget background;

  /// タイトル文言。
  final String title;

  /// サブタイトル文言。
  final String subtitle;

  /// タイトル内でアクセント色にする単語（[title] に含まれる場合のみ着色）。
  final String? titleAccentWord;

  /// フレーム内に表示する Mock 画面。論理サイズで渡す。
  final Widget child;

  /// 画面から飛び出して見せる要素。[child] と同じ論理サイズの座標で置き、フレームの外へはみ出しても切らない。
  final Widget? popOut;

  /// アクセント語に使う暖色のクリーム色。濃い背景色上で読める明度にしている。
  static const Color _accentColor = Color(0xFFFFDCA3);

  /// コピー文字列のスクリプトから文字方向を判定する。
  /// RTL スクリプト（ヘブライ・アラビア・シリア文字と各種表示形）を含めば RTL、無ければ LTR。
  static TextDirection _copyTextDirection(String text) {
    return RegExp('[֐-׿؀-ۿ܀-ݏݐ-ݿࢠ-ࣿיִ-ﭏﭐ-﷿ﹰ-﻿]').hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;
  }

  /// 日本語のメイン商品ページ用の横長か。以前の掲載画像と同じ左揃えの見出しにし、見出しと端末に影を付ける。
  bool get _isLandscapeStorePage => device == ScreenshotDevice.iPhone65Landscape;

  @override
  Widget build(BuildContext context) {
    final deviceFrame = DeviceFrameOverlay(
      frameWidth: device.frameWidth,
      frameHeight: device.frameHeight,
      bezel: device.frameBezel,
      child: _logicalScreen(child: child),
    );
    return SizedBox(
      width: device.outputWidth,
      height: device.outputHeight,
      child: Stack(
        children: [
          Positioned.fill(child: background),
          // キャッチコピー帯。帯の中で上下中央に寄せる。
          // 文字方向はコピー自身のスクリプトに従う（UI ロケールの RTL を継承しない）。
          // これにより、RTL ロケールで英語へフォールバックした場合も句読点が乱れない。
          Positioned(
            top: device.textBandTop,
            left: device.textBandLeft,
            width: device.textBandWidth,
            height: device.textBandHeight,
            child: Directionality(
              textDirection: _copyTextDirection('$title$subtitle'),
              child: Align(
                alignment: _isLandscapeStorePage ? Alignment.centerLeft : Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: _isLandscapeStorePage ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                  children: [
                    // タイトルは明示改行（\n）だけで折り返し、幅を超える行は
                    // 語中で折り返さず縮小して収める（scaleDown は拡大しない）。
                    FittedBox(fit: BoxFit.scaleDown, child: _title()),
                    SizedBox(height: device.titleSubtitleGap),
                    Text(
                      subtitle,
                      textAlign: _textAlign,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: device.subtitleFontSize,
                        fontWeight: FontWeight.w500,
                        height: 1.32,
                        shadows: _textShadows,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // iPhone フレーム。論理サイズの child を実寸へ拡大して収める。
          Positioned(
            top: device.frameTop,
            left: device.frameLeft,
            child: _isLandscapeStorePage ? RaisedDeviceFrame(deviceFrame: deviceFrame) : deviceFrame,
          ),
          if (popOut case final popOut?)
            Positioned(
              top: device.frameTop + device.frameBezel,
              left: device.frameLeft + device.frameBezel,
              child: _logicalScreen(child: popOut),
            ),
        ],
      ),
    );
  }

  /// コピーの行揃え。
  TextAlign get _textAlign => _isLandscapeStorePage ? TextAlign.left : TextAlign.center;

  /// コピーを背景から浮かせる影。横長以外は付けない。値は、生成した画像で文字の縁がにじまない濃さを目で選んだもの。
  List<Shadow>? get _textShadows => _isLandscapeStorePage ? const [Shadow(color: Color(0x73101A30), offset: Offset(4, 8), blurRadius: 20)] : null;

  /// 論理サイズの [child] を、フレーム内側（画面表示領域）の実寸へ拡大する。
  Widget _logicalScreen({required Widget child}) {
    return SizedBox(
      width: device.innerScreenWidth,
      height: device.innerScreenHeight,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: device.logicalWidth,
          height: device.logicalHeight,
          // 本番部品（ピルシートの PageView 等）は MediaQuery の幅で寸法を決めるため、
          // 載っている画面（iPhone Duo の 466×678 / 951×669）ではなく Mock の論理サイズを見せる。
          child: MediaQuery(
            data: MediaQueryData(size: Size(device.logicalWidth, device.logicalHeight), devicePixelRatio: 3),
            child: child,
          ),
        ),
      ),
    );
  }

  /// タイトルを描く。[titleAccentWord] が [title] に含まれる場合、その語だけ
  /// アクセント色にした Text.rich を返す。含まれない場合は全体を白で描く。
  Widget _title() {
    final baseStyle = TextStyle(
      color: Colors.white,
      fontSize: device.titleFontSize,
      fontWeight: FontWeight.w800,
      // 横長は以前の掲載画像に合わせて行間を広く取る。
      height: _isLandscapeStorePage ? 1.32 : 1.12,
      shadows: _textShadows,
    );
    final accentWord = titleAccentWord;
    if (accentWord == null || !title.contains(accentWord)) {
      return Text(title, textAlign: _textAlign, softWrap: false, style: baseStyle);
    }
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: title
            .split(accentWord)
            .expand((segment) => [
                  TextSpan(text: segment),
                  TextSpan(
                    text: accentWord,
                    style: TextStyle(
                      color: _accentColor,
                      // 横長は訴求の語を 1.15 倍にして見出しに強弱を付ける。最も長い行（ヤーズフレックスの）が帯に収まる倍率。
                      fontSize: _isLandscapeStorePage ? device.titleFontSize * 1.15 : null,
                    ),
                  ),
                ])
            .toList()
          // split の結果は要素数が区切り数+1。最後に余分なアクセント語が付くため取り除く。
          ..removeLast(),
      ),
      textAlign: _textAlign,
      softWrap: false,
    );
  }
}
