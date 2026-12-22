import 'package:flutter/material.dart';

/// コード描画の iPhone フレーム。画像アセットを使わずに角丸筐体・
/// ベゼル・Dynamic Island・影を描く。
///
/// [child] はフレーム内側（画面表示領域）の実寸に一致するサイズで渡す。
/// 各寸法は [frameWidth] に対する比率で算出し、他デバイスへ流用できるようにする。
class DeviceFrameOverlay extends StatelessWidget {
  const DeviceFrameOverlay({
    super.key,
    required this.frameWidth,
    required this.frameHeight,
    required this.bezel,
    required this.child,
  });

  /// フレーム外形の幅。
  final double frameWidth;

  /// フレーム外形の高さ。
  final double frameHeight;

  /// ベゼル幅（フレーム内側の余白）。
  final double bezel;

  /// フレーム内側に表示する画面 Widget。フレーム内側の実寸で渡す。
  final Widget child;

  /// フレーム外形の角丸の半径。iPhone 実機の比率に近づけた値。
  double get cornerRadius => frameWidth * 0.135;

  @override
  Widget build(BuildContext context) {
    // iPhone 実機の比率に近づけた Dynamic Island の寸法（フレーム幅基準）。
    final islandWidth = frameWidth * 0.30;
    final islandHeight = frameWidth * 0.085;

    return Container(
      width: frameWidth,
      height: frameHeight,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1C),
        borderRadius: BorderRadius.circular(cornerRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: frameWidth * 0.06,
            offset: Offset(0, frameWidth * 0.02),
          ),
        ],
      ),
      padding: EdgeInsets.all(bezel),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            // 画面の角丸も iPhone 実機の比率に近づけた値。
            borderRadius: BorderRadius.circular(cornerRadius - bezel * 0.6),
            child: child,
          ),
          // Dynamic Island（黒カプセル）を画面上部中央に重ねる。
          Positioned(
            top: frameHeight * 0.014,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: islandWidth,
                height: islandHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A0A0A),
                  borderRadius: BorderRadius.circular(islandHeight / 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [DeviceFrameOverlay] に、明るい縁・側面のボタン・右下へ落ちる影を足して立体に見せる枠。
///
/// 日本語のメイン商品ページ用の横長で使う。外形の寸法と [deviceFrame] の位置は変えず、縁とボタンは外形の外側へはみ出して描く。
class RaisedDeviceFrame extends StatelessWidget {
  const RaisedDeviceFrame({super.key, required this.deviceFrame});

  /// 立体に見せる端末のフレーム。
  final DeviceFrameOverlay deviceFrame;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DeviceBodyPainter(cornerRadius: deviceFrame.cornerRadius),
      foregroundPainter: _DeviceRimPainter(cornerRadius: deviceFrame.cornerRadius),
      child: deviceFrame,
    );
  }
}

/// 端末の下に落ちる影と、側面のボタンを描く。
///
/// 影とボタンの寸法・色は実機の寸法の写しではなく、生成した画像を以前の掲載画像の端末と見比べて目で選んだ値。
class _DeviceBodyPainter extends CustomPainter {
  const _DeviceBodyPainter({required this.cornerRadius});

  /// 端末の外形の角丸の半径。
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cornerRadius));
    // 背景から離れて浮く広い影と、縁のすぐ外の締まった影の 2 枚。背景の左上からの光に向きを合わせる。
    canvas.drawRRect(
      body.shift(Offset(size.width * 0.10, size.width * 0.08)),
      Paint()
        ..color = const Color(0x8C0A1226)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.07),
    );
    canvas.drawRRect(
      body.shift(Offset(size.width * 0.025, size.width * 0.02)),
      Paint()
        ..color = const Color(0x800A1226)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.02),
    );

    // iPhone の左側面（アクションボタン・音量 2 つ）と右側面（サイドボタン）の、上端の位置と長さ（フレーム幅に対する比率）。
    // 色は左上からの光に合わせ、左側面を明るく、右側面を暗くする。
    for (final (:left, :top, :length) in const [
      (left: true, top: 0.36, length: 0.08),
      (left: true, top: 0.51, length: 0.14),
      (left: true, top: 0.69, length: 0.14),
      (left: false, top: 0.56, length: 0.22),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left ? -size.width * 0.022 : size.width * 0.992, size.width * top, size.width * 0.03, size.width * length),
          Radius.circular(size.width * 0.006),
        ),
        Paint()..color = left ? const Color(0xFFDCE3EE) : const Color(0xFF8D99AE),
      );
    }
  }

  @override
  bool shouldRepaint(_DeviceBodyPainter oldDelegate) => oldDelegate.cornerRadius != cornerRadius;
}

/// 端末の外形に沿う、左上が明るく右下が暗い縁を描く。線幅と色は、生成した画像を以前の掲載画像の白い端末と見比べて目で選んだ値。
class _DeviceRimPainter extends CustomPainter {
  const _DeviceRimPainter({required this.cornerRadius});

  /// 端末の外形の角丸の半径。
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cornerRadius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.02
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFD5DDEA), Color(0xFF8793A9)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_DeviceRimPainter oldDelegate) => oldDelegate.cornerRadius != cornerRadius;
}
