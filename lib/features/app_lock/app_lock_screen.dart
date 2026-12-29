import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/analytics.dart';

/// 本人確認が通るまで、記録や設定の代わりに出す画面。
class AppLockScreen extends StatelessWidget {
  /// 本人確認ができなかった理由。null なら出さない
  final String? errorMessage;

  /// ボタンが押された時に本人確認を始める処理。
  /// コールバックで渡すのは、本人確認の開始が画面の表示以外 (アプリが前面に戻った時) にもあり、[AppLockResolver] が 1 つの処理として持つため
  final Future<void> Function() onAuthenticate;

  const AppLockScreen({super.key, required this.errorMessage, required this.onAuthenticate});

  @override
  Widget build(BuildContext context) {
    final errorMessage = this.errorMessage;
    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: Center(
          // 文字を大きくする設定の端末でも、ボタンまで届くようにスクロールさせる
          child: SingleChildScrollView(
            // 余白と文字の大きさは、同じくアプリの一番上に出す MaintenanceScreen にそろえた
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  L.appLockScreenMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: FontFamily.japanese,
                    fontWeight: FontWeight.w400,
                    fontSize: 16,
                    color: TextColor.main,
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 24),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: FontFamily.japanese,
                      fontWeight: FontWeight.w300,
                      fontSize: 14,
                      color: TextColor.main,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  onPressed: () async {
                    analytics.logEvent(name: 'app_lock_unlock_button_tapped');
                    await onAuthenticate();
                  },
                  text: L.appLockUnlock,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
