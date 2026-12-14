import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

/// スクリーンショット #10（ロック画面のウィジェット）の Mock。論理サイズ 430×932。
///
/// ロック画面の時計の下に、Pilll の丸いウィジェット（ios/Widget/AccessoryCircularWidget.swift）が
/// 今日飲むピルの番号を出している様子を描く。日本語のメイン商品ページの横長だけで使うため、文言は日本語の書式で描く
/// （理由は screenshot_variant.dart の lockScreenWidgetPage）。
class MockLockScreenWidgetScreen extends StatelessWidget {
  const MockLockScreenWidgetScreen({super.key});

  /// ウィジェットに出す今日の番号。2026-12 時点で掲載していたロック画面の画像（cpp/assets/ja-appstore-202607/2.png）の「18番」に合わせる。
  static const int todayPillNumber = 18;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // 掲載していたロック画面の画像（cpp/assets/ja-appstore-202607/2.png）の青い壁紙に寄せた上下の色。
          colors: [Color(0xFF2A55A3), Color(0xFF4C84D2)],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 96),
          // iOS のロック画面が日本語で出す日付の書式（月日と曜日）。日本語の横長だけで使うため書式を固定する
          Text(
            '7月18日 土曜日',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const Text(
            '9:41',
            style: TextStyle(
              fontSize: 100,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          const _PilllAccessoryCircularWidget(),
        ],
      ),
    );
  }
}

/// ロック画面に置いた Pilll の丸いウィジェット。
///
/// 中身（アイコンの下に今日の番号を太字で出す）は ios/Widget/AccessoryCircularWidget.swift の未服用の表示に合わせる。
/// ロック画面のウィジェットは iOS が壁紙に馴染む半透明の白で描くため、色は白の濃淡で描く。
class _PilllAccessoryCircularWidget extends StatelessWidget {
  const _PilllAccessoryCircularWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      // iPhone 6.7" のロック画面の丸いウィジェットの大きさ（76pt 四方）。
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.28),
        shape: BoxShape.circle,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'ios/Widget/Assets.xcassets/pilll-widget-icon.imageset/pilll-widget-icon.svg',
            width: 16,
            height: 17,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          const SizedBox(height: 4),
          // 番号の書式は ios/Widget/Global.swift の displayTodayPillNumber（端末の言語に関わらず「番」）。
          const Text(
            '${MockLockScreenWidgetScreen.todayPillNumber}番',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
