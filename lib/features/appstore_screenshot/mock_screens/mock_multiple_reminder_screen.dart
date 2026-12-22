import 'package:flutter/material.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/screenshot_device.dart';
import 'package:pilll/features/localizations/l.dart';

/// ロック画面の背景の下端の紺。奥の通知バナーを画面になじませて暗くする色にも使う。
const Color _screenBottomColor = Color(0xFF32476B);

/// スクリーンショット #4（複数回リマインド）の Mock。論理サイズ 430×932。
///
/// 服用通知が時刻を変えて何度も届く様子を、積み重なった通知バナーで表現する。
/// 最新（最前面）のバナーは服用済みの確認にして「気づいて飲めた」までを1枚で見せる。
/// リマインダーの本文は [reminderNotificationSampleBody]（実装の本文生成に合わせた文言）、
/// 時刻表記は [lang] で切り替える。
class MockMultipleReminderScreen extends StatelessWidget {
  const MockMultipleReminderScreen({super.key, required this.lang, required this.device});

  /// 時刻表記の言語切替に使う arb 言語コード。
  final String lang;

  /// 描くスクリーンショットの出力先の端末。
  ///
  /// 横長（[ScreenshotDevice.iPhone65Landscape]）は通知バナーを [MockReminderBannersPopOut] が端末の手前に描くため、画面の中には描かない。
  final ScreenshotDevice device;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4C6488), _screenBottomColor],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 108),
          Text('9:41', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.9))),
          if (device != ScreenshotDevice.iPhone65Landscape) ...[
            const Spacer(),
            // 古い通知ほど上に薄く小さく積む。最新は最前面（下）で服用済み確認。
            _reminderBanner(time: '8:00', opacity: 0.55, scale: 0.92),
            const SizedBox(height: 12),
            _reminderBanner(time: '12:30', opacity: 0.78, scale: 0.96),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: NotificationBanner(
                message: _takenMessage(),
                time: '9:41',
                showCheck: true,
              ),
            ),
            const Spacer(flex: 2),
          ],
        ],
      ),
    );
  }

  /// 服用を促すリマインダーのバナー 1 枚。古いものは薄く小さく見せる。
  Widget _reminderBanner({required String time, required double opacity, required double scale}) {
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: NotificationBanner(message: reminderNotificationSampleBody(), time: time),
        ),
      ),
    );
  }
}

/// 服用済みの確認の本文。先頭の絵文字を取り除く（服用済み文言に絵文字が含まれる場合の保険）。
String _takenMessage() {
  return L.taken.replaceAll(RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{2190}-\u{21FF}]', unicode: true), '').trim();
}

/// 横長の複数回リマインドで、端末の手前に重ねる 3 枚の通知バナー。論理サイズ 430×932 の画面と同じ座標に置く。
///
/// 新しい通知ほど大きく明るくし、手前にあるように見せる。端末の縁が透けないよう、バナーは不透明にする。
///
/// 拡大率・濃さ・間隔・影は、生成した画像を以前の掲載画像の 1 枚目と見比べて目で選んだ値。
/// 拡大率は、最も古い 1 枚が画面の中に収まり、最新の 1 枚だけが端末の外形からはっきりはみ出すように選んだ。
class MockReminderBannersPopOut extends StatelessWidget {
  const MockReminderBannersPopOut({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 横長で写る範囲（論理高さ約 680）のうち、時刻の下の中央に 3 枚が収まる高さ。
        const SizedBox(height: 210),
        _banner(scale: 1.04, dimming: 0.26, banner: NotificationBanner(message: reminderNotificationSampleBody(), time: '8:00', opacity: 1)),
        const SizedBox(height: 24),
        _banner(scale: 1.14, dimming: 0.12, banner: NotificationBanner(message: reminderNotificationSampleBody(), time: '12:30', opacity: 1)),
        const SizedBox(height: 32),
        _banner(scale: 1.26, dimming: 0, banner: NotificationBanner(message: _takenMessage(), time: '9:41', opacity: 1, showCheck: true)),
      ],
    );
  }

  /// 影を落とすバナー 1 枚。[dimming] は重ねる紺の濃さで、奥の古い通知ほど濃くする。
  Widget _banner({required double scale, required double dimming, required NotificationBanner banner}) {
    return Transform.scale(
      scale: scale,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(NotificationBanner.cornerRadius),
          boxShadow: const [BoxShadow(color: Color(0x66101A30), blurRadius: 24, offset: Offset(8, 12))],
        ),
        foregroundDecoration: BoxDecoration(
          color: _screenBottomColor.withValues(alpha: dimming),
          borderRadius: BorderRadius.circular(NotificationBanner.cornerRadius),
        ),
        child: banner,
      ),
    );
  }
}
