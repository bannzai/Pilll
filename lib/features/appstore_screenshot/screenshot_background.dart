import 'package:flutter/material.dart';

/// ページ番号に対応する背景グラデーション（2色）。
///
/// 競合調査（tmp/research/report.md 5-A）の配色方針に沿う:
/// 安心・信頼を表す Pilll のネイビー基調（#1 社会的証明 / #3 伏せた通知 / #4 複数回通知）に、
/// ピルシート（#2）と生理管理（#5）はピンク/コーラル寄せのハイブリッドで差し色にする。
/// いずれも白のキャッチコピーが読めるだけの明度差を確保している。
/// 上端の明るい色から下端の濃い色へ、左上→右下方向にかける。
class ScreenshotBackground {
  const ScreenshotBackground({required this.topColor, required this.bottomColor});

  /// グラデーション上端（左上）の色。
  final Color topColor;

  /// グラデーション下端（右下）の色。
  final Color bottomColor;

  /// この配色を左上→右下方向の LinearGradient として返す。
  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [topColor, bottomColor],
      );

  /// ページ番号（1始まり）に対応する背景を返す。
  ///
  /// 定義外のページは p1 の配色にフォールバックする。
  static ScreenshotBackground of({required int page}) {
    return _backgrounds[page] ?? _backgrounds[1]!;
  }

  /// ページ番号→配色の対応表。
  static const Map<int, ScreenshotBackground> _backgrounds = {
    // #1 社会的証明: ネイビー。
    1: ScreenshotBackground(topColor: Color(0xFF41597F), bottomColor: Color(0xFF24324D)),
    // #2 ピルシート: ネイビー→コーラル寄りのハイブリッド。
    2: ScreenshotBackground(topColor: Color(0xFFE98A76), bottomColor: Color(0xFFC15E76)),
    // #3 伏せた通知: 夜のロック画面を思わせる濃紺。
    3: ScreenshotBackground(topColor: Color(0xFF33465F), bottomColor: Color(0xFF1C2942)),
    // #4 複数回リマインド: ネイビー。
    4: ScreenshotBackground(topColor: Color(0xFF45608A), bottomColor: Color(0xFF2A3A57)),
    // #5 生理管理: ピンク。AppColors.menstruation 系。
    5: ScreenshotBackground(topColor: Color(0xFFE79AAE), bottomColor: Color(0xFFCB7089)),
    // #6 カレンダー: 予定の見通しを表す明るめのブルーグレー。
    6: ScreenshotBackground(topColor: Color(0xFF5B7BA6), bottomColor: Color(0xFF31456B)),
    // #7 服用履歴: 安心・記録の蓄積を表す深めのティール寄りネイビー。
    7: ScreenshotBackground(topColor: Color(0xFF3F6678), bottomColor: Color(0xFF23394A)),
    // #8 1日2回服用: ピルシート（#2）と同じ記録ページなので、区別がつくよう落ち着いたパープル寄りのネイビーにする。
    8: ScreenshotBackground(topColor: Color(0xFF6A6FA8), bottomColor: Color(0xFF3B3F70)),
    // #9 ヤーズフレックス: #8 と並べた時に別のページと分かるよう、グリーン寄りのティールにする。
    9: ScreenshotBackground(topColor: Color(0xFF4F8F8B), bottomColor: Color(0xFF285456)),
  };
}

/// [background] のグラデーションで全面を塗る背景。
class ScreenshotGradientBackground extends StatelessWidget {
  const ScreenshotGradientBackground({super.key, required this.background});

  /// 塗るグラデーションの配色。
  final ScreenshotBackground background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: background.gradient),
    );
  }
}

/// 日本語のメイン商品ページ用の横長スクリーンショットの背景。
///
/// 以前に掲載していた画像（cpp/assets/ja-appstore-202607）のネイビーと 3 つの円の構図を引き継ぎ、左上から光が当たる濃淡を付ける。
/// 全ページで同じ背景にし、1 つの並びとして見せる。
class ScreenshotLandscapeBackground extends StatelessWidget {
  const ScreenshotLandscapeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const ClipRect(child: CustomPaint(painter: _LandscapeBackgroundPainter()));
  }
}

/// [ScreenshotLandscapeBackground] の地の濃淡・端末の背後の明るみ・影の付いた 3 つの円を描く。
///
/// 個別に出典を書いていない色・影・明るみの値は、生成した画像を単色だった時の画像と見比べ、奥行きが見えて見出しを邪魔しない強さになるよう目で選んだ値。
class _LandscapeBackgroundPainter extends CustomPainter {
  const _LandscapeBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // 中央は以前の掲載画像の地の色 srgb(78,98,135)。左上は白い見出しとのコントラスト比 4.5 以上を保てる明るさに留める。
          colors: [Color(0xFF5D759F), Color(0xFF4E6287), Color(0xFF1F2B47)],
          stops: [0, 0.4, 1],
        ).createShader(Offset.zero & size),
    );

    // 円の中心と半径は、以前の掲載画像（2688×1242）の円の縁の位置に合わせた比率。
    _paintCircle(canvas, size: size, center: Offset(size.width * 0.56, -size.height * 0.45), radius: size.height * 0.72);
    _paintCircle(canvas, size: size, center: Offset(-size.width * 0.06, size.height * 1.50), radius: size.height * 0.74);
    _paintCircle(canvas, size: size, center: Offset(size.width * 1.08, size.height * 1.42), radius: size.height * 0.66);

    // 暗い画面のページでも端末の輪郭が背景に沈まないよう、端末の背後だけを明るくする。
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x8CA9C0E8), Color(0x00A9C0E8)],
        ).createShader(Rect.fromCircle(center: Offset(size.width * 0.72, size.height * 0.40), radius: size.height * 0.85)),
    );
  }

  /// 地から浮いて見えるよう、右下へ落ちる影と、左上ほど明るい面で円を 1 つ描く。
  void _paintCircle(Canvas canvas, {required Size size, required Offset center, required double radius}) {
    canvas.drawCircle(
      center + Offset(size.height * 0.012, size.height * 0.024),
      radius,
      Paint()
        ..color = const Color(0x4D101A30)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.height * 0.03),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7F97BE), Color(0xFF465A80)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_LandscapeBackgroundPainter oldDelegate) => false;
}
