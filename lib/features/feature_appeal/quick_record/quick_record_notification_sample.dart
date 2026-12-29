import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:pilll/components/atoms/color.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/entity/reminder_notification_customization.codegen.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/local_notification.dart';

/// クイックレコードの説明で見せる、服用記録のアクションを開いたリマインダー通知の見本。
///
/// 日本語の表示では端末を録画した GIF を出す。GIF には日本語の文字が写っているため、日本語以外では表示言語の文字で描いた見本を出す。
class QuickRecordNotificationSample extends StatelessWidget {
  const QuickRecordNotificationSample({super.key});

  @override
  Widget build(BuildContext context) {
    if (L.localeName == 'ja') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          Platform.isIOS ? 'images/ios-quick-record.gif' : 'images/android-quick-record.gif',
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('images/pilll_icon.png', width: 24, height: 24),
              const SizedBox(width: 8),
              const Text(
                'Pilll',
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: FontFamily.japanese,
                  color: TextColor.darkGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            reminderNotificationTitle(
              reminderNotificationCustomization: const ReminderNotificationCustomization(),
              reminderDateTime: today(),
              pillSheetDisplayNumber: '1',
            ),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: FontFamily.japanese,
              color: TextColor.main,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    L.taken,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: FontFamily.japanese,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.touch_app, size: 22, color: AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
