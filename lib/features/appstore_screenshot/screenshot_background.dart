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

/// 日本語のメイン商品ページに掲載中の横長スクリーンショット（cpp/assets/ja-appstore-202607）と同じ見た目の背景。
///
/// 掲載中の画像と新しく生成する画像を 1 つの並びに混ぜても背景が食い違わないよう、ページごとの
/// グラデーションではなく、掲載中の画像の単色のネイビーと、少し明るい円（上中央・左下・右下）で描く。
class ScreenshotLegacyLandscapeBackground extends StatelessWidget {
  const ScreenshotLegacyLandscapeBackground({super.key});

  /// 全面を塗る地の色。掲載中の画像（cpp/assets/ja-appstore-202607/4.png）の座標 (100,600) の画素 srgb(78,98,135) から採った。
  static const Color _baseColor = Color(0xFF4E6287);

  /// 円の色。同じ画像の座標 (1300,100) の画素 srgb(95,117,152) から採った。
  static const Color _circleColor = Color(0xFF5F7598);

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomPaint(
        painter: _LegacyLandscapeCirclesPainter(
          baseColor: _baseColor,
          circleColor: _circleColor,
        ),
      ),
    );
  }
}

/// [ScreenshotLegacyLandscapeBackground] の地の色と 3 つの円を描く。
///
/// 円の中心と半径は、掲載中の画像（2688×1242）の円の縁の位置に合わせた比率で持ち、描画サイズに掛けて使う。
class _LegacyLandscapeCirclesPainter extends CustomPainter {
  const _LegacyLandscapeCirclesPainter({
    required this.baseColor,
    required this.circleColor,
  });

  /// 全面を塗る地の色。
  final Color baseColor;

  /// 円の色。
  final Color circleColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = baseColor);
    final circlePaint = Paint()..color = circleColor;
    // 上中央の円: 下の縁が画像の高さの約 27% まで見える。
    canvas.drawCircle(
      Offset(size.width * 0.56, -size.height * 0.45),
      size.height * 0.72,
      circlePaint,
    );
    // 左下の円: 左下の角から画像の高さの約 24% まで見える。
    canvas.drawCircle(
      Offset(-size.width * 0.06, size.height * 1.50),
      size.height * 0.74,
      circlePaint,
    );
    // 右下の円: 右端で画像の高さの下 22% ほどに掛かる。
    canvas.drawCircle(
      Offset(size.width * 1.08, size.height * 1.42),
      size.height * 0.66,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(_LegacyLandscapeCirclesPainter oldDelegate) => oldDelegate.baseColor != baseColor || oldDelegate.circleColor != circleColor;
}
