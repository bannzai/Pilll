import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/features/error/error_alert.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/provider/typed_shared_preferences.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/shared_preference/keys.dart';

/// Pilll を開く時に端末の本人確認を求めるかを切り替える設定行。
class AppLockRow extends ConsumerWidget {
  const AppLockRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SwitchListTile(
      title: Text(
        L.appLock,
        style: const TextStyle(
          fontFamily: FontFamily.roboto,
          fontWeight: FontWeight.w300,
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        L.appLockDescription,
        style: const TextStyle(
          fontFamily: FontFamily.japanese,
          fontWeight: FontWeight.w300,
          fontSize: 14,
        ),
      ),
      activeThumbColor: AppColors.secondary,
      onChanged: (bool value) async {
        analytics.logEvent(name: 'toggle_app_lock', parameters: {'value': value});
        try {
          // 本人確認ができない端末で ON になると開けなくなるため、通った時だけ ON にする
          if (value && !await ref.read(authenticateAppLockProvider)()) return;
          await ref.read(boolSharedPreferencesProvider(BoolKey.isAppLockEnabled).notifier).set(value);
        } catch (error) {
          if (context.mounted) showErrorAlert(context, error);
        }
      },
      value: ref.watch(boolSharedPreferencesProvider(BoolKey.isAppLockEnabled)).value == true,
      // 説明文のある notification_in_rest_duration.dart の SwitchListTile と同じ余白にする
      contentPadding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
    );
  }
}
